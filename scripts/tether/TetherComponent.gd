extends Node

@export_group("References")
@export var player: CharacterBody2D
@export var tether_line: Line2D
@export var mana_component: Node

@export_group("Grapple / Swing")
@export var grapple_range: float = 320.0
@export var quick_pull_speed: float = 760.0
@export var pull_release_min_speed: float = 420.0
@export var hold_to_swing_time: float = 0.60
@export var rope_length: float = 150.0
@export var min_swing_rope_length: float = 96.0
@export var max_swing_rope_length: float = 240.0
@export var swing_base_angular_speed: float = 3.25
@export var swing_input_angular_accel: float = 8.0
@export var swing_max_angular_speed: float = 7.0
@export var swing_angular_drag: float = 1.5
@export var swing_release_boost: float = 1.35
@export var min_release_speed: float = 520.0
@export var max_release_speed: float = 900.0

@export_group("Spin Attack")
@export var spin_revolutions_required: float = 1.0
@export var charge_revolution_interval: float = 0.5
@export var spin_min_release_speed: float = 700.0
@export var spin_max_release_speed: float = 1100.0

@export_group("Force Field Shield")
@export var force_field_radius: float = 54.0
@export var force_field_width: float = 7.0
@export var force_field_segments: int = 48
@export var force_field_color: Color = Color(0.35, 0.85, 1.0, 0.65)
@export var force_field_projectile_destroy_radius: float = 60.0
# Supports both Godot 4 Xbox mappings (RB often 10) and older/driver mappings (RB often 5).
@export var force_field_fallback_joy_buttons: Array[int] = [5, 10]
@export var shield_projectile_destroy_radius: float = 56.

@export_group("Enemy Pull Deprecated")
@export var enemy_tether_range: float = 260.0
@export var enemy_pull_speed: float = 520.0
@export var enemy_stop_distance: float = 58.0
@export var enemy_tether_duration: float = 0.35
@export var enemy_tether_cooldown: float = 0.75
@export var enemy_tether_mana_gain: float = 4.0


var grapple_target: Node2D = null
var enemy_target: Node2D = null
var pending_grapple_target: Node2D = null

var is_pulling_to_anchor: bool = false
var is_grappling: bool = false
var is_enemy_tethering: bool = false
var is_tether_button_held: bool = false

var tether_hold_time: float = 0.0
var enemy_tether_time_left: float = 0.0
var enemy_tether_cooldown_left: float = 0.0

var swing_angle_last: float = 0.0
var swing_angle_accumulated: float = 0.0
var spin_attack_armed: bool = false
var swing_charge_revolutions_awarded: int = 0
var force_field_visual: Line2D = null
var is_force_field_active: bool = false
var _force_field_projectile_scan_timer: float = 0.0
@export var force_field_projectile_scan_interval: float = 0.05

func _ready() -> void:
	if player == null:
		player = get_parent() as CharacterBody2D

	if tether_line == null and player != null:
		tether_line = player.get_node_or_null("TetherLine") as Line2D

	if tether_line != null:
		tether_line.visible = false
		tether_line.top_level = true
		tether_line.z_index = 100
		tether_line.width = 6.0

	_setup_force_field_visual()

func _physics_process(delta: float) -> void:
	_update_cooldowns(delta)
	_handle_grapple_input(delta)
	_handle_enemy_pull_input(delta)

	if is_pulling_to_anchor:
		update_pull_to_anchor(delta)

	if is_grappling:
		update_swing(delta)

	if is_enemy_tethering:
		update_enemy_tether(delta)

	update_tether_line()

func _update_cooldowns(delta: float) -> void:
	enemy_tether_cooldown_left = maxf(enemy_tether_cooldown_left - delta, 0.0)

func _handle_grapple_input(delta: float) -> void:
	if Input.is_action_just_pressed("tether"):
		is_tether_button_held = true
		tether_hold_time = 0.0
		pending_grapple_target = find_best_grapple_point()

	if Input.is_action_pressed("tether") and is_tether_button_held:
		if pending_grapple_target != null and not _is_grapple_point_usable(pending_grapple_target):
			pending_grapple_target = null
			is_tether_button_held = false
			tether_hold_time = 0.0
			hide_line_if_inactive()
			return

		tether_hold_time += delta

		if tether_hold_time >= hold_to_swing_time and not is_grappling and not is_pulling_to_anchor:
			start_swing_from_target(pending_grapple_target)

	if Input.is_action_just_released("tether"):
		if is_grappling or is_pulling_to_anchor:
			release_swing()
		elif pending_grapple_target != null:
			do_quick_grapple_pull(pending_grapple_target)

		is_tether_button_held = false
		tether_hold_time = 0.0
		pending_grapple_target = null

func _handle_enemy_pull_input(delta: float) -> void:
	var wants_force_field: bool = _is_force_field_input_pressed()

	if wants_force_field:
		update_force_field(delta)
	else:
		set_force_field_active(false)


func _is_force_field_input_pressed() -> bool:
	if Input.is_action_pressed("enemy_pull"):
		return true

	if InputMap.has_action("force_field") and Input.is_action_pressed("force_field"):
		return true

	# Controller fallback because Xbox shoulder indices differ by Godot version/driver.
	for device in Input.get_connected_joypads():
		for button_index in force_field_fallback_joy_buttons:
			if Input.is_joy_button_pressed(device, button_index):
				return true

	return false

func update_force_field(delta: float) -> void:
	if player == null:
		return

	if player.has_method("drain_force_field_mana"):
		if not player.drain_force_field_mana(delta):
			set_force_field_active(false)
			return

	set_force_field_active(true)

	_force_field_projectile_scan_timer -= delta
	if _force_field_projectile_scan_timer <= 0.0:
		_force_field_projectile_scan_timer = force_field_projectile_scan_interval
		_destroy_enemy_projectiles_in_force_field()

func set_force_field_active(value: bool) -> void:
	is_force_field_active = value

	if player != null and player.has_method("set_force_field_active"):
		player.set_force_field_active(value)

	if force_field_visual != null:
		force_field_visual.visible = value

func _setup_force_field_visual() -> void:
	if player == null:
		return

	force_field_visual = player.get_node_or_null("ForceFieldVisual") as Line2D
	if force_field_visual == null:
		force_field_visual = Line2D.new()
		force_field_visual.name = "ForceFieldVisual"
		player.add_child.call_deferred(force_field_visual)

	force_field_visual.closed = true
	force_field_visual.width = force_field_width
	force_field_visual.default_color = force_field_color
	force_field_visual.z_index = 500
	force_field_visual.z_as_relative = false
	force_field_visual.visible = false
	force_field_visual.antialiased = false
	_redraw_force_field_visual()

func _redraw_force_field_visual() -> void:
	if force_field_visual == null:
		return

	force_field_visual.clear_points()
	var safe_segments: int = maxi(force_field_segments, 12)

	for i in range(safe_segments):
		var angle: float = TAU * float(i) / float(safe_segments)
		var point: Vector2 = Vector2(cos(angle), sin(angle)) * force_field_radius
		force_field_visual.add_point(point)

# -------------------------
# Quick Grapple Pull
# -------------------------

func do_quick_grapple_pull(target: Node2D) -> void:
	if player == null or target == null:
		return

	if not _is_grapple_point_usable(target):
		return

	var direction: Vector2 = target.global_position - player.global_position

	if direction.length() <= 0.01:
		return

	player.velocity = direction.normalized() * quick_pull_speed

# -------------------------
# Swing Entry + Arcade Swing
# -------------------------

func start_swing_from_target(target: Node2D) -> void:
	if target == null:
		return

	if not _is_grapple_point_usable(target):
		return

	if is_enemy_tethering:
		return

	grapple_target = target
	is_pulling_to_anchor = false
	is_grappling = true
	spin_attack_armed = false
	swing_angle_accumulated = 0.0
	swing_charge_revolutions_awarded = 0

	_enter_arcade_swing_mode()
	_set_player_external_movement_locked(true)
	show_line()

func _apply_initial_anchor_pull_velocity() -> void:
	return

func update_pull_to_anchor(_delta: float) -> void:
	if not is_grappling:
		is_pulling_to_anchor = false

func _enter_swing_mode(_current_distance: float) -> void:
	_enter_arcade_swing_mode()

func _enter_arcade_swing_mode() -> void:
	if player == null or grapple_target == null:
		release_swing()
		return

	var from_anchor: Vector2 = player.global_position - grapple_target.global_position

	if from_anchor.length() <= 0.01:
		from_anchor = Vector2.DOWN * min_swing_rope_length

	var current_distance := from_anchor.length()

	# Important:
	# Do NOT clamp down to max_swing_rope_length here.
	# Clamping here snaps the player inward and destroys momentum.
	# The point was already selected within grapple_range when tether was pressed,
	# so once the line visibly attaches, honor the attachment.
	rope_length = maxf(current_distance, min_swing_rope_length)

	swing_angle_last = from_anchor.angle()
	swing_angle_accumulated = 0.0
	swing_charge_revolutions_awarded = 0
	spin_attack_armed = false

	var radial_dir: Vector2 = from_anchor.normalized()
	var tangent: Vector2 = Vector2(-radial_dir.y, radial_dir.x)

	# Preserve only real tangential speed around the anchor.
	# Radial speed into/out of the point should not become free swing acceleration.
	var tangential_speed: float = player.velocity.dot(tangent)
	var angular_velocity: float = tangential_speed / rope_length

	var input_x: float = Input.get_axis("move_left", "move_right")

	if absf(input_x) > 0.1:
		angular_velocity = -signf(input_x) * swing_base_angular_speed
	elif absf(angular_velocity) < swing_base_angular_speed:
		var sign_value := signf(angular_velocity)

		if sign_value == 0.0:
			if absf(player.velocity.x) > 1.0:
				sign_value = -signf(player.velocity.x)
			else:
				sign_value = -1.0

		angular_velocity = sign_value * swing_base_angular_speed

	angular_velocity = clampf(
		angular_velocity,
		-swing_max_angular_speed,
		swing_max_angular_speed
	)

	player.set_meta("swing_angular_velocity", angular_velocity)
	
func update_swing(delta: float) -> void:
	if player == null or grapple_target == null:
		release_swing()
		return

	if not _is_grapple_point_usable(grapple_target):
		release_swing()
		return

	var angular_velocity: float = float(player.get_meta("swing_angular_velocity", 0.0))
	var input_x: float = Input.get_axis("move_left", "move_right")

	if absf(input_x) > 0.1:
		angular_velocity += -input_x * swing_input_angular_accel * delta
	else:
		angular_velocity = move_toward(angular_velocity, 0.0, swing_angular_drag * delta)
		if absf(angular_velocity) < swing_base_angular_speed:
			var sign_value: float = signf(angular_velocity)
			if sign_value == 0.0:
				sign_value = -1.0
			angular_velocity = sign_value * swing_base_angular_speed

	angular_velocity = clampf(angular_velocity, -swing_max_angular_speed, swing_max_angular_speed)
	player.set_meta("swing_angular_velocity", angular_velocity)

	var previous_angle: float = swing_angle_last
	var current_angle: float = previous_angle + angular_velocity * delta
	swing_angle_last = current_angle
	swing_angle_accumulated += absf(angular_velocity * delta)

	var offset: Vector2 = Vector2.RIGHT.rotated(current_angle) * rope_length
	player.global_position = grapple_target.global_position + offset

	var tangent: Vector2 = Vector2(-sin(current_angle), cos(current_angle))
	player.velocity = tangent * angular_velocity * rope_length

	_update_spin_revolution_tracking_from_accumulated()

func _update_spin_revolution_tracking(_from_anchor: Vector2) -> void:
	# Compatibility shim. New swing tracking is angle-accumulation based.
	_update_spin_revolution_tracking_from_accumulated()

func _update_spin_revolution_tracking_from_accumulated() -> void:
	var completed_revolutions: float = swing_angle_accumulated / TAU
	var completed_count: int = floori(completed_revolutions)

	while swing_charge_revolutions_awarded < completed_count:
		swing_charge_revolutions_awarded += 1
		if player != null and player.has_method("add_arcane_charge"):
			player.add_arcane_charge(1)

	if not spin_attack_armed and completed_revolutions >= spin_revolutions_required:
		spin_attack_armed = true
		if player != null and player.has_method("arm_spin_attack"):
			player.arm_spin_attack()

func release_swing() -> void:
	if not is_grappling and not is_pulling_to_anchor:
		return

	var released_from_swing: bool = is_grappling

	is_pulling_to_anchor = false
	is_grappling = false
	_set_player_external_movement_locked(false)

	var release_velocity: Vector2 = player.velocity
	var min_speed: float = pull_release_min_speed
	var max_speed: float = max_release_speed

	var spent_arcane_charge: bool = false

	if release_velocity.length() < min_speed:
		var fallback_dir: Vector2 = get_release_fallback_direction()
		release_velocity = fallback_dir * min_speed

	if release_velocity.length() > max_speed:
		release_velocity = release_velocity.normalized() * max_speed

	player.velocity = release_velocity

	# Any swing release starts spin.
	if released_from_swing && player.has_method("activate_spin_attack"):
			player.activate_spin_attack(release_velocity)

	grapple_target = null
	spin_attack_armed = false
	swing_angle_accumulated = 0.0
	swing_charge_revolutions_awarded = 0
	hide_line_if_inactive()

func _set_player_external_movement_locked(value: bool) -> void:
	if player == null:
		return

	if player.has_method("set_external_movement_locked"):
		player.set_external_movement_locked(value)
	elif "external_movement_locked" in player:
		player.external_movement_locked = value

func get_release_fallback_direction() -> Vector2:
	if player == null or grapple_target == null:
		return Vector2.RIGHT

	var from_anchor: Vector2 = player.global_position - grapple_target.global_position

	if from_anchor.length() <= 0.01:
		return Vector2.RIGHT

	var radial_dir: Vector2 = from_anchor.normalized()
	var tangent: Vector2 = Vector2(-radial_dir.y, radial_dir.x)

	if player.velocity.dot(tangent) < 0.0:
		tangent = -tangent

	return tangent.normalized()

# -------------------------
# Grapple Targeting
# -------------------------

func find_best_grapple_point() -> Node2D:
	if player == null:
		return null

	var best_point: Node2D = null
	var best_distance: float = grapple_range

	for body in get_tree().get_nodes_in_group("grapple_points"):
		var point := body as Node2D
		if point == null:
			continue

		if not _is_grapple_point_usable(point):
			continue

		var distance: float = player.global_position.distance_to(point.global_position)

		if distance > grapple_range:
			continue

		if distance < best_distance:
			best_distance = distance
			best_point = point

	return best_point



func _is_grapple_point_usable(point: Node2D) -> bool:
	if point == null:
		return false

	if point.has_method("is_grapple_enabled"):
		return point.is_grapple_enabled()

	var enabled_value = point.get("grapple_enabled")
	if enabled_value != null:
		return bool(enabled_value)

	return true

# -------------------------
# Enemy Pull
# -------------------------

func start_enemy_tether() -> void:
	if is_grappling or is_pulling_to_anchor:
		return

	if enemy_tether_cooldown_left > 0.0:
		return

	enemy_target = find_best_tether_enemy()

	if enemy_target == null:
		return

	is_enemy_tethering = true
	enemy_tether_time_left = enemy_tether_duration
	enemy_tether_cooldown_left = enemy_tether_cooldown

	show_line()

func update_enemy_tether(delta: float) -> void:
	if player == null or enemy_target == null:
		release_enemy_tether()
		return

	enemy_tether_time_left -= delta

	if enemy_tether_time_left <= 0.0:
		snap_enemy_to_stop_distance()
		release_enemy_tether()
		return

	var to_player: Vector2 = player.global_position - enemy_target.global_position
	var distance: float = to_player.length()

	if distance <= enemy_stop_distance:
		snap_enemy_to_stop_distance()
		release_enemy_tether()
		return

	var direction: Vector2 = to_player.normalized()
	var move_amount: float = enemy_pull_speed * delta

	enemy_target.global_position += direction * move_amount

	if enemy_target.global_position.distance_to(player.global_position) <= enemy_stop_distance:
		snap_enemy_to_stop_distance()
		release_enemy_tether()

func snap_enemy_to_stop_distance() -> void:
	if player == null or enemy_target == null:
		return

	var player_to_enemy: Vector2 = enemy_target.global_position - player.global_position

	if player_to_enemy.length() <= 0.01:
		player_to_enemy = Vector2.RIGHT

	var direction_from_player: Vector2 = player_to_enemy.normalized()
	enemy_target.global_position = player.global_position + direction_from_player * enemy_stop_distance

func release_enemy_tether() -> void:
	if not is_enemy_tethering:
		return

	is_enemy_tethering = false
	enemy_target = null

	if mana_component != null and mana_component.has_method("restore"):
		mana_component.restore(enemy_tether_mana_gain)

	hide_line_if_inactive()

func find_best_tether_enemy() -> Node2D:
	if player == null:
		return null

	var best_enemy: Node2D = null
	var best_distance: float = enemy_tether_range

	for body in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := body as Node2D
		if enemy == null:
			continue

		var distance: float = player.global_position.distance_to(enemy.global_position)

		if distance < best_distance:
			best_distance = distance
			best_enemy = enemy

	return best_enemy

# -------------------------
# Line Drawing
# -------------------------

func show_line() -> void:
	if tether_line != null:
		tether_line.visible = true

func hide_line_if_inactive() -> void:
	if tether_line == null:
		return

	if not is_grappling and not is_pulling_to_anchor and not is_enemy_tethering:
		tether_line.visible = false

func update_tether_line() -> void:
	if tether_line == null or player == null:
		return

	var target: Node2D = null

	if is_grappling or is_pulling_to_anchor:
		target = grapple_target
	elif is_enemy_tethering:
		target = enemy_target
	elif is_tether_button_held and pending_grapple_target != null:
		target = pending_grapple_target

	if target == null:
		tether_line.visible = false
		return

	if (is_grappling or is_pulling_to_anchor or is_tether_button_held) and not _is_grapple_point_usable(target):
		tether_line.visible = false
		return

	tether_line.visible = true
	tether_line.clear_points()
	tether_line.global_position = Vector2.ZERO
	tether_line.add_point(player.global_position)
	tether_line.add_point(target.global_position)
	
func _destroy_enemy_projectiles_in_force_field() -> void:
	if player == null:
		return

	var radius_squared := shield_projectile_destroy_radius * shield_projectile_destroy_radius

	for body in get_tree().get_nodes_in_group("enemy_projectiles"):
		var projectile := body as Node2D

		if projectile == null:
			continue

		if player.global_position.distance_squared_to(projectile.global_position) <= radius_squared:
			projectile.queue_free()

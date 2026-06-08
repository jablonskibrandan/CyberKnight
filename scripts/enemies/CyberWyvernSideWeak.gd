class_name CyberWyvernSideWeak
extends BaseEnemy

@export_group("Aggro")
@export var aggro_range: float = 520.0
@export var return_home_when_out_of_range: bool = true
@export var idle_return_speed: float = 100.0

@export_group("Movement")
@export var hover_speed: float = 85.0
@export var hover_height_above_player: float = 110.0
@export var hover_wave_amplitude: float = 24.0
@export var hover_wave_frequency: float = 2.0

@export_group("Attacks")
@export var fire_breath_cooldown: float = 2.2
@export var fire_breath_duration: float = 0.65
@export var swipe_range: float = 54.0
@export var swipe_damage: int = 1

@export_group("Projectile")
@export var projectile_scene: PackedScene = preload("res://scenes/projectiles/EnemyBolt.tscn")
@export var projectile_speed: float = 300.0
@export var projectile_cooldown: float = 1.15
@export var projectile_range: float = 420.0
@export var projectile_only_when_player_airborne: bool = true

@export_group("Weak Angle")
@export var side_hit_threshold: float = 0.58
@export var allow_above_hits: bool = false
@export var above_hit_threshold: float = -0.45
@export var block_hits_without_attacker: bool = false

@export_group("Weak Point Visuals")
@export var weak_point_offset_x: float = 43.0
@export var weak_point_offset_y: float = -1.0
@export var weak_point_size: float = 10.0
@export var weak_point_pulse_speed: float = 8.0
@export var show_only_when_player_can_damage: bool = true
@export var weak_point_exposed_color: Color = Color(1.0, 0.32, 0.06, 0.95)
@export var weak_point_charged_color: Color = Color(1.0, 0.88, 0.18, 1.0)
@export var weak_point_hidden_color: Color = Color(0.25, 0.45, 0.9, 0.28)

@export_group("Stats")
@export var max_health: int = 8

var health: int = 8
var start_position: Vector2
var time_alive: float = 0.0
var breath_cooldown_left: float = 0.0
var breath_time_left: float = 0.0
var projectile_cooldown_left: float = 0.0
var weak_point_root: Node2D
var weak_point_left: Polygon2D
var weak_point_right: Polygon2D

func _ready() -> void:
	super._ready()
	health = max_health
	start_position = global_position
	_setup_weak_point_indicators()

func _physics_process(delta: float) -> void:
	time_alive += delta

	if _is_player_in_aggro_range():
		breath_cooldown_left = maxf(breath_cooldown_left - delta, 0.0)
		breath_time_left = maxf(breath_time_left - delta, 0.0)
		projectile_cooldown_left = maxf(projectile_cooldown_left - delta, 0.0)

		_update_hover(delta)
		_try_fire_breath()
		_try_shoot_projectile()
		_try_swipe_player()
	else:
		breath_time_left = 0.0
		_update_idle_hover(delta)

	_update_weak_point_indicators()
	apply_knockback_motion(delta)
	move_and_slide()
	update_sprite_facing()


func _is_player_in_aggro_range() -> bool:
	if player == null:
		return false

	return global_position.distance_squared_to(player.global_position) <= aggro_range * aggro_range


func _update_idle_hover(_delta: float) -> void:
	if not return_home_when_out_of_range:
		velocity = Vector2.ZERO
		return

	var target := start_position
	target.y += sin(time_alive * hover_wave_frequency) * hover_wave_amplitude
	velocity = (target - global_position).limit_length(idle_return_speed)

func _update_hover(_delta: float) -> void:
	if player == null:
		velocity = Vector2.ZERO
		return

	var target: Vector2 = player.global_position + Vector2(110.0 * -get_horizontal_direction_to_player(), -hover_height_above_player)
	target.y += sin(time_alive * hover_wave_frequency) * hover_wave_amplitude
	velocity = (target - global_position).limit_length(hover_speed)

func _try_fire_breath() -> void:
	if player == null or breath_cooldown_left > 0.0:
		return
	if global_position.distance_to(player.global_position) > 260.0:
		return

	breath_time_left = fire_breath_duration
	breath_cooldown_left = fire_breath_cooldown
	# Timing placeholder. Projectile shots below give the wyvern a clear ranged threat.

func _try_shoot_projectile() -> void:
	if player == null or projectile_scene == null:
		return
	if projectile_cooldown_left > 0.0:
		return
	if global_position.distance_to(player.global_position) > projectile_range:
		return
	if projectile_only_when_player_airborne and player.has_method("is_on_floor") and player.is_on_floor():
		return

	var dir: Vector2 = player.global_position - global_position
	if dir.length() <= 0.01:
		dir = Vector2.LEFT
	dir = dir.normalized()

	var projectile: Node = projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position

	if projectile.has_method("launch"):
		projectile.launch(dir, projectile_speed)

	projectile_cooldown_left = projectile_cooldown

func _try_swipe_player() -> void:
	if player == null:
		return
	if global_position.distance_to(player.global_position) > swipe_range:
		return
	if player.has_method("take_damage"):
		player.take_damage(swipe_damage)

func can_take_hit_from(attacker_position: Vector2) -> bool:
	var to_attacker: Vector2 = attacker_position - global_position
	if to_attacker.length() <= 0.01:
		return not block_hits_without_attacker

	to_attacker = to_attacker.normalized()

	var is_side_hit: bool = absf(to_attacker.x) >= side_hit_threshold
	var is_above_hit: bool = allow_above_hits and to_attacker.y <= above_hit_threshold
	var is_below_hit: bool = to_attacker.y > 0.35

	if is_below_hit:
		return false

	return is_side_hit or is_above_hit

func take_damage(amount: int, attacker_position: Vector2 = Vector2.INF) -> void:
	if attacker_position == Vector2.INF and player != null:
		attacker_position = player.global_position

	if attacker_position != Vector2.INF and not can_take_hit_from(attacker_position):
		on_blocked_hit()
		return

	health -= amount
	on_hurt()
	if health <= 0:
		queue_free()

func on_blocked_hit() -> void:
	if sprite == null:
		return

	sprite.self_modulate = Color(0.55, 0.7, 1.8, 1.0)
	await get_tree().create_timer(0.08).timeout
	if sprite != null:
		sprite.self_modulate = Color(1, 1, 1, 1)

func _setup_weak_point_indicators() -> void:
	weak_point_root = Node2D.new()
	weak_point_root.name = "WeakPointIndicators"
	weak_point_root.z_index = 8
	add_child(weak_point_root)

	weak_point_left = _make_weak_point_marker(Vector2(-weak_point_offset_x, weak_point_offset_y))
	weak_point_right = _make_weak_point_marker(Vector2(weak_point_offset_x, weak_point_offset_y))
	weak_point_root.add_child(weak_point_left)
	weak_point_root.add_child(weak_point_right)
	_update_weak_point_indicators()

func _make_weak_point_marker(local_pos: Vector2) -> Polygon2D:
	var marker := Polygon2D.new()
	marker.name = "ExposedWeakPoint"
	marker.position = local_pos
	marker.polygon = PackedVector2Array([
		Vector2(0.0, -weak_point_size),
		Vector2(weak_point_size, 0.0),
		Vector2(0.0, weak_point_size),
		Vector2(-weak_point_size, 0.0)
	])
	marker.color = weak_point_hidden_color
	return marker

func _update_weak_point_indicators() -> void:
	if weak_point_root == null:
		return

	var can_damage_from_player := _is_player_in_aggro_range() and player != null and can_take_hit_from(player.global_position)
	weak_point_root.visible = can_damage_from_player or not show_only_when_player_can_damage

	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.001 * weak_point_pulse_speed) * 0.18
	weak_point_left.scale = Vector2.ONE * pulse
	weak_point_right.scale = Vector2.ONE * pulse

	var flash_amount := 0.5 + sin(Time.get_ticks_msec() * 0.001 * weak_point_pulse_speed) * 0.5
	var marker_color := weak_point_hidden_color
	if can_damage_from_player:
		marker_color = weak_point_exposed_color.lerp(weak_point_charged_color, flash_amount)
	weak_point_left.color = marker_color
	weak_point_right.color = marker_color

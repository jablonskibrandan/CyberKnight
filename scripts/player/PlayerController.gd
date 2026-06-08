extends CharacterBody2D
class_name PlayerController

signal facing_changed(direction: int)
signal float_energy_changed(current: float, max_energy: float)
signal spin_attack_changed(is_active: bool)
signal arcane_charge_changed(current: int, max_charge: int)
signal health_potions_changed(current: int, max_potions: int)
signal overdrive_changed(current: int, max_charge: int)

@export_group("Movement")
@export var controller_deadzone: float = 0.22
@export var move_speed: float = 230.0
@export var acceleration: float = 1800.0
@export var friction: float = 2200.0
@export var rise_gravity: float = 850.0
@export var fall_gravity: float = 1250.0
@export var jump_velocity: float = -455.0

@export_group("Jump Feel")
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.10

@export_group("Wall Slide")
@export var wall_slide_enabled: bool = true
@export var wall_slide_speed: float = 115.0

@export_group("Arcane Float")
@export var float_mana_drain_per_second: float = 10.0
@export var float_gravity: float = 180.0
@export var float_max_fall_speed: float = 55.0
@export var float_start_min_y_velocity: float = -80.0
@export var float_horizontal_speed_multiplier: float = 0.72
@export var float_damage_bonus: int = 0

@export_group("Dash")
@export var dash_speed: float = 560.0
@export var dash_duration: float = 0.12
@export var dash_cooldown: float = 0.45

@export_group("Spin Attack")
@export var spin_attack_damage: int = 2
@export var spin_attack_radius: float = 42.0
@export var spin_attack_hit_interval: float = 0.18
@export var spin_attack_rotation_speed: float = 18.0
@export var spin_attack_knockback: float = 220.0
@export var spin_attack_bounce_velocity: float = -330.0
@export var armed_spin_flash_time: float = 0.10

@export_group("Force Field")
@export var force_field_mana_cost_per_hit: float = 18.0
@export var force_field_mana_drain_per_second: float = 30.0
@export var force_field_reflect_damage: int = 1
@export var force_field_reflect_radius: float = 180.0
@export var force_field_knockback: float = 180.0

@export_group("Arcane Charge")
@export var max_arcane_charge: int = 3
@export var grounded_melee_charge_gain: int = 1
@export var arcane_charge_flash_time: float = 0.08
@export var charged_spin_damage_bonus: int = 1
@export var charged_spin_knockback_bonus: float = 140.0
@export var charged_spin_bounce_bonus: float = 120.0
@export var charged_spin_flash_color: Color = Color(1.0, 0.72, 0.18, 1.0)
@export var charge_to_mana_restore_fraction: float = 0.3333333

@export_group("Overdrive")
@export var max_overdrive_charge: int = 8
@export var overdrive_damage: int = 6
@export var overdrive_freeze_time: float = 0.14
@export var overdrive_flash_time: float = 0.18
@export var overdrive_projectile_clear: bool = true

@export_group("Health Potions")
@export var max_health_potions: int = 3
@export var potion_heal_amount: int = 1

@export_group("Game Over")
@export_file("*.tscn") var game_over_scene_path: String = "res://scenes/ui/GameOver.tscn"
@export var game_over_delay: float = 0.45

@export_group("References")
@export var sprite: Sprite2D
@export var aim_pivot: Node2D
@export var camera: Camera2D
@export var mana: ManaComponent
@export var health: HealthComponent
@export var dash_trail: Node

var external_movement_locked: bool = false
var move_input: Vector2 = Vector2.ZERO
var facing: int = 1
var facing_direction: Vector2 = Vector2.RIGHT
var is_floating: bool = false
var is_dead: bool = false
var is_spin_attack_armed: bool = false
var is_spin_attacking: bool = false
var is_force_field_active: bool = false
var arcane_charge: int = 0
var overdrive_charge: int = 0
var health_potions: int = 0

var _charged_spin_active: bool = false
var _current_spin_damage_bonus: int = 0
var _current_spin_knockback_bonus: float = 0.0
var _current_spin_bounce_bonus: float = 0.0

var _spin_hit_cooldowns: Dictionary = {}
var _spin_visual_rotation: float = 0.0

var _dash_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT
var _coyote_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _lt_charge_was_pressed: bool = false
var _lb_rb_overdrive_was_pressed: bool = false
var _overdrive_active: bool = false


func _ready() -> void:
	add_to_group("player")

	if sprite == null:
		sprite = get_node_or_null("Sprite2D")

	if aim_pivot == null:
		aim_pivot = get_node_or_null("AimPivot")

	if camera == null:
		camera = get_node_or_null("Camera2D")

	if mana == null:
		mana = get_node_or_null("ManaComponent")

	if health == null:
		health = get_node_or_null("HealthComponent")

	if dash_trail == null:
		dash_trail = get_node_or_null("DashAfterImageTrail")

	if dash_trail == null:
		dash_trail = get_node_or_null("DashAfterimageTrail")

	if health != null:
		health.health_changed.connect(_on_health_changed)
		health.died.connect(_on_player_died)
		_update_hud_health(health.current_health, health.max_health)

	if mana != null:
		mana.mana_changed.connect(_on_mana_changed)
		_update_hud_mana(mana.current_mana, mana.max_mana)

	health_potions = max_health_potions

	_update_hud_arcane_charge(arcane_charge, max_arcane_charge)
	_update_hud_overdrive(overdrive_charge, max_overdrive_charge)
	_update_hud_health_potions(health_potions, max_health_potions)


func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var was_dashing := _dash_left > 0.0

	_read_input()
	_handle_health_potion_input()
	_handle_charge_to_mana_input()
	_handle_overdrive_input()
	_update_timers(delta)
	_update_facing()

	if external_movement_locked:
		move_and_slide()
		return

	_handle_jump()
	_handle_dash_start()

	if _dash_left > 0.0:
		velocity = _dash_direction * dash_speed
		is_floating = false
	else:
		_apply_gravity(delta)
		_handle_wall_slide()
		_handle_horizontal(delta)

	move_and_slide()

	if was_dashing and _dash_left <= 0.0:
		_stop_dash_trail()

	_update_spin_attack(delta)


func _read_input() -> void:
	move_input = _get_move_input()

	if Input.is_action_just_pressed("jump") or _is_joy_button_just_pressed_any([0]):
		_jump_buffer_left = jump_buffer_time


func _get_move_input() -> Vector2:
	var action_move := Vector2.ZERO

	if InputMap.has_action("move_left") and InputMap.has_action("move_right"):
		action_move.x = Input.get_axis("move_left", "move_right")

	if InputMap.has_action("move_up") and InputMap.has_action("move_down"):
		action_move.y = Input.get_axis("move_up", "move_down")

	if action_move.length() > 0.01:
		return action_move

	return _get_joy_vector(0, 1)


func _get_joy_vector(axis_x: int, axis_y: int) -> Vector2:
	for device in Input.get_connected_joypads():
		var x := Input.get_joy_axis(device, axis_x)
		var y := Input.get_joy_axis(device, axis_y)

		if absf(x) < controller_deadzone:
			x = 0.0

		if absf(y) < controller_deadzone:
			y = 0.0

		var value := Vector2(x, y)

		if value.length() > 1.0:
			value = value.normalized()

		if value.length() > 0.01:
			return value

	return Vector2.ZERO


func _is_joy_button_just_pressed_any(buttons: Array[int]) -> bool:
	for device in Input.get_connected_joypads():
		for button in buttons:
			if Input.is_joy_button_pressed(device, button):
				return true

	return false


func _handle_health_potion_input() -> void:
	var pressed_potion: bool = false

	if InputMap.has_action("use_potion") and Input.is_action_just_pressed("use_potion"):
		pressed_potion = true

	if not pressed_potion:
		return

	use_health_potion()


func _handle_charge_to_mana_input() -> void:
	var pressed_convert: bool = false

	if InputMap.has_action("convert_charge_to_mana") and Input.is_action_just_pressed("convert_charge_to_mana"):
		pressed_convert = true

	if not pressed_convert:
		return

	convert_charge_to_mana()


func _handle_overdrive_input() -> void:
	var lb_rb_pressed := _is_lb_rb_pressed()
	var pressed_overdrive := false

	if InputMap.has_action("activate_overdrive") and Input.is_action_just_pressed("activate_overdrive"):
		pressed_overdrive = true

	if lb_rb_pressed and not _lb_rb_overdrive_was_pressed:
		pressed_overdrive = true

	_lb_rb_overdrive_was_pressed = lb_rb_pressed

	if pressed_overdrive:
		activate_overdrive()


func _is_lb_rb_pressed() -> bool:
	for device in Input.get_connected_joypads():
		var lb_pressed := Input.is_joy_button_pressed(device, JOY_BUTTON_LEFT_SHOULDER)
		var rb_pressed := Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_SHOULDER)

		if lb_pressed and rb_pressed:
			return true

	return false


func use_health_potion() -> bool:
	if health == null:
		return false

	if health_potions <= 0:
		return false

	if health.current_health >= health.max_health:
		return false

	health_potions -= 1
	health.heal(potion_heal_amount)

	health_potions_changed.emit(health_potions, max_health_potions)
	_update_hud_health_potions(health_potions, max_health_potions)

	return true


func convert_charge_to_mana() -> bool:
	if mana == null:
		return false

	if not consume_arcane_charge(1):
		return false

	mana.restore(mana.max_mana * charge_to_mana_restore_fraction)

	return true


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_left = coyote_time
	else:
		_coyote_left = maxf(_coyote_left - delta, 0.0)

	_jump_buffer_left = maxf(_jump_buffer_left - delta, 0.0)
	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	_dash_left = maxf(_dash_left - delta, 0.0)


func _update_float_energy(_delta: float) -> void:
	return


func _handle_horizontal(delta: float) -> void:
	var speed_multiplier: float = float_horizontal_speed_multiplier if is_floating else 1.0
	var target: float = move_input.x * move_speed * speed_multiplier
	var rate: float = acceleration if absf(move_input.x) > 0.01 else friction

	velocity.x = move_toward(velocity.x, target, rate * delta)


func _handle_jump() -> void:
	if _jump_buffer_left <= 0.0:
		return

	if _coyote_left > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_left = 0.0
		_coyote_left = 0.0
		is_floating = false
		return


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		is_floating = false
		return

	var has_mana_for_float: bool = mana != null and mana.current_mana > 0.0
	var wants_float: bool = Input.is_action_pressed("jump") and velocity.y > float_start_min_y_velocity and has_mana_for_float

	if wants_float:
		var drain_amount: float = float_mana_drain_per_second * delta

		if mana != null and mana.drain_for_float(drain_amount):
			is_floating = true
			velocity.y += float_gravity * delta

			if velocity.y > float_max_fall_speed:
				velocity.y = float_max_fall_speed
		else:
			is_floating = false
			_apply_normal_gravity(delta)
	else:
		is_floating = false
		_apply_normal_gravity(delta)


func _apply_normal_gravity(delta: float) -> void:
	if velocity.y < 0.0:
		velocity.y += rise_gravity * delta
	else:
		velocity.y += fall_gravity * delta


func _handle_wall_slide() -> void:
	if not wall_slide_enabled:
		return

	if is_on_wall() and not is_on_floor() and velocity.y > wall_slide_speed:
		velocity.y = wall_slide_speed


func _handle_dash_start() -> void:
	if not Input.is_action_just_pressed("dash"):
		return

	if _dash_left > 0.0:
		return

	if _dash_cooldown_left > 0.0:
		return

	_dash_direction = get_aim_direction()

	if _dash_direction.length() <= 0.01:
		_dash_direction = Vector2(facing, 0)

	_dash_left = dash_duration
	_dash_cooldown_left = dash_cooldown
	is_floating = false

	_start_dash_trail()

	if camera != null and camera.has_method("add_shake"):
		camera.add_shake(0.18)


func _start_dash_trail() -> void:
	if dash_trail == null:
		return

	if dash_trail.has_method("start_trail"):
		dash_trail.start_trail()
	elif dash_trail.has_method("burst"):
		dash_trail.burst(5, 0.025)


func _stop_dash_trail() -> void:
	if dash_trail == null:
		return

	if dash_trail.has_method("stop_trail"):
		dash_trail.stop_trail()


func _update_facing() -> void:
	var raw_aim := get_raw_aim_direction()

	if raw_aim.length() > 0.01:
		facing_direction = raw_aim.normalized()
	elif absf(move_input.x) > 0.01:
		facing_direction = Vector2(signf(move_input.x), 0.0)

	if absf(facing_direction.x) > 0.01:
		var new_facing := 1 if facing_direction.x > 0.0 else -1

		if new_facing != facing:
			facing = new_facing
			facing_changed.emit(facing)

		if sprite != null:
			sprite.flip_h = facing < 0

	if aim_pivot != null:
		aim_pivot.rotation = facing_direction.angle()


func get_raw_aim_direction() -> Vector2:
	var action_aim := Input.get_vector(
		"aim_left",
		"aim_right",
		"aim_up",
		"aim_down"
	)

	if action_aim.length() > 0.01:
		return action_aim

	return _get_joy_vector(2, 3)


func get_aim_direction() -> Vector2:
	var aim_dir := get_raw_aim_direction()

	if aim_dir.length() > 0.01:
		return aim_dir.normalized()

	return facing_direction.normalized()


func get_facing_direction() -> Vector2:
	return facing_direction.normalized()


func is_dashing() -> bool:
	return _dash_left > 0.0


func is_currently_floating() -> bool:
	return is_floating


func cancel_float() -> void:
	is_floating = false


func arm_spin_attack() -> void:
	if is_spin_attacking:
		return

	is_spin_attack_armed = true
	spin_attack_changed.emit(false)

	_flash_spin_ready()


func activate_spin_attack(launch_velocity: Vector2 = Vector2.ZERO) -> void:
	is_spin_attack_armed = false
	is_spin_attacking = true

	_spin_hit_cooldowns.clear()

	spin_attack_changed.emit(true)

	if launch_velocity.length() > 0.01:
		velocity = launch_velocity


func cancel_spin_attack() -> void:
	if not is_spin_attacking and not is_spin_attack_armed:
		return

	is_spin_attack_armed = false
	is_spin_attacking = false
	_charged_spin_active = false
	_current_spin_damage_bonus = 0
	_current_spin_knockback_bonus = 0.0
	_current_spin_bounce_bonus = 0.0

	_spin_hit_cooldowns.clear()

	spin_attack_changed.emit(false)

	if sprite != null:
		sprite.rotation = 0.0
		sprite.self_modulate = Color(1, 1, 1, 1)


func _update_spin_attack(delta: float) -> void:
	if not is_spin_attacking:
		return

	if is_on_floor():
		cancel_spin_attack()
		return

	_update_spin_visual(delta)
	_update_spin_hit_cooldowns(delta)
	_damage_spin_targets()


func _update_spin_visual(delta: float) -> void:
	if sprite == null:
		return

	_spin_visual_rotation += spin_attack_rotation_speed * delta
	sprite.rotation = _spin_visual_rotation

	if _charged_spin_active:
		sprite.self_modulate = charged_spin_flash_color
	else:
		sprite.self_modulate = Color(1.35, 1.35, 1.0, 1.0)


func _update_spin_hit_cooldowns(delta: float) -> void:
	var keys_to_remove: Array = []

	for target in _spin_hit_cooldowns.keys():
		var time_left: float = float(_spin_hit_cooldowns[target]) - delta

		if time_left <= 0.0:
			keys_to_remove.append(target)
		else:
			_spin_hit_cooldowns[target] = time_left

	for target in keys_to_remove:
		_spin_hit_cooldowns.erase(target)


func _damage_spin_targets() -> void:
	var possible_targets: Array[Node] = []

	possible_targets.append_array(get_tree().get_nodes_in_group("tether_enemies"))
	possible_targets.append_array(get_tree().get_nodes_in_group("spin_only_enemy"))

	for body in possible_targets:
		var enemy := body as Node2D

		if enemy == null:
			continue

		if _spin_hit_cooldowns.has(enemy):
			continue

		var distance: float = global_position.distance_to(enemy.global_position)

		if distance > spin_attack_radius:
			continue

		_damage_spin_target(enemy)
		_spin_hit_cooldowns[enemy] = spin_attack_hit_interval


func _damage_spin_target(enemy: Node2D) -> void:
	var damaged: bool = false
	var final_damage: int = spin_attack_damage + _current_spin_damage_bonus

	if enemy.has_method("take_spin_damage"):
		enemy.take_spin_damage(final_damage)
		damaged = true
	elif enemy.has_method("apply_spin_damage"):
		enemy.apply_spin_damage(final_damage)
		damaged = true
	elif enemy.has_method("take_damage"):
		enemy.take_damage(final_damage)
		damaged = true
	else:
		var health_component := enemy.get_node_or_null("HealthComponent") as HealthComponent

		if health_component != null:
			health_component.take_damage(final_damage)
			damaged = true

	if damaged and enemy.has_method("on_hurt"):
		enemy.on_hurt()

	if damaged:
		var final_bounce_velocity: float = spin_attack_bounce_velocity - _current_spin_bounce_bonus

		if velocity.y > final_bounce_velocity:
			velocity.y = final_bounce_velocity

		add_arcane_charge(1)
		add_overdrive_charge(1)

	if enemy is CharacterBody2D:
		var knockback_dir: Vector2 = (enemy.global_position - global_position).normalized()

		if knockback_dir.length() <= 0.01:
			knockback_dir = Vector2.RIGHT

		enemy.velocity += knockback_dir * (spin_attack_knockback + _current_spin_knockback_bonus)


func _flash_spin_ready() -> void:
	if sprite == null:
		return

	sprite.self_modulate = Color(1.8, 1.8, 0.8, 1.0)

	await get_tree().create_timer(armed_spin_flash_time).timeout

	if sprite != null and not is_spin_attacking:
		sprite.self_modulate = Color(1, 1, 1, 1)


func add_overdrive_charge(amount: int = 1) -> void:
	if amount <= 0 or _overdrive_active:
		return

	var old_charge: int = overdrive_charge
	overdrive_charge = mini(overdrive_charge + amount, max_overdrive_charge)

	if overdrive_charge != old_charge:
		overdrive_changed.emit(overdrive_charge, max_overdrive_charge)
		_update_hud_overdrive(overdrive_charge, max_overdrive_charge)

		if overdrive_charge >= max_overdrive_charge:
			_pulse_hud_overdrive_ready()


func is_overdrive_ready() -> bool:
	return overdrive_charge >= max_overdrive_charge


func activate_overdrive() -> bool:
	if _overdrive_active:
		return false

	if not is_overdrive_ready():
		return false

	_overdrive_active = true
	overdrive_charge = 0
	overdrive_changed.emit(overdrive_charge, max_overdrive_charge)
	_update_hud_overdrive(overdrive_charge, max_overdrive_charge)

	if camera != null and camera.has_method("add_shake"):
		camera.add_shake(0.45)

	_flash_overdrive_screen()
	_clear_enemy_projectiles_for_overdrive()
	_damage_visible_enemies_for_overdrive()

	var old_time_scale := Engine.time_scale
	Engine.time_scale = 0.08
	await get_tree().create_timer(overdrive_freeze_time, true, false, true).timeout
	Engine.time_scale = old_time_scale

	_overdrive_active = false
	return true


func _damage_visible_enemies_for_overdrive() -> void:
	var enemies: Array[Node] = []
	enemies.append_array(get_tree().get_nodes_in_group("tether_enemies"))
	enemies.append_array(get_tree().get_nodes_in_group("spin_only_enemy"))

	var damaged := {}

	for node in enemies:
		var enemy := node as Node2D

		if enemy == null:
			continue

		if damaged.has(enemy):
			continue

		if not _is_node_on_screen(enemy):
			continue

		damaged[enemy] = true
		_apply_overdrive_damage(enemy)


func _apply_overdrive_damage(enemy: Node2D) -> void:
	if enemy.has_method("take_overdrive_damage"):
		enemy.take_overdrive_damage(overdrive_damage)
	elif enemy.has_method("apply_overdrive_damage"):
		enemy.apply_overdrive_damage(overdrive_damage)
	elif enemy.has_method("take_damage"):
		enemy.take_damage(overdrive_damage)
	else:
		var health_component := enemy.get_node_or_null("HealthComponent") as HealthComponent

		if health_component != null:
			health_component.take_damage(overdrive_damage)


func _clear_enemy_projectiles_for_overdrive() -> void:
	if not overdrive_projectile_clear:
		return

	for projectile in get_tree().get_nodes_in_group("enemy_projectiles"):
		if projectile is Node2D:
			var projectile_node := projectile as Node2D

			if _is_node_on_screen(projectile_node):
				projectile_node.queue_free()


func _is_node_on_screen(node: Node2D) -> bool:
	var viewport := get_viewport()

	if viewport == null:
		return true

	var screen_position: Vector2 = viewport.get_canvas_transform() * node.global_position
	var screen_rect := Rect2(Vector2.ZERO, viewport.get_visible_rect().size)
	return screen_rect.grow(64.0).has_point(screen_position)


func _flash_overdrive_screen() -> void:
	var scene := get_tree().current_scene

	if scene == null:
		return

	var flash := ColorRect.new()
	flash.name = "OverdriveFlash"
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(0.75, 0.95, 1.0, 0.55)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.z_index = 2000

	var layer := CanvasLayer.new()
	layer.name = "OverdriveFlashLayer"
	layer.layer = 100
	layer.add_child(flash)
	scene.add_child(layer)

	var tween := flash.create_tween()
	tween.tween_property(flash, "color:a", 0.0, overdrive_flash_time)
	tween.tween_callback(layer.queue_free)


func add_arcane_charge(amount: int = 1) -> void:
	if amount <= 0:
		return

	var old_charge: int = arcane_charge
	arcane_charge = mini(arcane_charge + amount, max_arcane_charge)

	if arcane_charge != old_charge:
		arcane_charge_changed.emit(arcane_charge, max_arcane_charge)
		_update_hud_arcane_charge(arcane_charge, max_arcane_charge)
		_flash_arcane_charge_gain()


func consume_arcane_charge(amount: int = 1) -> bool:
	if amount <= 0:
		return true

	if arcane_charge < amount:
		return false

	arcane_charge -= amount
	arcane_charge_changed.emit(arcane_charge, max_arcane_charge)

	health_potions = max_health_potions

	_update_hud_arcane_charge(arcane_charge, max_arcane_charge)
	_update_hud_overdrive(overdrive_charge, max_overdrive_charge)
	_update_hud_health_potions(health_potions, max_health_potions)

	return true


func apply_charged_spin_bonus() -> void:
	_charged_spin_active = true
	_current_spin_damage_bonus = charged_spin_damage_bonus
	_current_spin_knockback_bonus = charged_spin_knockback_bonus
	_current_spin_bounce_bonus = charged_spin_bounce_bonus

	var hud = get_tree().current_scene.get_node_or_null("HUD")

	if hud != null and hud.has_method("pulse_arcane_charge"):
		hud.pulse_arcane_charge()

	if sprite != null:
		sprite.self_modulate = charged_spin_flash_color


func get_arcane_charge() -> int:
	return arcane_charge


func _flash_arcane_charge_gain() -> void:
	var hud = get_tree().current_scene.get_node_or_null("HUD")

	if hud != null and hud.has_method("pulse_arcane_charge"):
		hud.pulse_arcane_charge()


func restore_float_energy(amount: float) -> void:
	if mana != null:
		mana.restore(amount * 25.0)


func _on_health_changed(current: int, max_health: int) -> void:
	_update_hud_health(current, max_health)


func _on_mana_changed(current: float, max_mana: float) -> void:
	_update_hud_mana(current, max_mana)


func _update_hud_health(current: int, max_health: int) -> void:
	var hud = get_tree().current_scene.get_node_or_null("HUD")

	if hud != null and hud.has_method("set_health"):
		hud.set_health(current, max_health)


func _update_hud_mana(current: float, max_mana: float) -> void:
	var hud = get_tree().current_scene.get_node_or_null("HUD")

	if hud != null and hud.has_method("set_mana"):
		hud.set_mana(current, max_mana)


func _update_hud_float(current: float, max_energy: float) -> void:
	var hud = get_tree().current_scene.get_node_or_null("HUD")

	if hud != null and hud.has_method("set_float_energy"):
		hud.set_float_energy(current, max_energy)


func _update_hud_arcane_charge(current: int, max_charge: int) -> void:
	var hud = get_tree().current_scene.get_node_or_null("HUD")

	if hud != null and hud.has_method("set_arcane_charge"):
		hud.set_arcane_charge(current, max_charge)


func _update_hud_overdrive(current: int, max_charge: int) -> void:
	var hud = get_tree().current_scene.get_node_or_null("HUD")

	if hud != null and hud.has_method("set_overdrive"):
		hud.set_overdrive(current, max_charge)


func _pulse_hud_overdrive_ready() -> void:
	var hud = get_tree().current_scene.get_node_or_null("HUD")

	if hud != null and hud.has_method("pulse_overdrive"):
		hud.pulse_overdrive()


func _update_hud_health_potions(current: int, max_potions: int) -> void:
	var hud = get_tree().current_scene.get_node_or_null("HUD")

	if hud != null and hud.has_method("set_health_potions"):
		hud.set_health_potions(current, max_potions)


func set_external_movement_locked(value: bool) -> void:
	external_movement_locked = value


func take_damage(amount: int, hit_position: Vector2 = Vector2.INF) -> void:
	if health == null:
		return

	if is_force_field_active and _try_absorb_with_force_field(amount, hit_position):
		return

	var final_amount: int = amount

	if is_currently_floating():
		final_amount += float_damage_bonus
		cancel_float()

	health.take_damage(final_amount)


func set_force_field_active(value: bool) -> void:
	is_force_field_active = value


func is_force_field_enabled() -> bool:
	return is_force_field_active


func _try_absorb_with_force_field(amount: int, hit_position: Vector2 = Vector2.INF) -> bool:
	if mana == null:
		return false

	var mana_cost: float = force_field_mana_cost_per_hit * maxf(float(amount), 1.0)

	if not mana.spend_without_regen_delay(mana_cost):
		is_force_field_active = false
		return false

	_reflect_force_field_damage(hit_position)

	return true


func drain_force_field_mana(delta: float) -> bool:
	if mana == null:
		is_force_field_active = false
		return false

	var drain_amount: float = force_field_mana_drain_per_second * delta

	if not mana.spend_without_regen_delay(drain_amount):
		is_force_field_active = false
		return false

	return true


func absorb_force_field_projectile(damage_amount: int, hit_position: Vector2 = Vector2.INF) -> bool:
	if not is_force_field_active:
		return false

	return _try_absorb_with_force_field(damage_amount, hit_position)


func _reflect_force_field_damage(hit_position: Vector2 = Vector2.INF) -> void:
	var best_enemy: Node2D = null
	var best_distance: float = force_field_reflect_radius

	for body in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := body as Node2D

		if enemy == null:
			continue

		var distance: float = global_position.distance_to(enemy.global_position)

		if hit_position != Vector2.INF:
			distance = hit_position.distance_to(enemy.global_position)

		if distance < best_distance:
			best_distance = distance
			best_enemy = enemy

	if best_enemy == null:
		return

	if best_enemy.has_method("take_damage"):
		best_enemy.take_damage(force_field_reflect_damage)
	else:
		var health_component := best_enemy.get_node_or_null("HealthComponent") as HealthComponent

		if health_component != null:
			health_component.take_damage(force_field_reflect_damage)

	if best_enemy is CharacterBody2D:
		var knockback_dir: Vector2 = (best_enemy.global_position - global_position).normalized()

		if knockback_dir.length() <= 0.01:
			knockback_dir = Vector2.RIGHT

		best_enemy.velocity += knockback_dir * force_field_knockback


func apply_knockback(knockback_velocity: Vector2) -> void:
	velocity += knockback_velocity


func _on_player_died() -> void:
	if is_dead:
		return

	is_dead = true
	cancel_spin_attack()
	set_physics_process(false)

	if sprite != null:
		sprite.modulate = Color(1.0, 0.25, 0.25, 1.0)

	await get_tree().create_timer(game_over_delay).timeout

	if game_over_scene_path != "":
		get_tree().change_scene_to_file(game_over_scene_path)

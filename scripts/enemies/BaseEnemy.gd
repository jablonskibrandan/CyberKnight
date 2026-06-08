class_name BaseEnemy
extends CharacterBody2D

@export_group("Base Stats")
@export var gravity: float = 1200.0
@export var can_be_tether_pulled: bool = true
@export var contact_damage: int = 0
@export var knockback_decay: float = 1400.0
@export var knockback_max_speed: float = 420.0

@export_group("Weapon Drops")
@export var can_drop_weapon_pickups: bool = true
@export var weapon_drop_chance: float = 0.18
@export var weapon_pickup_scene: PackedScene = preload("res://scenes/pickups/WeaponPickup.tscn")
@export var weapon_drop_pool: Array[String] = [
	"arcana_shot",
	"lightning_bolt",
	"fire_blast",
	"ice_shard"
]

@export_group("References")
@export var player: CharacterBody2D
@export var sprite: Sprite2D
@export var health_component: HealthComponent

var status_move_multiplier: float = 1.0
var external_speed_multiplier: float = 1.0
var is_frozen: bool = false
var is_black_hole_trapped: bool = false
var burn_ticks_remaining: int = 0
var burn_damage_per_tick: int = 1
var burn_tick_time: float = 0.45
var _burn_timer_running: bool = false
var _flash_token: int = 0
var knockback_velocity: Vector2 = Vector2.ZERO
var _weapon_drop_rolled: bool = false

func _ready() -> void:
	_find_references()
	if can_be_tether_pulled:
		add_to_group("tether_enemies")
	if health_component != null:
		health_component.damaged.connect(_on_health_damaged)
		health_component.died.connect(_on_health_died)

func _find_references() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if sprite == null:
		sprite = get_node_or_null("Sprite2D") as Sprite2D
	if health_component == null:
		health_component = get_node_or_null("HealthComponent") as HealthComponent

func apply_knockback(force: Vector2) -> void:
	if is_black_hole_trapped:
		return
	if force.length() <= 0.01:
		return

	knockback_velocity += force

	if knockback_velocity.length() > knockback_max_speed:
		knockback_velocity = knockback_velocity.normalized() * knockback_max_speed

func apply_knockback_motion(delta: float) -> void:
	if is_black_hole_trapped:
		knockback_velocity = Vector2.ZERO
		velocity = Vector2.ZERO
		return
	if knockback_velocity.length() <= 0.01:
		knockback_velocity = Vector2.ZERO
		return

	velocity += knockback_velocity
	knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, knockback_decay * delta)

func apply_gravity(delta: float) -> void:
	if is_black_hole_trapped:
		velocity = Vector2.ZERO
		return
	if not is_on_floor():
		velocity.y += gravity * delta

func update_sprite_facing() -> void:
	if sprite != null and absf(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0.0

func face_player() -> void:
	if player == null or sprite == null:
		return
	sprite.flip_h = player.global_position.x < global_position.x

func get_distance_to_player() -> float:
	if player == null:
		return INF
	return global_position.distance_to(player.global_position)

func get_direction_to_player() -> Vector2:
	if player == null:
		return Vector2.ZERO
	return (player.global_position - global_position).normalized()

func get_horizontal_direction_to_player() -> float:
	if player == null:
		return 0.0
	var dir: float = signf(player.global_position.x - global_position.x)
	if dir == 0.0:
		return 1.0
	return dir

func get_move_multiplier() -> float:
	if is_frozen or is_black_hole_trapped:
		return 0.0
	return status_move_multiplier * external_speed_multiplier

func set_black_hole_trapped(trapped: bool) -> void:
	is_black_hole_trapped = trapped
	if trapped:
		velocity = Vector2.ZERO
		knockback_velocity = Vector2.ZERO

func set_external_speed_multiplier(multiplier: float, duration: float) -> void:
	external_speed_multiplier = maxf(external_speed_multiplier, multiplier)
	await get_tree().create_timer(duration).timeout
	external_speed_multiplier = 1.0

func on_hurt() -> void:
	flash_white()

func _on_health_damaged(_amount: int) -> void:
	on_hurt()

func _on_health_died() -> void:
	try_drop_weapon_pickup()

func try_drop_weapon_pickup() -> void:
	if _weapon_drop_rolled:
		return
	_weapon_drop_rolled = true

	if not can_drop_weapon_pickups:
		return

	if is_in_group("boss") or is_in_group("bosses") or is_in_group("miniboss") or is_in_group("minibosses"):
		return

	var lower_name: String = name.to_lower()
	if lower_name.contains("boss") or lower_name.contains("miniboss") or lower_name.contains("beastmaster"):
		return

	if weapon_pickup_scene == null:
		return

	if weapon_drop_pool.is_empty():
		return

	if randf() > weapon_drop_chance:
		return


	var pickup := weapon_pickup_scene.instantiate()
	var weapon_id: String = weapon_drop_pool.pick_random()
	var drop_position: Vector2 = global_position

	if pickup.has_method("configure"):
		pickup.configure(weapon_id, _display_name_for_weapon(weapon_id), _combine_tag_for_weapon(weapon_id))

	var root := get_tree().current_scene
	if root == null:
		return

	root.add_child(pickup)
	pickup.global_position = drop_position
	pickup.z_index = 500

	if pickup.has_method("set_drop_impulse"):
		pickup.set_drop_impulse(120.0)

func _display_name_for_weapon(id: String) -> String:
	return WeaponDatabase.get_display_name(id)

func _combine_tag_for_weapon(id: String) -> String:
	return WeaponDatabase.get_combine_tag(id)

func flash_white() -> void:
	if sprite == null:
		return

	_flash_token += 1
	var token: int = _flash_token

	# Use self_modulate so the flash does not overwrite an enemy's normal tint,
	# burn tint, freeze tint, or placeholder sprite coloring.
	sprite.self_modulate = Color(4, 4, 4, 1)

	await get_tree().create_timer(0.055).timeout

	if sprite != null and token == _flash_token:
		sprite.self_modulate = Color.WHITE

func freeze(duration: float = 1.2) -> void:
	apply_freeze(duration)

func apply_freeze(duration: float = 1.2) -> void:
	is_frozen = true
	if sprite != null:
		sprite.modulate = Color(0.55, 0.85, 1.6, 1)
	await get_tree().create_timer(duration).timeout
	is_frozen = false
	if sprite != null:
		sprite.modulate = Color.WHITE

func apply_slow(multiplier: float = 0.5, duration: float = 1.5) -> void:
	status_move_multiplier = minf(status_move_multiplier, multiplier)
	await get_tree().create_timer(duration).timeout
	status_move_multiplier = 1.0

func burn(duration: float = 2.0) -> void:
	var ticks: int = max(1, int(duration / burn_tick_time))
	apply_burn(ticks, burn_damage_per_tick, burn_tick_time)

func apply_burn(ticks: int = 4, damage_per_tick: int = 1, tick_time: float = 0.45) -> void:
	burn_ticks_remaining = max(burn_ticks_remaining, ticks)
	burn_damage_per_tick = damage_per_tick
	burn_tick_time = tick_time
	if not _burn_timer_running:
		_burn_sequence()

func _burn_sequence() -> void:
	_burn_timer_running = true
	while burn_ticks_remaining > 0 and is_inside_tree():
		if sprite != null:
			sprite.modulate = Color(1.8, 0.45, 0.15, 1)
		if health_component != null:
			health_component.take_damage(burn_damage_per_tick)
		burn_ticks_remaining -= 1
		await get_tree().create_timer(burn_tick_time).timeout
	if sprite != null:
		sprite.modulate = Color.WHITE
	_burn_timer_running = false

func take_damage(amount: int) -> void:
	if is_in_group("shielded_by_drone"):
		on_blocked_hit()
		return

	if health_component != null:
		health_component.take_damage(amount)

func on_blocked_hit() -> void:
	if sprite == null:
		return
	var original: Color = sprite.self_modulate
	sprite.self_modulate = Color(1.369, 0.746, 0.0, 1.0)
	await get_tree().create_timer(0.08).timeout
	if sprite != null:
		sprite.self_modulate = original

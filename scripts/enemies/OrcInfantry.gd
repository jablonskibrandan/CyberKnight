extends BaseEnemy
class_name OrcInfantry

@export_group("Movement")
@export var aggro_range: float = 420.0
@export var desired_distance: float = 155.0
@export var distance_buffer: float = 28.0
@export var move_speed: float = 95.0
@export var retreat_speed: float = 120.0

@export_group("Armor Pattern")
@export var start_armored: bool = false
@export var armor_blocks_projectiles: bool = true
@export var spin_breaks_armor: bool = true
@export var armor_flash_color: Color = Color(1.0, 0.72, 0.18, 1.0)
@export var exposed_color: Color = Color.WHITE
@export var armored_color: Color = Color(0.68, 0.72, 0.78, 1.0)

var _armored: bool = false
var _dead: bool = false

func _ready() -> void:
	super._ready()
	_armored = start_armored
	_update_armor_visual()

func _physics_process(delta: float) -> void:
	if _dead or is_black_hole_trapped:
		move_and_slide()
		return

	_find_references()
	apply_gravity(delta)
	apply_knockback_motion(delta)

	if player != null and get_distance_to_player() <= aggro_range:
		_update_spacing_movement(delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction_value() * delta)

	move_and_slide()
	face_player()

func friction_value() -> float:
	return 900.0

func _update_spacing_movement(delta: float) -> void:
	var horizontal_delta := player.global_position.x - global_position.x
	var distance_x := absf(horizontal_delta)
	var direction_to_player := signf(horizontal_delta)
	if direction_to_player == 0.0:
		direction_to_player = 1.0

	var target_velocity_x := 0.0
	if distance_x < desired_distance - distance_buffer:
		target_velocity_x = -direction_to_player * retreat_speed
	elif distance_x > desired_distance + distance_buffer:
		target_velocity_x = direction_to_player * move_speed

	velocity.x = move_toward(velocity.x, target_velocity_x * get_move_multiplier(), 700.0 * delta)

func take_damage(amount: int) -> void:
	if _dead:
		return

	if _armored and armor_blocks_projectiles:
		on_blocked_hit()
		_set_armored(false)
		return

	_apply_real_damage(amount)
	_set_armored(true)

func take_spin_damage(amount: int = 1) -> void:
	if _dead:
		return

	if _armored and spin_breaks_armor:
		_set_armored(false)
		_apply_real_damage(amount)
	else:
		_apply_real_damage(amount)
		_set_armored(true)

func apply_spin_damage(amount: int = 1) -> void:
	take_spin_damage(amount)

func _apply_real_damage(amount: int) -> void:
	if health_component != null:
		health_component.take_damage(amount)
		if health_component.current_health <= 0:
			_dead = true

func _set_armored(value: bool) -> void:
	_armored = value
	_update_armor_visual()

func _update_armor_visual() -> void:
	if sprite == null:
		return
	sprite.modulate = armored_color if _armored else exposed_color

func on_blocked_hit() -> void:
	if sprite == null:
		return
	var old := sprite.self_modulate
	sprite.self_modulate = armor_flash_color
	await get_tree().create_timer(0.08).timeout
	if sprite != null:
		sprite.self_modulate = old

func is_dead() -> bool:
	return _dead or (health_component != null and health_component.current_health <= 0)

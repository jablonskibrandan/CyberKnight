class_name BasicSoldier
extends BaseEnemy

@export_group("Movement")
@export var move_speed: float = 85.0
@export var aggro_range: float = 240.0
@export var stop_distance: float = 44.0
@export var patrol_distance: float = 96.0

@export_group("Attack")
@export var attack_damage: int = 1
@export var attack_cooldown: float = 0.75

@export_group("Stats")
@export var max_health: int = 3

var health: int = 3
var start_x: float = 0.0
var patrol_dir: float = 1.0
var attack_cooldown_left: float = 0.0

func _ready() -> void:
	super._ready()
	start_x = global_position.x
	health = max_health

func _physics_process(delta: float) -> void:
	attack_cooldown_left = maxf(attack_cooldown_left - delta, 0.0)
	apply_gravity(delta)

	if player != null and get_distance_to_player() <= aggro_range:
		if get_distance_to_player() > stop_distance:
			velocity.x = get_horizontal_direction_to_player() * move_speed
		else:
			velocity.x = 0.0
			_try_attack()
	else:
		_handle_patrol()

	apply_knockback_motion(delta)
	move_and_slide()
	update_sprite_facing()

func _handle_patrol() -> void:
	if absf(global_position.x - start_x) > patrol_distance:
		patrol_dir *= -1.0
	velocity.x = patrol_dir * move_speed * 0.5

func _try_attack() -> void:
	if player == null or attack_cooldown_left > 0.0:
		return
	attack_cooldown_left = attack_cooldown
	if player.has_method("take_damage"):
		player.take_damage(attack_damage)

func take_damage(amount: int, _damage_kind: String = "melee") -> void:
	health -= amount
	on_hurt()
	if health <= 0:
		try_drop_weapon_pickup()
		queue_free()

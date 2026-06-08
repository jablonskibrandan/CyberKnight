class_name GroundSuppressor
extends BaseEnemy

@export_group("Movement")
@export var move_speed: float = 45.0
@export var stop_distance: float = 190.0
@export var aggro_range: float = 360.0

@export_group("Shooting")
@export var low_shot_scene: PackedScene
@export var projectile_spawn_point: Node2D
@export var shoot_cooldown: float = 1.15
@export var projectile_speed: float = 280.0

@export_group("Stats")
@export var max_health: int = 4

var health: int = 4
var shoot_cooldown_left: float = 0.0

func _ready() -> void:
	super._ready()
	health = max_health
	if projectile_spawn_point == null:
		projectile_spawn_point = get_node_or_null("ProjectileSpawnPoint") as Node2D

func _physics_process(delta: float) -> void:
	shoot_cooldown_left = maxf(shoot_cooldown_left - delta, 0.0)
	apply_gravity(delta)

	if player != null and get_distance_to_player() <= aggro_range:
		var distance: float = get_distance_to_player()
		if distance > stop_distance:
			velocity.x = get_horizontal_direction_to_player() * move_speed
		else:
			velocity.x = 0.0
		_try_shoot()
	else:
		velocity.x = 0.0

	apply_knockback_motion(delta)
	move_and_slide()
	update_sprite_facing()

func _try_shoot() -> void:
	if low_shot_scene == null or projectile_spawn_point == null or player == null:
		return
	if shoot_cooldown_left > 0.0:
		return
	var projectile := low_shot_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = projectile_spawn_point.global_position
	var dir: Vector2 = Vector2(signf(player.global_position.x - global_position.x), 0.0)
	if dir.x == 0.0:
		dir = Vector2.LEFT
	if projectile.has_method("launch"):
		projectile.launch(dir, projectile_speed)
	shoot_cooldown_left = shoot_cooldown

func take_damage(amount: int) -> void:
	health -= amount
	on_hurt()
	if health <= 0:
		print("GroundSuppressor died, trying weapon drop")
		try_drop_weapon_pickup()
		queue_free()

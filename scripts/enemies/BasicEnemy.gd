class_name BasicEnemy
extends BaseEnemy

@export_group("Movement")
@export var move_speed: float = 80.0

@export_group("Aggro")
@export var aggro_range: float = 240.0
@export var stop_distance: float = 56.0

@export_group("Patrol")
@export var patrol_distance: float = 96.0

var start_x: float
var patrol_dir: float = 1.0

func _ready() -> void:
	super._ready()
	start_x = global_position.x

func _physics_process(delta: float) -> void:
	if player != null and get_distance_to_player() < aggro_range:
		_handle_chase()
	else:
		_handle_patrol()

	apply_gravity(delta)
	apply_knockback_motion(delta)
	move_and_slide()
	update_sprite_facing()

func _handle_chase() -> void:
	if get_distance_to_player() > stop_distance:
		velocity.x = get_horizontal_direction_to_player() * move_speed
	else:
		velocity.x = 0.0

func _handle_patrol() -> void:
	if absf(global_position.x - start_x) > patrol_distance:
		patrol_dir *= -1.0

	velocity.x = patrol_dir * move_speed * 0.5

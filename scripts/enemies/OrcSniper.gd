extends BaseEnemy
class_name OrcSniper

@export_group("Hover")
@export var hover_height: float = -170.0
@export var follow_speed: float = 90.0
@export var horizontal_offset: float = 160.0

@export_group("Shot")
@export var beam_projectile_scene: PackedScene = preload("res://scenes/projectiles/EnemyBeamShot.tscn")
@export var aim_delay: float = 0.65
@export var shot_cooldown: float = 2.0
@export var projectile_speed: float = 560.0
@export var prediction_time: float = 0.32

var shot_left: float = 1.0
var is_aiming: bool = false

func _ready() -> void:
	super._ready()
	can_be_tether_pulled = false

func _physics_process(delta: float) -> void:
	if player == null:
		return
	shot_left = maxf(shot_left - delta, 0.0)
	var side: float = -signf(player.global_position.x - global_position.x)
	if side == 0.0:
		side = -1.0
	var target: Vector2 = player.global_position + Vector2(side * horizontal_offset, hover_height)
	global_position = global_position.move_toward(target, follow_speed * delta)
	face_player()
	if shot_left <= 0.0 and not is_aiming:
		_aim_and_fire()

func _aim_and_fire() -> void:
	is_aiming = true
	await get_tree().create_timer(aim_delay).timeout
	if player == null or beam_projectile_scene == null or not is_inside_tree():
		is_aiming = false
		return
	var predicted: Vector2 = player.global_position
	if player is CharacterBody2D:
		predicted += player.velocity * prediction_time
	var dir: Vector2 = (predicted - global_position).normalized()
	var shot: Node = beam_projectile_scene.instantiate()
	shot.global_position = global_position
	get_tree().current_scene.add_child(shot)
	if shot.has_method("launch"):
		shot.launch(dir, projectile_speed)
	shot_left = shot_cooldown
	is_aiming = false

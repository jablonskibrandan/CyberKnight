extends BaseEnemy
class_name ChromeHawk

@export_group("Flight")
@export var patrol_width: float = 180.0
@export var wave_amplitude: float = 28.0
@export var wave_frequency: float = 2.6
@export var flight_speed: float = 85.0

@export_group("Dive")
@export var aggro_range: float = 420.0
@export var pause_before_dive: float = 0.35
@export var dive_speed: float = 520.0
@export var dive_time: float = 0.42
@export var recovery_time: float = 0.7
@export var recovery_damage_multiplier: int = 2

@export_group("Shooting")
@export var projectile_scene: PackedScene = preload("res://scenes/projectiles/EnemyTeardrop.tscn")
@export var projectile_speed: float = 260.0
@export var shoot_cooldown: float = 1.15

var start_position: Vector2
var time_alive: float = 0.0
var move_dir: float = -1.0
var state: String = "wave"
var state_time: float = 0.0
var shoot_left: float = 0.4
var dive_dir: Vector2 = Vector2.ZERO
var vulnerable_recovery: bool = false

func _ready() -> void:
	super._ready()
	start_position = global_position
	can_be_tether_pulled = false

func _physics_process(delta: float) -> void:
	time_alive += delta
	shoot_left = maxf(shoot_left - delta, 0.0)
	state_time -= delta
	face_player()

	match state:
		"wave":
			_update_wave(delta)
			_try_shoot()
			if player != null and get_distance_to_player() <= aggro_range and state_time <= 0.0:
				_enter_pause()
		"pause":
			velocity = Vector2.ZERO
			_try_shoot()
			if state_time <= 0.0:
				_enter_dive()
		"dive":
			velocity = dive_dir * dive_speed
			global_position += velocity * delta
			if state_time <= 0.0:
				_enter_recovery()
		"recovery":
			velocity = Vector2.ZERO
			if state_time <= 0.0:
				state = "wave"
				state_time = 1.2
				vulnerable_recovery = false

func _update_wave(delta: float) -> void:
	if absf(global_position.x - start_position.x) > patrol_width:
		move_dir *= -1.0
	velocity.x = move_dir * flight_speed
	var target_y: float = start_position.y + sin(time_alive * wave_frequency) * wave_amplitude
	velocity.y = (target_y - global_position.y) / maxf(delta, 0.0001)
	global_position += velocity * delta

func _try_shoot() -> void:
	if player == null or projectile_scene == null or shoot_left > 0.0:
		return
	var projectile: Node = projectile_scene.instantiate()
	projectile.global_position = global_position
	get_tree().current_scene.add_child(projectile)
	var aim: Vector2 = (player.global_position - global_position).normalized()
	if projectile.has_method("launch"):
		projectile.launch(aim, projectile_speed)
	shoot_left = shoot_cooldown

func _enter_pause() -> void:
	state = "pause"
	state_time = pause_before_dive

func _enter_dive() -> void:
	state = "dive"
	state_time = dive_time
	if player != null:
		dive_dir = (player.global_position - global_position).normalized()
	else:
		dive_dir = Vector2(move_dir, 0.5).normalized()

func _enter_recovery() -> void:
	state = "recovery"
	state_time = recovery_time
	vulnerable_recovery = true

func take_damage(amount: int) -> void:
	if vulnerable_recovery:
		amount *= recovery_damage_multiplier
	super.take_damage(amount)

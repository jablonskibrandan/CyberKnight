extends BaseEnemy
class_name CyberFlier

enum FlierState {
	MOVE_AND_FIRE,
	VULNERABLE_STOP
}

@export_group("Movement")
@export var aggro_range: float = 560.0
@export var hover_radius_x: float = 170.0
@export var hover_height: float = 125.0
@export var move_speed: float = 135.0
@export var bob_amplitude: float = 18.0
@export var bob_speed: float = 2.2

@export_group("State Timing")
@export var move_fire_time: float = 3.0
@export var vulnerable_stop_time: float = 1.25

@export_group("Bullet Ring")
@export var projectile_scene: PackedScene = preload("res://scenes/projectiles/EnemyBolt.tscn")
@export var shots_per_burst: int = 2
@export var burst_interval: float = 0.28
@export var bullet_speed: float = 210.0
@export var spin_angular_speed: float = 5.5
@export var bullet_pairs: int = 2

@export_group("Vulnerability")
@export var moving_blocks_projectiles: bool = true
@export var vulnerable_only_to_spin: bool = true
@export var shielded_color: Color = Color(0.55, 0.9, 1.35, 1.0)
@export var vulnerable_color: Color = Color(1.0, 0.35, 0.35, 1.0)

var _state: FlierState = FlierState.MOVE_AND_FIRE
var _state_timer: float = 0.0
var _burst_timer: float = 0.0
var _spin_angle: float = 0.0
var _dead: bool = false
var _spawn_position: Vector2

func _ready() -> void:
	super._ready()
	add_to_group("spin_only_enemy")
	_spawn_position = global_position
	_state_timer = move_fire_time
	_update_visual_state()

func _physics_process(delta: float) -> void:
	if _dead or is_black_hole_trapped:
		move_and_slide()
		return

	_find_references()
	_spin_angle += spin_angular_speed * delta
	_state_timer -= delta

	match _state:
		FlierState.MOVE_AND_FIRE:
			_update_move_and_fire(delta)
			if _state_timer <= 0.0:
				_enter_vulnerable_stop()
		FlierState.VULNERABLE_STOP:
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
			if _state_timer <= 0.0:
				_enter_move_and_fire()

	move_and_slide()
	face_player()

func _update_move_and_fire(delta: float) -> void:
	var target := _spawn_position
	if player != null and get_distance_to_player() <= aggro_range:
		var side := -signf(player.global_position.x - global_position.x)
		if side == 0.0:
			side = 1.0
		target = player.global_position + Vector2(side * hover_radius_x, -hover_height)
		target.y += sin(Time.get_ticks_msec() * 0.001 * bob_speed) * bob_amplitude

	velocity = velocity.move_toward((target - global_position).limit_length(move_speed), 650.0 * delta)
	_fire_spinning_bullets(delta)

func _fire_spinning_bullets(delta: float) -> void:
	if projectile_scene == null:
		return
	if player == null or get_distance_to_player() > aggro_range:
		return

	_burst_timer -= delta
	if _burst_timer > 0.0:
		return
	_burst_timer = burst_interval

	var root := get_tree().current_scene
	if root == null:
		return

	for i in range(bullet_pairs):
		var angle := _spin_angle + (TAU * float(i) / float(maxi(bullet_pairs, 1)))
		var projectile := projectile_scene.instantiate()
		root.add_child(projectile)
		projectile.global_position = global_position
		var dir := Vector2(cos(angle), sin(angle)).normalized()
		if projectile.has_method("launch"):
			projectile.launch(dir, bullet_speed)

func _enter_vulnerable_stop() -> void:
	_state = FlierState.VULNERABLE_STOP
	_state_timer = vulnerable_stop_time
	_update_visual_state()

func _enter_move_and_fire() -> void:
	_state = FlierState.MOVE_AND_FIRE
	_state_timer = move_fire_time
	_update_visual_state()

func take_damage(_amount: int) -> void:
	# Normal projectiles never destroy this enemy. It is a spin-timing lesson.
	on_blocked_hit()

func take_spin_damage(amount: int = 1) -> void:
	if _state != FlierState.VULNERABLE_STOP:
		on_blocked_hit()
		return
	_apply_real_damage(amount)

func apply_spin_damage(amount: int = 1) -> void:
	take_spin_damage(amount)

func _apply_real_damage(amount: int) -> void:
	if health_component != null:
		health_component.take_damage(amount)
		if health_component.current_health <= 0:
			_dead = true

func _update_visual_state() -> void:
	if sprite == null:
		return
	sprite.modulate = vulnerable_color if _state == FlierState.VULNERABLE_STOP else shielded_color

func is_dead() -> bool:
	return _dead or (health_component != null and health_component.current_health <= 0)

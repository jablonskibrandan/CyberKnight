class_name VoidColossus
extends BaseEnemy

@export var pulse_cooldown: float = 2.2
@export var pulse_range: float = 260.0
@export var pulse_pull: float = 420.0
@export var pulse_damage: int = 1
var pulse_left: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("bosses")
	var health := get_node_or_null("HealthComponent") as HealthComponent
	if health != null:
		health.max_health = 36
		health.current_health = 36

func _physics_process(delta: float) -> void:
	pulse_left = maxf(pulse_left - delta, 0.0)
	velocity.x = 0.0
	apply_gravity(delta)
	if player != null and get_distance_to_player() <= pulse_range and pulse_left <= 0.0:
		pulse_left = pulse_cooldown
		_void_pulse()
	move_and_slide()

func _void_pulse() -> void:
	if player == null:
		return
	var dir: Vector2 = (global_position - player.global_position).normalized()
	player.velocity += dir * pulse_pull
	if get_distance_to_player() < 80.0:
		var health := player.get_node_or_null("HealthComponent") as HealthComponent
		if health != null:
			health.take_damage(pulse_damage)

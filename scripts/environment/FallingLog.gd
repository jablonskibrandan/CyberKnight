extends StaticBody2D

@export var drop_delay: float = 0.65
@export var fall_speed: float = 420.0
@export var shake_pixels: float = 3.0
@export var reset_after_seconds: float = 3.0
@export var player_group: String = "player"

var _start_position: Vector2
var _drop_timer: float = -1.0
var _reset_timer: float = -1.0
var _falling: bool = false
var _triggered: bool = false

@onready var trigger: Area2D = get_node_or_null("PlayerDetector") as Area2D
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D

func _ready() -> void:
	_start_position = global_position
	if trigger != null:
		trigger.body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if _drop_timer >= 0.0:
		_drop_timer -= delta
		position.x += sin(Time.get_ticks_msec() * 0.045) * shake_pixels * delta
		if _drop_timer <= 0.0:
			_start_falling()

	if _falling:
		position.y += fall_speed * delta
		_reset_timer -= delta
		if _reset_timer <= 0.0:
			_reset_log()

func _on_body_entered(body: Node2D) -> void:
	if _triggered:
		return
	if body != null and (body.is_in_group(player_group) or body is PlayerController):
		_triggered = true
		_drop_timer = drop_delay

func _start_falling() -> void:
	_drop_timer = -1.0
	_falling = true
	_reset_timer = reset_after_seconds
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)

func _reset_log() -> void:
	global_position = _start_position
	_falling = false
	_triggered = false
	_drop_timer = -1.0
	if collision_shape != null:
		collision_shape.set_deferred("disabled", false)

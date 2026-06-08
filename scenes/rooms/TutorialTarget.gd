extends Area2D
class_name TutorialTarget

enum MovementMode {
	UP_DOWN,
	SINE_WAVE,
	X_PATTERN
}

signal target_completed(target: TutorialTarget)

@export var movement_mode: MovementMode = MovementMode.UP_DOWN

@export var amplitude: float = 48.0
@export var speed: float = 2.0
@export var x_amplitude: float = 48.0
@export var y_amplitude: float = 48.0

@export var red_color: Color = Color(1.0, 0.0, 0.0, 1.0)
@export var green_color: Color = Color(0.0, 1.0, 0.0, 1.0)

@export var stay_green_after_hit: bool = true
@export var green_flash_time: float = 0.35

@export var is_axe_only_target: bool = false

var _start_position: Vector2
var _time_alive: float = 0.0
var _was_hit: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("tutorial_targets")
	_start_position = global_position

	monitoring = true
	monitorable = true

	if not is_axe_only_target:
		add_to_group("tether_enemies")

	if sprite != null:
		sprite.modulate = red_color


func _physics_process(delta: float) -> void:
	_time_alive += delta
	_update_movement()


func _update_movement() -> void:
	match movement_mode:
		MovementMode.UP_DOWN:
			global_position = _start_position + Vector2(
				0.0,
				sin(_time_alive * speed) * amplitude
			)

		MovementMode.SINE_WAVE:
			global_position = _start_position + Vector2(
				sin(_time_alive * speed) * x_amplitude,
				sin(_time_alive * speed * 1.7) * amplitude
			)

		MovementMode.X_PATTERN:
			var phase := sin(_time_alive * speed)
			var diagonal := Vector2(phase * x_amplitude, phase * y_amplitude)

			if int(_time_alive * speed) % 2 == 0:
				global_position = _start_position + diagonal
			else:
				global_position = _start_position + Vector2(diagonal.x, -diagonal.y)


# Your axe/hammer projectile directly calls take_damage().
# Your normal bullets only call take_damage() after resolving "tether_enemies".
# So axe-only targets are safe to accept take_damage().
func take_damage(_amount: int = 1) -> void:
	_hit_target()


func damage(_amount: int = 1) -> void:
	_hit_target()


func apply_damage(_amount: int = 1) -> void:
	_hit_target()


func hit(_amount: int = 1) -> void:
	_hit_target()


func _hit_target() -> void:
	if _was_hit and stay_green_after_hit:
		return

	var was_already_hit := _was_hit
	_was_hit = true

	if sprite == null:
		return

	sprite.modulate = green_color

	if not was_already_hit:
		target_completed.emit(self)

	if not stay_green_after_hit:
		await get_tree().create_timer(green_flash_time).timeout
		sprite.modulate = red_color
		_was_hit = false

func is_completed() -> bool:
	return _was_hit

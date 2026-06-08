extends Node2D

@export var radius: float = 6.0
@export var line_length: float = 14.0
@export var pulse_speed: float = 6.0

func _ready() -> void:
	z_index = 500
	visible = false

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var time_seconds: float = Time.get_ticks_msec() / 1000.0
	var pulse: float = 0.75 + sin(time_seconds * pulse_speed) * 0.25
	var color: Color = Color(0.25, 0.95, 1.0, 0.85)

	draw_arc(Vector2.ZERO, radius * pulse, 0.0, TAU, 24, color, 2.0)
	draw_line(Vector2(-line_length, 0.0), Vector2(-radius, 0.0), color, 2.0)
	draw_line(Vector2(radius, 0.0), Vector2(line_length, 0.0), color, 2.0)
	draw_line(Vector2(0.0, -line_length), Vector2(0.0, -radius), color, 2.0)
	draw_line(Vector2(0.0, radius), Vector2(0.0, line_length), color, 2.0)

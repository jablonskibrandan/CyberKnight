extends Node2D

@export var lifetime: float = 0.18
@export var start_radius: float = 6.0
@export var end_radius: float = 30.0
@export var burst_color: Color = Color(1.0, 0.75, 0.2, 0.85)

var time_left: float = 0.0

func _ready() -> void:
	time_left = lifetime
	z_index = 450

func _process(delta: float) -> void:
	time_left -= delta
	queue_redraw()

	if time_left <= 0.0:
		queue_free()

func _draw() -> void:
	var t: float = 1.0 - clampf(time_left / maxf(lifetime, 0.001), 0.0, 1.0)
	var radius: float = lerpf(start_radius, end_radius, t)
	var alpha: float = 1.0 - t
	var color: Color = Color(burst_color.r, burst_color.g, burst_color.b, burst_color.a * alpha)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, color, 3.0)
	draw_line(Vector2(-radius, 0.0), Vector2(radius, 0.0), color, 2.0)
	draw_line(Vector2(0.0, -radius), Vector2(0.0, radius), color, 2.0)

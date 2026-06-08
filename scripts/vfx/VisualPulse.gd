extends CanvasItem

@export var base_color: Color = Color(1.0, 0.55, 0.12, 1.0)
@export var glow_color: Color = Color(1.0, 0.95, 0.25, 1.0)
@export var pulse_speed: float = 5.0
@export var pulse_strength: float = 1.0

func _ready() -> void:
	self_modulate = base_color

func _process(_delta: float) -> void:
	var pulse: float = sin(Time.get_ticks_msec() / 1000.0 * pulse_speed) * 0.5 + 0.5
	self_modulate = base_color.lerp(glow_color, pulse * pulse_strength)

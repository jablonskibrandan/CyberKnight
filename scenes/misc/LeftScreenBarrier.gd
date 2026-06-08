extends StaticBody2D

@export var camera: Camera2D
@export var barrier_width: float = 32.0
@export var barrier_height: float = 400.0
@export var screen_left_offset: float = 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	if camera == null:
		camera = get_viewport().get_camera_2d()

	var rect := RectangleShape2D.new()
	rect.size = Vector2(barrier_width, barrier_height)
	collision_shape.shape = rect

func _physics_process(_delta: float) -> void:
	if camera == null:
		return

	var viewport_size := get_viewport_rect().size
	var zoom := camera.zoom

	var half_screen_width := (viewport_size.x * zoom.x) * 0.5

	global_position.x = camera.global_position.x - half_screen_width - screen_left_offset
	global_position.y = camera.global_position.y

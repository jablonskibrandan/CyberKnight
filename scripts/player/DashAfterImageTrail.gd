extends Node2D
class_name DashAfterimageTrail

@export var visual_root: Node2D
@export var spawn_interval: float = 0.035
@export var afterimage_lifetime: float = 0.18
@export var afterimage_color: Color = Color(0.35, 0.9, 1.0, 0.45)
@export var afterimage_scale: Vector2 = Vector2.ONE
@export var z_index_offset: int = -1

var _active: bool = false
var _timer: float = 0.0
var _warned_missing_sprite: bool = false


func _ready() -> void:
	if visual_root == null:
		visual_root = get_parent() as Node2D


func _process(delta: float) -> void:
	if not _active:
		return

	_timer -= delta

	if _timer <= 0.0:
		_timer = spawn_interval
		_spawn_afterimage()


func start_trail() -> void:
	_active = true
	_timer = 0.0
	_spawn_afterimage()


func stop_trail() -> void:
	_active = false


func burst(count: int = 4, spacing: float = 0.025) -> void:
	for i in range(count):
		await get_tree().create_timer(spacing).timeout
		_spawn_afterimage()


func _spawn_afterimage() -> void:
	if visual_root == null:
		return

	var sprite := _find_sprite(visual_root)

	if sprite == null:
		if not _warned_missing_sprite:
			_warned_missing_sprite = true
			push_warning("DashAfterimageTrail could not find a Sprite2D or AnimatedSprite2D under visual_root.")
		return

	var ghost := Sprite2D.new()
	ghost.name = "DashAfterimage"

	if sprite is Sprite2D:
		ghost.texture = sprite.texture
		ghost.region_enabled = sprite.region_enabled
		ghost.region_rect = sprite.region_rect
		ghost.hframes = sprite.hframes
		ghost.vframes = sprite.vframes
		ghost.frame = sprite.frame
	elif sprite is AnimatedSprite2D:
		var animated := sprite as AnimatedSprite2D
		var frames := animated.sprite_frames
		if frames != null and frames.has_animation(animated.animation):
			ghost.texture = frames.get_frame_texture(animated.animation, animated.frame)

	if ghost.texture == null:
		ghost.queue_free()
		return

	ghost.global_position = sprite.global_position
	ghost.global_rotation = sprite.global_rotation
	ghost.global_scale = sprite.global_scale * afterimage_scale
	ghost.flip_h = sprite.flip_h
	ghost.flip_v = sprite.flip_v
	ghost.modulate = afterimage_color
	ghost.z_index = sprite.z_index + z_index_offset
	ghost.top_level = true

	get_tree().current_scene.add_child(ghost)

	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, afterimage_lifetime)
	tween.tween_callback(ghost.queue_free)


func _find_sprite(root: Node) -> CanvasItem:
	if root is Sprite2D or root is AnimatedSprite2D:
		return root as CanvasItem

	for child in root.get_children():
		var found := _find_sprite(child)
		if found != null:
			return found

	return null

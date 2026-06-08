extends Area2D
class_name GrapplePoint

@export_group("Portal Lock")
@export var required_warden_group: String = ""
@export var starts_locked: bool = false
@export var check_wardens: bool = true
@export var check_interval: float = 0.15

@export_group("Visuals")
@export var active_texture: Texture2D
@export var locked_texture: Texture2D
@export var active_modulate: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var locked_modulate: Color = Color(0.55, 0.25, 0.95, 0.8)
@export var restored_flash_color: Color = Color(0.35, 0.95, 1.0, 1.0)
@export var restored_flash_count: int = 4
@export var restored_flash_time: float = 0.08

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D

var grapple_enabled: bool = true
var _check_left: float = 0.0
var _was_locked_by_wardens: bool = false
var _flash_token: int = 0


func _ready() -> void:
	add_to_group("grapple_points")

	grapple_enabled = not starts_locked
	_was_locked_by_wardens = starts_locked
	_apply_visual_state()
	_update_lock_from_wardens(true)


func _process(delta: float) -> void:
	if not check_wardens:
		return

	if required_warden_group.is_empty():
		return

	_check_left -= delta
	if _check_left > 0.0:
		return

	_check_left = check_interval
	_update_lock_from_wardens(false)


func is_grapple_enabled() -> bool:
	return grapple_enabled


func set_grapple_enabled(value: bool) -> void:
	if grapple_enabled == value:
		return

	grapple_enabled = value
	_apply_visual_state()

	if grapple_enabled:
		flash_restored()


func set_locked(value: bool) -> void:
	set_grapple_enabled(not value)


func _update_lock_from_wardens(_force: bool) -> void:
	if required_warden_group.is_empty():
		set_grapple_enabled(not starts_locked)
		return

	var wardens_alive := _has_live_wardens()

	if wardens_alive:
		_was_locked_by_wardens = true
		set_grapple_enabled(false)
		return

	# No live Wardens remain in this portal area's group, so the anchor is restored.
	if _was_locked_by_wardens or not grapple_enabled:
		_was_locked_by_wardens = false
		set_grapple_enabled(true)


func _has_live_wardens() -> bool:
	if required_warden_group.is_empty():
		return false

	for node in get_tree().get_nodes_in_group(required_warden_group):
		if not is_instance_valid(node):
			continue
		if node.is_queued_for_deletion():
			continue

		var health := node.get_node_or_null("HealthComponent") as HealthComponent
		if health != null and health.current_health <= 0:
			continue

		return true

	return false


func _apply_visual_state() -> void:
	if sprite == null:
		sprite = get_node_or_null("Sprite2D") as Sprite2D

	if sprite == null:
		return

	if grapple_enabled:
		if active_texture != null:
			sprite.texture = active_texture
		sprite.modulate = active_modulate
	else:
		if locked_texture != null:
			sprite.texture = locked_texture
		sprite.modulate = locked_modulate


func flash_restored() -> void:
	if sprite == null:
		sprite = get_node_or_null("Sprite2D") as Sprite2D

	if sprite == null:
		return

	_flash_token += 1
	var token := _flash_token

	for _i in range(restored_flash_count):
		if token != _flash_token or sprite == null:
			return

		sprite.modulate = restored_flash_color
		await get_tree().create_timer(restored_flash_time).timeout

		if token != _flash_token or sprite == null:
			return

		sprite.modulate = active_modulate
		await get_tree().create_timer(restored_flash_time).timeout

	_apply_visual_state()

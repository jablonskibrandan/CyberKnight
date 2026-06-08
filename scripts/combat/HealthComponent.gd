extends Node
class_name HealthComponent

signal health_changed(current: int, max_health: int)
signal died
signal damaged(amount: int)

@export var max_health: int = 3
@export var destroy_owner_on_death: bool = true
@export var invincible_after_hit: float = 0.35

# Optional: manually assign the root visual node if auto-detect fails.
@export var visual_root: Node

var current_health: int
var _iframe_timer: float = 0.0
var _flash_tween: Tween
var _flash_targets: Array[CanvasItem] = []
var _normal_colors: Dictionary = {}


func _ready() -> void:
	current_health = max_health

	if visual_root == null:
		# Usually the HealthComponent is a child of the player/enemy.
		visual_root = get_parent()

	_collect_flash_targets()

	print("HealthComponent flash targets for ", get_parent().name, ": ", _flash_targets.size())
	for target in _flash_targets:
		print(" - ", target.get_path())

	health_changed.emit(current_health, max_health)


func _process(delta: float) -> void:
	if _iframe_timer > 0.0:
		_iframe_timer = maxf(_iframe_timer - delta, 0.0)


func take_damage(amount: int) -> void:
	if amount <= 0 or _iframe_timer > 0.0:
		return

	current_health = max(current_health - amount, 0)
	_iframe_timer = invincible_after_hit

	damaged.emit(amount)
	health_changed.emit(current_health, max_health)

	flash_hit()

	if current_health <= 0:
		die()


func flash_hit() -> void:
	if _flash_targets.is_empty():
		print("HealthComponent flash failed: no CanvasItem targets found on ", get_parent().name)
		return

	if _flash_tween != null:
		_flash_tween.kill()

	for target in _flash_targets:
		if is_instance_valid(target):
			target.self_modulate = Color(4.0, 4.0, 4.0, 1.0)
			target.modulate = Color(4.0, 4.0, 4.0, 1.0)

	_flash_tween = create_tween()
	_flash_tween.set_parallel(true)

	for target in _flash_targets:
		if not is_instance_valid(target):
			continue

		var normal: Dictionary = _normal_colors.get(target, {})
		var normal_self: Color = normal.get("self_modulate", Color.WHITE)
		var normal_modulate: Color = normal.get("modulate", Color.WHITE)

		_flash_tween.tween_property(target, "self_modulate", normal_self, 0.12)
		_flash_tween.tween_property(target, "modulate", normal_modulate, 0.12)


func _collect_flash_targets() -> void:
	_flash_targets.clear()
	_normal_colors.clear()

	if visual_root == null:
		return

	_find_canvas_items_recursive(visual_root)

	for target in _flash_targets:
		_normal_colors[target] = {
			"self_modulate": target.self_modulate,
			"modulate": target.modulate
		}


func _find_canvas_items_recursive(node: Node) -> void:
	if node is CanvasItem:
		var canvas_item := node as CanvasItem

		# Avoid flashing collision/debug nodes if any exist.
		if canvas_item.visible:
			_flash_targets.append(canvas_item)

	for child in node.get_children():
		_find_canvas_items_recursive(child)


func heal(amount: int) -> void:
	current_health = min(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


func die() -> void:
	died.emit()

	if destroy_owner_on_death and owner != null:
		owner.queue_free()

extends StaticBody2D
class_name TutorialGate

enum GateRequirement {
	TUTORIAL_TARGETS_COMPLETED,
	ENEMIES_DEFEATED
}

@export var requirement: GateRequirement = GateRequirement.TUTORIAL_TARGETS_COMPLETED
@export var target_group: StringName = "tutorial_targets"

@export var open_fade_time: float = 0.35
@export var slide_open_distance: float = 48.0
@export var slide_open: bool = true
@export var disable_collision_immediately: bool = true
@export var delete_after_open: bool = true
@export var debug_gate: bool = true

var _opened: bool = false
var _targets: Array[Node] = []
var _has_seen_required_targets: bool = false

@onready var visual: CanvasItem = _find_visual()


func _ready() -> void:
	call_deferred("_setup_targets")


func _physics_process(_delta: float) -> void:
	if _opened:
		return

	_check_gate_state()


func _setup_targets() -> void:
	_refresh_targets()

	if debug_gate:
		print("TutorialGate watching group: ", target_group, " count=", _targets.size(), " requirement=", requirement)
		for target in _targets:
			if is_instance_valid(target):
				print(" - ", target.name, " done=", _is_target_done(target))

	_check_gate_state()


func _refresh_targets() -> void:
	_targets.clear()

	for node in get_tree().get_nodes_in_group(target_group):
		_targets.append(node)

		if node.has_signal("target_completed"):
			if not node.target_completed.is_connected(_on_requirement_changed):
				node.target_completed.connect(_on_requirement_changed)

		if node.has_signal("died"):
			if not node.died.is_connected(_on_requirement_changed):
				node.died.connect(_on_requirement_changed)

		if node.has_signal("killed"):
			if not node.killed.is_connected(_on_requirement_changed):
				node.killed.connect(_on_requirement_changed)

		var health := node.get_node_or_null("HealthComponent")
		if health != null and health.has_signal("died"):
			if not health.died.is_connected(_on_requirement_changed):
				health.died.connect(_on_requirement_changed)

	if not _targets.is_empty():
		_has_seen_required_targets = true


func _on_requirement_changed(_arg = null) -> void:
	_check_gate_state()


func _check_gate_state() -> void:
	if _opened:
		return

	_refresh_targets()

	if _targets.is_empty():
		if requirement == GateRequirement.ENEMIES_DEFEATED and _has_seen_required_targets:
			_open_gate()
			return

		if debug_gate:
			print("TutorialGate found no targets in group: ", target_group)
		return

	for target in _targets:
		if not _is_target_done(target):
			return

	_open_gate()


func _is_target_done(target: Node) -> bool:
	if not is_instance_valid(target):
		return true

	match requirement:
		GateRequirement.TUTORIAL_TARGETS_COMPLETED:
			return _is_tutorial_target_completed(target)

		GateRequirement.ENEMIES_DEFEATED:
			return _is_enemy_defeated(target)

	return false


func _is_tutorial_target_completed(target: Node) -> bool:
	if not is_instance_valid(target):
		return true

	if target.has_method("is_completed"):
		return target.is_completed()

	return false


func _is_enemy_defeated(enemy: Node) -> bool:
	if not is_instance_valid(enemy):
		return true

	if enemy.is_queued_for_deletion():
		return true

	if enemy.has_method("is_dead"):
		return enemy.is_dead()

	if "current_health" in enemy:
		return int(enemy.current_health) <= 0

	if "health" in enemy:
		return int(enemy.health) <= 0

	var health_component := enemy.get_node_or_null("HealthComponent")
	if health_component != null:
		if "current_health" in health_component:
			return int(health_component.current_health) <= 0

	return false


func _open_gate() -> void:
	if _opened:
		return

	_opened = true

	if debug_gate:
		print("TutorialGate opening: ", name)

	if disable_collision_immediately:
		_disable_all_collision()

	var tween := create_tween()
	tween.set_parallel(true)

	if visual != null:
		tween.tween_property(visual, "modulate:a", 0.0, open_fade_time)

	if slide_open:
		tween.tween_property(
			self,
			"position:y",
			position.y - slide_open_distance,
			open_fade_time
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	await tween.finished

	if delete_after_open:
		queue_free()


func _disable_all_collision() -> void:
	collision_layer = 0
	collision_mask = 0

	for child in find_children("*", "CollisionShape2D", true, false):
		var shape := child as CollisionShape2D
		shape.set_deferred("disabled", true)

	for child in find_children("*", "CollisionPolygon2D", true, false):
		var polygon := child as CollisionPolygon2D
		polygon.set_deferred("disabled", true)


func _find_visual() -> CanvasItem:
	for child in get_children():
		if child is CollisionShape2D:
			continue

		if child is CollisionPolygon2D:
			continue

		if child is CanvasItem:
			return child as CanvasItem

	return null

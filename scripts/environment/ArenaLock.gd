extends Area2D
class_name ArenaLock

@export_group("Arena")
@export var enemy_group: StringName = "arena_1_enemies"
@export var trigger_once: bool = true
@export var debug_arena_lock: bool = true

@export_group("Camera")
@export var lock_camera_horizontally: bool = true

@export_group("Actor Clamp")
@export var lock_player_horizontally: bool = true
@export var lock_enemies_horizontally: bool = true
@export var player_margin: float = 18.0
@export var enemy_margin: float = 18.0

var _locked: bool = false
var _completed: bool = false
var _has_triggered: bool = false

var _arena_rect: Rect2 = Rect2()

var _camera: Camera2D = null
var _saved_camera_limits: bool = false
var _old_limit_left: int = 0
var _old_limit_right: int = 0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(_delta: float) -> void:
	if not _locked:
		return

	if lock_player_horizontally:
		_clamp_player_to_arena()

	if lock_enemies_horizontally:
		_clamp_enemies_to_arena()

	if _all_enemies_defeated():
		_unlock_arena()


func _on_body_entered(body: Node) -> void:
	if _completed and trigger_once:
		return

	if _has_triggered and trigger_once:
		return

	if _is_player(body):
		_lock_arena()


func _on_area_entered(area: Area2D) -> void:
	if _completed and trigger_once:
		return

	if _has_triggered and trigger_once:
		return

	if _is_player(area) or (area.owner != null and _is_player(area.owner)):
		_lock_arena()


func _lock_arena() -> void:
	if _locked:
		return

	_arena_rect = _get_arena_rect()

	if _arena_rect.size.x <= 0.0:
		push_warning("ArenaLock has invalid arena bounds. Make sure the ArenaLock has a CollisionShape2D with a RectangleShape2D.")
		return

	_locked = true
	_has_triggered = true

	if debug_arena_lock:
		print("ArenaLock locked: ", name)
		print("Arena rect: ", _arena_rect)
		print("Enemy group: ", enemy_group)
		_print_watched_enemies()

	if lock_camera_horizontally:
		_lock_camera_horizontal()


func _unlock_arena() -> void:
	if not _locked:
		return

	_locked = false
	_completed = true

	if debug_arena_lock:
		print("ArenaLock unlocked: ", name)

	if lock_camera_horizontally:
		_restore_camera_horizontal()


func _get_arena_rect() -> Rect2:
	for child in get_children():
		if child is CollisionShape2D:
			var collision_shape := child as CollisionShape2D

			if collision_shape.shape is RectangleShape2D:
				var rect_shape := collision_shape.shape as RectangleShape2D
				var size := rect_shape.size * collision_shape.global_scale.abs()

				return Rect2(
					collision_shape.global_position - size * 0.5,
					size
				)

	push_warning("ArenaLock could not find CollisionShape2D with RectangleShape2D.")
	return Rect2()


func _lock_camera_horizontal() -> void:
	_camera = _find_camera()

	if _camera == null:
		push_warning("ArenaLock could not find Camera2D.")
		return

	if not _saved_camera_limits:
		_old_limit_left = _camera.limit_left
		_old_limit_right = _camera.limit_right
		_saved_camera_limits = true

	_camera.limit_left = int(_arena_rect.position.x)
	_camera.limit_right = int(_arena_rect.position.x + _arena_rect.size.x)

	if debug_arena_lock:
		print("Arena camera horizontal limits: left=", _camera.limit_left, " right=", _camera.limit_right)


func _restore_camera_horizontal() -> void:
	if _camera == null or not is_instance_valid(_camera):
		_camera = _find_camera()

	if _camera == null:
		return

	if not _saved_camera_limits:
		return

	_camera.limit_left = _old_limit_left
	_camera.limit_right = _old_limit_right
	_saved_camera_limits = false

	if debug_arena_lock:
		print("Arena camera horizontal limits restored.")


func _clamp_player_to_arena() -> void:
	var player := _find_player()

	if player == null:
		return

	_clamp_node_x(player, player_margin)


func _clamp_enemies_to_arena() -> void:
	for enemy in _get_valid_enemies():
		if not is_instance_valid(enemy):
			continue

		if enemy is Node2D:
			_clamp_node_x(enemy as Node2D, enemy_margin)


func _clamp_node_x(node: Node2D, margin: float) -> void:
	var min_x := _arena_rect.position.x + margin
	var max_x := _arena_rect.position.x + _arena_rect.size.x - margin

	var old_x := node.global_position.x
	var new_x := clampf(old_x, min_x, max_x)

	if is_equal_approx(old_x, new_x):
		return

	node.global_position.x = new_x

	if node is CharacterBody2D:
		var body := node as CharacterBody2D

		if old_x < min_x and body.velocity.x < 0.0:
			body.velocity.x = 0.0

		if old_x > max_x and body.velocity.x > 0.0:
			body.velocity.x = 0.0


func _all_enemies_defeated() -> bool:
	var enemies := _get_valid_enemies()

	if enemies.is_empty():
		return true

	for enemy in enemies:
		if _is_enemy_alive(enemy):
			return false

	return true


func _get_valid_enemies() -> Array[Node]:
	var valid_enemies: Array[Node] = []

	for node in get_tree().get_nodes_in_group(enemy_group):
		if not is_instance_valid(node):
			continue

		if node.is_queued_for_deletion():
			continue

		# Ignore accidental visual-only group members.
		if node is Sprite2D:
			continue
		if node is AnimatedSprite2D:
			continue
		if node is Polygon2D:
			continue
		if node is Line2D:
			continue
		if node is Label:
			continue

		valid_enemies.append(node)

	return valid_enemies


func _is_enemy_alive(enemy: Node) -> bool:
	if not is_instance_valid(enemy):
		return false

	if enemy.is_queued_for_deletion():
		return false

	if enemy.has_method("is_dead"):
		return not enemy.is_dead()

	if "current_health" in enemy:
		return int(enemy.current_health) > 0

	if "health" in enemy:
		return int(enemy.health) > 0

	var health_component := enemy.get_node_or_null("HealthComponent")

	if health_component != null:
		if "current_health" in health_component:
			return int(health_component.current_health) > 0

	# If it exists and we cannot prove it is dead, treat it as alive.
	return true


func _find_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")

	if not players.is_empty() and players[0] is Node2D:
		return players[0] as Node2D

	var scene := get_tree().current_scene

	if scene != null:
		var found := scene.find_child("Player", true, false)

		if found is Node2D:
			return found as Node2D

	return null


func _find_camera() -> Camera2D:
	var player := _find_player()

	if player != null:
		var player_camera := player.find_child("Camera2D", true, false)

		if player_camera is Camera2D:
			return player_camera as Camera2D

	var scene := get_tree().current_scene

	if scene != null:
		var found := scene.find_child("Camera2D", true, false)

		if found is Camera2D:
			return found as Camera2D

	return get_viewport().get_camera_2d()


func _is_player(node: Node) -> bool:
	if node == null:
		return false

	if node.is_in_group("player"):
		return true

	if node.name == "Player":
		return true

	if node.owner != null:
		if node.owner.is_in_group("player"):
			return true

		if node.owner.name == "Player":
			return true

	return false


func _print_watched_enemies() -> void:
	var enemies := _get_valid_enemies()

	print("ArenaLock enemy count: ", enemies.size())

	for enemy in enemies:
		print(" - ", enemy.name, " alive=", _is_enemy_alive(enemy))

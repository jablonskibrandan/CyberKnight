extends Node2D
class_name CurrencyTrailSpawner

@export var pickup_scene: PackedScene = preload("res://scenes/pickups/GemPickup.tscn")
@export var spawn_on_ready: bool = true
@export var clear_after_spawn: bool = true

@export_group("Trail")
@export var count: int = 8
@export var amount_per_pickup: int = 1
@export var spacing: float = 42.0
@export var direction: Vector2 = Vector2.RIGHT
@export var curve_height: float = 0.0
@export var use_child_points: bool = false

func _ready() -> void:
	if spawn_on_ready:
		spawn_trail()
		if clear_after_spawn:
			queue_free()

func spawn_trail() -> void:
	if pickup_scene == null:
		return

	if use_child_points and get_child_count() > 0:
		_spawn_at_child_points()
	else:
		_spawn_line()

func _spawn_line() -> void:
	var dir := direction.normalized()
	if dir.length() <= 0.01:
		dir = Vector2.RIGHT
	var perp := Vector2(-dir.y, dir.x)

	for i in range(count):
		var t := 0.0 if count <= 1 else float(i) / float(count - 1)
		var curve := sin(t * PI) * curve_height
		_spawn_pickup(global_position + dir * spacing * float(i) + perp * curve)

func _spawn_at_child_points() -> void:
	for child in get_children():
		if child is Node2D:
			_spawn_pickup((child as Node2D).global_position)

func _spawn_pickup(pos: Vector2) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return

	var pickup := pickup_scene.instantiate()
	if pickup.has_method("configure"):
		pickup.configure(amount_per_pickup)
	if pickup is Node2D:
		var node2d := pickup as Node2D
		node2d.global_position = pos
		if "max_fall_distance" in node2d:
			node2d.max_fall_distance = 0.0
		if "show_amount_label" in node2d:
			node2d.show_amount_label = false

	scene.call_deferred("add_child", pickup)

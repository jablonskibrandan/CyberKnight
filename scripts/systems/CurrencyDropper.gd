extends Node
class_name CurrencyDropper

@export var pickup_scene: PackedScene = preload("res://scenes/pickups/GemPickup.tscn")
@export var enabled: bool = true
@export_range(0.0, 1.0, 0.01) var drop_chance: float = 0.65
@export var min_amount: int = 1
@export var max_amount: int = 4
@export var split_into_pickups: bool = true
@export var max_pickups: int = 4
@export var scatter_speed: float = 105.0
@export var y_pop_speed: float = -125.0
@export var health_component_path: NodePath

var _dropped: bool = false

func _ready() -> void:
	var health_component := _find_health_component()
	if health_component != null and health_component.has_signal("died"):
		health_component.died.connect(_on_owner_died)

func _find_health_component() -> Node:
	if health_component_path != NodePath(""):
		return get_node_or_null(health_component_path)

	var parent := get_parent()
	if parent == null:
		return null

	var direct := parent.get_node_or_null("HealthComponent")
	if direct != null:
		return direct

	return parent.find_child("HealthComponent", true, false)

func _on_owner_died() -> void:
	try_drop_currency()

func try_drop_currency() -> void:
	if _dropped or not enabled:
		return
	_dropped = true

	if randf() > drop_chance:
		return

	var total_amount := randi_range(min_amount, max_amount)
	spawn_currency(total_amount)

func spawn_currency(total_amount: int) -> void:
	if pickup_scene == null:
		return

	var scene := get_tree().current_scene
	if scene == null:
		return

	total_amount = maxi(total_amount, 1)
	var pickup_count := 1
	if split_into_pickups:
		pickup_count = clampi(total_amount, 1, max_pickups)

	var remaining := total_amount
	for i in range(pickup_count):
		var pickup := pickup_scene.instantiate()
		var amount := 1
		if i == pickup_count - 1:
			amount = remaining
		else:
			amount = maxi(1, int(floor(float(total_amount) / float(pickup_count))))
		remaining -= amount

		if pickup.has_method("configure"):
			pickup.configure(amount)

		if pickup is Node2D:
			var node2d := pickup as Node2D
			node2d.global_position = (get_parent() as Node2D).global_position if get_parent() is Node2D else Vector2.ZERO
			var angle := randf_range(-PI * 0.85, -PI * 0.15)
			var speed := randf_range(scatter_speed * 0.45, scatter_speed)
			if "scatter_velocity" in node2d:
				node2d.scatter_velocity = Vector2(cos(angle) * speed, y_pop_speed + sin(angle) * speed * 0.35)

		scene.call_deferred("add_child", pickup)

extends Node

@export var object_to_disable: Node



func _on_tutorial_point_triggered() -> void:
	if object_to_disable != null:
		object_to_disable.queue_free()


func _on_spin_only_enemy_killed() -> void:
	if object_to_disable != null:
		object_to_disable.queue_free()

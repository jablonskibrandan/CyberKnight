extends Node
class_name WeaponDropper

@export var pickup_scene: PackedScene
@export var drop_chance: float = 0.18
@export var is_boss_or_miniboss: bool = false
@export var weapon_pool: Array[String] = [
	"arcana_shot",
	"lightning_bolt",
	"fire_blast",
	"ice_shard"
]

func try_drop(drop_position: Vector2) -> void:
	if is_boss_or_miniboss:
		return

	if pickup_scene == null:
		pickup_scene = load("res://scenes/pickups/WeaponPickup.tscn") as PackedScene

	if pickup_scene == null:
		return

	if randf() > drop_chance:
		return

	if weapon_pool.is_empty():
		return

	var pickup := pickup_scene.instantiate()
	var selected_weapon: String = weapon_pool.pick_random()

	if pickup.has_method("configure"):
		pickup.configure(
			selected_weapon,
			_display_name_for_weapon(selected_weapon),
			_combine_tag_for_weapon(selected_weapon)
		)

	get_tree().current_scene.add_child(pickup)
	pickup.global_position = drop_position

func _display_name_for_weapon(weapon_id: String) -> String:
	return WeaponDatabase.get_display_name(weapon_id)

func _combine_tag_for_weapon(weapon_id: String) -> String:
	return WeaponDatabase.get_combine_tag(weapon_id)

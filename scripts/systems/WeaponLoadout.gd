extends Node
class_name WeaponLoadout

signal loadout_changed(primary: String, secondary: String, active_weapon: String)
signal ground_weapon_changed(weapon_name: String)

@export var player: Node2D
@export var slot_1_weapon: String = "arcana_shot"
@export var slot_2_weapon: String = "lightning_bolt"
@export var active_slot: int = 0
@export var pickup_radius: float = 72.0

var nearby_pickup: WeaponPickup = null

func _ready() -> void:
	if player == null:
		player = get_parent() as Node2D
	slot_1_weapon = WeaponDatabase.normalize_weapon_id(slot_1_weapon)
	slot_2_weapon = WeaponDatabase.normalize_weapon_id(slot_2_weapon)
	_emit_loadout_changed()

func _physics_process(_delta: float) -> void:
	nearby_pickup = _find_nearest_pickup()

	if nearby_pickup != null:
		ground_weapon_changed.emit(nearby_pickup.display_name)
	else:
		ground_weapon_changed.emit("")

	if _input_just_pressed_any(["interact", "pickup_weapon", "weapon_swap"]):
		try_swap_with_ground_weapon()

	if _input_just_pressed_any(["combine_weapon", "weapon_combine"]):
		try_combine_with_ground_weapon()

func _input_just_pressed_any(actions: Array[String]) -> bool:
	for action in actions:
		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			return true
	return false

func get_active_weapon() -> String:
	return WeaponDatabase.normalize_weapon_id(slot_1_weapon if active_slot == 0 else slot_2_weapon)

func swap_active_slot() -> void:
	active_slot = 1 - active_slot
	_emit_loadout_changed()

func set_active_slot(slot: int) -> void:
	active_slot = clampi(slot, 0, 1)
	_emit_loadout_changed()

func try_swap_with_ground_weapon() -> void:
	if nearby_pickup == null:
		return

	var old_weapon: String = get_active_weapon()
	var new_weapon: String = WeaponDatabase.normalize_weapon_id(nearby_pickup.weapon_id)

	if active_slot == 0:
		slot_1_weapon = new_weapon
	else:
		slot_2_weapon = new_weapon

	nearby_pickup.configure(old_weapon, _display_name_for_weapon(old_weapon), _combine_tag_for_weapon(old_weapon))
	_emit_loadout_changed()

func try_combine_with_ground_weapon() -> void:
	if nearby_pickup == null:
		return

	var fused_weapon: String = WeaponFactory.fuse_weapon(get_active_weapon(), nearby_pickup.weapon_id)

	if active_slot == 0:
		slot_1_weapon = fused_weapon
	else:
		slot_2_weapon = fused_weapon

	nearby_pickup.queue_free()
	_emit_loadout_changed()

func _find_nearest_pickup() -> WeaponPickup:
	if player == null:
		return null

	var best: WeaponPickup = null
	var best_distance: float = pickup_radius

	for node in get_tree().get_nodes_in_group("weapon_pickups"):
		var pickup := node as WeaponPickup
		if pickup == null:
			continue

		var distance: float = player.global_position.distance_to(pickup.global_position)
		if distance < best_distance:
			best_distance = distance
			best = pickup

	return best

func _emit_loadout_changed() -> void:
	slot_1_weapon = WeaponDatabase.normalize_weapon_id(slot_1_weapon)
	slot_2_weapon = WeaponDatabase.normalize_weapon_id(slot_2_weapon)
	loadout_changed.emit(slot_1_weapon, slot_2_weapon, get_active_weapon())

func _display_name_for_weapon(id: String) -> String:
	return WeaponDatabase.get_display_name(id)

func _combine_tag_for_weapon(id: String) -> String:
	return WeaponDatabase.get_combine_tag(id)

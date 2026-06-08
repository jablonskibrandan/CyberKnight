extends Node
class_name SpellLoadoutComponent

signal active_slot_changed(slot_index: int, base_id: String, modifier_id: String)
signal slot_changed(slot_index: int, base_id: String, modifier_id: String)

const SLOT_A := 0
const SLOT_B := 1

var active_slot: int = SLOT_A
var slots := [
	{"base": "bolt", "modifier": "arcane"},
	{"base": "beam", "modifier": "fire"}
]

func _ready() -> void:
	emit_active_slot_changed()

func swap_slot() -> void:
	active_slot = SLOT_B if active_slot == SLOT_A else SLOT_A
	emit_active_slot_changed()

func get_active_base() -> String:
	return String(slots[active_slot]["base"])

func get_active_modifier() -> String:
	return String(slots[active_slot]["modifier"])

func assign_spell(slot_index: int, role: String, spell_id: String) -> void:
	if slot_index < 0 or slot_index >= slots.size():
		return
	if role != "base" and role != "modifier":
		return
	slots[slot_index][role] = spell_id
	slot_changed.emit(slot_index, String(slots[slot_index]["base"]), String(slots[slot_index]["modifier"]))
	if slot_index == active_slot:
		emit_active_slot_changed()

func pickup_spell(spell_id: String, role: String, combine: bool = false) -> void:
	# Quick prototype rule:
	# tap pickup = replace the active slot's matching role.
	# hold/combine = put it in the modifier slot if possible.
	if combine:
		assign_spell(active_slot, "modifier", spell_id)
	else:
		assign_spell(active_slot, role, spell_id)

func emit_active_slot_changed() -> void:
	active_slot_changed.emit(active_slot, get_active_base(), get_active_modifier())

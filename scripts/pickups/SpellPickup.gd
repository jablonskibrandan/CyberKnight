extends Area2D
class_name SpellPickup

@export_enum("base", "modifier") var role: String = "base"
@export_enum("bolt", "beam", "lob", "wave", "fire", "ice", "lightning", "void", "arcane") var spell_id: String = "bolt"
@export var combine_on_hold: bool = true

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	var loadout := body.get_node_or_null("SpellLoadoutComponent") as SpellLoadoutComponent
	if loadout == null:
		return
	var combine := combine_on_hold and Input.is_action_pressed("interact")
	loadout.pickup_spell(spell_id, role, combine)
	queue_free()

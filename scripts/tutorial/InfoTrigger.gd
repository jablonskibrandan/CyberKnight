extends Area2D

@export_multiline var message: String = "Tutorial text"

var hud: Node = null
var player_inside: bool = false

signal triggered

func _ready() -> void:
	monitoring = true
	monitorable = true
	collision_mask = 2 # player layer

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	hud = get_tree().current_scene.get_node_or_null("HUD")

	print("TutorialPoint ready: ", name)


func _on_body_entered(body: Node2D) -> void:
	print("ENTERED: ", body.name)
	_show_message()

func _on_body_exited(body: Node2D) -> void:
	print("EXITED: ", body.name)
	_clear_message()
	
func _show_message() -> void:
	if hud != null and hud.has_method("set_information_text"):
		print(message)
		hud.set_information_text(message)
		triggered.emit()

func _clear_message() -> void:
	if hud != null and hud.has_method("set_information_text"):
		hud.set_information_text("")

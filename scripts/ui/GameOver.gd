extends Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("attack"):
		retry()

func retry() -> void:
	get_tree().paused = false

	var current_scene := get_tree().current_scene
	if current_scene == null:
		return

	var scene_path: String = current_scene.scene_file_path
	if scene_path == "":
		push_error("Current scene has no scene_file_path. Cannot reload.")
		return

	get_tree().change_scene_to_file(scene_path)

extends Node

@export_group("Pause")
@export var blink_speed: float = 0.35

@export_group("Level Start")
@export var play_startup_sequence: bool = true
@export var get_ready_blinks: int = 3
@export var get_ready_visible_time: float = 0.75
@export var get_ready_gap_time: float = 0.75
@export var venture_forth_time: float = 0.75

var is_paused: bool = false
var blink_timer: float = 0.0
var startup_sequence_running: bool = false

var hud: CanvasLayer = null
var paused_label: Label = null
var get_ready_label: Label = null
var venture_forth_label: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_finish_ready")


func _finish_ready() -> void:
	_find_hud_and_labels()
	_hide_startup_labels()

	if play_startup_sequence:
		start_level_startup_sequence()


func _process(delta: float) -> void:
	if startup_sequence_running:
		return

	if Input.is_action_just_pressed("pause"):
		toggle_pause()

	if not is_paused or paused_label == null:
		return

	blink_timer -= delta

	if blink_timer <= 0.0:
		paused_label.visible = not paused_label.visible
		blink_timer = blink_speed


func start_level_startup_sequence() -> void:
	if startup_sequence_running:
		return

	_find_hud_and_labels()

	startup_sequence_running = true
	is_paused = true
	get_tree().paused = true

	_hide_startup_labels()

	await _play_get_ready_blinks()
	await _show_venture_forth()

	startup_sequence_running = false
	is_paused = false
	get_tree().paused = false

	_hide_startup_labels()


func _play_get_ready_blinks() -> void:
	if get_ready_label == null:
		return

	if venture_forth_label != null:
		venture_forth_label.visible = false

	for i in range(get_ready_blinks):
		get_ready_label.visible = true
		await get_tree().create_timer(get_ready_visible_time, true, false, true).timeout

		get_ready_label.visible = false

		if i < get_ready_blinks - 1:
			await get_tree().create_timer(get_ready_gap_time, true, false, true).timeout


func _show_venture_forth() -> void:
	if get_ready_label != null:
		get_ready_label.visible = false

	if venture_forth_label == null:
		await get_tree().create_timer(venture_forth_time, true, false, true).timeout
		return

	venture_forth_label.visible = true
	await get_tree().create_timer(venture_forth_time, true, false, true).timeout
	venture_forth_label.visible = false


func toggle_pause() -> void:
	if startup_sequence_running:
		return

	_find_hud_and_labels()

	is_paused = not is_paused
	get_tree().paused = is_paused

	blink_timer = blink_speed

	if paused_label != null:
		paused_label.visible = is_paused


func _find_hud_and_labels() -> void:
	hud = _get_hud() as CanvasLayer

	if hud == null:
		push_warning("GameManager could not find HUD in current scene. Startup labels will not show.")
		return

	# Support both your current HUD layout and any future direct-child label layout.
	paused_label = hud.get_node_or_null("VBoxContainer/PausedLabel") as Label
	if paused_label == null:
		paused_label = hud.find_child("PausedLabel", true, false) as Label

	get_ready_label = hud.get_node_or_null("VBoxContainer/GetReady") as Label
	if get_ready_label == null:
		get_ready_label = hud.find_child("GetReady", true, false) as Label

	venture_forth_label = hud.get_node_or_null("VBoxContainer/VentureForth") as Label
	if venture_forth_label == null:
		venture_forth_label = hud.find_child("VentureForth", true, false) as Label


func _hide_startup_labels() -> void:
	if paused_label != null:
		paused_label.visible = false

	if get_ready_label != null:
		get_ready_label.visible = false

	if venture_forth_label != null:
		venture_forth_label.visible = false


func _get_hud() -> Node:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return null

	var found_hud := current_scene.get_node_or_null("HUD")
	if found_hud == null:
		found_hud = current_scene.find_child("HUD", true, false)

	return found_hud

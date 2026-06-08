extends Control

@export_file("*.tscn") var start_scene_path: String = "res://scenes/ui/IntroTextScene.tscn"

@export var title_appear_delay: float = 0.45
@export var title_scale_time: float = 0.45
@export var menu_appear_delay: float = 0.35

@export var bob_speed: float = 2.0
@export var bob_amplitude: float = 10.0
@export var rotation_amount: float = 0.05

@export var selector_padding: Vector2 = Vector2(18, 8)

@onready var background: ColorRect = $Background
@onready var title_root: Control = $TitleRoot
@onready var cyber_label: Label = $TitleRoot/CyberLabel
@onready var knight_label: Label = $TitleRoot/KnightLabel

@onready var menu_root: Control = $MenuRoot
@onready var selector_box: Panel = $MenuRoot/SelectorBox
@onready var start_game_label: Label = $MenuRoot/StartGameLabel
@onready var quit_label: Label = $MenuRoot/QuitLabel

var time_alive: float = 0.0
var title_start_y: float = 0.0

var selected_index: int = 0
var menu_items: Array[Label] = []
var menu_ready: bool = false


func _ready() -> void:
	_setup_layout()
	_setup_visuals()

	menu_items = [
		start_game_label,
		quit_label
	]

	title_start_y = title_root.position.y

	cyber_label.visible = false
	knight_label.visible = false
	menu_root.visible = false
	selector_box.visible = false

	await _play_intro()


func _process(delta: float) -> void:
	time_alive += delta

	if cyber_label.visible or knight_label.visible:
		title_root.position.y = title_start_y + sin(time_alive * bob_speed) * bob_amplitude
		title_root.rotation = sin(time_alive * 2.0) * rotation_amount

	if menu_ready:
		_update_selector_box()


func _unhandled_input(event: InputEvent) -> void:
	if not menu_ready:
		return

	if event.is_action_pressed("ui_up"):
		_change_selection(-1)
		accept_event()
		return

	if event.is_action_pressed("ui_down"):
		_change_selection(1)
		accept_event()
		return

	if event.is_action_pressed("ui_accept"):
		_activate_selected()
		accept_event()
		return

	if event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton

		if joy_event.pressed:
			if joy_event.button_index == JOY_BUTTON_A or joy_event.button_index == JOY_BUTTON_X:
				_activate_selected()
				accept_event()
				return

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton

		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_select_from_mouse(mouse_event.position)
			_activate_selected()
			accept_event()
			return


func _setup_layout() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0

	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.offset_left = 0
	background.offset_top = 0
	background.offset_right = 0
	background.offset_bottom = 0

	var viewport_size := get_viewport_rect().size
	var center_x := viewport_size.x * 0.5

	# Title block
	title_root.anchor_left = 0.0
	title_root.anchor_right = 0.0
	title_root.anchor_top = 0.0
	title_root.anchor_bottom = 0.0
	title_root.size = Vector2(900, 190)
	title_root.position = Vector2(center_x - title_root.size.x * 0.5, 90)
	title_root.pivot_offset = title_root.size * 0.5

	cyber_label.position = Vector2(0, 0)
	cyber_label.size = Vector2(title_root.size.x, 85)

	knight_label.position = Vector2(0, 85)
	knight_label.size = Vector2(title_root.size.x, 85)

	# Menu block
	menu_root.anchor_left = 0.0
	menu_root.anchor_right = 0.0
	menu_root.anchor_top = 0.0
	menu_root.anchor_bottom = 0.0
	menu_root.size = Vector2(420, 160)
	menu_root.position = Vector2(center_x - menu_root.size.x * 0.5, 390)

	start_game_label.position = Vector2(0, 0)
	start_game_label.size = Vector2(menu_root.size.x, 55)

	quit_label.position = Vector2(0, 75)
	quit_label.size = Vector2(menu_root.size.x, 55)


func _setup_visuals() -> void:
	background.color = Color(0.02, 0.02, 0.035, 1.0)

	cyber_label.text = "CYBER"
	knight_label.text = "KNIGHT"

	for label in [cyber_label, knight_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 72)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.modulate.a = 0.0
		label.scale = Vector2(0.55, 0.55)
		label.pivot_offset = label.size * 0.5

	start_game_label.text = "START GAME"
	quit_label.text = "QUIT"

	for label in [start_game_label, quit_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 34)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.modulate.a = 0.0
		label.pivot_offset = label.size * 0.5

	selector_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color.TRANSPARENT
	style.border_color = Color.WHITE
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3

	selector_box.add_theme_stylebox_override("panel", style)


func _play_intro() -> void:
	await _show_title_word(cyber_label)

	await get_tree().create_timer(title_appear_delay).timeout

	await _show_title_word(knight_label)

	await get_tree().create_timer(menu_appear_delay).timeout

	await _show_menu()


func _show_title_word(label: Label) -> void:
	label.visible = true

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "modulate:a", 1.0, title_scale_time)
	tween.tween_property(label, "scale", Vector2.ONE, title_scale_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await tween.finished


func _show_menu() -> void:
	menu_root.visible = true

	var tween := create_tween()
	tween.set_parallel(true)

	for label in menu_items:
		tween.tween_property(label, "modulate:a", 1.0, 0.25)

	await tween.finished

	selector_box.visible = true
	menu_ready = true
	_update_selection_visuals()


func _change_selection(direction: int) -> void:
	selected_index += direction

	if selected_index < 0:
		selected_index = menu_items.size() - 1
	elif selected_index >= menu_items.size():
		selected_index = 0

	_update_selection_visuals()


func _update_selection_visuals() -> void:
	for i in range(menu_items.size()):
		var label := menu_items[i]

		if i == selected_index:
			label.add_theme_color_override("font_color", Color.WHITE)
			label.scale = Vector2(1.08, 1.08)
		else:
			label.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7, 1.0))
			label.scale = Vector2.ONE

	_update_selector_box()


func _update_selector_box() -> void:
	if not selector_box.visible:
		return

	var selected_label := menu_items[selected_index]

	selector_box.global_position = selected_label.global_position - selector_padding
	selector_box.size = selected_label.size + selector_padding * 2.0


func _activate_selected() -> void:
	match selected_index:
		0:
			_start_game()
		1:
			_quit_game()


func _start_game() -> void:
	if start_scene_path.is_empty():
		push_warning("MainMenu has no start_scene_path set.")
		return

	get_tree().change_scene_to_file(start_scene_path)


func _quit_game() -> void:
	get_tree().quit()


func _select_from_mouse(mouse_position: Vector2) -> void:
	for i in range(menu_items.size()):
		var label := menu_items[i]
		var rect := Rect2(label.global_position, label.size)

		if rect.has_point(mouse_position):
			selected_index = i
			_update_selection_visuals()
			return

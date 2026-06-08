extends Control

@export_file("*.tscn") var next_scene_path: String = "res://scenes/ui/MainMenu.tscn"

@export var word_fade_time: float = 0.25
@export var word_delay: float = 0.08
@export var page_complete_prompt_delay: float = 0.2

@export_multiline var page_1: String = ""
@export_multiline var page_2: String = ""

@onready var text_box: RichTextLabel = $CenterContainer/TextBox
@onready var prompt_label: Label = $PromptLabel

var _pages: Array[String] = []
var _page_index: int = 0
var _is_revealing: bool = false
var _page_finished: bool = false
var _skip_requested: bool = false


func _ready() -> void:
	_pages = [
		page_1,
		page_2
	]

	prompt_label.visible = false
	text_box.text = ""

	_show_current_page()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("text_advance"):
		_advance_or_skip()
		return

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_advance_or_skip()
			return

	if event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		if joy_event.pressed:
			if joy_event.button_index == JOY_BUTTON_A or joy_event.button_index == JOY_BUTTON_X:
				_advance_or_skip()
				return


func _advance_or_skip() -> void:
	if _is_revealing:
		_skip_requested = true
		return

	if _page_finished:
		_page_index += 1

		if _page_index >= _pages.size():
			_go_to_next_scene()
		else:
			_show_current_page()


func _show_current_page() -> void:
	_is_revealing = true
	_page_finished = false
	_skip_requested = false
	prompt_label.visible = false
	text_box.text = ""

	await _reveal_words(_pages[_page_index])

	_is_revealing = false
	_page_finished = true

	await get_tree().create_timer(page_complete_prompt_delay).timeout
	prompt_label.visible = true


func _reveal_words(page_text: String) -> void:
	var tokens := _tokenize_text(page_text)
	var revealed_tokens: Array[String] = []

	for token in tokens:
		if _skip_requested:
			text_box.text = page_text.replace("\n", "\n")
			return

		# Keep line breaks instant; only fade words.
		if token == "\n":
			revealed_tokens.append("\n")
			text_box.text = "".join(revealed_tokens)
			continue

		if token == " ":
			revealed_tokens.append(" ")
			text_box.text = "".join(revealed_tokens)
			continue

		revealed_tokens.append(_word_with_alpha(token, 0.0))
		text_box.text = "".join(revealed_tokens)

		var token_index := revealed_tokens.size() - 1
		await _fade_word(revealed_tokens, token_index, token)

		if word_delay > 0.0:
			await get_tree().create_timer(word_delay).timeout
			
func _fade_word(revealed_words: Array[String], word_index: int, raw_word: String) -> void:
	var elapsed := 0.0

	while elapsed < word_fade_time:
		if _skip_requested:
			return

		elapsed += get_process_delta_time()
		var t := clampf(elapsed / word_fade_time, 0.0, 1.0)

		revealed_words[word_index] = _word_with_alpha(raw_word, t)
		text_box.text = " ".join(revealed_words)

		await get_tree().process_frame

	revealed_words[word_index] = _word_with_alpha(raw_word, 1.0)
	text_box.text = " ".join(revealed_words)


func _word_with_alpha(word: String, alpha: float) -> String:
	var alpha_hex := "%02x" % int(clampf(alpha, 0.0, 1.0) * 255.0)
	return "[color=#ffffff%s]%s[/color]" % [alpha_hex, word]


func _go_to_next_scene() -> void:
	if next_scene_path.is_empty():
		push_warning("IntroTextScene has no next_scene_path set.")
		return

	get_tree().change_scene_to_file(next_scene_path)


func _process(_delta: float) -> void:
	if prompt_label.visible:
		var pulse := 0.55 + sin(Time.get_ticks_msec() / 250.0) * 0.45
		prompt_label.modulate.a = pulse
		
func _tokenize_text(text: String) -> Array[String]:
	var tokens: Array[String] = []
	var current_word := ""

	for i in range(text.length()):
		var character := text[i]

		if character == " ":
			if current_word != "":
				tokens.append(current_word)
				current_word = ""
			tokens.append(" ")
		elif character == "\n":
			if current_word != "":
				tokens.append(current_word)
				current_word = ""
			tokens.append("\n")
		else:
			current_word += character

	if current_word != "":
		tokens.append(current_word)

	return tokens

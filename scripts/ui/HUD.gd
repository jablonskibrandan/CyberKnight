extends CanvasLayer

@export var enable_retro_shader_overlay: bool = false
@export var show_fps_counter: bool = true

@export_group("Fallback Pause / Level Start")
@export var manage_pause_when_no_game_manager: bool = true
@export var play_startup_sequence_when_no_game_manager: bool = true
@export var blink_speed: float = 0.35
@export var get_ready_blinks: int = 3
@export var get_ready_visible_time: float = 0.75
@export var get_ready_gap_time: float = 0.75
@export var venture_forth_time: float = 0.75

@export_group("Health / Mana UI")
@export var use_heart_health_display: bool = true
@export var heart_texture: Texture2D
@export var heart_size: Vector2 = Vector2(28, 28)
@export var use_mana_bar_display: bool = true
@export var mana_bar_size: Vector2 = Vector2(180, 18)
@export_group("Potion UI")
@export var use_potion_icon_display: bool = true
@export var health_potion_texture: Texture2D
@export var health_potion_icon_size: Vector2 = Vector2(24, 24)
@export var health_potion_icon_spacing: int = 2
@export_group("Charge UI")
@export var use_charge_meter_display: bool = true
@export var charge_meter_size: Vector2 = Vector2(144, 48)
@export var charge_meter_0_texture: Texture2D
@export var charge_meter_1_texture: Texture2D
@export var charge_meter_2_texture: Texture2D
@export var charge_meter_3_texture: Texture2D
@export var charge_meter_4_texture: Texture2D
@export_group("Overdrive UI")
@export var use_overdrive_segment_display: bool = true
@export var overdrive_empty_texture: Texture2D
@export var overdrive_filled_texture: Texture2D
@export var overdrive_segment_size: Vector2 = Vector2(16, 28)
@export var overdrive_segment_spacing: int = 2

var health_label: Label
var mana_label: Label
var health_hearts_container: HBoxContainer
var mana_bar: ProgressBar
var spell_label: Label
var information_label: Label
var arcane_charge_label: Label
var charge_meter_display: TextureRect
var health_potion_label: Label
var health_potions_container: HBoxContainer
var overdrive_label: Label
var overdrive_bar: HBoxContainer
var currency_label: Label
var retro_shader_overlay: ColorRect
var fps_label: Label
var paused_label: Label
var get_ready_label: Label
var venture_forth_label: Label

var _fallback_pause_active: bool = false
var _fallback_blink_timer: float = 0.0
var _startup_sequence_running: bool = false
var _has_external_game_manager: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_has_external_game_manager = _find_game_manager() != null

	_ensure_label_refs()
	_setup_health_and_mana_widgets()
	_setup_charge_meter_widget()
	_setup_health_potion_widgets()
	_setup_overdrive_widgets()
	if enable_retro_shader_overlay:
		_setup_visible_retro_shader_overlay()
	_setup_fps_label()
	set_health(3, 3)
	set_mana(100, 100)
	set_arcane_charge(0, 4)
	set_overdrive(0, 8)
	set_health_potions(3, 3)
	set_currency(CurrencyWallet.get_gems())
	_hide_level_start_labels()

	if not _has_external_game_manager and play_startup_sequence_when_no_game_manager:
		call_deferred("_run_fallback_level_start_sequence")


func _process(delta: float) -> void:
	if show_fps_counter and fps_label != null:
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

	if not _has_external_game_manager and manage_pause_when_no_game_manager:
		_handle_fallback_pause(delta)


func _handle_fallback_pause(delta: float) -> void:
	if _find_game_manager() != null:
		_has_external_game_manager = true
		return

	if _startup_sequence_running:
		return

	if Input.is_action_just_pressed("pause"):
		_toggle_fallback_pause()

	if not _fallback_pause_active or paused_label == null:
		return

	_fallback_blink_timer -= delta
	if _fallback_blink_timer <= 0.0:
		paused_label.visible = not paused_label.visible
		_fallback_blink_timer = blink_speed


func _toggle_fallback_pause() -> void:
	_fallback_pause_active = not _fallback_pause_active
	get_tree().paused = _fallback_pause_active
	_fallback_blink_timer = blink_speed

	if paused_label != null:
		paused_label.visible = _fallback_pause_active


func _run_fallback_level_start_sequence() -> void:
	if _find_game_manager() != null:
		_has_external_game_manager = true
		return

	if _startup_sequence_running:
		return

	_startup_sequence_running = true
	_fallback_pause_active = true
	get_tree().paused = true

	_hide_level_start_labels()

	if get_ready_label != null:
		for i in range(get_ready_blinks):
			get_ready_label.visible = true
			await get_tree().create_timer(get_ready_visible_time, true, false, true).timeout
			get_ready_label.visible = false

			if i < get_ready_blinks - 1:
				await get_tree().create_timer(get_ready_gap_time, true, false, true).timeout

	if venture_forth_label != null:
		venture_forth_label.visible = true
		await get_tree().create_timer(venture_forth_time, true, false, true).timeout
		venture_forth_label.visible = false
	else:
		await get_tree().create_timer(venture_forth_time, true, false, true).timeout

	_startup_sequence_running = false
	_fallback_pause_active = false
	get_tree().paused = false
	_hide_level_start_labels()


func _ensure_label_refs() -> void:
	if health_label == null:
		health_label = get_node_or_null("MarginContainer/VBoxContainer/HealthLabel")
	if mana_label == null:
		mana_label = get_node_or_null("MarginContainer/VBoxContainer/ManaLabel")
	if health_hearts_container == null:
		health_hearts_container = find_child("HealthHeartsContainer", true, false) as HBoxContainer
	if mana_bar == null:
		mana_bar = find_child("ManaBar", true, false) as ProgressBar
	if spell_label == null:
		spell_label = get_node_or_null("MarginContainer/VBoxContainer/SpellLabel")
	if arcane_charge_label == null:
		arcane_charge_label = get_node_or_null("MarginContainer/VBoxContainer/ArcaneChargeLabel")
		if arcane_charge_label == null:
			arcane_charge_label = Label.new()
			arcane_charge_label.name = "ArcaneChargeLabel"
			arcane_charge_label.text = "Charge"
			var container := get_node_or_null("MarginContainer/VBoxContainer")
			if container != null:
				container.add_child(arcane_charge_label)
	if charge_meter_display == null:
		charge_meter_display = find_child("ChargeMeterDisplay", true, false) as TextureRect
	if overdrive_label == null:
		overdrive_label = get_node_or_null("MarginContainer/VBoxContainer/OverdriveLabel")
		if overdrive_label == null:
			overdrive_label = Label.new()
			overdrive_label.name = "OverdriveLabel"
			overdrive_label.text = "OVERDRIVE"
			var container := get_node_or_null("MarginContainer/VBoxContainer")
			if container != null:
				container.add_child(overdrive_label)
	if overdrive_bar == null:
		overdrive_bar = find_child("OverdriveBar", true, false) as HBoxContainer

	if health_potion_label == null:
		health_potion_label = get_node_or_null("MarginContainer/VBoxContainer/HealthPotionLabel")
		if health_potion_label == null:
			health_potion_label = Label.new()
			health_potion_label.name = "HealthPotionLabel"
			health_potion_label.text = "Potions: 3 / 3"
			var container := get_node_or_null("MarginContainer/VBoxContainer")
			if container != null:
				container.add_child(health_potion_label)
	if health_potions_container == null:
		health_potions_container = find_child("HealthPotionsContainer", true, false) as HBoxContainer

	if currency_label == null:
		currency_label = get_node_or_null("MarginContainer/VBoxContainer/HBoxContainer/CurrencyLabel")
		if currency_label == null:
			currency_label = Label.new()
			currency_label.name = "CurrencyLabel"
			currency_label.text = "X 0"
			var container := get_node_or_null("MarginContainer/VBoxContainer")
			if container != null:
				container.add_child(currency_label)
	if information_label == null:
		information_label = get_node_or_null("InformationLabel")

	if paused_label == null:
		paused_label = find_child("PausedLabel", true, false) as Label
	if get_ready_label == null:
		get_ready_label = find_child("GetReady", true, false) as Label
	if venture_forth_label == null:
		venture_forth_label = find_child("VentureForth", true, false) as Label


func _setup_health_and_mana_widgets() -> void:
	var container := get_node_or_null("MarginContainer/VBoxContainer") as VBoxContainer
	if container == null:
		return

	if use_heart_health_display:
		if health_hearts_container == null:
			health_hearts_container = HBoxContainer.new()
			health_hearts_container.name = "HealthHeartsContainer"
			health_hearts_container.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

			var insert_index := 0
			if health_label != null:
				insert_index = health_label.get_index()
			container.add_child(health_hearts_container)
			container.move_child(health_hearts_container, insert_index)

		if health_label != null:
			health_label.visible = false

	if use_mana_bar_display:
		if mana_bar == null:
			mana_bar = ProgressBar.new()
			mana_bar.name = "ManaBar"

			var insert_index := container.get_child_count()
			if mana_label != null:
				insert_index = mana_label.get_index()
			container.add_child(mana_bar)
			container.move_child(mana_bar, insert_index)

		if mana_label != null:
			mana_label.visible = false

		_configure_mana_bar()


func _configure_mana_bar() -> void:
	if mana_bar == null:
		return

	mana_bar.show_percentage = false
	mana_bar.min_value = 0.0
	mana_bar.max_value = 100.0
	mana_bar.value = clampf(float(mana_bar.value), 0.0, 100.0)
	mana_bar.custom_minimum_size = mana_bar_size
	mana_bar.size = mana_bar_size
	mana_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mana_bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var background_style := StyleBoxFlat.new()
	background_style.bg_color = Color(0.015, 0.02, 0.08, 0.92)
	background_style.border_color = Color(0.55, 0.85, 1.0, 1.0)
	background_style.border_width_left = 2
	background_style.border_width_right = 2
	background_style.border_width_top = 2
	background_style.border_width_bottom = 2
	background_style.corner_radius_top_left = 2
	background_style.corner_radius_top_right = 2
	background_style.corner_radius_bottom_left = 2
	background_style.corner_radius_bottom_right = 2

	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.05, 0.38, 1.0, 1.0)
	fill_style.corner_radius_top_left = 1
	fill_style.corner_radius_top_right = 1
	fill_style.corner_radius_bottom_left = 1
	fill_style.corner_radius_bottom_right = 1

	mana_bar.add_theme_stylebox_override("background", background_style)
	mana_bar.add_theme_stylebox_override("fill", fill_style)


func _rebuild_hearts(current: int, max_health: int) -> void:
	if health_hearts_container == null or heart_texture == null:
		return

	for child in health_hearts_container.get_children():
		child.queue_free()

	for i in range(max_health):
		var heart := TextureRect.new()
		heart.name = "Heart%d" % i
		heart.texture = heart_texture
		heart.custom_minimum_size = heart_size
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		heart.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

		if i < current:
			heart.modulate = Color.WHITE
		else:
			heart.modulate = Color(0.18, 0.18, 0.18, 0.55)

		health_hearts_container.add_child(heart)


func _setup_charge_meter_widget() -> void:
	var container := get_node_or_null("MarginContainer/VBoxContainer") as VBoxContainer
	if container == null:
		return

	if charge_meter_0_texture == null:
		charge_meter_0_texture = load("res://assets/sprites/ui/charge_meter_0.png") as Texture2D
	if charge_meter_1_texture == null:
		charge_meter_1_texture = load("res://assets/sprites/ui/charge_meter_1.png") as Texture2D
	if charge_meter_2_texture == null:
		charge_meter_2_texture = load("res://assets/sprites/ui/charge_meter_2.png") as Texture2D
	if charge_meter_3_texture == null:
		charge_meter_3_texture = load("res://assets/sprites/ui/charge_meter_3.png") as Texture2D
	if charge_meter_4_texture == null:
		charge_meter_4_texture = load("res://assets/sprites/ui/charge_meter_4.png") as Texture2D

	if not use_charge_meter_display:
		if arcane_charge_label != null:
			arcane_charge_label.visible = true
		return

	if charge_meter_display == null:
		charge_meter_display = TextureRect.new()
		charge_meter_display.name = "ChargeMeterDisplay"
		charge_meter_display.custom_minimum_size = charge_meter_size
		charge_meter_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		charge_meter_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		charge_meter_display.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		charge_meter_display.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var insert_index := container.get_child_count()
		if arcane_charge_label != null:
			insert_index = arcane_charge_label.get_index() + 1
		container.add_child(charge_meter_display)
		container.move_child(charge_meter_display, insert_index)
	else:
		charge_meter_display.custom_minimum_size = charge_meter_size
		charge_meter_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		charge_meter_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		charge_meter_display.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		charge_meter_display.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	if arcane_charge_label != null:
		arcane_charge_label.text = "CHARGE"
		arcane_charge_label.visible = false


func _get_charge_meter_texture(level: int) -> Texture2D:
	match clampi(level, 0, 4):
		0:
			return charge_meter_0_texture
		1:
			return charge_meter_1_texture
		2:
			return charge_meter_2_texture
		3:
			return charge_meter_3_texture
		_:
			return charge_meter_4_texture


func _setup_health_potion_widgets() -> void:
	var container := get_node_or_null("MarginContainer/VBoxContainer") as VBoxContainer
	if container == null:
		return

	if health_potion_texture == null:
		health_potion_texture = load("res://assets/sprites/ui/health_potion_red.png") as Texture2D

	if not use_potion_icon_display:
		if health_potion_label != null:
			health_potion_label.visible = true
		return

	if health_potions_container == null:
		health_potions_container = HBoxContainer.new()
		health_potions_container.name = "HealthPotionsContainer"
		health_potions_container.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		health_potions_container.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		health_potions_container.add_theme_constant_override("separation", health_potion_icon_spacing)

		var insert_index := container.get_child_count()
		if health_potion_label != null:
			insert_index = health_potion_label.get_index() + 1

		container.add_child(health_potions_container)
		container.move_child(health_potions_container, insert_index)
	else:
		health_potions_container.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		health_potions_container.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		health_potions_container.add_theme_constant_override("separation", health_potion_icon_spacing)

	if health_potion_label != null:
		health_potion_label.visible = false


func _rebuild_health_potions(current: int, max_potions: int) -> void:
	if health_potions_container == null:
		return

	if health_potion_texture == null:
		health_potion_texture = load("res://assets/sprites/ui/health_potion_red.png") as Texture2D

	for child in health_potions_container.get_children():
		child.queue_free()

	var safe_max := maxi(max_potions, 0)
	var clamped_current := clampi(current, 0, safe_max)

	for i in range(safe_max):
		var icon := TextureRect.new()
		icon.name = "HealthPotion%d" % i
		icon.texture = health_potion_texture
		icon.custom_minimum_size = health_potion_icon_size
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

		if i < clamped_current:
			icon.modulate = Color.WHITE
		else:
			icon.modulate = Color(0.18, 0.18, 0.18, 0.38)

		health_potions_container.add_child(icon)


func _setup_overdrive_widgets() -> void:
	var container := get_node_or_null("MarginContainer/VBoxContainer") as VBoxContainer
	if container == null:
		return

	if overdrive_empty_texture == null:
		overdrive_empty_texture = load("res://assets/sprites/ui/overdrive_empty_segment.png") as Texture2D

	if overdrive_filled_texture == null:
		overdrive_filled_texture = load("res://assets/sprites/ui/overdrive_filled_segment.png") as Texture2D

	if not use_overdrive_segment_display:
		return

	if overdrive_label != null:
		overdrive_label.text = "OVERDRIVE"

	if overdrive_bar == null:
		overdrive_bar = HBoxContainer.new()
		overdrive_bar.name = "OverdriveBar"
		overdrive_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		overdrive_bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		overdrive_bar.add_theme_constant_override("separation", overdrive_segment_spacing)

		var insert_index := container.get_child_count()
		if overdrive_label != null:
			insert_index = overdrive_label.get_index() + 1

		container.add_child(overdrive_bar)
		container.move_child(overdrive_bar, insert_index)
	else:
		overdrive_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		overdrive_bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		overdrive_bar.add_theme_constant_override("separation", overdrive_segment_spacing)


func _rebuild_overdrive_bar(current: int, max_charge: int) -> void:
	if overdrive_bar == null:
		return

	if overdrive_empty_texture == null:
		overdrive_empty_texture = load("res://assets/sprites/ui/overdrive_empty_segment.png") as Texture2D

	if overdrive_filled_texture == null:
		overdrive_filled_texture = load("res://assets/sprites/ui/overdrive_filled_segment.png") as Texture2D

	for child in overdrive_bar.get_children():
		child.queue_free()

	var safe_max := maxi(max_charge, 1)
	var clamped_current := clampi(current, 0, safe_max)

	for i in range(safe_max):
		var segment := TextureRect.new()
		segment.name = "OverdriveSegment%d" % i
		segment.texture = overdrive_filled_texture if i < clamped_current else overdrive_empty_texture
		segment.custom_minimum_size = overdrive_segment_size
		segment.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		segment.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		segment.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		segment.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		overdrive_bar.add_child(segment)


func _setup_fps_label() -> void:
	if not show_fps_counter:
		return
	if fps_label != null:
		return
	fps_label = get_node_or_null("FPSLabel") as Label
	if fps_label == null:
		fps_label = Label.new()
		fps_label.name = "FPSLabel"
		fps_label.position = Vector2(16, 112)
		fps_label.text = "FPS: 0"
		add_child(fps_label)


func _setup_visible_retro_shader_overlay() -> void:
	if retro_shader_overlay != null:
		return

	retro_shader_overlay = ColorRect.new()
	retro_shader_overlay.name = "RetroShaderOverlay"
	retro_shader_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	retro_shader_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	retro_shader_overlay.offset_left = 0.0
	retro_shader_overlay.offset_top = 0.0
	retro_shader_overlay.offset_right = 0.0
	retro_shader_overlay.offset_bottom = 0.0
	retro_shader_overlay.z_index = 1000

	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float color_depth : hint_range(2.0, 32.0) = 8.0;
uniform float scanline_strength : hint_range(0.0, 0.5) = 0.12;
uniform float tint_strength : hint_range(0.0, 0.5) = 0.08;

void fragment() {
	vec4 c = texture(screen_texture, SCREEN_UV);

	c.rgb = floor(c.rgb * color_depth) / color_depth;

	float scan = step(0.5, fract(SCREEN_UV.y * 240.0));
	c.rgb -= scan * scanline_strength;

	c.rgb += vec3(0.04, 0.015, 0.0) * tint_strength;

	COLOR = vec4(c.rgb, 1.0);
}
"""

	var material := ShaderMaterial.new()
	material.shader = shader
	retro_shader_overlay.material = material

	add_child(retro_shader_overlay)


func set_health(current: int, max_health: int) -> void:
	_ensure_label_refs()
	_setup_health_and_mana_widgets()

	if use_heart_health_display and health_hearts_container != null:
		_rebuild_hearts(current, max_health)
		return

	if health_label == null:
		push_error("HUD could not find MarginContainer/VBoxContainer/HealthLabel")
		return
	health_label.visible = true
	health_label.text = "Health: %s / %s" % [current, max_health]


func set_mana(current: float, max_mana: float) -> void:
	_ensure_label_refs()
	_setup_health_and_mana_widgets()

	if use_mana_bar_display and mana_bar != null:
		mana_bar.max_value = maxf(max_mana, 1.0)
		mana_bar.value = clampf(current, 0.0, maxf(max_mana, 1.0))
		return

	if mana_label == null:
		push_error("HUD could not find MarginContainer/VBoxContainer/ManaLabel")
		return
	mana_label.visible = true
	mana_label.text = "Mana: %d / %d" % [roundi(current), roundi(max_mana)]


func set_arcane_charge(current: int, max_charge: int) -> void:
	_ensure_label_refs()
	_setup_charge_meter_widget()

	var safe_max := maxi(max_charge, 1)
	var clamped_current := clampi(current, 0, safe_max)
	var meter_level := 0

	if safe_max >= 4:
		meter_level = clampi(clamped_current, 0, 4)
	else:
		meter_level = int(round((float(clamped_current) / float(safe_max)) * 4.0))
		meter_level = clampi(meter_level, 0, 4)

	if use_charge_meter_display and charge_meter_display != null:
		charge_meter_display.texture = _get_charge_meter_texture(meter_level)
		charge_meter_display.visible = true
		return

	if arcane_charge_label == null:
		return

	var pips := ""
	for i in range(safe_max):
		pips += "◆" if i < clamped_current else "◇"

	arcane_charge_label.visible = true
	arcane_charge_label.text = "Charge: %s" % pips


func set_overdrive(current: int, max_charge: int) -> void:
	_ensure_label_refs()
	_setup_overdrive_widgets()

	if use_overdrive_segment_display and overdrive_bar != null:
		_rebuild_overdrive_bar(current, max_charge)

	if overdrive_label == null:
		return

	var ready := max_charge > 0 and current >= max_charge
	overdrive_label.text = "OVERDRIVE READY" if ready else "OVERDRIVE"
	overdrive_label.self_modulate = Color(0.35, 1.0, 1.0, 1.0) if ready else Color.WHITE


func pulse_overdrive() -> void:
	_ensure_label_refs()
	_setup_overdrive_widgets()

	if overdrive_label != null:
		overdrive_label.self_modulate = Color(0.35, 1.0, 1.0, 1.0)

	if overdrive_bar != null:
		overdrive_bar.modulate = Color(0.35, 1.0, 1.0, 1.0)

	await get_tree().create_timer(0.10, true, false, true).timeout

	if overdrive_label != null:
		overdrive_label.self_modulate = Color.WHITE

	if overdrive_bar != null:
		overdrive_bar.modulate = Color.WHITE


func set_health_potions(current: int, max_potions: int) -> void:
	_ensure_label_refs()
	_setup_health_potion_widgets()

	if use_potion_icon_display and health_potions_container != null:
		_rebuild_health_potions(current, max_potions)
		return

	if health_potion_label == null:
		return

	var pips := ""
	for i in range(max_potions):
		pips += "◆" if i < current else "◇"

	health_potion_label.visible = true
	health_potion_label.text = "Potions: %s" % pips


func pulse_arcane_charge() -> void:
	_ensure_label_refs()
	if use_charge_meter_display and charge_meter_display != null:
		charge_meter_display.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
		charge_meter_display.scale = Vector2(1.08, 1.08)
		await get_tree().create_timer(0.08, true, false, true).timeout
		if charge_meter_display != null:
			charge_meter_display.self_modulate = Color.WHITE
			charge_meter_display.scale = Vector2.ONE
		return

	if arcane_charge_label == null:
		return

	arcane_charge_label.self_modulate = Color(1.0, 0.85, 0.25, 1.0)
	await get_tree().create_timer(0.08, true, false, true).timeout
	if arcane_charge_label != null:
		arcane_charge_label.self_modulate = Color(1, 1, 1, 1)


func set_information_text(information: String) -> void:
	_ensure_label_refs()
	if information_label == null:
		push_error("HUD could not find InformationLabel")
		return
	information_label.text = information


func set_current_spell_text(spell: String) -> void:
	_ensure_label_refs()
	if spell_label == null:
		push_error("HUD could not find MarginContainer/VBoxContainer/SpellLabel")
		return
	spell_label.text = spell


func clear_information() -> void:
	if information_label != null:
		information_label.text = ""


func set_currency(amount: int) -> void:
	_ensure_label_refs()
	if currency_label == null:
		return
	currency_label.text = "X %d" % amount


func pulse_currency() -> void:
	_ensure_label_refs()
	if currency_label == null:
		return
	currency_label.self_modulate = Color(0.15, 0.95, 1.0, 1.0)
	await get_tree().create_timer(0.08, true, false, true).timeout
	if currency_label != null:
		currency_label.self_modulate = Color.WHITE


func _hide_level_start_labels() -> void:
	_ensure_label_refs()

	if paused_label != null:
		paused_label.visible = false
	if get_ready_label != null:
		get_ready_label.visible = false
	if venture_forth_label != null:
		venture_forth_label.visible = false


func _find_game_manager() -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null

	var manager := scene.get_node_or_null("GameManager")
	if manager != null:
		return manager

	return scene.find_child("GameManager", true, false)

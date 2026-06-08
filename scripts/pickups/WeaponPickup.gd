extends Area2D
class_name WeaponPickup

@export var weapon_id: String = "arcana_shot"
@export var display_name: String = "Arcana Shot"
@export var combine_tag: String = "arcane"

@export_group("Drop Motion")
@export var drop_gravity: float = 900.0
@export var max_fall_speed: float = 520.0
@export var ground_probe_distance: float = 18.0
@export var ground_mask: int = 1
@export var bob_amplitude: float = 4.0
@export var bob_speed: float = 4.0

@export_group("Pickup Feedback")
@export var pickup_range: float = 72.0
@export var show_name_label: bool = true

var start_y: float = 0.0
var time_alive: float = 0.0
var is_falling: bool = true
var player_in_range: bool = false
var fall_velocity: float = 0.0

@onready var label: Label = get_node_or_null("Label") as Label
@onready var icon: Polygon2D = get_node_or_null("Icon") as Polygon2D
@onready var glow: Polygon2D = get_node_or_null("Glow") as Polygon2D
@onready var outline: Polygon2D = get_node_or_null("Outline") as Polygon2D

func _ready() -> void:
	add_to_group("weapon_pickups")

	# Player is on collision layer 2 in this project.
	collision_layer = 0
	collision_mask = 2
	set_deferred("monitoring", true)
	set_deferred("monitorable", true)

	start_y = position.y
	_refresh_visuals()

func _physics_process(delta: float) -> void:
	time_alive += delta

	if is_falling:
		_update_falling(delta)
	else:
		position.y = start_y + sin(time_alive * bob_speed) * bob_amplitude
		rotation = sin(time_alive * 2.0) * 0.05

	_update_pickup_range_feedback()

func _update_falling(delta: float) -> void:
	var hit := _probe_ground()

	if not hit.is_empty() and fall_velocity >= 0.0:
		var hit_position := hit["position"] as Vector2
		global_position.y = hit_position.y - ground_probe_distance
		start_y = position.y
		fall_velocity = 0.0
		is_falling = false
		return

	fall_velocity = minf(fall_velocity + drop_gravity * delta, max_fall_speed)
	global_position.y += fall_velocity * delta

func _probe_ground() -> Dictionary:
	var space_state := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		global_position,
		global_position + Vector2.DOWN * ground_probe_distance
	)
	query.collision_mask = ground_mask
	query.exclude = [get_rid()]
	return space_state.intersect_ray(query)

func _update_pickup_range_feedback() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		player_in_range = false
	else:
		player_in_range = global_position.distance_to(player.global_position) <= pickup_range

	if outline != null:
		outline.visible = player_in_range

	if label != null:
		label.visible = show_name_label and player_in_range

func configure(new_weapon_id: String, new_display_name: String = "", new_combine_tag: String = "") -> void:
	weapon_id = new_weapon_id
	display_name = new_display_name if new_display_name != "" else _display_name_for_weapon(new_weapon_id)
	combine_tag = new_combine_tag if new_combine_tag != "" else _combine_tag_for_weapon(new_weapon_id)
	_refresh_visuals()

func set_drop_impulse(upward_speed: float = 0.0) -> void:
	# Negative velocity gives the pickup a tiny pop before falling.
	fall_velocity = -absf(upward_speed)
	is_falling = true

func _refresh_visuals() -> void:
	var weapon_color: Color = _color_for_weapon(weapon_id)

	if label != null:
		label.text = display_name
		label.visible = false

	if icon != null:
		icon.color = weapon_color

	if glow != null:
		glow.color = Color(weapon_color.r, weapon_color.g, weapon_color.b, 0.28)

	if outline != null:
		outline.color = Color(1.0, 1.0, 1.0, 0.85)
		outline.visible = false

	z_index = 500

func _color_for_weapon(id: String) -> Color:
	id = WeaponDatabase.normalize_weapon_id(id)
	if id.contains("fire") or id.contains("plasma") or id.contains("steam") or id.contains("wisp"):
		return Color(1.0, 0.28, 0.08, 1.0)
	if id.contains("ice") or id.contains("crystal"):
		return Color(0.35, 0.85, 1.0, 1.0)
	if id.contains("lightning") or id.contains("magnetic") or id.contains("rail"):
		return Color(1.0, 0.92, 0.22, 1.0)
	if id.contains("black_hole"):
		return Color(0.75, 0.25, 1.0, 1.0)
	return Color(0.95, 0.70, 0.18, 1.0)

func _display_name_for_weapon(id: String) -> String:
	return WeaponDatabase.get_display_name(id)

func _combine_tag_for_weapon(id: String) -> String:
	return WeaponDatabase.get_combine_tag(id)

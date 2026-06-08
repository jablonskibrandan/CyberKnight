extends BaseEnemy
class_name PortalWarden

@export_group("Portal Lock")
@export var portal_warden_group: String = "portal_wardens_area_1"
@export var overdrive_reward_on_death: int = 2

@export_group("Anchor Behavior")
@export var anchor_search_range: float = 280.0
@export var orbit_radius: float = 56.0
@export var orbit_speed: float = 2.0
@export var swing_charge_speed: float = 240.0
@export var vulnerable_after_swing_time: float = 1.0

@export_group("Anti-Bunching")
@export var use_placed_position_as_home: bool = true
@export var home_return_speed: float = 120.0
@export var personal_spacing: float = 52.0
@export var separation_strength: float = 180.0
@export var random_orbit_offset_range: float = 32.0

var anchor: Node2D = null
var orbit_angle: float = 0.0
var vulnerable_left: float = 0.0
var home_position: Vector2 = Vector2.ZERO
var personal_orbit_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	can_be_tether_pulled = false

	home_position = global_position
	orbit_angle = randf() * TAU
	personal_orbit_offset = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(0.0, random_orbit_offset_range)

	if not portal_warden_group.is_empty():
		add_to_group(portal_warden_group)

	add_to_group("portal_wardens")

	super._ready()
	anchor = _find_nearest_anchor()

func _physics_process(delta: float) -> void:
	vulnerable_left = maxf(vulnerable_left - delta, 0.0)

	var target_position: Vector2 = _get_orbit_target(delta)
	target_position += _get_separation_offset()

	global_position = global_position.move_toward(target_position, home_return_speed * delta)

	if player != null and player.get("external_movement_locked") == true:
		vulnerable_left = vulnerable_after_swing_time
		var charge_target: Vector2 = player.global_position + _get_separation_offset()
		global_position = global_position.move_toward(charge_target, swing_charge_speed * delta)

	face_player()

func _get_orbit_target(delta: float) -> Vector2:
	orbit_angle += orbit_speed * delta

	var orbit_center: Vector2 = home_position

	if not use_placed_position_as_home and anchor != null:
		orbit_center = anchor.global_position

	var orbit_offset: Vector2 = Vector2.RIGHT.rotated(orbit_angle) * orbit_radius
	return orbit_center + orbit_offset + personal_orbit_offset

func _get_separation_offset() -> Vector2:
	var separation: Vector2 = Vector2.ZERO

	for body in get_tree().get_nodes_in_group("portal_wardens"):
		var other := body as Node2D

		if other == null or other == self:
			continue

		var away: Vector2 = global_position - other.global_position
		var distance: float = away.length()

		if distance <= 0.01:
			away = Vector2.RIGHT.rotated(randf() * TAU)
			distance = 1.0

		if distance < personal_spacing:
			var strength: float = 1.0 - (distance / personal_spacing)
			separation += away.normalized() * strength * separation_strength

	return separation

func can_take_hit_from(_attacker_position: Vector2) -> bool:
	if vulnerable_left > 0.0:
		return true

	if player != null and (player.get("is_spin_attacking") == true or player.get("external_movement_locked") == true):
		return true

	return false

func _find_nearest_anchor() -> Node2D:
	var best: Node2D = null
	var best_distance: float = anchor_search_range

	for body in get_tree().get_nodes_in_group("grapple_points"):
		var point: Node2D = body as Node2D

		if point == null:
			continue

		var distance: float = global_position.distance_to(point.global_position)

		if distance < best_distance:
			best_distance = distance
			best = point

	return best


func _on_health_died() -> void:
	super._on_health_died()

	if overdrive_reward_on_death <= 0:
		return

	var player_node := get_tree().get_first_node_in_group("player")
	if player_node != null and player_node.has_method("add_overdrive_charge"):
		player_node.add_overdrive_charge(overdrive_reward_on_death)

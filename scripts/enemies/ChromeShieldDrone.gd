extends BaseEnemy
class_name ChromeShieldDrone

@export_group("Movement")
@export var aggro_range: float = 520.0
@export var follow_speed: float = 105.0
@export var hover_height: float = 80.0
@export var orbit_radius: float = 70.0

@export_group("Shield")
@export var shield_radius: float = 95.0
@export var shielded_group: StringName = "shielded_by_drone"
@export var shield_refresh_interval: float = 0.18

var _refresh_left: float = 0.0
var _shielded: Array[Node] = []
var _ring: Line2D

func _ready() -> void:
	super._ready()
	_create_ring()

func _physics_process(delta: float) -> void:
	_find_references()
	_update_movement(delta)
	_update_shield(delta)
	move_and_slide()
	face_player()

func _update_movement(delta: float) -> void:
	if player == null or get_distance_to_player() > aggro_range:
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
		return
	var target := player.global_position + Vector2(-get_horizontal_direction_to_player() * orbit_radius, -hover_height)
	velocity = velocity.move_toward((target - global_position).limit_length(follow_speed), 700.0 * delta)

func _update_shield(delta: float) -> void:
	_refresh_left -= delta
	if _refresh_left > 0.0:
		return
	_refresh_left = shield_refresh_interval

	for enemy in _shielded:
		if is_instance_valid(enemy):
			enemy.remove_from_group(shielded_group)
	_shielded.clear()

	for enemy in get_tree().get_nodes_in_group("tether_enemies"):
		if enemy == self or not enemy is Node2D:
			continue
		var n2d := enemy as Node2D
		if n2d.global_position.distance_squared_to(global_position) <= shield_radius * shield_radius:
			enemy.add_to_group(shielded_group)
			_shielded.append(enemy)

func take_damage(amount: int) -> void:
	# Fragile priority target. No shield protection for itself.
	if health_component != null:
		health_component.take_damage(amount)

func _create_ring() -> void:
	_ring = Line2D.new()
	_ring.name = "ShieldRadius"
	_ring.width = 2.0
	_ring.default_color = Color(0.35, 0.9, 1.0, 0.25)
	_ring.closed = true
	_ring.z_index = -1
	add_child(_ring)
	for i in range(64):
		var angle := TAU * float(i) / 64.0
		_ring.add_point(Vector2(cos(angle), sin(angle)) * shield_radius)

func _exit_tree() -> void:
	for enemy in _shielded:
		if is_instance_valid(enemy):
			enemy.remove_from_group(shielded_group)

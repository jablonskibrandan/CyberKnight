extends BaseEnemy
class_name CyberWyvernAdvanced

@export_group("Aggro")
@export var aggro_range: float = 520.0
@export var return_home_when_out_of_range: bool = true
@export var idle_return_speed: float = 120.0

@export_group("Flight")
@export var hover_distance_x: float = 120.0
@export var hover_height: float = -120.0
@export var hover_speed: float = 180.0
@export var bob_amplitude: float = 18.0
@export var bob_frequency: float = 2.0

@export_group("Fire Breath")
@export var fire_projectile_scene: PackedScene = preload("res://scenes/projectiles/EnemyFireBomb.tscn")
@export var fire_cooldown: float = 2.4
@export var side_open_time_after_breath: float = 1.2
@export var projectile_speed: float = 320.0
@export var bomb_spawn_offset: Vector2 = Vector2(0.0, 36.0)
@export var bomb_spacing_x: float = 28.0
@export var bomb_horizontal_speed: float = 90.0

@export_group("Armor")
@export var side_hit_threshold: float = 0.58
@export var armor_open_bonus_threshold: float = 0.42

@export_group("Weak Point Visuals")
@export var weak_point_offset_x: float = 42.0
@export var weak_point_offset_y: float = -2.0
@export var weak_point_size: float = 11.0
@export var weak_point_pulse_speed: float = 9.0
@export var weak_point_exposed_color: Color = Color(1.0, 0.34, 0.08, 0.95)
@export var weak_point_charged_color: Color = Color(1.0, 0.86, 0.18, 1.0)

var weak_point_root: Node2D
var weak_point_left: Polygon2D
var weak_point_right: Polygon2D

var start_position: Vector2
var start_y: float
var time_alive: float = 0.0
var fire_left: float = 1.0
var armor_open_left: float = 0.0

func _ready() -> void:
	super._ready()
	start_position = global_position
	start_y = global_position.y
	can_be_tether_pulled = false
	_setup_weak_point_indicators()

func _physics_process(delta: float) -> void:
	time_alive += delta

	if not _is_player_in_aggro_range():
		armor_open_left = 0.0
		_update_idle_hover(delta)
		_update_weak_point_indicators()
		return

	fire_left = maxf(fire_left - delta, 0.0)
	armor_open_left = maxf(armor_open_left - delta, 0.0)
	_update_hover(delta)
	if fire_left <= 0.0:
		_breathe_fire()
	face_player()
	_update_weak_point_indicators()


func _is_player_in_aggro_range() -> bool:
	if player == null:
		return false

	return global_position.distance_squared_to(player.global_position) <= aggro_range * aggro_range


func _update_idle_hover(delta: float) -> void:
	if not return_home_when_out_of_range:
		return

	var target := start_position
	target.y = start_y + sin(time_alive * bob_frequency) * bob_amplitude
	global_position = global_position.move_toward(target, idle_return_speed * delta)

func _update_hover(delta: float) -> void:
	if player == null:
		return
	var side: float = -signf(player.global_position.x - global_position.x)
	if side == 0.0:
		side = -1.0
	var target: Vector2 = player.global_position + Vector2(side * hover_distance_x, hover_height)
	target.y += sin(time_alive * bob_frequency) * bob_amplitude
	global_position = global_position.move_toward(target, hover_speed * delta)

func _breathe_fire() -> void:
	if fire_projectile_scene == null or player == null:
		return

	var scene := get_tree().current_scene
	if scene == null:
		return

	# These are bombs, not normal aimed bullets. Spawn them below the wyvern,
	# ignore the wyvern as their source, and let gravity do the drop.
	for horizontal_factor in [-1.0, 0.0, 1.0]:
		var projectile: Node = fire_projectile_scene.instantiate()
		if projectile.has_method("set_source"):
			projectile.set_source(self)

		scene.add_child(projectile)
		projectile.global_position = global_position + bomb_spawn_offset + Vector2(horizontal_factor * bomb_spacing_x, 0.0)

		if projectile.has_method("launch_drop"):
			projectile.launch_drop(horizontal_factor, bomb_horizontal_speed)
		elif projectile.has_method("launch"):
			var dir := Vector2(horizontal_factor * 0.35, 1.0).normalized()
			projectile.launch(dir, bomb_horizontal_speed)

	fire_left = fire_cooldown
	armor_open_left = side_open_time_after_breath

func can_take_hit_from(attacker_position: Vector2) -> bool:
	var to_attacker: Vector2 = (attacker_position - global_position).normalized()
	var threshold: float = armor_open_bonus_threshold if armor_open_left > 0.0 else side_hit_threshold
	var is_side_hit: bool = absf(to_attacker.x) >= threshold
	var is_below_hit: bool = to_attacker.y > 0.35
	if is_below_hit:
		return false
	return is_side_hit

func _setup_weak_point_indicators() -> void:
	weak_point_root = Node2D.new()
	weak_point_root.name = "WeakPointIndicators"
	weak_point_root.z_index = 8
	add_child(weak_point_root)

	weak_point_left = _make_weak_point_marker(Vector2(-weak_point_offset_x, weak_point_offset_y))
	weak_point_right = _make_weak_point_marker(Vector2(weak_point_offset_x, weak_point_offset_y))
	weak_point_root.add_child(weak_point_left)
	weak_point_root.add_child(weak_point_right)
	weak_point_root.visible = false

func _make_weak_point_marker(local_pos: Vector2) -> Polygon2D:
	var marker := Polygon2D.new()
	marker.name = "ExposedWeakPoint"
	marker.position = local_pos
	marker.polygon = PackedVector2Array([
		Vector2(0.0, -weak_point_size),
		Vector2(weak_point_size, 0.0),
		Vector2(0.0, weak_point_size),
		Vector2(-weak_point_size, 0.0)
	])
	marker.color = weak_point_exposed_color
	return marker

func _update_weak_point_indicators() -> void:
	if weak_point_root == null:
		return

	var exposed := armor_open_left > 0.0
	weak_point_root.visible = exposed
	if not exposed:
		return

	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.001 * weak_point_pulse_speed) * 0.22
	weak_point_left.scale = Vector2.ONE * pulse
	weak_point_right.scale = Vector2.ONE * pulse

	var flash_amount := 0.5 + sin(Time.get_ticks_msec() * 0.001 * weak_point_pulse_speed) * 0.5
	var marker_color := weak_point_exposed_color.lerp(weak_point_charged_color, flash_amount)
	weak_point_left.color = marker_color
	weak_point_right.color = marker_color

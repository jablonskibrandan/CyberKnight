extends Area2D
class_name EnemyFireBomb

@export var damage: int = 1
@export var lifetime: float = 4.0

@export_group("Movement")
@export var initial_velocity: Vector2 = Vector2.ZERO
@export var fall_gravity: float = 700.0
@export var max_fall_speed: float = 520.0

@export_group("Explosion")
@export var explosion_radius: float = 72.0
@export var explode_on_body_hit: bool = true
@export var explode_on_timeout: bool = true
@export var arming_time: float = 0.18

@export_group("Near Miss")
@export var near_miss_radius: float = 54.0
@export var near_miss_reward: int = 1

var source: Node = null

var _velocity: Vector2 = Vector2.ZERO
var _life_left: float = 0.0
var _arm_left: float = 0.0
var _exploded: bool = false
var _near_miss_given: bool = false
var _player: Node2D = null


func _ready() -> void:
	_velocity = initial_velocity
	_life_left = lifetime
	_arm_left = arming_time

	monitoring = true
	monitorable = true

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if _exploded:
		return

	_life_left -= delta
	_arm_left = maxf(_arm_left - delta, 0.0)

	if _life_left <= 0.0:
		if explode_on_timeout:
			_explode()
		else:
			queue_free()
		return

	_velocity.y = minf(_velocity.y + fall_gravity * delta, max_fall_speed)
	global_position += _velocity * delta

	_check_near_miss()


func _on_body_entered(body: Node) -> void:
	if _exploded:
		return

	if _should_ignore(body):
		return

	if _arm_left > 0.0:
		return

	if _is_player(body):
		_damage_player(body)
		_explode()
		return

	if explode_on_body_hit:
		_explode()


func _on_area_entered(area: Area2D) -> void:
	if _exploded:
		return

	if _should_ignore(area):
		return

	if _arm_left > 0.0:
		return

	if _is_player(area) or (area.owner != null and _is_player(area.owner)):
		var player := area.owner if area.owner != null else area
		_damage_player(player)
		_explode()
		return


func _explode() -> void:
	if _exploded:
		return

	_exploded = true

	var player := _find_player()

	if player != null:
		var distance_squared := global_position.distance_squared_to(player.global_position)
		if distance_squared <= explosion_radius * explosion_radius:
			_damage_player(player)

	_spawn_explosion_ring()

	queue_free()


func _spawn_explosion_ring() -> void:
	var ring := Line2D.new()
	ring.name = "FireBombExplosionRing"
	ring.width = 3.0
	ring.default_color = Color(1.0, 0.25, 0.05, 0.85)
	ring.closed = true
	ring.top_level = true
	ring.global_position = global_position

	var points := PackedVector2Array()
	var segments := 24

	for i in range(segments):
		var angle := TAU * float(i) / float(segments)
		points.append(Vector2(cos(angle), sin(angle)) * explosion_radius)

	ring.points = points

	get_tree().current_scene.add_child(ring)

	var tween := ring.create_tween()
	tween.tween_property(ring, "modulate:a", 0.0, 0.25)
	tween.tween_callback(ring.queue_free)


func _damage_player(player: Node) -> void:
	if player == null:
		return

	if player.has_method("take_damage"):
		player.take_damage(damage, global_position)
		return

	var health := player.get_node_or_null("HealthComponent")
	if health != null and health.has_method("take_damage"):
		health.take_damage(damage)


func _check_near_miss() -> void:
	if _near_miss_given:
		return

	var player := _find_player()

	if player == null:
		return

	var distance_squared := global_position.distance_squared_to(player.global_position)
	var near_miss_radius_squared := near_miss_radius * near_miss_radius

	if distance_squared <= near_miss_radius_squared:
		# Do not reward if it is basically touching/hitting the player.
		if distance_squared <= 18.0 * 18.0:
			return

		_near_miss_given = true

		if player.has_method("add_overdrive_charge"):
			player.add_overdrive_charge(near_miss_reward)
		elif player.has_method("add_overdrive"):
			player.add_overdrive(near_miss_reward)


func _find_player() -> Node2D:
	if _player != null and is_instance_valid(_player):
		return _player

	var players := get_tree().get_nodes_in_group("player")

	if not players.is_empty() and players[0] is Node2D:
		_player = players[0] as Node2D
		return _player

	var scene := get_tree().current_scene

	if scene != null:
		var found := scene.find_child("Player", true, false)
		if found is Node2D:
			_player = found as Node2D
			return _player

	return null


func _is_player(node: Node) -> bool:
	if node == null:
		return false

	if node.is_in_group("player"):
		return true

	if node.name == "Player":
		return true

	if node.owner != null:
		if node.owner.is_in_group("player"):
			return true
		if node.owner.name == "Player":
			return true

	return false


func _should_ignore(node: Node) -> bool:
	if node == null:
		return false

	if source != null:
		if node == source:
			return true
		if node.owner == source:
			return true
		if source.is_ancestor_of(node):
			return true

	return false

extends Area2D
class_name EnemyProjectile

@export var speed: float = 260.0
@export var damage: int = 1
@export var lifetime: float = 3.0
@export var uses_gravity: bool = false
@export var gravity: float = 640.0
@export var max_fall_speed: float = 520.0
@export var upward_bias: float = 0.0
@export var knockback_force: float = 220.0

@export_group("Performance")
@export var max_projectiles_in_scene: int = 80
@export var max_distance_from_player: float = 1500.0

@export_group("Near Miss")
@export var near_miss_radius: float = 46.0
@export var near_miss_inner_radius: float = 20.0
@export var near_miss_overdrive_gain: int = 1

var direction: Vector2 = Vector2.LEFT
var velocity: Vector2 = Vector2.LEFT

var _near_miss_awarded: bool = false
var _has_hit: bool = false
var _life_left: float = 0.0
var _player: Node2D = null


func _ready() -> void:
	add_to_group("enemy_projectiles")
	_life_left = lifetime
	_player = _find_player()
	_enforce_projectile_cap()

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)


func launch(new_direction: Vector2, override_speed: float = -1.0) -> void:
	if new_direction.length() <= 0.01:
		new_direction = Vector2.LEFT

	if override_speed > 0.0:
		speed = override_speed

	new_direction.y -= upward_bias
	direction = new_direction.normalized()
	velocity = direction * speed
	rotation = velocity.angle()


func _physics_process(delta: float) -> void:
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return

	if _player == null or not is_instance_valid(_player):
		_player = _find_player()

	if _player != null:
		var max_dist_sq := max_distance_from_player * max_distance_from_player
		if global_position.distance_squared_to(_player.global_position) > max_dist_sq:
			queue_free()
			return

	if uses_gravity:
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)

	global_position += velocity * delta

	if velocity.length_squared() > 0.01:
		rotation = velocity.angle()

	_check_near_miss()


func _on_body_entered(body: Node2D) -> void:
	_hit(body)


func _on_area_entered(area: Area2D) -> void:
	_hit(area)


func _hit(target: Node) -> void:
	if _has_hit:
		return

	if target == self:
		return

	_has_hit = true
	_near_miss_awarded = true

	var damage_receiver := _find_damage_receiver(target)

	if damage_receiver != null and damage_receiver.has_method("absorb_force_field_projectile"):
		if damage_receiver.absorb_force_field_projectile(damage, global_position):
			queue_free()
			return

	if damage_receiver != null and damage_receiver.has_method("take_damage"):
		damage_receiver.take_damage(damage)
	else:
		var health := target.get_node_or_null("HealthComponent")
		if health != null and health.has_method("take_damage"):
			health.take_damage(damage)
		elif target.get_parent() != null:
			var parent_health := target.get_parent().get_node_or_null("HealthComponent")
			if parent_health != null and parent_health.has_method("take_damage"):
				parent_health.take_damage(damage)

	var body := damage_receiver as CharacterBody2D
	if body == null and target is CharacterBody2D:
		body = target as CharacterBody2D
	if body == null and target.get_parent() is CharacterBody2D:
		body = target.get_parent() as CharacterBody2D

	if body != null:
		var knockback_dir: Vector2 = (body.global_position - global_position).normalized()
		body.velocity += knockback_dir * knockback_force

	queue_free()


func _find_damage_receiver(target: Node) -> Node:
	if target == null:
		return null

	if target.has_method("take_damage") or target.has_method("absorb_force_field_projectile"):
		return target

	var parent := target.get_parent()
	if parent != null and (parent.has_method("take_damage") or parent.has_method("absorb_force_field_projectile")):
		return parent

	return null


func _check_near_miss() -> void:
	if _near_miss_awarded:
		return

	if near_miss_overdrive_gain <= 0:
		return

	if _player == null or not is_instance_valid(_player):
		return

	var outer_radius_squared := near_miss_radius * near_miss_radius
	var inner_radius_squared := near_miss_inner_radius * near_miss_inner_radius
	var distance_squared := global_position.distance_squared_to(_player.global_position)

	if distance_squared <= outer_radius_squared and distance_squared > inner_radius_squared:
		_near_miss_awarded = true

		if _player.has_method("add_overdrive_charge"):
			_player.add_overdrive_charge(near_miss_overdrive_gain)


func _find_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null

	return players[0] as Node2D


func _enforce_projectile_cap() -> void:
	if max_projectiles_in_scene <= 0:
		return

	var projectiles := get_tree().get_nodes_in_group("enemy_projectiles")
	var overflow := projectiles.size() - max_projectiles_in_scene
	if overflow <= 0:
		return

	for projectile in projectiles:
		if overflow <= 0:
			return

		if projectile == self:
			continue

		if projectile is Node:
			(projectile as Node).queue_free()
			overflow -= 1

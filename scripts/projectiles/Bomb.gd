extends Area2D

@export_group("Movement")
@export var initial_velocity: Vector2 = Vector2.ZERO
@export var explosion_delay: float = 1.25
@export var arm_time: float = 0.08

@export_group("Explosion")
@export var damage: int = 1
@export var knockback_force: float = 420.0
@export var explosion_linger_time: float = 0.14

@export_group("References")
@export var explosion_radius_node: Area2D
@export var sprite: Sprite2D
@export var body_collision: CollisionShape2D
@export var explosion_collision: CollisionShape2D
@export var explosion_visual: Sprite2D

var velocity: Vector2 = Vector2.ZERO
var exploded: bool = false
var armed: bool = false

func _ready() -> void:
	add_to_group("enemy_projectiles")
	velocity = initial_velocity

	if explosion_radius_node == null:
		explosion_radius_node = get_node_or_null("ExplosionRadius") as Area2D
	if sprite == null:
		sprite = get_node_or_null("Sprite2D") as Sprite2D
	if body_collision == null:
		body_collision = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if explosion_collision == null and explosion_radius_node != null:
		explosion_collision = explosion_radius_node.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if explosion_visual == null:
		explosion_visual = get_node_or_null("ExplosionVisual") as Sprite2D

	if explosion_visual != null:
		explosion_visual.visible = false

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

	if explosion_radius_node != null:
		explosion_radius_node.monitoring = false
		explosion_radius_node.monitorable = false

	await get_tree().create_timer(arm_time).timeout
	armed = true

	await get_tree().create_timer(maxf(explosion_delay - arm_time, 0.01)).timeout
	explode()

func _physics_process(delta: float) -> void:
	if exploded:
		return

	velocity.y += gravity * delta
	global_position += velocity * delta

func _on_body_entered(_body: Node) -> void:
	if not armed or exploded:
		return
	explode()

func _on_area_entered(area: Area2D) -> void:
	if not armed or exploded:
		return

	if area == explosion_radius_node:
		return

	explode()

func explode() -> void:
	if exploded:
		return

	exploded = true
	velocity = Vector2.ZERO

	if sprite != null:
		sprite.visible = false

	if explosion_visual != null:
		explosion_visual.visible = true

	var bodies: Array[Node2D] = _get_explosion_bodies()
	_apply_explosion_to_bodies(bodies)

	if body_collision != null:
		body_collision.set_deferred("disabled", true)

	set_deferred("monitoring", false)
	set_deferred("monitorable", false)

	if explosion_radius_node != null:
		explosion_radius_node.set_deferred("monitoring", false)
		explosion_radius_node.set_deferred("monitorable", false)

	await get_tree().create_timer(explosion_linger_time).timeout
	queue_free()

func _apply_explosion_to_bodies(bodies: Array[Node2D]) -> void:
	for body in bodies:
		_apply_damage_and_knockback(body)

func _apply_damage_and_knockback(target: Node) -> void:
	if target == self:
		return

	if target.has_method("take_damage"):
		target.take_damage(damage)
	else:
		var health := target.get_node_or_null("HealthComponent") as HealthComponent
		if health != null:
			health.take_damage(damage)

	_apply_knockback_only(target)

func _apply_knockback_only(target: Node) -> void:
	if not target is CharacterBody2D:
		return

	var body := target as CharacterBody2D
	var knockback_dir := body.global_position - global_position

	if knockback_dir.length() <= 0.01:
		knockback_dir = Vector2.UP
	else:
		knockback_dir = knockback_dir.normalized()

	body.velocity += knockback_dir * knockback_force

func _get_explosion_bodies() -> Array[Node2D]:
	var bodies: Array[Node2D] = []

	if explosion_radius_node == null:
		return bodies

	var collision_shape := explosion_radius_node.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape == null:
		return bodies

	var shape: Shape2D = collision_shape.shape
	if shape == null:
		return bodies

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = explosion_radius_node.global_transform
	query.collision_mask = explosion_radius_node.collision_mask
	query.exclude = [self]

	var results: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query)

	for result in results:
		var collider := result.get("collider") as Node2D
		if collider != null:
			bodies.append(collider)

	return bodies

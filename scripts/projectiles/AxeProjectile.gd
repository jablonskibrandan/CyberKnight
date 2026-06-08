extends Area2D
class_name AxeProjectile

signal returned_to_player
signal direct_enemy_hit(enemy: Node2D)
signal ground_exploded(position: Vector2)

@export_group("Axe Movement")
@export var throw_speed: float = 620.0
@export var recall_speed: float = 900.0
@export var spin_speed: float = 22.0
@export var lifetime: float = 8.0
@export var return_distance: float = 18.0

@export_group("Axe Damage")
@export var direct_damage: int = 3
@export var recall_damage: int = 1
@export var explosion_damage: int = 1
@export var explosion_radius: float = 82.0
@export var explosion_knockback: float = 260.0
@export var explosion_visual_duration: float = 0.22
@export var explosion_visual_width: float = 5.0

@export_group("References")
@export var sprite: Node2D
@export var collision_shape: CollisionShape2D

var owner_player: Node2D = null
var velocity: Vector2 = Vector2.ZERO
var is_recalling: bool = false
var is_stuck: bool = false
var has_exploded: bool = false
var _hit_targets: Array[Node] = []

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)

	if sprite == null:
		sprite = get_node_or_null("AxeVisual") as Node2D
	if collision_shape == null:
		collision_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D

	await get_tree().create_timer(lifetime).timeout
	if is_instance_valid(self):
		queue_free()

func launch(from_player: Node2D, direction: Vector2) -> void:
	owner_player = from_player
	if direction.length() <= 0.01:
		direction = Vector2.RIGHT

	velocity = direction.normalized() * throw_speed
	rotation = direction.angle()

func recall() -> void:
	is_recalling = true
	is_stuck = false
	_hit_targets.clear()
	set_deferred("monitoring", true)
	if collision_shape != null:
		collision_shape.set_deferred("disabled", false)

func _physics_process(delta: float) -> void:
	if sprite != null:
		sprite.rotation += spin_speed * delta

	if owner_player == null:
		return

	if is_recalling:
		_update_recall(delta)
		return

	if is_stuck:
		return

	velocity.y += gravity * delta
	global_position += velocity * delta

func _update_recall(delta: float) -> void:
	var to_player: Vector2 = owner_player.global_position - global_position
	var distance: float = to_player.length()

	if distance <= return_distance:
		returned_to_player.emit()
		queue_free()
		return

	var direction: Vector2 = to_player.normalized()
	global_position += direction * recall_speed * delta
	rotation = direction.angle()

func _on_area_entered(area: Area2D) -> void:
	if area == null:
		return
	if area.get_parent() == owner_player:
		return
	if is_recalling:
		_try_damage(area, recall_damage, false)
		return

	# Enemy hurtboxes are Areas. Direct hit sticks the axe in place.
	if _try_damage(area, direct_damage, true):
		_stick()

func _on_body_entered(body: Node2D) -> void:
	if body == null:
		return
	if body == owner_player:
		return

	if is_recalling:
		_try_damage(body, recall_damage, false)
		return

	# Bodies are usually world/floor. Explode on terrain, direct-damage enemies if any.
	if _try_damage(body, direct_damage, true):
		_stick()
	else:
		_explode()
		_stick()

func _stick() -> void:
	is_stuck = true
	velocity = Vector2.ZERO
	set_deferred("monitoring", false)

func _try_damage(target: Node, amount: int, direct_hit: bool) -> bool:
	if target == null:
		return false
	if _hit_targets.has(target):
		return false

	var damage_target: Node = target
	var parent := target.get_parent()

	# Angle-sensitive enemies can reject hits. Check parent first because hit often enters via Hurtbox.
	if parent != null and parent.has_method("can_take_hit_from"):
		if not parent.can_take_hit_from(global_position):
			if parent.has_method("on_blocked_hit"):
				parent.on_blocked_hit()
			_hit_targets.append(target)
			return true
	elif damage_target.has_method("can_take_hit_from"):
		if not damage_target.can_take_hit_from(global_position):
			if damage_target.has_method("on_blocked_hit"):
				damage_target.on_blocked_hit()
			_hit_targets.append(target)
			return true

	var damaged: bool = false
	if damage_target.has_method("take_damage"):
		damage_target.take_damage(amount)
		damaged = true
	elif parent != null and parent.has_method("take_damage"):
		parent.take_damage(amount)
		damaged = true
	else:
		var health := damage_target.get_node_or_null("HealthComponent")
		if health != null and health.has_method("take_damage"):
			health.take_damage(amount)
			damaged = true
		elif parent != null:
			var parent_health := parent.get_node_or_null("HealthComponent")
			if parent_health != null and parent_health.has_method("take_damage"):
				parent_health.take_damage(amount)
				damaged = true

	if damaged:
		_hit_targets.append(target)
		var enemy_node := _resolve_enemy_node(target)
		if enemy_node != null:
			if direct_hit:
				if enemy_node.has_method("on_direct_axe_hit"):
					enemy_node.on_direct_axe_hit(owner_player)
				direct_enemy_hit.emit(enemy_node)
			else:
				if enemy_node.has_method("on_axe_recall_hit"):
					enemy_node.on_axe_recall_hit(owner_player)

			if owner_player != null and owner_player.has_method("add_arcane_charge"):
				owner_player.add_arcane_charge(1)
				return true

	return false

func _show_explosion_radius_visual() -> void:
	var root := get_tree().current_scene
	if root == null:
		return

	var ring := Line2D.new()
	ring.name = "AxeExplosionRadiusVisual"
	ring.top_level = true
	ring.global_position = global_position
	ring.z_index = 220
	ring.width = explosion_visual_width
	ring.default_color = Color(1.0, 0.45, 0.12, 0.85)
	ring.closed = true

	var segments: int = 48
	for i in range(segments):
		var angle: float = TAU * float(i) / float(segments)
		var point: Vector2 = Vector2(cos(angle), sin(angle)) * explosion_radius
		ring.add_point(point)

	root.add_child(ring)
	_fade_and_free_explosion_visual(ring)

func _fade_and_free_explosion_visual(ring: Line2D) -> void:
	if ring == null:
		return

	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector2(1.18, 1.18), explosion_visual_duration)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, explosion_visual_duration)
	tween.tween_callback(ring.queue_free)

func _resolve_enemy_node(target: Node) -> Node2D:
	var node: Node = target
	while node != null:
		if node is Node2D and node.is_in_group("tether_enemies"):
			return node as Node2D
		node = node.get_parent()
	return null

func _explode() -> void:
	if has_exploded:
		return
	has_exploded = true
	ground_exploded.emit(global_position)
	_show_explosion_radius_visual()

	for body in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := body as Node2D
		if enemy == null:
			continue

		var distance: float = global_position.distance_to(enemy.global_position)
		if distance > explosion_radius:
			continue

		if enemy.has_method("take_damage"):
			enemy.take_damage(explosion_damage)
		else:
			var health := enemy.get_node_or_null("HealthComponent")
			if health != null and health.has_method("take_damage"):
				health.take_damage(explosion_damage)

		if enemy.has_method("apply_knockback"):
			var knockback_dir: Vector2 = (enemy.global_position - global_position).normalized()
			if knockback_dir.length() <= 0.01:
				knockback_dir = Vector2.RIGHT
			enemy.apply_knockback(knockback_dir * explosion_knockback)

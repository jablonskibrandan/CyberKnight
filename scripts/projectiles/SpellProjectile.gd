extends Area2D

@export_group("Spell")
@export var spell_kind: String = "arcane_shot"
@export var damage: int = 1
@export var speed: float = 520.0
@export var lifetime: float = 1.4

@export_group("Movement")
@export var uses_gravity: bool = false

@export_group("Status Effects")
@export var burn_duration: float = 2.0
@export var freeze_duration: float = 1.2
@export var freeze_chance: float = 0.0

@export_group("Area Effects")
@export var explosion_radius: float = 64.0
@export var pull_radius: float = 120.0
@export var pull_strength: float = 180.0
@export var tick_damage_interval: float = 0.5

@export_group("Visuals")
@export var arcane_shot_texture: Texture2D
@export var fire_bolt_texture: Texture2D
@export var ice_shard_texture: Texture2D
@export var lightning_bolt_texture: Texture2D
@export var chaos_meteor_texture: Texture2D
@export var black_hole_orb_texture: Texture2D
@export var lob_texture: Texture2D
@export var arc_arrow_texture: Texture2D

@onready var sprite: Sprite2D = $Sprite2D

var direction: Vector2 = Vector2.RIGHT
var velocity: Vector2 = Vector2.ZERO

var _tick_left: float = 0.0
var _has_exploded: bool = false

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	_tick_left = tick_damage_interval
	configure_for_spell(spell_kind)

	if velocity.length() <= 0.01:
		velocity = direction.normalized() * speed

	await get_tree().create_timer(lifetime).timeout
	if is_instance_valid(self):
		queue_free()

func configure_for_spell(kind: String) -> void:
	spell_kind = kind
	uses_gravity = false
	gravity = 0.0

	_apply_spell_texture(spell_kind)

	match spell_kind:
		"chaos_meteor", "lob", "arc_arrow":
			uses_gravity = true
			if gravity <= 0.0:
				gravity = 950.0
		_:
			uses_gravity = false

func launch(new_direction: Vector2) -> void:
	if new_direction.length() <= 0.01:
		new_direction = Vector2.RIGHT

	direction = new_direction.normalized()
	velocity = direction * speed
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	if spell_kind == "black_hole_orb":
		_black_hole_tick(delta)
		global_position += velocity * delta
		return

	if uses_gravity:
		velocity.y += gravity * delta

	global_position += velocity * delta

func _on_area_entered(area: Area2D) -> void:
	_try_hit(area)

func _on_body_entered(body: Node2D) -> void:
	_try_hit(body)

func _try_hit(target: Node) -> void:
	if target == null or target == self:
		return

	if spell_kind == "black_hole_orb":
		return

	if spell_kind == "fire_bolt" or spell_kind == "chaos_meteor":
		_explode()
		return

	_damage_target(target, damage)

	if spell_kind == "ice_shard" and randf() <= freeze_chance:
		_try_freeze(target)

	if spell_kind == "lightning_bolt":
		_chain_lightning(target)

	queue_free()

func _damage_target(target: Node, amount: int) -> void:
	if target == null:
		return

	if target.has_method("take_damage"):
		target.take_damage(amount)
		return

	var parent := target.get_parent()
	if parent != null and parent.has_method("take_damage"):
		parent.take_damage(amount)
		return

	var health := target.get_node_or_null("HealthComponent") as HealthComponent
	if health != null:
		health.take_damage(amount)
		return

	if parent != null:
		var parent_health := parent.get_node_or_null("HealthComponent") as HealthComponent
		if parent_health != null:
			parent_health.take_damage(amount)

func _try_freeze(target: Node) -> void:
	var entity := target if target is BaseEnemy else target.get_parent()
	if entity == null:
		return

	if entity.has_method("apply_freeze"):
		entity.apply_freeze(freeze_duration)
	elif entity.has_method("freeze"):
		entity.freeze(freeze_duration)

func _try_burn(target: Node) -> void:
	var entity := target if target is BaseEnemy else target.get_parent()
	if entity == null:
		return

	if entity.has_method("burn"):
		entity.burn(burn_duration)
	elif entity.has_method("apply_burn"):
		entity.apply_burn(max(1, int(burn_duration / 0.45)), 1, 0.45)

func _explode() -> void:
	if _has_exploded:
		return

	_has_exploded = true

	for body in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := body as Node2D
		if enemy == null:
			continue

		var dist: float = global_position.distance_to(enemy.global_position)
		if dist <= explosion_radius:
			_damage_target(enemy, damage)
			if spell_kind == "fire_bolt":
				_try_burn(enemy)

	queue_free()

func _chain_lightning(first_target: Node) -> void:
	var first_enemy := first_target as Node2D
	if first_enemy == null and first_target.get_parent() is Node2D:
		first_enemy = first_target.get_parent() as Node2D
	if first_enemy == null:
		return

	var chains_left: int = 3
	var current_position: Vector2 = first_enemy.global_position
	var already_hit: Array[Node2D] = [first_enemy]

	while chains_left > 0:
		var next_enemy := _find_nearest_enemy(current_position, already_hit, 140.0)
		if next_enemy == null:
			return

		_damage_target(next_enemy, max(1, damage - 1))
		already_hit.append(next_enemy)
		current_position = next_enemy.global_position
		chains_left -= 1

func _find_nearest_enemy(from_position: Vector2, excluded: Array[Node2D], search_radius: float) -> Node2D:
	var best_enemy: Node2D = null
	var best_distance: float = search_radius

	for body in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := body as Node2D
		if enemy == null or excluded.has(enemy):
			continue

		var dist: float = from_position.distance_to(enemy.global_position)
		if dist < best_distance:
			best_distance = dist
			best_enemy = enemy

	return best_enemy

func _black_hole_tick(delta: float) -> void:
	_tick_left -= delta

	for body in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := body as Node2D
		if enemy == null:
			continue

		var dist: float = global_position.distance_to(enemy.global_position)
		if dist <= pull_radius:
			var dir: Vector2 = (global_position - enemy.global_position).normalized()
			enemy.global_position += dir * pull_strength * delta
			if _tick_left <= 0.0:
				_damage_target(enemy, damage)

	if _tick_left <= 0.0:
		_tick_left = tick_damage_interval
		
func _apply_spell_texture(kind: String) -> void:
	if sprite == null:
		return

	match kind:
		"arcane_shot":
			sprite.texture = arcane_shot_texture
		"fire_bolt":
			sprite.texture = fire_bolt_texture
		"ice_shard":
			sprite.texture = ice_shard_texture
		"lightning_bolt":
			sprite.texture = lightning_bolt_texture
		"chaos_meteor":
			sprite.texture = chaos_meteor_texture
		"black_hole_orb":
			sprite.texture = black_hole_orb_texture
		"lob":
			sprite.texture = lob_texture
		"arc_arrow":
			sprite.texture = arc_arrow_texture
		_:
			sprite.texture = arcane_shot_texture

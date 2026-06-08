extends Area2D
class_name PlayerSpellProjectile

@export_enum(
	"arcane_shot",
	"ice_shard",
	"lightning_bolt",
	"fire_bolt",
	"black_hole_orb",
	"homing_chain_bolt",
	"chaos_meteor"
)
var spell_kind: String = "arcane_shot"

@export_group("Combat")
@export var speed: float = 540.0
@export var damage: int = 1
@export var lifetime: float = 1.6
@export var knockback_force: float = 160.0

@export_group("Movement")
@export var uses_gravity: bool = false

@export_group("Status Effects")
@export var freeze_chance: float = 0.0
@export var freeze_duration: float = 1.2
@export var burn_ticks: int = 0
@export var burn_damage_per_tick: int = 1
@export var burn_tick_time: float = 0.45

@export_group("Area Effects")
@export var explosion_radius: float = 0.0
@export var chain_radius: float = 0.0
@export var chain_count: int = 0
@export var pull_radius: float = 0.0
@export var pull_strength: float = 180.0
@export var tick_damage_interval: float = 0.4

@export_group("Visuals")
@export var arcane_shot_texture: Texture2D
@export var fire_bolt_texture: Texture2D
@export var ice_shard_texture: Texture2D
@export var lightning_bolt_texture: Texture2D
@export var chaos_meteor_texture: Texture2D
@export var black_hole_orb_texture: Texture2D
@export var homing_chain_bolt_texture: Texture2D

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D

var direction: Vector2 = Vector2.RIGHT
var velocity: Vector2 = Vector2.ZERO

var _tick_left: float = 0.0
var _has_hit: bool = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)

	_tick_left = tick_damage_interval
	configure_for_spell(spell_kind)

	if velocity.length() <= 0.01:
		velocity = direction.normalized() * speed

	await get_tree().create_timer(lifetime).timeout
	if is_inside_tree():
		queue_free()


func configure_for_spell(kind: String) -> void:
	spell_kind = kind

	_apply_spell_texture(spell_kind)

	# Default: player spells fire straight. Only explicitly arcing spells use gravity.
	uses_gravity = false
	gravity = 0.0

	match spell_kind:
		"chaos_meteor":
			uses_gravity = true
			if gravity <= 0.0:
				gravity = 950.0

		"black_hole_orb":
			uses_gravity = false

		"arcane_shot", "ice_shard", "lightning_bolt", "fire_bolt", "homing_chain_bolt":
			uses_gravity = false

		_:
			uses_gravity = false


func _apply_spell_texture(kind: String) -> void:
	var spell_sprite := sprite

	# This makes the function safe if configure_for_spell() is called before _ready().
	if spell_sprite == null:
		spell_sprite = get_node_or_null("Sprite2D") as Sprite2D

	if spell_sprite == null:
		push_warning("PlayerSpellProjectile has no child Sprite2D node.")
		return

	match kind:
		"arcane_shot":
			spell_sprite.texture = arcane_shot_texture

		"fire_bolt":
			spell_sprite.texture = fire_bolt_texture

		"ice_shard":
			spell_sprite.texture = ice_shard_texture

		"lightning_bolt":
			spell_sprite.texture = lightning_bolt_texture

		"chaos_meteor":
			spell_sprite.texture = chaos_meteor_texture

		"black_hole_orb":
			spell_sprite.texture = black_hole_orb_texture

		"homing_chain_bolt":
			spell_sprite.texture = homing_chain_bolt_texture

		_:
			spell_sprite.texture = arcane_shot_texture


func launch(new_direction: Vector2) -> void:
	if new_direction.length() <= 0.01:
		new_direction = Vector2.RIGHT

	direction = new_direction.normalized()
	velocity = direction * speed
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	if spell_kind == "homing_chain_bolt":
		var target := _find_nearest_enemy(260.0)
		if target != null:
			var desired: Vector2 = (target.global_position - global_position).normalized() * speed
			velocity = velocity.move_toward(desired, 900.0 * delta)

	if spell_kind == "black_hole_orb":
		_black_hole_tick(delta)

	if uses_gravity:
		velocity.y += gravity * delta

	global_position += velocity * delta

	if velocity.length() > 0.01:
		rotation = velocity.angle()


func _on_area_entered(area: Area2D) -> void:
	if area == self:
		return

	if _damage_target(area, damage):
		_on_successful_hit(area)


func _on_body_entered(body: Node2D) -> void:
	if _damage_target(body, damage):
		_on_successful_hit(body)


func _damage_target(target: Node, amount: int) -> bool:
	if target == null or target == self:
		return false

	var parent := target.get_parent()

	# Special enemies can reject hits from certain angles.
	# Since most projectile collisions enter through Hurtbox areas,
	# check the parent before damaging the hurtbox directly.
	if parent != null and parent.has_method("can_take_hit_from"):
		if not parent.can_take_hit_from(global_position):
			if parent.has_method("on_blocked_hit"):
				parent.on_blocked_hit()
			return false
	elif target.has_method("can_take_hit_from"):
		if not target.can_take_hit_from(global_position):
			if target.has_method("on_blocked_hit"):
				target.on_blocked_hit()
			return false

	var damaged := false

	if target.has_method("take_damage"):
		target.take_damage(amount)
		damaged = true
	elif parent != null and parent.has_method("take_damage"):
		parent.take_damage(amount)
		damaged = true
	else:
		var health := target.get_node_or_null("HealthComponent") as HealthComponent
		if health != null:
			health.take_damage(amount)
			damaged = true
		elif parent != null:
			var parent_health := parent.get_node_or_null("HealthComponent") as HealthComponent
			if parent_health != null:
				parent_health.take_damage(amount)
				damaged = true

	if damaged:
		var entity := _get_status_entity(target)
		if entity != null:
			_apply_status_effects(entity)
			_apply_knockback(entity)

	return damaged


func _get_status_entity(target: Node) -> Node:
	if target is BaseEnemy:
		return target

	var parent := target.get_parent()
	if parent != null:
		return parent

	return target


func _apply_status_effects(entity: Node) -> void:
	if freeze_chance > 0.0 and randf() <= freeze_chance:
		if entity.has_method("apply_freeze"):
			entity.apply_freeze(freeze_duration)
		elif entity.has_method("freeze"):
			entity.freeze(freeze_duration)

	if burn_ticks > 0:
		if entity.has_method("apply_burn"):
			entity.apply_burn(burn_ticks, burn_damage_per_tick, burn_tick_time)
		elif entity.has_method("burn"):
			entity.burn(float(burn_ticks) * burn_tick_time)


func _apply_knockback(target: Node) -> void:
	var body := target as CharacterBody2D
	if body == null:
		return

	var knockback_dir: Vector2 = (body.global_position - global_position).normalized()
	body.velocity += knockback_dir * knockback_force


func _on_successful_hit(target: Node) -> void:
	if _has_hit and spell_kind != "black_hole_orb" and spell_kind != "homing_chain_bolt":
		return

	_has_hit = true

	if explosion_radius > 0.0:
		_explode()
		return

	if chain_count > 0 and chain_radius > 0.0:
		_chain_from(target)

	if spell_kind != "black_hole_orb" and spell_kind != "homing_chain_bolt":
		queue_free()


func _explode() -> void:
	for body in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := body as Node2D
		if enemy == null:
			continue

		var dist: float = global_position.distance_to(enemy.global_position)
		if dist <= explosion_radius:
			_damage_target(enemy, damage)

	queue_free()


func _chain_from(start_target: Node) -> void:
	var hit: Array[Node] = [start_target]
	var origin := global_position

	if start_target is Node2D:
		origin = (start_target as Node2D).global_position
	elif start_target.get_parent() is Node2D:
		origin = (start_target.get_parent() as Node2D).global_position

	for _i in range(chain_count):
		var next := _find_nearest_enemy(chain_radius, hit, origin)
		if next == null:
			return

		_damage_target(next, damage)
		hit.append(next)
		origin = next.global_position


func _find_nearest_enemy(
	radius: float,
	exclude: Array[Node] = [],
	from_pos: Vector2 = global_position
) -> Node2D:
	var best: Node2D = null
	var best_dist: float = radius

	for body in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := body as Node2D
		if enemy == null or exclude.has(enemy):
			continue

		var dist: float = from_pos.distance_to(enemy.global_position)
		if dist < best_dist:
			best_dist = dist
			best = enemy

	return best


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

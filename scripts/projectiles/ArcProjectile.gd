extends Area2D

@export_group("Movement")
@export var speed: float = 260.0
@export var lifetime: float = 3.0

@export_group("Combat")
@export var damage: int = 1
@export var knockback_force: float = 220.0
@export var destroy_on_hit: bool = true

@export_group("Arc Tuning")
@export var upward_bias: float = 0.0
@export var rotate_to_velocity: bool = true

@export_group("Tether")
@export_enum("reflect", "absorb") var tether_mode: String = "reflect"
@export var mana_reward_on_tether: float = 8.0
@export var reflected_speed_multiplier: float = 1.25
@export var reflected_gravity: float = 0.0

var velocity: Vector2 = Vector2.ZERO
var has_launched: bool = false
var is_reflected: bool = false

func _ready() -> void:
	add_to_group("tetherable_projectiles")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

	await get_tree().create_timer(lifetime).timeout

	if is_inside_tree():
		queue_free()

func launch(direction: Vector2) -> void:
	if direction.length() <= 0.01:
		direction = Vector2.LEFT

	direction = direction.normalized()
	direction.y -= upward_bias
	direction = direction.normalized()

	velocity = direction * speed
	has_launched = true

func launch_at(target_position: Vector2) -> void:
	var direction := target_position - global_position
	launch(direction)

func reflect_toward(target_position: Vector2) -> void:
	var direction := target_position - global_position
	if direction.length() <= 0.01:
		direction = Vector2.RIGHT

	is_reflected = true
	gravity = reflected_gravity
	velocity = direction.normalized() * speed * reflected_speed_multiplier
	has_launched = true

	# Reflected projectiles should hit the world and enemy hurtboxes, not the player.
	# Layer 1 = world, Layer 5 = enemy_hurtbox.
	collision_mask = 1 | 16

func absorb() -> void:
	queue_free()

func _physics_process(delta: float) -> void:
	if not has_launched:
		return

	velocity.y += gravity * delta
	global_position += velocity * delta

	if rotate_to_velocity and velocity.length() > 0.01:
		rotation = velocity.angle()

func _on_body_entered(body: Node) -> void:
	_hit_target(body)

func _on_area_entered(area: Area2D) -> void:
	_hit_target(area)

func _hit_target(target: Node) -> void:
	if target == self:
		return

	if target.has_method("take_damage"):
		target.take_damage(damage)
	elif target.get_parent() != null and target.get_parent().has_method("take_damage"):
		target.get_parent().take_damage(damage)

	_apply_knockback(target)

	if destroy_on_hit:
		queue_free()

func _apply_knockback(target: Node) -> void:
	var body := target as CharacterBody2D

	if body == null and target.get_parent() is CharacterBody2D:
		body = target.get_parent() as CharacterBody2D

	if body == null:
		return

	var direction := (body.global_position - global_position).normalized()
	body.velocity += direction * knockback_force

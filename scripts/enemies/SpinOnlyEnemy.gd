extends CharacterBody2D
class_name SpinOnlyEnemy

@export_group("Movement")
@export var horizontal_amplitude: float = 96.0
@export var horizontal_frequency: float = 1.4
@export var vertical_amplitude: float = 18.0
@export var vertical_frequency: float = 2.0

@export_group("Stats")
@export var max_health: int = 3

@export_group("References")
@export var sprite: Sprite2D

var current_health: int
var start_position: Vector2
var time_alive: float = 0.0
var _dead: bool = false

signal killed
signal died


func _ready() -> void:
	# IMPORTANT:
	# Do NOT add this enemy to "tether_enemies".
	# Normal bullets use that group to decide what they can damage.
	add_to_group("spin_only_enemy")

	current_health = max_health
	start_position = global_position

	if sprite == null:
		sprite = get_node_or_null("Sprite2D") as Sprite2D


func _physics_process(delta: float) -> void:
	if _dead:
		return

	time_alive += delta

	var x_offset: float = sin(time_alive * horizontal_frequency) * horizontal_amplitude
	var y_offset: float = sin(time_alive * vertical_frequency) * vertical_amplitude

	global_position = start_position + Vector2(x_offset, y_offset)

	if sprite != null:
		sprite.flip_h = cos(time_alive * horizontal_frequency) < 0.0


# Normal bullets may call this if something is misconfigured.
# Block it.
func take_damage(_amount: int = 1) -> void:
	on_blocked_hit()


func damage(_amount: int = 1) -> void:
	on_blocked_hit()


func apply_damage(_amount: int = 1) -> void:
	on_blocked_hit()


func hit(_amount: int = 1) -> void:
	on_blocked_hit()


# Axe / spin-only hit should call this.
func take_spin_damage(amount: int = 1) -> void:
	_apply_real_damage(amount)


func apply_spin_damage(amount: int = 1) -> void:
	take_spin_damage(amount)


func _apply_real_damage(amount: int) -> void:
	if _dead:
		return

	current_health = max(current_health - amount, 0)
	_flash_hit()

	if current_health <= 0:
		_die()


func _die() -> void:
	if _dead:
		return

	_dead = true
	killed.emit()
	died.emit()
	queue_free()


func is_dead() -> bool:
	return _dead or current_health <= 0


func on_blocked_hit() -> void:
	_flash_blocked()


func _flash_hit() -> void:
	if sprite == null:
		return

	sprite.self_modulate = Color(2.5, 2.5, 2.5, 1.0)
	await get_tree().create_timer(0.06).timeout

	if sprite != null:
		sprite.self_modulate = Color(1, 1, 1, 1)


func _flash_blocked() -> void:
	if sprite == null:
		return

	sprite.self_modulate = Color(0.45, 0.85, 1.8, 1.0)
	await get_tree().create_timer(0.08).timeout

	if sprite != null:
		sprite.self_modulate = Color(1, 1, 1, 1)

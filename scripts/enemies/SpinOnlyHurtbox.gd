extends Area2D
class_name SpinOnlyHurtbox

@export var owner_enemy: Node


func _ready() -> void:
	if owner_enemy == null:
		owner_enemy = get_parent()

	monitoring = true
	monitorable = true


# In your project, the axe hits this hurtbox and calls take_damage().
# Since this hurtbox is on layer 5, normal bullets should not hit it.
# So take_damage() here should count as spin damage.
func take_damage(amount: int = 1) -> void:
	take_spin_damage(amount)


func damage(amount: int = 1) -> void:
	take_spin_damage(amount)


func apply_damage(amount: int = 1) -> void:
	take_spin_damage(amount)


func hit(amount: int = 1) -> void:
	take_spin_damage(amount)


func take_spin_damage(amount: int = 1) -> void:
	if owner_enemy == null:
		return

	if owner_enemy.has_method("take_spin_damage"):
		owner_enemy.take_spin_damage(amount)
	elif owner_enemy.has_method("apply_spin_damage"):
		owner_enemy.apply_spin_damage(amount)
	elif owner_enemy.has_method("take_damage"):
		owner_enemy.take_damage(amount)


func apply_spin_damage(amount: int = 1) -> void:
	take_spin_damage(amount)


func on_hurt() -> void:
	if owner_enemy != null and owner_enemy.has_method("on_blocked_hit"):
		owner_enemy.on_blocked_hit()

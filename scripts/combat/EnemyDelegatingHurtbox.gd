extends Hurtbox
class_name EnemyDelegatingHurtbox

func take_damage(amount: int) -> void:
	var entity := get_parent()
	if entity != null and entity.has_method("take_damage"):
		entity.take_damage(amount)
		if entity.has_method("on_hurt"):
			entity.on_hurt()
		return

	super.take_damage(amount)

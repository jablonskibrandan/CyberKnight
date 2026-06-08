
class_name ShieldedHurtbox
extends Hurtbox

func take_damage(amount: int) -> void:
	var entity := get_parent()
	if entity != null and entity.has_method("should_block_incoming_hit"):
		if entity.should_block_incoming_hit():
			if entity.has_method("on_blocked_hit"):
				entity.on_blocked_hit()
			return
	super.take_damage(amount)

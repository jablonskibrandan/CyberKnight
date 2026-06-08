extends BaseEnemy
class_name ChromeBeastSplit

@export var charge_speed: float = 520.0
@export var leap_velocity: Vector2 = Vector2(280, -360)
@export var action_cooldown: float = 0.9
@export var spin_knockback_multiplier: float = 1.8

var action_left: float = 0.4

func _physics_process(delta: float) -> void:
	action_left = maxf(action_left - delta, 0.0)
	if player != null and action_left <= 0.0:
		var dir: float = get_horizontal_direction_to_player()
		velocity.x = dir * charge_speed
		if is_on_floor() and randf() < 0.35:
			velocity.y = leap_velocity.y
		action_left = action_cooldown

	apply_gravity(delta)
	apply_knockback_motion(delta)
	move_and_slide()
	update_sprite_facing()

func apply_knockback(force: Vector2) -> void:
	if player != null and player.get("is_spin_attacking") == true:
		force *= spin_knockback_multiplier
	super.apply_knockback(force)

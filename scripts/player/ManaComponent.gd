extends Node
class_name ManaComponent

signal mana_changed(current: float, max_mana: float)

@export var max_mana: float = 100.0
@export var idle_regen_per_second: float = 8.0
@export var melee_hit_regen: float = 12.0
@export var grounded_mana_bonus: float = 4.0
@export var regen_delay_after_cast: float = 0.45

var current_mana: float
var _regen_delay_left: float = 0.0

func _ready() -> void:
	current_mana = max_mana
	mana_changed.emit(current_mana, max_mana)

func _process(delta: float) -> void:
	if owner != null and owner.has_method("is_currently_floating") and owner.is_currently_floating():
		return

	if _regen_delay_left > 0.0:
		_regen_delay_left = maxf(_regen_delay_left - delta, 0.0)
		return

	add_mana(idle_regen_per_second * delta)

func can_spend(amount: float) -> bool:
	return current_mana >= amount

func spend(amount: float) -> bool:
	if not can_spend(amount):
		return false

	current_mana = maxf(current_mana - amount, 0.0)
	_regen_delay_left = regen_delay_after_cast
	mana_changed.emit(current_mana, max_mana)
	return true

func spend_without_regen_delay(amount: float) -> bool:
	if not can_spend(amount):
		return false

	current_mana = maxf(current_mana - amount, 0.0)
	mana_changed.emit(current_mana, max_mana)
	return true

func drain_for_float(amount: float) -> bool:
	return spend_without_regen_delay(amount)

func add_mana(amount: float) -> void:
	if amount <= 0.0:
		return

	var old: float = current_mana
	current_mana = minf(current_mana + amount, max_mana)

	if not is_equal_approx(old, current_mana):
		mana_changed.emit(current_mana, max_mana)

func restore(amount: float) -> void:
	add_mana(amount)

func reward_melee_hit(is_grounded: bool = false) -> void:
	var gain: float = melee_hit_regen

	if is_grounded:
		gain += grounded_mana_bonus

	add_mana(gain)

func reward_ground_play() -> void:
	# Kept for compatibility with older scripts, but intentionally no longer gives
	# mana every physics frame. Grounded bonuses should be awarded on actions like
	# melee hits, not passively every frame.
	return

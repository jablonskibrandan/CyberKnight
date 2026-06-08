extends BaseEnemy
class_name OrcBeastmasterMounted

@export_group("Mounted Boss")
@export var charge_speed: float = 430.0
@export var charge_windup: float = 0.45
@export var charge_time: float = 1.1
@export var stun_time: float = 1.0
@export var rider_armor_hp: int = 5
@export var beast_scene: PackedScene = preload("res://scenes/enemies/ChromeBeastSplit.tscn")
@export var rider_scene: PackedScene = preload("res://scenes/enemies/FallenOrcRider.tscn")

@export_group("Rider")
@export var spear_scene: PackedScene = preload("res://scenes/projectiles/EnemySpear.tscn")
@export var spear_speed: float = 360.0
@export var spear_cooldown: float = 1.0

var state: String = "windup"
var state_left: float = 0.45
var charge_dir: float = -1.0
var spear_left: float = 0.4

func _ready() -> void:
	super._ready()
	can_be_tether_pulled = false

func _physics_process(delta: float) -> void:
	state_left -= delta
	spear_left = maxf(spear_left - delta, 0.0)
	face_player()
	_try_throw_spear()

	match state:
		"windup":
			velocity.x = 0.0
			if state_left <= 0.0:
				charge_dir = get_horizontal_direction_to_player()
				state = "charge"
				state_left = charge_time
		"charge":
			velocity.x = charge_dir * charge_speed
			if state_left <= 0.0 or is_on_wall():
				state = "stun"
				state_left = stun_time
				velocity.x = 0.0
		"stun":
			velocity.x = 0.0
			if state_left <= 0.0:
				state = "windup"
				state_left = charge_windup

	apply_gravity(delta)
	apply_knockback_motion(delta)
	move_and_slide()

func _try_throw_spear() -> void:
	if player == null or spear_scene == null or spear_left > 0.0:
		return
	var spear: Node = spear_scene.instantiate()
	spear.global_position = global_position + Vector2(0, -18)
	get_tree().current_scene.add_child(spear)
	var dir: Vector2 = (player.global_position - spear.global_position).normalized()
	# Anti-air bias.
	dir.y -= 0.18
	if spear.has_method("launch"):
		spear.launch(dir, spear_speed)
	spear_left = spear_cooldown

func can_take_hit_from(attacker_position: Vector2) -> bool:
	# Rider armor is only vulnerable from above. Front armor blocks most other angles.
	var to_attacker: Vector2 = (attacker_position - global_position).normalized()
	return to_attacker.y < -0.45

func take_damage(amount: int) -> void:
	rider_armor_hp -= amount
	on_hurt()
	if rider_armor_hp <= 0:
		_split_boss()

func on_direct_axe_hit(_attacker: Node) -> void:
	if state == "charge":
		state = "stun"
		state_left = stun_time
		velocity.x = 0.0

func _split_boss() -> void:
	var root: Node = get_tree().current_scene
	if root != null:
		if beast_scene != null:
			var beast: Node = beast_scene.instantiate()
			beast.global_position = global_position + Vector2(-28, 0)
			root.add_child(beast)
		if rider_scene != null:
			var rider: Node = rider_scene.instantiate()
			rider.global_position = global_position + Vector2(28, -12)
			root.add_child(rider)
	try_drop_weapon_pickup()
	queue_free()

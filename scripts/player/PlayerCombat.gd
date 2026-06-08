extends Node
class_name PlayerCombat

@export var melee_damage: int = 1
@export var melee_knockback_force: float = 180.0
@export var grounded_melee_knockback_bonus: float = 40.0
@export var air_melee_knockback_bonus: float = 20.0
@export var melee_windup: float = 0.07
@export var melee_active_time: float = 0.10
@export var melee_recovery: float = 0.18
@export var cast_cooldown: float = 0.16
@export var melee_hitbox: Area2D
@export_group("Melee Reach")
@export var grounded_melee_hitbox_size: Vector2 = Vector2(62.0, 34.0)
@export var grounded_melee_hitbox_offset: Vector2 = Vector2(44.0, -4.0)
@export var air_melee_hitbox_size: Vector2 = Vector2(72.0, 44.0)
@export var air_melee_hitbox_offset: Vector2 = Vector2(48.0, 2.0)
@export var grounded_slash_scale: Vector2 = Vector2(1.25, 1.15)
@export var air_slash_scale: Vector2 = Vector2(1.65, 1.45)
@export var air_slash_color: Color = Color(0.55, 0.9, 1.6, 1.0)
@export var grounded_slash_color: Color = Color(1.0, 1.0, 1.0, 1.0)
@export var charged_ground_slash_color: Color = Color(1.0, 0.82, 0.22, 1.0)
@export var slash_air_flash_time: float = 0.08
@export var slash_sprite: Sprite2D
@export_group("Arcane Axe")
@export var axe_projectile_scene: PackedScene = preload("res://scenes/projectiles/AxeProjectile.tscn")
@export var axe_throw_cost: float = 0.0
@export var axe_direct_charge_gain: int = 1
@export var axe_ground_direct_mana_reward: bool = true
@export var axe_recall_mana_reward: float = 0.0
@export var axe_throw_flash_color: Color = Color(1.0, 0.72, 0.22, 1.0)
@export var axe_recall_flash_color: Color = Color(0.45, 0.85, 1.4, 1.0)
@export var spell_spawn_point: Marker2D
@export var mana_component: ManaComponent
@export var weapon_loadout: WeaponLoadout
@export var speed: float = 520.0
@export var controller_deadzone: float = 0.22
var rotation: float = 0.0
var direction: Vector2 = Vector2.RIGHT
var velocity: Vector2 = Vector2.ZERO

var projectile_scene: PackedScene = preload("res://scenes/projectiles/PlayerSpellProjectile.tscn")
var fire_blast_scene: PackedScene = preload("res://scenes/projectiles/FireBlastCone.tscn")

var spell_names := [
	"Arcana Shot",
	"Lightning Bolt",
	"Fire Blast",
	"Ice Shard",
	"Black Hole",
	"Homing Lightning Charge",
	"Fire Spreader",
	"Ice Shot",
	"Arc Rail",
	"Crystal Seeker",
	"Will-o-the-Wisp",
	"Plasma Cannon",
	"Steam Lance",
	"Magnetic Javelin"
]
var active_spell_index: int = 0 # fallback only when no WeaponLoadout is present
var screen_clears_left: int = 2
var _attacking := false
var active_axe: Node = null
var axe_is_available: bool = true
var _cast_cooldown_left: float = 0.0
var _charging_plasma: bool = false
var _plasma_charge_time: float = 0.0
var _active_exclusive_projectile: Node = null
var _controller_attack_was_pressed: bool = false
var _controller_cast_was_pressed: bool = false
var _hit_targets: Array[Node] = []
var _original_melee_hitbox_position: Vector2 = Vector2.ZERO
var _original_slash_position: Vector2 = Vector2.ZERO
var _original_slash_scale: Vector2 = Vector2.ONE
var _original_slash_modulate: Color = Color.WHITE

func _ready() -> void:
	var player := get_parent()
	if melee_hitbox == null and player != null:
		melee_hitbox = player.get_node_or_null("AimPivot/MeleeHitbox")
	if slash_sprite == null and player != null:
		slash_sprite = player.get_node_or_null("AimPivot/SlashSprite")
	if spell_spawn_point == null and player != null:
		spell_spawn_point = player.get_node_or_null("AimPivot/SpellSpawnPoint")
	if mana_component == null and player != null:
		mana_component = player.get_node_or_null("ManaComponent")
	if weapon_loadout == null and player != null:
		weapon_loadout = player.get_node_or_null("WeaponLoadout") as WeaponLoadout
	if weapon_loadout != null:
		weapon_loadout.loadout_changed.connect(_on_weapon_loadout_changed)
	if melee_hitbox != null:
		melee_hitbox.monitoring = false
		melee_hitbox.area_entered.connect(_on_melee_area_entered)
		melee_hitbox.body_entered.connect(_on_melee_body_entered)
	if melee_hitbox != null:
		_original_melee_hitbox_position = melee_hitbox.position
		_configure_melee_reach(true)
	if slash_sprite != null:
		slash_sprite.visible = false
		_original_slash_position = slash_sprite.position
		_original_slash_scale = slash_sprite.scale
		_original_slash_modulate = slash_sprite.self_modulate
		_configure_slash_visual(true)
		
	set_hud_active_spell_name()
	print("Active spell: ", spell_names[active_spell_index])

func _process(delta: float) -> void:
	_cast_cooldown_left = maxf(_cast_cooldown_left - delta, 0.0)
	_process_cast_input(delta)

	var attack_pressed := _is_attack_input_pressed()
	var attack_just_pressed := attack_pressed and not _controller_attack_was_pressed
	_controller_attack_was_pressed = attack_pressed

	if attack_just_pressed:
		_handle_axe_button()
	if Input.is_action_just_pressed("next_spell"):
		cycle_spell(1)
	if Input.is_action_just_pressed("previous_spell"):
		cycle_spell(-1)
	if Input.is_action_just_pressed("screen_clear"):
		use_screen_clear()

func _process_cast_input(delta: float) -> void:
	var cast_pressed := _is_cast_input_pressed()
	var cast_just_pressed := cast_pressed and not _controller_cast_was_pressed
	var cast_just_released := not cast_pressed and _controller_cast_was_pressed
	_controller_cast_was_pressed = cast_pressed

	var active_weapon := _normalize_weapon_id(_get_active_weapon_id())
	if active_weapon == "plasma_cannon":
		if cast_just_pressed and _cast_cooldown_left <= 0.0 and spell_spawn_point != null and mana_component != null:
			_charging_plasma = true
			_plasma_charge_time = 0.0
			_flash_axe_feedback(Color(0.55, 0.9, 1.8, 1.0))

		if _charging_plasma and cast_pressed:
			var data := WeaponDatabase.get_weapon_data("plasma_cannon")
			_plasma_charge_time = minf(_plasma_charge_time + delta, float(data.get("charge_time", 3.0)))

		if _charging_plasma and cast_just_released:
			_release_plasma_cannon()
		return

	if cast_pressed:
		try_cast_spell()

func _is_attack_input_pressed() -> bool:
	if InputMap.has_action("attack") and Input.is_action_pressed("attack"):
		return true

	# Xbox LT. Some drivers report triggers as 0..1, others as -1..1.
	return _is_joy_axis_pressed(4)


func _is_cast_input_pressed() -> bool:
	if InputMap.has_action("cast_spell") and Input.is_action_pressed("cast_spell"):
		return true

	# Xbox RT. This fallback keeps shooting working even if the Input Map
	# imported without trigger bindings.
	return _is_joy_axis_pressed(5)


func _is_joy_axis_pressed(axis: int) -> bool:
	for device in Input.get_connected_joypads():
		var value := Input.get_joy_axis(device, axis)
		if value > controller_deadzone:
			return true
	return false


func _get_joy_vector(axis_x: int, axis_y: int) -> Vector2:
	for device in Input.get_connected_joypads():
		var x := Input.get_joy_axis(device, axis_x)
		var y := Input.get_joy_axis(device, axis_y)

		if absf(x) < controller_deadzone:
			x = 0.0
		if absf(y) < controller_deadzone:
			y = 0.0

		var value := Vector2(x, y)
		if value.length() > 1.0:
			value = value.normalized()

		if value.length() > 0.01:
			return value

	return Vector2.ZERO


func _handle_axe_button() -> void:
	if axe_is_available or active_axe == null or not is_instance_valid(active_axe):
		throw_axe()
	else:
		recall_axe()

func throw_axe() -> void:
	if axe_projectile_scene == null:
		return
	if spell_spawn_point == null:
		return
	if mana_component != null and axe_throw_cost > 0.0:
		if not mana_component.spend(axe_throw_cost):
			return

	var player := get_parent() as Node2D
	var direction: Vector2 = _get_cast_direction()
	var axe = axe_projectile_scene.instantiate()
	axe.global_position = spell_spawn_point.global_position
	get_tree().current_scene.add_child(axe)

	if axe.has_method("launch"):
		axe.launch(player, direction)
	if axe.has_signal("returned_to_player"):
		axe.returned_to_player.connect(_on_axe_returned)
	if axe.has_signal("direct_enemy_hit"):
		axe.direct_enemy_hit.connect(_on_axe_direct_enemy_hit)
	if axe.has_signal("ground_exploded"):
		axe.ground_exploded.connect(_on_axe_ground_exploded)

	active_axe = axe
	axe_is_available = false
	_flash_axe_feedback(axe_throw_flash_color)

func recall_axe() -> void:
	if active_axe == null or not is_instance_valid(active_axe):
		_on_axe_returned()
		return

	if active_axe.has_method("recall"):
		active_axe.recall()
		_flash_axe_feedback(axe_recall_flash_color)

func _on_axe_returned() -> void:
	active_axe = null
	axe_is_available = true
	_flash_axe_feedback(Color(1, 1, 1, 1))

func _on_axe_direct_enemy_hit(_enemy: Node2D) -> void:
	var player := get_parent() as CharacterBody2D
	var is_grounded: bool = player != null and player.is_on_floor()

	if mana_component != null and axe_ground_direct_mana_reward:
		mana_component.reward_melee_hit(is_grounded)

	if player != null and player.has_method("add_arcane_charge"):
		player.add_arcane_charge(axe_direct_charge_gain)

	_flash_axe_feedback(charged_ground_slash_color if is_grounded else air_slash_color)

func _on_axe_ground_exploded(_position: Vector2) -> void:
	# Explosion is crowd-control damage; intentionally does not build Arcane Charge.
	_flash_axe_feedback(Color(1.0, 0.42, 0.18, 1.0))

func _flash_axe_feedback(color: Color) -> void:
	if slash_sprite == null:
		return

	slash_sprite.self_modulate = color
	slash_sprite.visible = true
	await get_tree().create_timer(0.06).timeout
	if slash_sprite != null and not _attacking:
		slash_sprite.visible = false
		_reset_slash_visual()

func cycle_spell(direction: int) -> void:
	if weapon_loadout != null:
		weapon_loadout.swap_active_slot()
		set_hud_active_spell_name()
		print("Active weapon: ", get_active_spell_name())
		return

	active_spell_index = wrapi(active_spell_index + direction, 0, spell_names.size())
	set_hud_active_spell_name()
	print("Active spell: ", spell_names[active_spell_index])

func _on_weapon_loadout_changed(_primary: String, _secondary: String, _active_weapon: String) -> void:
	set_hud_active_spell_name()


func try_melee() -> void:
	if _attacking or melee_hitbox == null:
		return
	_melee_sequence()

func _melee_sequence() -> void:
	_attacking = true
	_hit_targets.clear()
	var player := get_parent() as CharacterBody2D
	var is_grounded_attack: bool = player != null and player.is_on_floor()
	_configure_melee_reach(is_grounded_attack)
	_configure_slash_visual(is_grounded_attack)
	await get_tree().create_timer(melee_windup).timeout
	if slash_sprite != null:
		slash_sprite.visible = true
	melee_hitbox.monitoring = true
	_check_current_melee_overlaps()
	await get_tree().create_timer(melee_active_time).timeout
	melee_hitbox.monitoring = false
	if slash_sprite != null:
		slash_sprite.visible = false
		_reset_slash_visual()
	await get_tree().create_timer(melee_recovery).timeout
	_attacking = false

func _on_melee_area_entered(area: Area2D) -> void:
	_apply_melee_hit(area)

func _on_melee_body_entered(body: Node2D) -> void:
	_apply_melee_hit(body)

func _check_current_melee_overlaps() -> void:
	if melee_hitbox == null:
		return

	for area in melee_hitbox.get_overlapping_areas():
		_apply_melee_hit(area)

	for body in melee_hitbox.get_overlapping_bodies():
		_apply_melee_hit(body)

func _apply_melee_hit(target: Node) -> void:
	if target == null:
		return

	if _hit_targets.has(target):
		return

	var damage_target: Node = target
	var parent := target.get_parent()

	# Special enemies can reject hits from certain angles. Check the parent first
	# because most collisions enter through Hurtbox areas.
	if parent != null and parent.has_method("can_take_hit_from"):
		if not parent.can_take_hit_from(melee_hitbox.global_position):
			if parent.has_method("on_blocked_hit"):
				parent.on_blocked_hit()
			_hit_targets.append(target)
			return
	elif target.has_method("can_take_hit_from"):
		if not target.can_take_hit_from(melee_hitbox.global_position):
			if target.has_method("on_blocked_hit"):
				target.on_blocked_hit()
			_hit_targets.append(target)
			return

	_hit_targets.append(target)

	var damaged: bool = false

	if damage_target.has_method("take_damage"):
		damage_target.take_damage(melee_damage)
		damaged = true
	elif parent != null and parent.has_method("take_damage"):
		parent.take_damage(melee_damage)
		damaged = true
	else:
		var health := damage_target.get_node_or_null("HealthComponent")
		if health != null and health.has_method("take_damage"):
			health.take_damage(melee_damage)
			damaged = true
		elif parent != null:
			var parent_health := parent.get_node_or_null("HealthComponent")
			if parent_health != null and parent_health.has_method("take_damage"):
				parent_health.take_damage(melee_damage)
				damaged = true

	if damaged:
		var player := get_parent() as CharacterBody2D
		var is_grounded: bool = player != null and player.is_on_floor()

		if mana_component != null:
			mana_component.reward_melee_hit(is_grounded)

		if is_grounded and player != null and player.has_method("add_arcane_charge"):
			player.add_arcane_charge()

		_apply_melee_knockback(target, is_grounded)
		_flash_melee_charge_feedback(is_grounded)


func _flash_melee_charge_feedback(is_grounded: bool) -> void:
	if slash_sprite == null:
		return

	if is_grounded:
		slash_sprite.self_modulate = charged_ground_slash_color
	else:
		slash_sprite.self_modulate = air_slash_color
		_flash_air_slash_extra()

func _flash_air_slash_extra() -> void:
	if slash_sprite == null:
		return

	var previous_scale: Vector2 = slash_sprite.scale
	slash_sprite.scale = air_slash_scale * 1.12
	await get_tree().create_timer(slash_air_flash_time).timeout
	if slash_sprite != null and slash_sprite.visible:
		slash_sprite.scale = previous_scale

func _configure_melee_reach(is_grounded_attack: bool) -> void:
	if melee_hitbox == null:
		return

	var desired_size: Vector2 = grounded_melee_hitbox_size if is_grounded_attack else air_melee_hitbox_size
	var desired_offset: Vector2 = grounded_melee_hitbox_offset if is_grounded_attack else air_melee_hitbox_offset
	melee_hitbox.position = desired_offset

	var collision_shape := melee_hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape == null:
		return

	var rectangle := collision_shape.shape as RectangleShape2D
	if rectangle == null:
		return

	# Duplicate so runtime resizing this player's sword does not resize shared resources elsewhere.
	if not rectangle.resource_local_to_scene:
		rectangle = rectangle.duplicate() as RectangleShape2D
		rectangle.resource_local_to_scene = true
		collision_shape.shape = rectangle

	rectangle.size = desired_size

func _configure_slash_visual(is_grounded_attack: bool) -> void:
	if slash_sprite == null:
		return

	var desired_offset: Vector2 = grounded_melee_hitbox_offset if is_grounded_attack else air_melee_hitbox_offset
	slash_sprite.position = desired_offset
	slash_sprite.scale = grounded_slash_scale if is_grounded_attack else air_slash_scale
	slash_sprite.self_modulate = grounded_slash_color if is_grounded_attack else air_slash_color

func _reset_slash_visual() -> void:
	if slash_sprite == null:
		return

	slash_sprite.position = _original_slash_position
	slash_sprite.scale = _original_slash_scale
	slash_sprite.self_modulate = _original_slash_modulate

func _apply_melee_knockback(target: Node, is_grounded: bool) -> void:
	if target == null:
		return

	var enemy_body := _resolve_knockback_body(target)
	if enemy_body == null:
		return

	var player := get_parent() as Node2D
	if player == null:
		return

	var knockback_direction: Vector2 = (enemy_body.global_position - player.global_position).normalized()
	if knockback_direction.length() <= 0.01:
		knockback_direction = Vector2.RIGHT

	# Keep melee knockback mostly horizontal so sword hits feel arcade/snappy.
	knockback_direction.y *= 0.25
	knockback_direction = knockback_direction.normalized()

	var force: float = melee_knockback_force
	if is_grounded:
		force += grounded_melee_knockback_bonus
	else:
		force += air_melee_knockback_bonus

	if enemy_body.has_method("apply_knockback"):
		enemy_body.apply_knockback(knockback_direction * force)
	elif enemy_body is CharacterBody2D:
		(enemy_body as CharacterBody2D).velocity += knockback_direction * force

func _resolve_knockback_body(target: Node) -> Node2D:
	if target is CharacterBody2D:
		return target as Node2D

	var parent := target.get_parent()
	while parent != null:
		if parent is CharacterBody2D:
			return parent as Node2D
		parent = parent.get_parent()

	if target is Node2D:
		return target as Node2D

	return null

func try_cast_spell() -> void:
	if _cast_cooldown_left > 0.0 or spell_spawn_point == null or mana_component == null:
		return

	var weapon_id := _normalize_weapon_id(_get_active_weapon_id())
	if _cast_weapon(weapon_id):
		var data := WeaponDatabase.get_weapon_data(weapon_id)
		_cast_cooldown_left = float(data.get("cooldown", cast_cooldown))

func _get_active_weapon_id() -> String:
	if weapon_loadout != null:
		return weapon_loadout.get_active_weapon()

	match active_spell_index:
		0: return "arcana_shot"
		1: return "lightning_bolt"
		2: return "fire_blast"
		3: return "ice_shard"
		4: return "black_hole"
		5: return "homing_lightning_charge"
		6: return "fire_spreader"
		7: return "ice_shot"
		8: return "arc_rail"
		9: return "crystal_seeker"
		10: return "will_o_the_wisp"
		11: return "plasma_cannon"
		12: return "steam_lance"
		13: return "magnetic_javelin"
		_: return "arcana_shot"

func _normalize_weapon_id(weapon_id: String) -> String:
	match weapon_id:
		"arcane_shot", "arcane_bolt": return "arcana_shot"
		"ice_shards", "ice_lance": return "ice_shard"
		"fire_bolt": return "fire_blast"
		"black_hole_orb": return "black_hole"
		"homing_chain_bolts", "homing_chain_bolt": return "homing_lightning_charge"
		"crystal_lance": return "crystal_seeker"
		"chain_lance": return "arc_rail"
		"steam_burst": return "steam_lance"
		"thunderstorm_bolt": return "plasma_cannon"
		_: return weapon_id

func _cast_weapon(weapon_id: String) -> bool:
	weapon_id = _normalize_weapon_id(weapon_id)
	if weapon_id == "plasma_cannon":
		return false

	var data := WeaponDatabase.get_weapon_data(weapon_id)
	if data.is_empty():
		return false

	if bool(data.get("exclusive_until_destroyed", false)) and _active_exclusive_projectile != null and is_instance_valid(_active_exclusive_projectile):
		return false

	var cost := _get_weapon_mana_cost(data)
	if not mana_component.spend(cost):
		return false

	var pattern := String(data.get("spawn_pattern", "single"))
	match pattern:
		"spread":
			_spawn_weapon_spread(data, [-28.0, -14.0, 0.0, 14.0, 28.0])
		"shotgun":
			_spawn_weapon_spread(data, [-18.0, -9.0, 0.0, 9.0, 18.0])
		_:
			var projectile := _spawn_weapon_projectile(data, _get_cast_direction(), 1.0)
			if projectile != null and bool(data.get("exclusive_until_destroyed", false)):
				_active_exclusive_projectile = projectile

	return true

func _release_plasma_cannon() -> void:
	if not _charging_plasma:
		return

	_charging_plasma = false
	if spell_spawn_point == null or mana_component == null:
		return

	var data := WeaponDatabase.get_weapon_data("plasma_cannon")
	var max_charge := maxf(float(data.get("charge_time", 3.0)), 0.1)
	var charge_ratio := clampf(_plasma_charge_time / max_charge, 0.25, 1.0)
	var cost := _get_weapon_mana_cost(data) * charge_ratio
	if not mana_component.spend(cost):
		return

	var projectile := _spawn_weapon_projectile(data, _get_cast_direction(), charge_ratio)
	if projectile != null:
		if projectile.has_method("set_charge_ratio"):
			projectile.set_charge_ratio(charge_ratio)
		else:
			projectile.scale *= lerpf(0.75, 1.35, charge_ratio)
	_cast_cooldown_left = float(data.get("cooldown", 1.2))
	_plasma_charge_time = 0.0

func _get_weapon_mana_cost(data: Dictionary) -> float:
	if data.has("mana_cost_fraction") and mana_component != null:
		return mana_component.max_mana * float(data.get("mana_cost_fraction", 0.0))
	return float(data.get("mana_cost", 0.0))

func _spawn_weapon_spread(data: Dictionary, angles: Array[float]) -> void:
	var base := _get_cast_direction()
	for angle in angles:
		_spawn_weapon_projectile(data, base.rotated(deg_to_rad(angle)), 1.0)

func _spawn_weapon_projectile(data: Dictionary, dir: Vector2, charge_ratio: float = 1.0) -> Node:
	var scene_path := String(data.get("scene", ""))
	if scene_path == "":
		return null

	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_warning("Missing projectile scene: " + scene_path)
		return null

	var player := get_parent() as Node2D
	var projectile := packed.instantiate()
	projectile.global_position = spell_spawn_point.global_position
	get_tree().current_scene.add_child(projectile)

	if _object_has_property(projectile, "weapon_id"):
		projectile.set("weapon_id", String(data.get("id", "")))
	if _object_has_property(projectile, "weak_point_bonus_multiplier"):
		projectile.set("weak_point_bonus_multiplier", float(data.get("weak_point_bonus_multiplier", 1.0)))
	if _object_has_property(projectile, "bonus_damage_tags"):
		projectile.set("bonus_damage_tags", data.get("bonus_damage_tags", []))

	if charge_ratio < 1.0 and _object_has_property(projectile, "damage"):
		projectile.set("damage", maxi(1, int(round(float(projectile.get("damage")) * lerpf(0.45, 1.0, charge_ratio)))))

	if projectile.has_method("launch"):
		projectile.launch(player, dir)
	else:
		projectile.rotation = dir.angle()

	return projectile


func _object_has_property(object: Object, property_name: String) -> bool:
	for property in object.get_property_list():
		if String(property.get("name", "")) == property_name:
			return true
	return false

func use_screen_clear() -> void:
	if screen_clears_left <= 0:
		return
	screen_clears_left -= 1
	for enemy in get_tree().get_nodes_in_group("tether_enemies"):
		if not enemy is Node2D:
			continue
		var health := enemy.get_node_or_null("HealthComponent") as HealthComponent
		if health == null:
			continue
		if enemy.is_in_group("boss") or enemy.is_in_group("miniboss"):
			health.take_damage(maxi(1, health.max_health / 6))
		else:
			health.take_damage(999)
	print("Screen clear used. Remaining: ", screen_clears_left)

func _get_cast_direction() -> Vector2:
	var aim_direction := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if aim_direction.length() > 0.01:
		return aim_direction.normalized()

	var joy_aim := _get_joy_vector(2, 3)
	if joy_aim.length() > 0.01:
		return joy_aim.normalized()

	var move_aim := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if move_aim.length() > 0.01:
		return move_aim.normalized()

	var joy_move := _get_joy_vector(0, 1)
	if joy_move.length() > 0.01:
		return joy_move.normalized()

	var player := get_parent()
	if player != null and player.has_method("get_facing_direction"):
		return player.get_facing_direction().normalized()
	return Vector2.RIGHT
	


func launch(new_direction: Vector2) -> void:
	if new_direction.length() <= 0.01:
		new_direction = Vector2.RIGHT

	direction = new_direction.normalized()
	velocity = direction * speed
	rotation = direction.angle()
	
	
func get_active_spell_name() -> String:
	return _display_name_for_weapon(_get_active_weapon_id())

func _display_name_for_weapon(id: String) -> String:
	return WeaponDatabase.get_display_name(id)

	
func set_hud_active_spell_name() -> void:
	var hud = get_tree().current_scene.get_node_or_null("HUD")
	if hud != null and hud.has_method("set_current_spell_text"):
		hud.set_current_spell_text("Current Spell: " + get_active_spell_name())

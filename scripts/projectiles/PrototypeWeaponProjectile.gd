extends Area2D
class_name PrototypeWeaponProjectile

@export_group("Identity")
@export var weapon_id: String = "arcana_shot"
@export var weak_point_bonus_multiplier: float = 1.0
@export var bonus_damage_tags: Array[String] = []

@export_group("Movement")
@export var speed: float = 600.0
@export var lifetime: float = 3.0
@export var sine_amplitude: float = 0.0
@export var sine_frequency: float = 7.0
@export var homing_strength: float = 0.0
@export var ricochet_count: int = 0
@export var uses_gravity: bool = false

@export_group("Damage")
@export var damage: int = 1
@export var pierces: bool = false
@export var chain_radius: float = 0.0
@export var chain_damage: int = 1
@export var explosion_radius: float = 0.0
@export var pull_radius: float = 0.0
@export var pull_strength: float = 0.0
@export var black_hole_traps_enemies: bool = false
@export var black_hole_core_radius: float = 30.0
@export var black_hole_orbit_radius: float = 18.0
@export var damage_over_time: bool = false
@export var dot_damage_per_tick: int = 1
@export var dot_tick_time: float = 0.35

@export_group("Status")
@export var status_effect: String = ""
@export var status_duration: float = 1.2
@export var burn_ticks: int = 4
@export var burn_damage_per_tick: int = 1
@export var burn_tick_time: float = 0.45
@export var knockback_force: float = 0.0

var owner_player: Node2D = null
var direction: Vector2 = Vector2.RIGHT
var velocity: Vector2 = Vector2.ZERO
var time_alive: float = 0.0
var _hit_targets: Array[Node] = []
var _overdrive_weak_point_awarded: Array[Node] = []
var _dot_timer: float = 0.0
var _black_hole_trapped_enemies: Array[Node] = []
var _sine_origin: Vector2 = Vector2.ZERO
var _distance_along_path: float = 0.0

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	_dot_timer = dot_tick_time

	await get_tree().create_timer(lifetime).timeout
	if is_instance_valid(self):
		queue_free()

func _exit_tree() -> void:
	_release_black_hole_trapped_enemies()

func launch(from_player: Node2D, aim_direction: Vector2) -> void:
	owner_player = from_player
	direction = aim_direction.normalized() if aim_direction.length() > 0.01 else Vector2.RIGHT
	velocity = direction * speed
	rotation = direction.angle()
	_sine_origin = global_position
	_distance_along_path = 0.0

func set_charge_ratio(charge_ratio: float) -> void:
	charge_ratio = clampf(charge_ratio, 0.25, 1.0)
	damage = maxi(1, int(round(float(damage) * lerpf(0.45, 1.0, charge_ratio))))
	scale *= lerpf(0.75, 1.35, charge_ratio)
	knockback_force *= lerpf(0.5, 1.0, charge_ratio)
	if explosion_radius > 0.0:
		explosion_radius *= lerpf(0.65, 1.0, charge_ratio)

func _physics_process(delta: float) -> void:
	time_alive += delta

	if homing_strength > 0.0:
		_apply_homing(delta)

	if uses_gravity:
		velocity.y += gravity * delta

	if sine_amplitude > 0.0 and homing_strength <= 0.0 and not uses_gravity:
		# Move along a straight centerline, then offset from that centerline with a real sine wave.
		# The old version added sine_offset * delta, which reduced a 42 px wave to only a few pixels.
		_distance_along_path += speed * delta
		var side: Vector2 = Vector2(-direction.y, direction.x)
		var centerline_position: Vector2 = _sine_origin + direction * _distance_along_path
		var wave_offset: Vector2 = side * sin(time_alive * sine_frequency) * sine_amplitude
		global_position = centerline_position + wave_offset
	else:
		global_position += velocity * delta

	if velocity.length() > 0.01:
		rotation = velocity.angle()

	if pull_radius > 0.0:
		_apply_pull(delta)

	if damage_over_time:
		_apply_damage_over_time(delta)

func _on_area_entered(area: Area2D) -> void:
	_try_hit(area)

func _on_body_entered(body: Node2D) -> void:
	if body == owner_player:
		return

	var enemy := _resolve_enemy(body)
	if enemy != null:
		_try_hit(body)
		return

	if ricochet_count > 0:
		ricochet_count -= 1
		velocity = velocity.bounce(Vector2.UP)
		direction = velocity.normalized()
		return

	if explosion_radius > 0.0:
		_explode()
	queue_free()

func _try_hit(target: Node) -> void:
	if target == null or target == owner_player:
		return
	if _hit_targets.has(target):
		return

	var enemy := _resolve_enemy(target)
	if enemy == null:
		return

	_hit_targets.append(target)
	var hit_landed := _damage_enemy(enemy, damage)

	if hit_landed and chain_radius > 0.0:
		_chain_from(enemy)

	if hit_landed and explosion_radius > 0.0:
		_explode()

	if not pierces and weapon_id != "black_hole":
		queue_free()

func _damage_enemy(enemy: Node2D, base_amount: int) -> bool:
	if enemy == null:
		return false

	if enemy.has_method("can_take_hit_from") and not enemy.can_take_hit_from(global_position):
		if enemy.has_method("on_blocked_hit"):
			enemy.on_blocked_hit()
		return false

	var weak_point_hit := _has_exposed_weak_point(enemy)
	var final_amount := _calculate_final_damage(enemy, base_amount)

	if enemy.has_method("take_damage"):
		enemy.take_damage(final_amount)
	else:
		var health := enemy.get_node_or_null("HealthComponent")
		if health != null and health.has_method("take_damage"):
			health.take_damage(final_amount)
		else:
			return false

	if status_effect != "":
		_apply_status(enemy)

	if knockback_force > 0.0:
		_apply_knockback(enemy)

	if weak_point_hit:
		_award_weak_point_overdrive(enemy)

	return true

func _award_weak_point_overdrive(enemy: Node2D) -> void:
	if owner_player == null:
		return

	if _overdrive_weak_point_awarded.has(enemy):
		return

	_overdrive_weak_point_awarded.append(enemy)

	if owner_player.has_method("add_overdrive_charge"):
		owner_player.add_overdrive_charge(1)

func _calculate_final_damage(enemy: Node2D, base_amount: int) -> int:
	var final_amount := base_amount

	if weak_point_bonus_multiplier > 1.0 and _has_exposed_weak_point(enemy):
		final_amount = maxi(1, int(ceil(float(final_amount) * weak_point_bonus_multiplier)))

	if bonus_damage_tags.has("cyber") and _is_cyber_enemy(enemy):
		final_amount += 1

	return final_amount

func _has_exposed_weak_point(enemy: Node2D) -> bool:
	if enemy.has_method("is_weak_point_exposed"):
		return bool(enemy.call("is_weak_point_exposed", global_position))

	var armor_open_value = enemy.get("armor_open_left")
	if armor_open_value != null and float(armor_open_value) > 0.0:
		return true

	var lower_name := enemy.name.to_lower()
	if lower_name.contains("wyvern") and enemy.has_method("can_take_hit_from"):
		return enemy.can_take_hit_from(global_position)

	return false

func _is_cyber_enemy(enemy: Node2D) -> bool:
	var lower_name := enemy.name.to_lower()
	return lower_name.contains("cyber") or lower_name.contains("chrome") or lower_name.contains("wyvern") or enemy.is_in_group("cyber_enemies")

func _apply_status(enemy: Node2D) -> void:
	match status_effect:
		"burn":
			if enemy.has_method("apply_burn"):
				enemy.apply_burn(burn_ticks, burn_damage_per_tick, burn_tick_time)
			elif enemy.has_method("burn"):
				enemy.burn(float(burn_ticks) * burn_tick_time)
		"freeze":
			if enemy.has_method("apply_freeze"):
				enemy.apply_freeze(status_duration)
			elif enemy.has_method("freeze"):
				enemy.freeze(status_duration)
		"confuse":
			if enemy.has_method("apply_confuse"):
				enemy.apply_confuse(status_duration)
			elif enemy.has_method("apply_slow"):
				enemy.apply_slow(0.45, status_duration)
		"scald":
			if enemy.has_method("apply_burn"):
				enemy.apply_burn(2, 1, 0.5)
			if enemy.has_method("apply_slow"):
				enemy.apply_slow(0.65, status_duration)
		"stun":
			if enemy.has_method("apply_freeze"):
				enemy.apply_freeze(status_duration)
			elif enemy.has_method("freeze"):
				enemy.freeze(status_duration)

func _chain_from(first_enemy: Node2D) -> void:
	var chained := 0
	for node in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := node as Node2D
		if enemy == null or enemy == first_enemy:
			continue

		if first_enemy.global_position.distance_to(enemy.global_position) <= chain_radius:
			_damage_enemy(enemy, chain_damage)
			chained += 1
			if chained >= 3:
				return

func _explode() -> void:
	for node in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := node as Node2D
		if enemy == null:
			continue

		if global_position.distance_to(enemy.global_position) <= explosion_radius:
			_damage_enemy(enemy, damage)

func _apply_pull(delta: float) -> void:
	for node in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := node as Node2D
		if enemy == null:
			continue

		var to_center: Vector2 = global_position - enemy.global_position
		var distance: float = to_center.length()

		if distance > pull_radius:
			if black_hole_traps_enemies:
				_set_black_hole_trapped(enemy, false)
			continue

		if distance <= 0.01:
			if black_hole_traps_enemies:
				_trap_enemy_in_black_hole(enemy, delta)
			continue

		if black_hole_traps_enemies:
			# Stronger pull near the center, then pin enemies once they reach the core.
			# This makes Black Hole feel like a trap, not just a gentle vacuum.
			var pull_ratio: float = 1.0 - clampf(distance / pull_radius, 0.0, 1.0)
			var current_pull_speed: float = pull_strength * lerpf(0.45, 1.65, pull_ratio)
			var move_amount: float = minf(distance, current_pull_speed * delta)
			enemy.global_position += to_center.normalized() * move_amount

			if enemy is CharacterBody2D:
				(enemy as CharacterBody2D).velocity = Vector2.ZERO

			_set_black_hole_trapped(enemy, distance <= black_hole_core_radius)

			if distance <= black_hole_core_radius:
				_trap_enemy_in_black_hole(enemy, delta)
		else:
			enemy.global_position += to_center.normalized() * pull_strength * delta

func _trap_enemy_in_black_hole(enemy: Node2D, delta: float) -> void:
	if enemy == null:
		return

	var angle: float = time_alive * 7.5 + float(enemy.get_instance_id() % 628) * 0.01
	var trapped_offset := Vector2(cos(angle), sin(angle)) * black_hole_orbit_radius
	enemy.global_position = enemy.global_position.lerp(global_position + trapped_offset, clampf(delta * 18.0, 0.0, 1.0))

	if enemy is CharacterBody2D:
		(enemy as CharacterBody2D).velocity = Vector2.ZERO

	_set_black_hole_trapped(enemy, true)

func _set_black_hole_trapped(enemy: Node2D, trapped: bool) -> void:
	if enemy == null:
		return

	if enemy.has_method("set_black_hole_trapped"):
		enemy.set_black_hole_trapped(trapped)

	if trapped:
		if not _black_hole_trapped_enemies.has(enemy):
			_black_hole_trapped_enemies.append(enemy)
	else:
		_black_hole_trapped_enemies.erase(enemy)

func _release_black_hole_trapped_enemies() -> void:
	for enemy in _black_hole_trapped_enemies:
		if is_instance_valid(enemy) and enemy.has_method("set_black_hole_trapped"):
			enemy.set_black_hole_trapped(false)
	_black_hole_trapped_enemies.clear()

func _apply_damage_over_time(delta: float) -> void:
	_dot_timer -= delta
	if _dot_timer > 0.0:
		return
	_dot_timer = dot_tick_time

	for node in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := node as Node2D
		if enemy == null:
			continue

		if pull_radius > 0.0 and global_position.distance_to(enemy.global_position) <= pull_radius:
			_damage_enemy(enemy, dot_damage_per_tick)

func _apply_homing(delta: float) -> void:
	var target := _find_nearest_enemy()
	if target == null:
		return

	var desired_dir: Vector2 = (target.global_position - global_position).normalized()
	var current_dir: Vector2 = velocity.normalized()
	var new_dir: Vector2 = current_dir.lerp(desired_dir, homing_strength * delta).normalized()
	velocity = new_dir * speed
	direction = new_dir

func _find_nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_distance: float = INF

	for node in get_tree().get_nodes_in_group("tether_enemies"):
		var enemy := node as Node2D
		if enemy == null:
			continue

		var distance: float = global_position.distance_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy

	return best

func _apply_knockback(enemy: Node2D) -> void:
	var dir: Vector2 = (enemy.global_position - global_position).normalized()
	if dir.length() <= 0.01:
		dir = direction

	if enemy.has_method("apply_knockback"):
		enemy.apply_knockback(dir * knockback_force)
	elif enemy is CharacterBody2D:
		(enemy as CharacterBody2D).velocity += dir * knockback_force

func _resolve_enemy(target: Node) -> Node2D:
	var node: Node = target

	while node != null:
		if node is Node2D and node.is_in_group("tether_enemies"):
			return node as Node2D
		node = node.get_parent()

	return null

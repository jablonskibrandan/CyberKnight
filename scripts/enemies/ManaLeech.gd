extends BaseEnemy
class_name ManaLeech

enum LeechState {
	CHASE,
	TELEGRAPH,
	DRAIN
}

@export_group("Movement")
@export var aggro_range: float = 520.0
@export var orbit_distance: float = 95.0
@export var move_speed: float = 125.0
@export var gnat_wobble: float = 28.0
@export var gnat_wobble_speed: float = 5.0

@export_group("Drain")
@export var drain_radius: float = 78.0
@export var telegraph_time: float = 0.65
@export var drain_time: float = 1.25
@export var cooldown_time: float = 1.1
@export var mana_drain_per_second: float = 22.0

@export_group("Visuals")
@export var telegraph_color: Color = Color(0.2, 1.0, 0.85, 0.25)
@export var active_drain_color: Color = Color(0.65, 0.15, 1.0, 0.38)

var _state: LeechState = LeechState.CHASE
var _state_timer: float = 0.0
var _cooldown_left: float = 0.0
var _time_alive: float = 0.0
var _dead: bool = false
var _drain_ring: Line2D

func _ready() -> void:
	super._ready()
	_create_drain_ring()

func _physics_process(delta: float) -> void:
	if _dead or is_black_hole_trapped:
		move_and_slide()
		return

	_find_references()
	_time_alive += delta
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)

	match _state:
		LeechState.CHASE:
			_update_chase(delta)
			if player != null and get_distance_to_player() <= drain_radius * 1.15 and _cooldown_left <= 0.0:
				_enter_telegraph()
		LeechState.TELEGRAPH:
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_drain()
		LeechState.DRAIN:
			velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
			_state_timer -= delta
			_apply_mana_drain(delta)
			if _state_timer <= 0.0:
				_enter_chase()

	move_and_slide()
	face_player()
	_update_ring_visual()

func _update_chase(delta: float) -> void:
	if player == null or get_distance_to_player() > aggro_range:
		velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
		return

	var to_player := player.global_position - global_position
	var desired := player.global_position - to_player.normalized() * orbit_distance
	var perpendicular := Vector2(-to_player.y, to_player.x).normalized() * sin(_time_alive * gnat_wobble_speed) * gnat_wobble
	desired += perpendicular
	velocity = velocity.move_toward((desired - global_position).limit_length(move_speed), 700.0 * delta)

func _enter_telegraph() -> void:
	_state = LeechState.TELEGRAPH
	_state_timer = telegraph_time
	if _drain_ring != null:
		_drain_ring.visible = true
		_drain_ring.default_color = telegraph_color

func _enter_drain() -> void:
	_state = LeechState.DRAIN
	_state_timer = drain_time
	if _drain_ring != null:
		_drain_ring.visible = true
		_drain_ring.default_color = active_drain_color

func _enter_chase() -> void:
	_state = LeechState.CHASE
	_cooldown_left = cooldown_time
	if _drain_ring != null:
		_drain_ring.visible = false

func _apply_mana_drain(delta: float) -> void:
	if player == null:
		return
	if global_position.distance_squared_to(player.global_position) > drain_radius * drain_radius:
		return

	var amount := mana_drain_per_second * delta
	var mana_node := player.get_node_or_null("ManaComponent")
	if mana_node != null and mana_node.has_method("spend_without_regen_delay"):
		mana_node.spend_without_regen_delay(amount)
	elif player.has_method("drain_force_field_mana"):
		player.drain_force_field_mana(delta)

func _create_drain_ring() -> void:
	_drain_ring = Line2D.new()
	_drain_ring.name = "DrainRing"
	_drain_ring.width = 3.0
	_drain_ring.closed = true
	_drain_ring.visible = false
	_drain_ring.z_index = 20
	add_child(_drain_ring)
	for i in range(48):
		var angle := TAU * float(i) / 48.0
		_drain_ring.add_point(Vector2(cos(angle), sin(angle)) * drain_radius)

func _update_ring_visual() -> void:
	if _drain_ring == null or not _drain_ring.visible:
		return
	var pulse := 1.0 + sin(_time_alive * 8.0) * 0.05
	_drain_ring.scale = Vector2.ONE * pulse

func is_dead() -> bool:
	return _dead or (health_component != null and health_component.current_health <= 0)

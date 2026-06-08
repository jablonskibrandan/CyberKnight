extends Camera2D

@export var player: Node2D

@export_group("Horizontal Follow")
@export var left_deadzone: float = 120.0
@export var right_deadzone: float = 140.0
@export var follow_speed: float = 900.0
@export var look_ahead: float = 09.0

@export_group("Vertical Follow")
@export var vertical_follow_enabled: bool = true
@export var fixed_y: float = 0.0
@export var vertical_deadzone: float = 70.0
@export var vertical_follow_speed: float = 700.0

@export_group("Screen Shake")
@export var shake_decay: float = 12.0

@export_group("Camera Settings")
@export var y_offset: float = -275;

var horizontal_locked: bool = false
var locked_x: float = 0.0

var shake_strength: float = 0.0
var base_position: Vector2
var facing_dir: float = 1.0

func _ready() -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Node2D

	base_position = global_position
	
	if player != null:
		global_position.x = player.global_position.x
		global_position.y = player.global_position.y + y_offset
		fixed_y = global_position.y
		

	if fixed_y == 0.0:
		fixed_y = global_position.y

func _process(delta: float) -> void:
	if player == null:
		return

	_update_facing()
	_update_horizontal(delta)
	_update_vertical(delta)
	_apply_shake(delta)

func _update_facing() -> void:
	if "facing_direction" in player:
		var facing = player.facing_direction
		if absf(facing.x) > 0.01:
			facing_dir = signf(facing.x)

func _update_horizontal(delta: float) -> void:
	var target_x := global_position.x
	var right_limit := global_position.x + right_deadzone
	var left_limit := global_position.x - left_deadzone
	var player_x := player.global_position.x
	
	if horizontal_locked:
		global_position.x = locked_x
		return

	if player_x > right_limit:
		target_x = player_x - right_deadzone

	if player_x < left_limit:
		target_x = player_x + left_deadzone

	global_position.x = move_toward(
		global_position.x,
		target_x,
		follow_speed * delta
	)
	
func _update_vertical(delta: float) -> void:
	if not vertical_follow_enabled:
		global_position.y = fixed_y
		return

	var camera_y: float = global_position.y
	var player_y: float = player.global_position.y

	# Player position relative to camera center.
	# Negative = player is above camera center.
	# Positive = player is below camera center.
	var relative_y: float = player_y - camera_y

	var upper_limit: float = -260.0
	var lower_limit: float = 180.0

	var target_y: float = camera_y

	if relative_y < upper_limit:
		# Player is too high on screen, pan camera upward.
		target_y = player_y - upper_limit
	elif relative_y > lower_limit:
		# Player is too low on screen, pan camera downward.
		target_y = player_y - lower_limit
	else:
		return

	global_position.y = move_toward(
		global_position.y,
		target_y,
		vertical_follow_speed * delta
	)

func _apply_shake(delta: float) -> void:
	if shake_strength <= 0.01:
		offset = Vector2.ZERO
		shake_strength = 0.0
		return

	shake_strength = move_toward(shake_strength, 0.0, shake_decay * delta)

	offset = Vector2(
		randf_range(-shake_strength, shake_strength),
		randf_range(-shake_strength, shake_strength)
	)

func add_shake(amount: float) -> void:
	shake_strength = maxf(shake_strength, amount)
	
func set_horizontal_lock(value: bool, x_position: float = 0.0) -> void:
	horizontal_locked = value
	locked_x = x_position

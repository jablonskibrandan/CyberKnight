extends Area2D
class_name GemPickup

@export var amount: int = 1

@export var magnet_radius: float = 150.0
@export var collect_radius: float = 18.0
@export var magnet_acceleration: float = 1200.0
@export var max_magnet_speed: float = 520.0

@export var bob_height: float = 4.0
@export var bob_speed: float = 3.0

var scatter_velocity: Vector2 = Vector2.ZERO

var _velocity: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _collected: bool = false
var _player: Node2D = null

@onready var label: Label = get_node_or_null("Label") as Label
@onready var icon: Polygon2D = get_node_or_null("Icon") as Polygon2D
@onready var glow: Polygon2D = get_node_or_null("Glow") as Polygon2D
@onready var outline: Polygon2D = get_node_or_null("Outline") as Polygon2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

	if label != null:
		label.text = "+%d" % amount
		label.visible = false


func configure(new_amount: int) -> void:
	amount = maxi(new_amount, 1)

	if label != null:
		label.text = "+%d" % amount


func _physics_process(delta: float) -> void:
	if _collected:
		return

	_time += delta

	if _player == null or not is_instance_valid(_player):
		_player = _find_player()

	# Initial scatter/pop movement from drops.
	if scatter_velocity.length() > 1.0:
		global_position += scatter_velocity * delta
		scatter_velocity = scatter_velocity.move_toward(Vector2.ZERO, 700.0 * delta)

	var is_magnetizing := false

	if _player != null:
		var to_player := _player.global_position - global_position
		var distance_squared := to_player.length_squared()
		var collect_radius_squared := collect_radius * collect_radius
		var magnet_radius_squared := magnet_radius * magnet_radius

		if distance_squared <= collect_radius_squared:
			_collect()
			return

		if distance_squared <= magnet_radius_squared:
			is_magnetizing = true

			var desired_direction := to_player.normalized()
			_velocity += desired_direction * magnet_acceleration * delta
			_velocity = _velocity.limit_length(max_magnet_speed)

			global_position += _velocity * delta

	# Do not snap back to the original spawn position.
	# When the player leaves magnet range, just slow the gem down where it is.
	if not is_magnetizing:
		_velocity = _velocity.move_toward(Vector2.ZERO, 600.0 * delta)

	_update_visual_bob()
	_update_visual_pulse()


func _update_visual_bob() -> void:
	var bob_offset := sin(_time * bob_speed) * bob_height

	if icon != null:
		icon.position.y = bob_offset

	if glow != null:
		glow.position.y = bob_offset

	if outline != null:
		outline.position.y = bob_offset

	if label != null:
		label.position.y = bob_offset - 18.0


func _update_visual_pulse() -> void:
	if glow != null:
		glow.scale = Vector2.ONE * (1.0 + 0.1 * sin(_time * 7.0))

	if outline != null:
		if _player == null or not is_instance_valid(_player):
			outline.visible = false
		else:
			var distance_squared := global_position.distance_squared_to(_player.global_position)
			outline.visible = distance_squared <= magnet_radius * magnet_radius


func _on_body_entered(body: Node) -> void:
	if _is_player(body):
		_collect()


func _on_area_entered(area: Area2D) -> void:
	if _is_player(area):
		_collect()
		return

	if area.owner != null and _is_player(area.owner):
		_collect()


func _collect() -> void:
	if _collected:
		return

	_collected = true

	# This project uses CurrencyWallet as a static script class, not an Autoload.
	var new_total := CurrencyWallet.add_gems(amount)

	_update_hud_currency(new_total)

	queue_free()


func _update_hud_currency(new_total: int) -> void:
	var hud := _find_hud()

	if hud == null:
		return

	if hud.has_method("set_currency"):
		hud.set_currency(new_total)

	if hud.has_method("pulse_currency"):
		hud.pulse_currency()


func _find_hud() -> Node:
	var scene := get_tree().current_scene

	if scene == null:
		return null

	var hud := scene.get_node_or_null("HUD")

	if hud != null:
		return hud

	return scene.find_child("HUD", true, false)


func _find_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")

	if not players.is_empty() and players[0] is Node2D:
		return players[0] as Node2D

	var scene := get_tree().current_scene

	if scene != null:
		var found := scene.find_child("Player", true, false)

		if found is Node2D:
			return found as Node2D

	return null


func _is_player(node: Node) -> bool:
	if node == null:
		return false

	if node.is_in_group("player"):
		return true

	if node.name == "Player":
		return true

	if node.owner != null:
		if node.owner.is_in_group("player"):
			return true

		if node.owner.name == "Player":
			return true

	return false

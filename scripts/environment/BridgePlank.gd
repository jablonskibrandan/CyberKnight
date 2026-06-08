extends StaticBody2D

@export var sag_distance: float = 18.0
@export var sag_speed: float = 9.0
@export var return_speed: float = 5.0
@export var player_group: String = "player"

var _rest_y: float
var _target_offset: float = 0.0
var _players_on: int = 0

@onready var trigger: Area2D = get_node_or_null("PlayerDetector") as Area2D

func _ready() -> void:
	_rest_y = position.y
	if trigger != null:
		trigger.body_entered.connect(_on_body_entered)
		trigger.body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	_target_offset = sag_distance if _players_on > 0 else 0.0
	var speed: float = sag_speed if _players_on > 0 else return_speed
	position.y = move_toward(position.y, _rest_y + _target_offset, speed * sag_distance * delta)

func _on_body_entered(body: Node2D) -> void:
	if _is_player(body):
		_players_on += 1

func _on_body_exited(body: Node2D) -> void:
	if _is_player(body):
		_players_on = maxi(_players_on - 1, 0)

func _is_player(body: Node) -> bool:
	return body != null and (body.is_in_group(player_group) or body is PlayerController)

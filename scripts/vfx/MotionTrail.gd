extends Line2D

@export var target_path: NodePath
@export var max_points: int = 12
@export var point_lifetime: float = 0.35
@export var trail_width: float = 6.0
@export var trail_color: Color = Color(0.45, 0.85, 1.0, 0.55)

var target: Node2D = null
var points_data: Array[Dictionary] = []

func _ready() -> void:
	top_level = true
	width = trail_width
	default_color = trail_color
	z_index = 400

	if target_path != NodePath():
		target = get_node_or_null(target_path) as Node2D

func _process(delta: float) -> void:
	if target == null:
		return

	points_data.append({
		"pos": target.global_position,
		"life": point_lifetime
	})

	while points_data.size() > max_points:
		points_data.pop_front()

	for point_data in points_data:
		point_data["life"] = float(point_data["life"]) - delta

	points_data = points_data.filter(func(point_data: Dictionary) -> bool:
		return float(point_data["life"]) > 0.0
	)

	clear_points()

	for point_data in points_data:
		add_point(point_data["pos"])

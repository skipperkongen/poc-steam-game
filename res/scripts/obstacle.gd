extends Area2D
## Obstacle: falls from top, type (car/cyclist/statue) drawn as shapes.
## Reports collision to pigeon; can trigger near_miss when passing by.

enum ObstacleType { CAR, CYCLIST, STATUE }

var obstacle_type: ObstacleType
var fall_speed: float = 120.0
var viewport_size: Vector2
var pigeon: Node2D

const NEAR_MISS_CHECK_DISTANCE := 42.0
const OBSTACLE_SCALE := 1.45
var near_miss_emitted: bool = false


func _ready() -> void:
	viewport_size = Vector2(get_viewport_rect().size)
	obstacle_type = [ObstacleType.CAR, ObstacleType.CYCLIST, ObstacleType.STATUE][randi() % 3]
	body_entered.connect(_on_body_entered)
	collision_layer = 2
	collision_mask = 1
	# Get pigeon reference from Main (parent of parent is Main when we're under ObstacleContainer)
	var main: Node2D = get_tree().current_scene
	pigeon = main.get_node_or_null("Pigeon")
	if not pigeon and main.get_child_count() > 0:
		for c in main.get_children():
			if c is Area2D and c.has_signal("near_miss"):
				pigeon = c
				break


func set_fall_speed(speed: float) -> void:
	fall_speed = speed


func _process(delta: float) -> void:
	position.y += fall_speed * delta
	# Near miss: when we're roughly at pigeon height and close horizontally
	if pigeon and not near_miss_emitted:
		var py: float = pigeon.global_position.y
		if abs(global_position.y - py) < NEAR_MISS_CHECK_DISTANCE:
			var dx: float = abs(global_position.x - pigeon.global_position.x)
			if dx < NEAR_MISS_CHECK_DISTANCE and dx > 2.0:
				if pigeon.has_method("check_near_miss"):
					pigeon.check_near_miss(global_position)
				near_miss_emitted = true
	if position.y > viewport_size.y + 60.0:
		queue_free()
	queue_redraw()


func _on_body_entered(_body: Node2D) -> void:
	pass  # Main's pigeon listens to hit; collision is handled by Area2D


func _draw() -> void:
	match obstacle_type:
		ObstacleType.CAR:
			_draw_car()
		ObstacleType.CYCLIST:
			_draw_cyclist()
		ObstacleType.STATUE:
			_draw_statue()


func _draw_car() -> void:
	var w: float = 36.0 * OBSTACLE_SCALE
	var h: float = 18.0 * OBSTACLE_SCALE
	draw_rect(Rect2(-w/2, -h/2, w, h), Color(0.6, 0.2, 0.2))
	draw_rect(Rect2(-w/2 + 6, -h/2 + 3, 17, 14), Color(0.7, 0.8, 0.9))
	draw_rect(Rect2(w/2 - 23, -h/2 + 3, 17, 14), Color(0.7, 0.8, 0.9))
	draw_rect(Rect2(-w/2, -h/2 - 6, 12, 9), Color(0.25, 0.25, 0.3))


func _draw_cyclist() -> void:
	var r: float = 12.0 * OBSTACLE_SCALE
	draw_circle(Vector2(0, 0), r, Color(0.2, 0.2, 0.25))
	draw_arc(Vector2(0, 0), r, 0, TAU, 8, Color(0.4, 0.4, 0.5))
	draw_rect(Rect2(-6, -26, 12, 20), Color(0.3, 0.5, 0.6))
	draw_circle(Vector2(0, -29), 6, Color(0.9, 0.85, 0.7))


func _draw_statue() -> void:
	var s: float = OBSTACLE_SCALE
	draw_rect(Rect2(-10*s, 8*s, 20*s, 12*s), Color(0.45, 0.42, 0.4))
	draw_rect(Rect2(-6*s, -16*s, 12*s, 24*s), Color(0.55, 0.52, 0.5))
	draw_circle(Vector2(0, -22*s), 8*s, Color(0.55, 0.52, 0.5))

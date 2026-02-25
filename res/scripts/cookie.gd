extends Area2D
## Cookie: falder ned, giver ekstra point når duen rammer den (area_entered).

signal collected(points: int)

const FALL_SPEED: float = 150.0
const POINTS: int = 5

var viewport_size: Vector2


func _ready() -> void:
	viewport_size = Vector2(get_viewport_rect().size)
	area_entered.connect(_on_area_entered)
	collision_layer = 4
	collision_mask = 1


func _process(delta: float) -> void:
	position.y += FALL_SPEED * delta
	if position.y > viewport_size.y + 40.0:
		queue_free()
	queue_redraw()


func _on_area_entered(area: Area2D) -> void:
	# Identify pigeon by its "hit" signal (avoids name mismatch on restart, e.g. Pigeon2)
	if area.has_signal("hit"):
		collected.emit(POINTS)
		queue_free()


func _draw() -> void:
	var base_color: Color = Color(0.8, 0.65, 0.4)
	draw_circle(Vector2.ZERO, 12.0, base_color)
	var chip_color: Color = Color(0.35, 0.2, 0.1)
	var chips: PackedVector2Array = [
		Vector2(-4, -2),
		Vector2(3, 1),
		Vector2(1, -5),
		Vector2(-2, 4),
		Vector2(5, -1),
	]
	for off in chips:
		draw_circle(off, 2.0, chip_color)

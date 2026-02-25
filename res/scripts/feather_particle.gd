extends Node2D
## Small feather particle for near-miss effect. Fades and deletes after lifetime.

var lifetime: float = 0.8
var elapsed: float = 0.0
var velocity: Vector2


func _ready() -> void:
	velocity = Vector2(randf_range(-60, 60), randf_range(-80, -20))


func set_lifetime(t: float) -> void:
	lifetime = t


func _process(delta: float) -> void:
	elapsed += delta
	position += velocity * delta
	velocity.y += 80.0 * delta
	queue_redraw()
	if elapsed >= lifetime:
		queue_free()


func _draw() -> void:
	var alpha: float = 1.0 - (elapsed / lifetime)
	var c: Color = Color(0.7, 0.65, 0.6, alpha)
	var pts: PackedVector2Array = [
		Vector2(0, 0),
		Vector2(4, -8),
		Vector2(2, -6),
	]
	draw_colored_polygon(pts, c)

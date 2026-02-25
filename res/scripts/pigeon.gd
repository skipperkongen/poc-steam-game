extends Area2D
## Pigeon: horizontal movement at bottom, drawn as a simple pigeon shape, emits hit / near_miss.

signal hit
signal near_miss

const MOVE_SPEED := 280.0
const NEAR_MISS_DISTANCE := 28.0
const COO_CHANCE_PER_SECOND := 0.15
const COO_DURATION := 1.2

var viewport_size: Vector2
var coo_timer: float = 0.0
var coo_visible: bool = false


func _ready() -> void:
	viewport_size = Vector2(get_viewport_rect().size)
	# Area2D vs Area2D → brug area_entered (body_entered er kun for RigidBody2D/CharacterBody2D)
	area_entered.connect(_on_area_entered)
	collision_layer = 1
	collision_mask = 2


func _process(delta: float) -> void:
	if not coo_visible:
		coo_timer += delta
		if coo_timer >= 1.0 / COO_CHANCE_PER_SECOND:
			coo_timer = 0.0
			if randf() < COO_CHANCE_PER_SECOND:
				coo_visible = true
	else:
		coo_timer += delta
		if coo_timer >= COO_DURATION:
			coo_timer = 0.0
			coo_visible = false

	var move := 0.0
	if Input.is_action_pressed("move_left"):
		move -= 1.0
	if Input.is_action_pressed("move_right"):
		move += 1.0
	position.x += move * MOVE_SPEED * delta
	position.x = clampf(position.x, 20.0, viewport_size.x - 20.0)
	queue_redraw()


func _on_area_entered(_area: Area2D) -> void:
	hit.emit()


func _draw() -> void:
	# Due: krop, hoved, næb, øje, hale – set fra siden (vender til højre)
	var body_c: Color = Color(0.52, 0.48, 0.55)
	var outline_c: Color = Color(0.35, 0.32, 0.4)
	var beak_c: Color = Color(0.6, 0.5, 0.45)
	var eye_c: Color = Color(0.15, 0.15, 0.2)

	# Krop (oval/cirkel)
	draw_circle(Vector2(-2, 2), 14, body_c)
	draw_arc(Vector2(-2, 2), 14, 0, TAU, 24, outline_c)

	# Hale (små fjer-bagtil)
	var tail_pts: PackedVector2Array = [
		Vector2(-16, -4),
		Vector2(-20, 0),
		Vector2(-16, 4),
	]
	draw_colored_polygon(tail_pts, body_c)
	draw_polyline(tail_pts, outline_c)

	# Hoved
	draw_circle(Vector2(10, -6), 8, body_c)
	draw_arc(Vector2(10, -6), 8, 0, TAU, 16, outline_c)

	# Næb (lille trekant til højre)
	var beak_pts: PackedVector2Array = [
		Vector2(20, -6),
		Vector2(16, -9),
		Vector2(16, -3),
	]
	draw_colored_polygon(beak_pts, beak_c)
	draw_polyline(beak_pts, outline_c)

	# Øje
	draw_circle(Vector2(12, -8), 2.5, eye_c)
	draw_circle(Vector2(12.5, -8.5), 0.8, Color(0.95, 0.95, 1.0))

	# "COO!" over hovedet
	if coo_visible:
		var font: Font = ThemeDB.get_fallback_font()
		var font_size: int = 16
		var coo: String = "COO!"
		var ts: Vector2 = font.get_string_size(coo, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		draw_string(font, Vector2(-ts.x * 0.5, -28), coo, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)


func check_near_miss(obstacle_global_pos: Vector2) -> void:
	var d: float = global_position.distance_to(obstacle_global_pos)
	if d < NEAR_MISS_DISTANCE and d > 0.1:
		near_miss.emit()

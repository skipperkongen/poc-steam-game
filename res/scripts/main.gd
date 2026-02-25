extends Node2D
## Main game scene: game state, spawner, difficulty, background.
## Connects Pigeon + Obstacles + UI. Handles start/pause/game over.

# Signals to UI
signal game_started
signal game_over(score: int, highscore: int)
signal score_updated(score: int, highscore: int)
signal pause_changed(paused: bool)

# Difficulty: every DIFFICULTY_INTERVAL seconds we scale up
const DIFFICULTY_INTERVAL := 10.0
const BASE_SPAWN_INTERVAL := 1.1
const MIN_SPAWN_INTERVAL := 0.18
const BASE_FALL_SPEED := 200.0
const MAX_FALL_SPEED := 520.0
# Safe zone: don't spawn in bottom 25% (pigeon area)
const SAFE_ZONE_RATIO := 0.25

# PackedScene refs (set in editor or by path)
var PigeonScene: PackedScene
var ObstacleScene: PackedScene
var CookieScene: PackedScene

var bonus_score: int = 0

@onready var pigeon_spawn: Marker2D = $PigeonSpawn
@onready var obstacle_container: Node2D = $ObstacleContainer
@onready var ui: CanvasLayer = $UI
@onready var spawn_timer: Timer = $SpawnTimer
@onready var soundtrack_player: AudioStreamPlayer = $Soundtrack

var game_running := false
var game_paused := false
var score := 0
var score_timer: float = 0.0
var highscore := 0
var pigeon: Node2D = null
var viewport_size: Vector2
var difficulty_level: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input_actions()
	viewport_size = Vector2(get_viewport_rect().size)
	PigeonScene = load("res://res/scenes/Pigeon.tscn") as PackedScene
	ObstacleScene = load("res://res/scenes/Obstacle.tscn") as PackedScene
	CookieScene = load("res://res/scenes/Cookie.tscn") as PackedScene
	_load_highscore()
	_setup_soundtrack()
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	score_updated.connect(ui.set_score)
	game_over.connect(ui.show_game_over)
	pause_changed.connect(ui.set_pause_visible)
	# Start in menu state
	game_running = false
	game_paused = false
	ui.show_start_screen(highscore)


func _setup_input_actions() -> void:
	if not InputMap.has_action("move_left"):
		InputMap.add_action("move_left")
		var a = InputEventKey.new()
		a.keycode = KEY_A
		InputMap.action_add_event("move_left", a)
		var b = InputEventKey.new()
		b.keycode = KEY_LEFT
		InputMap.action_add_event("move_left", b)
	if not InputMap.has_action("move_right"):
		InputMap.add_action("move_right")
		var a = InputEventKey.new()
		a.keycode = KEY_D
		InputMap.action_add_event("move_right", a)
		var b = InputEventKey.new()
		b.keycode = KEY_RIGHT
		InputMap.action_add_event("move_right", b)
	if not InputMap.has_action("start_restart"):
		InputMap.add_action("start_restart")
		var e = InputEventKey.new()
		e.keycode = KEY_ENTER
		InputMap.action_add_event("start_restart", e)
		var k = InputEventKey.new()
		k.keycode = KEY_KP_ENTER
		InputMap.action_add_event("start_restart", k)
	if not InputMap.has_action("pause"):
		InputMap.add_action("pause")
		var e = InputEventKey.new()
		e.keycode = KEY_P
		InputMap.action_add_event("pause", e)
	if not InputMap.has_action("quit"):
		InputMap.add_action("quit")
		var e = InputEventKey.new()
		e.keycode = KEY_ESCAPE
		InputMap.action_add_event("quit", e)


func _setup_soundtrack() -> void:
	var paths: PackedStringArray = [
		"res://res/audio/soundtrack.ogg",
		"res://res/audio/soundtrack.mp3",
		"res://res/audio/sumpi-diss-track.mp3",
	]
	var path: String = ""
	for p in paths:
		if FileAccess.file_exists(p):
			path = p
			break
	if path.is_empty():
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	soundtrack_player.stream = stream
	soundtrack_player.volume_db = 0.0


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("quit"):
		get_tree().quit()
		return
	if not game_running:
		if Input.is_action_just_pressed("start_restart"):
			_start_game()
		return
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()
		return
	if game_paused:
		return
	# Update score (survival time + cookies)
	score_timer += delta
	var time_score: int = int(score_timer)
	var total_score: int = time_score + bonus_score
	if total_score != score:
		score = total_score
		if score > highscore:
			highscore = score
			_save_highscore()
		score_updated.emit(score, highscore)
	# Difficulty scaling every DIFFICULTY_INTERVAL seconds
	var new_level: int = int(score_timer / DIFFICULTY_INTERVAL)
	if new_level > difficulty_level:
		difficulty_level = new_level
		_update_difficulty()


func _update_difficulty() -> void:
	# Smooth: spawn faster, fall faster (aggressive ramp)
	var t: float = difficulty_level / 6.0
	var spawn_interval: float = clampf(BASE_SPAWN_INTERVAL - t * 0.35, MIN_SPAWN_INTERVAL, BASE_SPAWN_INTERVAL)
	spawn_timer.wait_time = spawn_interval
	# Fall speed is set per obstacle in Obstacle.gd via get_parent().get_node("...").difficulty_level
	# We don't change existing obstacles; new ones will use current level
	pass


func get_fall_speed() -> float:
	var t: float = difficulty_level / 5.0
	return lerpf(BASE_FALL_SPEED, MAX_FALL_SPEED, clampf(t, 0.0, 1.0))


func get_spawn_interval() -> float:
	var t: float = difficulty_level / 6.0
	return clampf(BASE_SPAWN_INTERVAL - t * 0.35, MIN_SPAWN_INTERVAL, BASE_SPAWN_INTERVAL)


func _start_game() -> void:
	# Clear old obstacles
	for c in obstacle_container.get_children():
		c.queue_free()
	score = 0
	score_timer = 0.0
	bonus_score = 0
	difficulty_level = 0
	spawn_timer.wait_time = get_spawn_interval()
	spawn_timer.start()
	# Spawn pigeon (disconnect old pigeon so its hit/near_miss don't fire after we replace it)
	if pigeon:
		if pigeon.hit.is_connected(_on_pigeon_hit):
			pigeon.hit.disconnect(_on_pigeon_hit)
		if pigeon.near_miss.is_connected(_on_pigeon_near_miss):
			pigeon.near_miss.disconnect(_on_pigeon_near_miss)
		pigeon.queue_free()
	pigeon = PigeonScene.instantiate()
	pigeon.position = pigeon_spawn.position
	add_child(pigeon)
	pigeon.name = "Pigeon"
	pigeon.hit.connect(_on_pigeon_hit)
	pigeon.near_miss.connect(_on_pigeon_near_miss)
	game_running = true
	game_paused = false
	if soundtrack_player.stream != null and not soundtrack_player.playing:
		soundtrack_player.play()
	game_started.emit()
	ui.start_game(highscore)


func _toggle_pause() -> void:
	game_paused = not game_paused
	get_tree().paused = game_paused
	if game_paused:
		spawn_timer.paused = true
		if pigeon != null and is_instance_valid(pigeon):
			pigeon.process_mode = Node.PROCESS_MODE_DISABLED
		for c in obstacle_container.get_children():
			c.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		spawn_timer.paused = false
		if pigeon != null and is_instance_valid(pigeon):
			pigeon.process_mode = Node.PROCESS_MODE_INHERIT
		for c in obstacle_container.get_children():
			c.process_mode = Node.PROCESS_MODE_INHERIT
	pause_changed.emit(game_paused)
	ui.set_pause_visible(game_paused)


func _on_pigeon_hit() -> void:
	if not game_running or game_paused:
		return
	game_running = false
	get_tree().paused = false
	spawn_timer.stop()
	# Stop duen næste frame så vi ikke ændrer node under kollisions-callback
	if pigeon != null and is_instance_valid(pigeon):
		pigeon.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
		pigeon.set_deferred("collision_layer", 0)
		pigeon.set_deferred("collision_mask", 0)
	for c in obstacle_container.get_children():
		if is_instance_valid(c):
			c.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	game_over.emit(score, highscore)
	ui.show_game_over(score, highscore)


func _on_pigeon_near_miss() -> void:
	ui.spawn_feather_particles()


func _on_spawn_timer_timeout() -> void:
	if not game_running or game_paused:
		return
	_spawn_obstacle()
	# From difficulty level 1+: often spawn a second obstacle
	if difficulty_level >= 1 and randf() < 0.6:
		_spawn_obstacle()
	if difficulty_level >= 3 and randf() < 0.4:
		_spawn_obstacle()
	if randf() < 0.25:
		_spawn_cookie()


func _spawn_cookie() -> void:
	if CookieScene == null:
		return
	var cookie: Area2D = CookieScene.instantiate()
	var x: float = randf_range(30.0, viewport_size.x - 30.0)
	cookie.position = Vector2(x, -24.0)
	obstacle_container.add_child(cookie)
	cookie.collected.connect(_on_cookie_collected)


func _on_cookie_collected(points: int) -> void:
	bonus_score += points
	var time_score: int = int(score_timer)
	score = time_score + bonus_score
	if score > highscore:
		highscore = score
		_save_highscore()
	score_updated.emit(score, highscore)


func _spawn_obstacle() -> void:
	var obs: Node2D = ObstacleScene.instantiate()
	# Spawn anywhere across the top – inkl. lige over duen, så spilleren SKAL flytte sig
	var spawn_x: float = randf_range(30.0, viewport_size.x - 30.0)
	obs.position = Vector2(spawn_x, -20.0)
	obstacle_container.add_child(obs)
	obs.set_fall_speed(get_fall_speed())


func _draw() -> void:
	_draw_background()


func _draw_background() -> void:
	var h: float = viewport_size.y
	var w: float = viewport_size.x
	var base_y: float = h * 0.72

	# Himmel: gradient mørk øverst til lidt lysere ved horisonten
	for i in range(0, int(h) + 1, 4):
		var t: float = float(i) / h
		var sky_c: Color = Color(0.08 + t * 0.06, 0.06 + t * 0.05, 0.18 + t * 0.08)
		draw_rect(Rect2(0.0, float(i), w, 5.0), sky_c)

	# Måne (crescent: fuld cirkel, derefter "udskæring" med himmelfarve)
	# Position bruges også til at undgå stjerner direkte ovenpå månen
	var moon_pos: Vector2 = Vector2(w * 0.82, h * 0.18)
	var moon_c: Color = Color(0.88, 0.86, 0.78)
	var sky_at_moon: Color = Color(0.09, 0.07, 0.2)
	# Svag stjerne-prikker (spring stjerner over, der ville ligge inde i månen)
	var star_c: Color = Color(0.6, 0.58, 0.7)
	for si in range(24):
		var sx: float = fmod(float(si * 137), w + 50.0) - 10.0
		var sy: float = fmod(float(si * 89), base_y - 40.0) + 20.0
		var star_pos: Vector2 = Vector2(sx, sy)
		if star_pos.distance_to(moon_pos) < 22.0:
			continue
		draw_circle(star_pos, 1.2, star_c)
	draw_circle(moon_pos, 20.0, moon_c)
	draw_circle(moon_pos + Vector2(-14.0, 2.0), 18.0, sky_at_moon)

	# Bygninger (deterministisk fra x så de ikke flickrer)
	var building_colors: PackedColorArray = [
		Color(0.14, 0.11, 0.19),
		Color(0.17, 0.13, 0.21),
		Color(0.11, 0.09, 0.17),
		Color(0.19, 0.15, 0.24),
		Color(0.16, 0.12, 0.2),
	]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 98765
	var x: float = 0.0
	var idx: int = 0
	while x < w + 100:
		var bw: float = rng.randf_range(36.0, 110.0)
		var bh: float = rng.randf_range(70.0, 200.0)
		var rect: Rect2 = Rect2(x, base_y - bh, bw, bh + 60.0)
		var c: Color = building_colors[idx % building_colors.size()]
		draw_rect(rect, c)
		# Vinduer (grid på bygningens facade)
		var win_w: float = 6.0
		var win_h: float = 8.0
		var gap_x: float = 4.0
		var gap_y: float = 6.0
		var wx: float = x + gap_x
		while wx < x + bw - win_w:
			var wy: float = base_y - bh + gap_y
			while wy < base_y - 20.0:
				if rng.randf() < 0.75:
					var lit: float = rng.randf_range(0.4, 0.9)
					draw_rect(Rect2(wx, wy, win_w, win_h), Color(lit * 0.9, lit * 0.75, lit * 0.5))
				else:
					draw_rect(Rect2(wx, wy, win_w, win_h), Color(0.08, 0.06, 0.12))
				wy += win_h + gap_y
			wx += win_w + gap_x
		# Tag-linje eller fladt tag
		if rng.randf() < 0.4:
			var tx: PackedVector2Array = [Vector2(x, base_y - bh), Vector2(x + bw * 0.5, base_y - bh - 12.0), Vector2(x + bw, base_y - bh)]
			draw_colored_polygon(tx, Color(0.1, 0.08, 0.15))
		x += bw + rng.randf_range(3.0, 12.0)
		idx += 1

	# Fortov/jord: to lag
	draw_rect(Rect2(0.0, base_y, w, h - base_y), Color(0.09, 0.07, 0.12))
	var curb_y: float = base_y + 8.0
	draw_rect(Rect2(0.0, curb_y, w, 4.0), Color(0.25, 0.22, 0.28))
	# Svag vejmarkering (streger)
	var stripe_x: float = 0.0
	while stripe_x < w:
		draw_rect(Rect2(stripe_x, base_y + 18.0, 25.0, 3.0), Color(0.35, 0.32, 0.38))
		stripe_x += 55.0


func _load_highscore() -> void:
	var path := "user://highscore.save"
	if FileAccess.file_exists(path):
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f:
			highscore = f.get_32()
			f.close()


func _save_highscore() -> void:
	var f: FileAccess = FileAccess.open("user://highscore.save", FileAccess.WRITE)
	if f:
		f.store_32(highscore)
		f.close()

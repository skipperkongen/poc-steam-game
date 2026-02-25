extends CanvasLayer
## UI: start screen, HUD (score, highscore), pause, game over, feather particles.

signal start_pressed

@onready var start_screen: Control = $StartScreen
@onready var hud: Control = $HUD
@onready var score_label: Label = $HUD/ScoreLabel
@onready var highscore_label: Label = $HUD/HighscoreLabel
@onready var pause_label: Label = $HUD/PauseLabel
@onready var game_over_screen: Control = $GameOverScreen
@onready var game_over_score: Label = $GameOverScreen/ScoreLabel
@onready var game_over_highscore: Label = $GameOverScreen/HighscoreLabel
@onready var feather_container: Node2D = $FeatherContainer

var feather_scene: PackedScene
const FEATHER_COUNT := 8
const FEATHER_LIFETIME := 0.8


func _ready() -> void:
	feather_scene = preload("res://res/scenes/FeatherParticle.tscn")
	start_screen.visible = true
	hud.visible = false
	pause_label.visible = false
	game_over_screen.visible = false


func show_start_screen(high: int) -> void:
	start_screen.visible = true
	hud.visible = false
	game_over_screen.visible = false
	if start_screen.get_node_or_null("HighscoreLabel"):
		start_screen.get_node("HighscoreLabel").text = "High score: %d" % high


func start_game(high: int) -> void:
	start_screen.visible = false
	game_over_screen.visible = false
	hud.visible = true
	pause_label.visible = false
	highscore_label.text = "Best: %d" % high
	score_label.text = "0"


func set_pause_visible(paused: bool) -> void:
	pause_label.visible = paused


func set_score(s: int, high: int) -> void:
	score_label.text = str(s)
	highscore_label.text = "Best: %d" % high


func show_game_over(score_val: int, high: int) -> void:
	game_over_screen.visible = true
	game_over_score.text = "Score: %d" % score_val
	game_over_highscore.text = "Best: %d" % high


func spawn_feather_particles() -> void:
	if not feather_scene:
		return
	var pigeon: Node2D = get_tree().current_scene.get_node_or_null("Pigeon")
	var vrect: Rect2 = get_viewport().get_visible_rect()
	var center: Vector2 = Vector2(vrect.size.x * 0.5, 0.0)
	if pigeon:
		center = pigeon.global_position
	for i in FEATHER_COUNT:
		var p: Node2D = feather_scene.instantiate()
		p.position = center + Vector2(randf_range(-20, 20), randf_range(-10, 10))
		feather_container.add_child(p)
		p.set_lifetime(FEATHER_LIFETIME)

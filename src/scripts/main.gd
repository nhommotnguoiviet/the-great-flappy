extends Node2D

@onready var player: CharacterBody2D = $Player
@onready var distance_label: Label = $HUD/Distance
@onready var restart_label: Label = $HUD/Restart

const Pipes = preload("res://src/scenes/game/pipe.tscn")

const FIRST_PIPE_X = 300.0
const PIPE_SPACING = 360.0
const SPAWN_AHEAD = 600.0
const PIXELS_PER_METER = 32.0
const DEATH_PAUSE = 0.3
const SCORE_TWEEN_TIME = 1.6
const GAP_MIN_Y = -70.0
const GAP_MAX_Y = 60.0

var next_pipe_x = FIRST_PIPE_X
var start_x = 0.0
var can_restart = false

func _ready() -> void:
	start_x = player.position.x
	player.died.connect(_on_player_died)
	spawn_pipes()

func _process(_delta: float) -> void:
	spawn_pipes()
	update_distance()

func update_distance() -> void:
	var meters := int(maxf(player.position.x - start_x, 0.0) / PIXELS_PER_METER)
	distance_label.text = "%dm" % meters

func spawn_pipes() -> void:
	while next_pipe_x < player.position.x + SPAWN_AHEAD:
		var pipes := Pipes.instantiate()
		pipes.position = Vector2(next_pipe_x, randf_range(GAP_MIN_Y, GAP_MAX_Y))
		add_child(pipes)
		next_pipe_x += PIPE_SPACING

func _input(event: InputEvent) -> void:
	if can_restart and (event.is_action_pressed("jump") or event.is_action_pressed("shoot")):
		can_restart = false
		get_tree().reload_current_scene()

func _on_player_died() -> void:
	# Stop just above the restart text so the two don't overlap.
	var target_y := restart_label.position.y - distance_label.size.y
	var tween := create_tween()
	tween.tween_property(distance_label, "position:y", target_y, SCORE_TWEEN_TIME) \
		.set_delay(DEATH_PAUSE) \
		.set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	restart_label.show()
	can_restart = true

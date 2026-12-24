extends Node2D

@onready var player: CharacterBody2D = $Player
@onready var distance_label: Label = $HUD/Distance

const Pipes = preload("res://src/scenes/game/pipe.tscn")

const FIRST_PIPE_X = 300.0
const PIPE_SPACING = 360.0
const SPAWN_AHEAD = 600.0
const PIXELS_PER_METER = 32.0
const GAP_MIN_Y = -70.0
const GAP_MAX_Y = 60.0

var next_pipe_x = FIRST_PIPE_X
var start_x = 0.0

func _ready() -> void:
	start_x = player.position.x
	spawn_pipes()

func _process(_delta: float) -> void:
	spawn_pipes()
	update_distance()

func update_distance() -> void:
	var meters := int(absf(player.position.x - start_x) / PIXELS_PER_METER)
	distance_label.text = "%dm" % meters

func spawn_pipes() -> void:
	while next_pipe_x < player.position.x + SPAWN_AHEAD:
		var pipes := Pipes.instantiate()
		pipes.position = Vector2(next_pipe_x, randf_range(GAP_MIN_Y, GAP_MAX_Y))
		add_child(pipes)
		next_pipe_x += PIPE_SPACING

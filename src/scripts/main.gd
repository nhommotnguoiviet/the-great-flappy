extends Node2D

@onready var player: CharacterBody2D = $Player

const Pipes = preload("res://src/scenes/game/pipe.tscn")

const FIRST_PIPE_X = 300.0
const PIPE_SPACING = 360.0
const SPAWN_AHEAD = 600.0
const GAP_MIN_Y = -70.0
const GAP_MAX_Y = 60.0

var next_pipe_x = FIRST_PIPE_X

func _ready() -> void:
	spawn_pipes()

func _process(_delta: float) -> void:
	spawn_pipes()

func spawn_pipes() -> void:
	while next_pipe_x < player.position.x + SPAWN_AHEAD:
		var pipes := Pipes.instantiate()
		pipes.position = Vector2(next_pipe_x, randf_range(GAP_MIN_Y, GAP_MAX_Y))
		add_child(pipes)
		next_pipe_x += PIPE_SPACING

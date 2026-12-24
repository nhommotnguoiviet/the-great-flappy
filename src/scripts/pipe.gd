extends Node2D

const MOVE_CHANCE = 0.2
const MOVE_DISTANCE = 40.0
const MOVE_SPEED = 2.0

var moving = false
var base_y = 0.0
var phase = 0.0

func _ready() -> void:
	moving = randf() < MOVE_CHANCE
	base_y = clampf(position.y, -60.0, 60.0)
	phase = randf() * TAU
	set_physics_process(moving)

func _physics_process(delta: float) -> void:
	phase += MOVE_SPEED * delta
	position.y = base_y + sin(phase) * MOVE_DISTANCE

extends CharacterBody2D

signal died

@onready var sprite: Sprite2D = $Sprite
@onready var shotgun: Node2D = $Shotgun

const SPEED = 250.0
const GRAVITY = 1500.0
const FLAP_STRENGTH = -500.0

var started = false
var alive = true

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		velocity.y = FLAP_STRENGTH
		started = true

func _physics_process(delta: float) -> void:
	shotgun.look_at(get_global_mouse_position())
	
	if not alive:
		return
	
	if not started:
		return
	
	velocity.x = SPEED
	velocity.y += GRAVITY * delta
	move_and_slide()
	
	sprite.rotation = clampf(velocity.y / 1000.0, -0.5, 0.8)
	
	if get_slide_collision_count() > 0:
		die()

func die() -> void:
	alive = false
	died.emit()

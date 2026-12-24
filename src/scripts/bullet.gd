extends Sprite2D

const SPEED = 900.0
const LIFETIME = 0.6

var direction = Vector2.RIGHT
var age = 0.0

func _physics_process(delta: float) -> void:
	position += direction * SPEED * delta
	age += delta
	if age >= LIFETIME:
		queue_free()

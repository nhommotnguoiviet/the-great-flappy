extends CharacterBody2D

signal died

@onready var sprite: Sprite2D = $Sprite
@onready var shotgun: Node2D = $Shotgun
@onready var shotgun_sprite: Sprite2D = $Shotgun/ShotgunSprite
@onready var nozzle: Node2D = $Shotgun/Nozzle

const Bullet = preload("res://src/scenes/game/bullet.tscn")

const GRAVITY = 900.0
const FLAP_STRENGTH = -380.0
const RECOIL = 450.0
const MAX_SPEED = 600.0
const AIR_DRAG = 80.0
const FIRE_COOLDOWN = 0.35
const PELLETS = 5
const SPREAD = deg_to_rad(20.0)

var started = false
var alive = true
var cooldown = 0.0

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		jump()
	if event.is_action_pressed("shoot"):
		shoot()

func _physics_process(delta: float) -> void:
	if not alive:
		return

	aim()
	cooldown = maxf(cooldown - delta, 0.0)

	if not started:
		return

	velocity.x = move_toward(velocity.x, 0.0, AIR_DRAG * delta)
	velocity.y += GRAVITY * delta
	move_and_slide()

	# Face the direction of travel.
	if absf(velocity.x) > 10.0:
		sprite.flip_h = velocity.x < 0.0
	var tilt := clampf(velocity.y / 1000.0, -0.5, 0.8)
	sprite.rotation = -tilt if sprite.flip_h else tilt

	if get_slide_collision_count() > 0:
		die()

func aim() -> void:
	shotgun.look_at(get_global_mouse_position())

	# Keep the gun upright when aiming left.
	var aiming_left := get_global_mouse_position().x < shotgun.global_position.x
	shotgun_sprite.flip_v = aiming_left
	nozzle.position.y = absf(nozzle.position.y) * (1.0 if aiming_left else -1.0)

func jump() -> void:
	if not alive:
		return
	
	started = true
	# Don't slow the bird down if a shot is already launching it faster.
	velocity.y = minf(velocity.y, FLAP_STRENGTH)

func shoot() -> void:
	if not alive or cooldown > 0.0:
		return

	aim()
	var direction := shotgun.global_position.direction_to(get_global_mouse_position())
	if direction == Vector2.ZERO:
		return

	started = true
	cooldown = FIRE_COOLDOWN
	apply_recoil(-direction)
	spawn_pellets(direction)

func apply_recoil(push: Vector2) -> void:
	# Cancel any speed going against the push, so a shot always feels the same
	# strength, even at the bottom of a fast fall.
	var against := velocity.dot(push)
	if against < 0.0:
		velocity -= push * against

	velocity = (velocity + push * RECOIL).limit_length(MAX_SPEED)

func spawn_pellets(direction: Vector2) -> void:
	for i in PELLETS:
		var bullet := Bullet.instantiate()
		var offset := lerpf(-SPREAD / 2.0, SPREAD / 2.0, float(i) / (PELLETS - 1))
		bullet.direction = direction.rotated(offset)
		bullet.rotation = bullet.direction.angle()
		get_parent().add_child(bullet)
		bullet.global_position = nozzle.global_position

func die() -> void:
	alive = false
	died.emit()

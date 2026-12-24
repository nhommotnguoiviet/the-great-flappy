extends CharacterBody2D

signal died

@onready var sprite: Sprite2D = $Sprite
@onready var camera: Camera2D = $Camera
@onready var shotgun: Node2D = $Shotgun
@onready var shotgun_sprite: Sprite2D = $Shotgun/ShotgunSprite
@onready var nozzle: Node2D = $Shotgun/Nozzle

const Bullet = preload("res://src/scenes/game/bullet.tscn")

const GRAVITY = 900.0
const FLAP_STRENGTH = -380.0
const MIN_RECOIL = 220.0
const MAX_RECOIL = 450.0
const CHARGE_TIME = 0.8 # real seconds of holding to reach MAX_RECOIL
const MAX_SPEED = 600.0
const AIR_DRAG = 80.0
const FIRE_COOLDOWN = 0.35
const PELLETS = 5
const SPREAD = deg_to_rad(20.0)
const SLOW_MOTION = 0.25
const AIM_ZOOM = 1.15
const ZOOM_SPEED = 12.0

var started = false
var alive = true
var cooldown = 0.0
var held_time = 0.0

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		jump()
	
	# Hold to slow time and aim, release to fire.
	if event.is_action_pressed("shoot") and alive:
		Engine.time_scale = SLOW_MOTION
		held_time = 0.0
	if event.is_action_released("shoot"):
		Engine.time_scale = 1.0
		shoot(clampf(held_time / CHARGE_TIME, 0.0, 1.0))

func _notification(what: int) -> void:
	# The release can be missed if the window loses focus, and the time scale
	# outlives this scene, so restore it in both cases.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		Engine.time_scale = 1.0

func _process(delta: float) -> void:
	# Zoom in while time is slowed. Dividing by the time scale keeps the zoom
	# itself at normal speed.
	var target := Vector2.ONE * (AIM_ZOOM if Engine.time_scale < 1.0 else 1.0)
	var real_delta := delta / Engine.time_scale
	if Engine.time_scale < 1.0:
		held_time += real_delta
	camera.zoom = camera.zoom.lerp(target, 1.0 - exp(-ZOOM_SPEED * real_delta))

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

# charge goes from 0 (a tap) to 1 (held for CHARGE_TIME or longer).
func shoot(charge: float) -> void:
	if not alive or cooldown > 0.0:
		return

	aim()
	var direction := shotgun.global_position.direction_to(get_global_mouse_position())
	if direction == Vector2.ZERO:
		return

	started = true
	cooldown = FIRE_COOLDOWN
	apply_recoil(-direction, lerpf(MIN_RECOIL, MAX_RECOIL, charge))
	spawn_pellets(direction)

func apply_recoil(push: Vector2, strength: float) -> void:
	# Cancel any speed going against the push, so a shot always feels the same
	# strength, even at the bottom of a fast fall.
	var against := velocity.dot(push)
	if against < 0.0:
		velocity -= push * against

	velocity = (velocity + push * strength).limit_length(MAX_SPEED)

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
	Engine.time_scale = 1.0
	died.emit()

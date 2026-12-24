extends CharacterBody2D

signal died

@onready var sprite: Sprite2D = $Sprite
@onready var camera: Camera2D = $Camera
@onready var shotgun: Node2D = $Shotgun
@onready var shotgun_sprite: Sprite2D = $Shotgun/ShotgunSprite
@onready var nozzle: Node2D = $Shotgun/Nozzle
@onready var charge_circle: TextureProgressBar = $ChargeCircle
@onready var shotgun_fire_sfx: AudioStreamPlayer = $ShotgunFireSFX
@onready var whoosh_sfx: AudioStreamPlayer = $WhooshSFX

const Bullet = preload("res://src/scenes/game/bullet.tscn")

const GRAVITY = 900.0
const FLAP_STRENGTH = -380.0
const MIN_RECOIL = 220.0
const MAX_RECOIL = 450.0
const CHARGE_TIME = 0.8
const MAX_SPEED = 600.0
const AIR_DRAG = 80.0
const FIRE_COOLDOWN = 0.35
const PELLETS = 5
const SPREAD = deg_to_rad(20.0)
const SLOW_MOTION = 0.25
const AIM_ZOOM = 1.15
const ZOOM_SPEED = 12.0
const CHARGE_CIRCLE_GAP = 14.0
const SHAKE_STRENGTH = 8.0
const SHAKE_TIME = 0.4

var started = false
var alive = true
var cooldown = 0.0
var held_time = 0.0

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		jump()
	
	if event.is_action_pressed("shoot") and alive:
		Engine.time_scale = SLOW_MOTION
		held_time = 0.0
	if event.is_action_released("shoot") and Engine.time_scale < 1.0:
		Engine.time_scale = 1.0
		shoot(clampf(held_time / CHARGE_TIME, 0.0, 1.0))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		Engine.time_scale = 1.0

func _process(delta: float) -> void:
	var target := Vector2.ONE * (AIM_ZOOM if Engine.time_scale < 1.0 else 1.0)
	var real_delta := delta / Engine.time_scale
	if Engine.time_scale < 1.0:
		held_time += real_delta
	camera.zoom = camera.zoom.lerp(target, 1.0 - exp(-ZOOM_SPEED * real_delta))
	update_charge_circle()

func update_charge_circle() -> void:
	charge_circle.visible = alive and Engine.time_scale < 1.0
	if not charge_circle.visible:
		return
	
	charge_circle.value = held_time / CHARGE_TIME
	var forward := Vector2.RIGHT.rotated(shotgun.global_rotation)
	var center := nozzle.global_position + forward * CHARGE_CIRCLE_GAP
	charge_circle.global_position = center - charge_circle.size / 2.0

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

	if absf(velocity.x) > 10.0:
		sprite.flip_h = velocity.x < 0.0
	var tilt := clampf(velocity.y / 1000.0, -0.5, 0.8)
	sprite.rotation = -tilt if sprite.flip_h else tilt

	if get_slide_collision_count() > 0:
		die()

func aim() -> void:
	shotgun.look_at(get_global_mouse_position())

	var aiming_left := get_global_mouse_position().x < shotgun.global_position.x
	shotgun_sprite.flip_v = aiming_left
	nozzle.position.y = absf(nozzle.position.y) * (1.0 if aiming_left else -1.0)

func jump() -> void:
	if not alive:
		return
	
	started = true
	velocity.y = minf(velocity.y, FLAP_STRENGTH)
	whoosh_sfx.play()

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
	shotgun_fire_sfx.play()

func apply_recoil(push: Vector2, strength: float) -> void:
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
	shake_camera()
	died.emit()

func shake_camera() -> void:
	var rest := camera.offset
	var shake := func(strength: float) -> void:
		camera.offset = rest + Vector2(randf_range(-strength, strength), randf_range(-strength, strength))
	create_tween().tween_method(shake, SHAKE_STRENGTH, 0.0, SHAKE_TIME)

extends Node2D

@onready var player: CharacterBody2D = $Player
@onready var distance_label: Label = $HUD/Distance
@onready var restart_label: Label = $HUD/Restart

const Pipes = preload("res://src/scenes/game/pipe.tscn")
const DeathMarker = preload("res://src/scenes/game/death_marker.tscn")
const NamePrompt = preload("res://src/scenes/ui/name_prompt.tscn")

const FIRST_PIPE_X = 300.0
const PIPE_SPACING = 360.0
const SPAWN_AHEAD = 600.0
const PIXELS_PER_METER = 32.0
const DEATH_PAUSE = 0.3
const SCORE_TWEEN_TIME = 1.6
const GAP_MIN_Y = -70.0
const GAP_MAX_Y = 60.0
const GROUND_Y = 160.0
const MARKER_SPACING = 12.0
const TEXT_SPACING = 40.0

var next_pipe_x = FIRST_PIPE_X
var start_x = 0.0
var can_restart = false
var markers = {}

func _ready() -> void:
	start_x = player.position.x
	player.died.connect(_on_player_died)
	spawn_pipes()
	add_death_markers(DeathApi.deaths)
	DeathApi.deaths_loaded.connect(add_death_markers)
	if not DeathApi.has_chosen_name:
		ask_name()

func _process(_delta: float) -> void:
	spawn_pipes()
	update_distance()

func update_distance() -> void:
	distance_label.text = "%dm" % to_meters(player.position.x)

func spawn_pipes() -> void:
	while next_pipe_x < player.position.x + SPAWN_AHEAD:
		var pipes := Pipes.instantiate()
		pipes.position = Vector2(next_pipe_x, randf_range(GAP_MIN_Y, GAP_MAX_Y))
		add_child(pipes)
		next_pipe_x += PIPE_SPACING

func to_meters(x: float) -> int:
	return int(maxf(x - start_x, 0.0) / PIXELS_PER_METER)

func add_death_markers(deaths: Array[Dictionary]) -> void:
	for death in deaths:
		var marker := add_death_marker(death.x)
		# Newest deaths come first, so they win when text would overlap.
		if markers_with_text_near(marker).is_empty():
			marker.show_text(death.name, to_meters(death.x))

func add_death_marker(x: int) -> Node2D:
	# Deaths close together share one marker, which gets more solid.
	var slot := roundi(x / MARKER_SPACING)
	if not markers.has(slot):
		var marker := DeathMarker.instantiate()
		marker.position = Vector2(slot * MARKER_SPACING, GROUND_Y)
		marker.z_index = 3
		add_child(marker)
		markers[slot] = marker
	markers[slot].add_death()
	return markers[slot]

func markers_with_text_near(marker: Node2D) -> Array:
	return markers.values().filter(func(other: Node2D) -> bool:
		return other.has_text() and absf(other.position.x - marker.position.x) < TEXT_SPACING)

func ask_name() -> void:
	$HUD.add_child(NamePrompt.instantiate())

func _input(event: InputEvent) -> void:
	if not player.started and event is InputEventKey and event.pressed and event.keycode == KEY_N:
		# Stop this key press from being typed into the prompt.
		get_viewport().set_input_as_handled()
		ask_name()

	if can_restart and (event.is_action_pressed("jump") or event.is_action_pressed("shoot")):
		can_restart = false
		get_tree().reload_current_scene()

func _on_player_died() -> void:
	var death_x := floori(player.position.x)
	var marker := add_death_marker(death_x)
	for other in markers_with_text_near(marker):
		other.hide_text()
	marker.show_text(DeathApi.player_name, to_meters(death_x))
	DeathApi.submit_death(death_x)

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

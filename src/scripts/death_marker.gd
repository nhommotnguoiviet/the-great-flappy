extends Node2D

const BASE_ALPHA = 0.4
const ALPHA_PER_DEATH = 0.1

@onready var distance_label: Label = $Distance
@onready var name_label: Label = $Name
@onready var line: ColorRect = $Marker
@onready var line_outline: ColorRect = $MarkerBG

var count = 0

func _ready() -> void:
	# Keep text readable over the lines of nearby markers.
	distance_label.z_index = 1
	name_label.z_index = 1
	hide_text()

func add_death() -> void:
	count += 1
	var alpha := minf(BASE_ALPHA + ALPHA_PER_DEATH * count, 1.0)
	line.modulate.a = alpha
	line_outline.modulate.a = alpha

func show_text(player_name: String, meters: int) -> void:
	set_text(distance_label, "%dm" % meters)
	set_text(name_label, player_name)

func hide_text() -> void:
	distance_label.hide()
	name_label.hide()

func has_text() -> bool:
	return distance_label.visible

func set_text(label: Label, text: String) -> void:
	label.text = text
	label.show()
	# The labels read downwards, so long text is moved up to end at the ground.
	label.size.x = label.get_minimum_size().x
	label.position.y = -label.size.x

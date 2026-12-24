extends CenterContainer

@onready var input: LineEdit = $Panel/Margin/Rows/Input
@onready var play_button: Button = $Panel/Margin/Rows/Play

var not_allowed = RegEx.create_from_string("[^A-Za-z0-9 _-]")

func _ready() -> void:
	# The game waits while the player types.
	get_tree().paused = true
	input.text = DeathApi.player_name
	input.text_changed.connect(_on_text_changed)
	input.text_submitted.connect(save.unbind(1))
	play_button.pressed.connect(save)
	input.grab_focus()
	input.select_all()

func _on_text_changed(text: String) -> void:
	var clean: String = not_allowed.sub(text, "", true)
	if clean != text:
		var caret := input.caret_column - (text.length() - clean.length())
		input.text = clean
		input.caret_column = maxi(caret, 0)

func save() -> void:
	DeathApi.save_player_name(input.text.strip_edges())
	get_tree().paused = false
	queue_free()

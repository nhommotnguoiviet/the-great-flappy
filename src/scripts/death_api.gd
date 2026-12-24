extends Node

signal deaths_loaded(loaded: Array[Dictionary])

# The publishable key is meant to ship with the game. Never put a secret key here.
const URL = "https://xcvmvibfededqlhuuflx.supabase.co/rest/v1/deaths"
const KEY = "sb_publishable_It1IE0malMx74brYoAFlDA_L1QuSgkf"
const MAX_DEATHS = 200
const TIMEOUT = 10.0
const SAVE_PATH = "user://player.cfg"

# Kept here so markers survive the scene reload on restart. Newest first.
var deaths: Array[Dictionary] = []
var player_name = ""
var has_chosen_name = false

func _ready() -> void:
	# Keep loading while the name prompt pauses the game.
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_player_name()
	fetch_deaths()

func load_player_name() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		player_name = str(config.get_value("player", "name", ""))
		has_chosen_name = true

func save_player_name(new_name: String) -> void:
	player_name = new_name
	has_chosen_name = true
	var config := ConfigFile.new()
	config.set_value("player", "name", new_name)
	config.save(SAVE_PATH)

func fetch_deaths() -> void:
	var query := "?select=x,name&order=created_at.desc&limit=%d" % MAX_DEATHS
	var body := await send(HTTPClient.METHOD_GET, URL + query)
	var rows = JSON.parse_string(body) if body else null
	if not rows is Array:
		return

	var loaded: Array[Dictionary] = []
	for row in rows:
		loaded.append({"x": int(row.x), "name": row.name if row.name else ""})
	deaths.append_array(loaded)
	deaths_loaded.emit(loaded)

func submit_death(x: int) -> void:
	deaths.push_front({"x": x, "name": player_name})
	var row := {"x": x, "name": player_name if player_name else null}
	send(HTTPClient.METHOD_POST, URL, JSON.stringify(row))

# Returns the response body, or an empty string if the request failed.
func send(method: HTTPClient.Method, url: String, data := "") -> String:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	add_child(http)

	var headers := ["apikey: " + KEY, "Content-Type: application/json"]
	var body := ""
	var error := http.request(url, headers, method, data)
	if error == OK:
		var response: Array = await http.request_completed
		var status: int = response[1]
		if response[0] == HTTPRequest.RESULT_SUCCESS and status >= 200 and status < 300:
			body = response[3].get_string_from_utf8()
		else:
			push_warning("Death markers request failed (result %d, status %d)" % [response[0], status])
	else:
		push_warning("Death markers request could not start (error %d)" % error)

	http.queue_free()
	return body

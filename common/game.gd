class_name MainGame extends Node3D
# this is the main scene, for networking / game state (timer) purposes

@export var dev_net_mode: = ClientState.connection
@export var dev_join_address: = "127.0.0.1"
@export var dev_port: = NetworkManager.DEFAULT_PORT

@onready var game_timer: Timer = $GameTimer
@onready var pregame_timer: Timer = $PreGameTimer

var _map_loaded: = false

func _ready():
	pregame_timer.timeout.connect(_on_pretime)
	game_timer.timeout.connect(_on_end)

	await get_tree().process_frame
	NetworkManager.find_spawner()
	_load_map_if_ready()

	if multiplayer.is_server(): pass
	else: NetworkManager.connected_to_server.connect(_load_map_if_ready)

	# if ingame, assign team!!!
	await get_tree().process_frame
	NetworkManager.ensure_local_player()

	print(MatchState.game_started)

func _process(_d: float):
	if not MatchState.game_started and not MatchState.game_starting_pretime: # dont run when already game started, redundant
		if MatchState.needs_players: 
			if MatchState.players.size() < MatchState.max_players / 2.: start_game() # its ok to compare float to int
		else: start_game() # start (give 10s grace time before starting game)

	if not pregame_timer.is_stopped() and Engine.get_physics_frames() % 20 == 0: MatchState.pregame_time = pregame_timer.time_left
	if not MatchState.game_started: return
	if Engine.get_physics_frames() % 20 == 0:
		MatchState.match_time_left = game_timer.time_left

func _load_map_if_ready():
	if _map_loaded: return
	var map: MapData = MapDB.get_map(MatchState.current_map)
	if map == null: return
	var ps = load(map.scene)
	if ps:
		var inst = ps.instantiate()
		get_tree().current_scene.add_child(inst)
		_map_loaded = true

func start_game():
	if MatchState.game_started: return
	pregame_timer.start()
	MatchState.game_starting_pretime = true
	print("starting timer")

func _on_pretime(): 
	MatchState.game_started = true
	MatchState.game_starting_pretime = false # cuz started
	NetworkManager.notify("match_started")
	game_timer.start(GamemodeDB.get_gm(MatchState.current_mode).time_limit)
	print("starting match")

func _on_end(): pass # game end

func _exit_tree() -> void:
	if multiplayer.is_server():
		MatchState.players.clear()
		MatchState.session_stats.clear()

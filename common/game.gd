class_name MainGame extends Node3D
# this is the main scene, for networking / game state (timer) purposes

@export var dev_net_mode: = ClientState.connection
@export var dev_join_address: = "127.0.0.1"
@export var dev_port: = NetworkManager.DEFAULT_PORT

@onready var game_timer: Timer = $GameTimer

var _map_loaded: = false

func _ready():
	await get_tree().process_frame
	NetworkManager.find_spawner()

	if not NetworkManager.has_online_peer():
		match dev_net_mode:
			"host": NetworkManager.host(dev_port)
			"join": NetworkManager.join(dev_join_address, dev_port)
	
	_load_map_if_ready()

	if multiplayer.is_server(): pass
	else: NetworkManager.connected_to_server.connect(_load_map_if_ready)

	# if ingame, assign team!!!

	#await get_tree().process_frame
	#NetworkManager.ensure_local_player() # run after deploy, not immediately after switching scene

func _process(_d: float):
	# do check: if 
	if MatchState.needs_players:
		pass # check if the match has 50% of people
	else: pass # start (give 10s grace time before starting game)

	if not game_timer.is_stopped(): return
	if Engine.get_physics_frames() % 60 == 0:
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
	MatchState.game_started = true
	game_timer.start(GamemodeDB.get_gm(MatchState.current_mode).time_limit)

func _exit_tree() -> void:
	if multiplayer.is_server():
		MatchState.players.clear()
		MatchState.session_stats.clear()

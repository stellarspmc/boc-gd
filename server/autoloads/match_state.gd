extends Node

var current_mode: = "tdm"
var current_map: = "test_map"
var server_name: = "Official Server #1"
var match_time_left: = 600.

var game_started: = false
var needs_players: = false
var game_starting_pretime: = false

var pregame_time: = 0.

# peer_id -> player
var players: = {}

# peer_id -> match stats
var session_stats: = {}

# player funcs
func register_player(peer_id: int, node: Node):
	players[peer_id] = node
	if not session_stats.has(peer_id):
		session_stats[peer_id] = { "kills": 0, "deaths": 0, "assists": 0, "score": 0, "cash": 0 }

func unregister_player(peer_id: int):
	players.erase(peer_id)

func get_player(peer_id: int) -> Node:
	return players.get(peer_id, null)

func get_player_by_node(node: Node) -> int:
	for id in players:
		if players[id] == node:
			return id
	return -1

func get_player_spawn() -> Vector3:
	var map = MapDB.get_map(current_map)

	if map.random_spawn: return Vector3(randf_range(-map.size.x/2, map.size.x/2), map.y_location, randf_range(-map.size.y/2, map.size.y/2))
	else: return Vector3.ZERO # todo: add map things lol idk

# add to sess stats
func add_kill(peer_id: int, distance: float, is_headshot: bool = false):
	if session_stats.has(peer_id):
		session_stats[peer_id]["kills"] += 1
		session_stats[peer_id]["score"] += 250 * (1.5 if is_headshot else 1.) * Utils.get_xp_distance(distance)
		session_stats[peer_id]["cash"] += 100 * (1.1 if is_headshot else 1.) * Utils.get_xp_distance(distance)
	else: pass # did not register? what happened
	
func add_death(peer_id: int): 
	if session_stats.has(peer_id):
		session_stats[peer_id]["deaths"] += 1
	else: pass # did not register? what happened

func add_assist(peer_id: int, damage_done: float = 50):
	if session_stats.has(peer_id):
		session_stats[peer_id]["assists"] += 1
		session_stats[peer_id]["score"] += 100 * damage_done / 50
		session_stats[peer_id]["cash"] += 20 * damage_done / 50
	else: pass # did not register? what happened

var is_dedicated_server: = false
var port: = 47283
var max_players: = 16

func apply_cmdline(args: PackedStringArray):
	for a in args:
		if a.begins_with("--mode="): current_mode = a.split("=")[1]
		elif a.begins_with("--map="): current_map = a.split("=")[1]
		elif a.begins_with("--name="): server_name = a.split("=")[1]
		elif a.begins_with("--port="): port = int(a.split("=")[1])

func to_dict() -> Dictionary:
	return {
		"mode": current_mode,
		"map": current_map,
		"server_name": server_name,
		"max_players": max_players,
		"match_time_left": match_time_left,
		"game_started": game_started
	}

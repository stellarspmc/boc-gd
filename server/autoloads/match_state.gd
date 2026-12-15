extends Node

var current_mode: String = "TDM"
var current_map: String = "Crane"
var server_name: String = "Official Server #1"
var match_time_left: float = 600.0

# peer_id -> Player node (CharacterBody3D)
var players: Dictionary = {}

# peer_id -> match stats
var session_stats: Dictionary = {}

func register_player(peer_id: int, node: Node):
	players[peer_id] = node
	if not session_stats.has(peer_id):
		session_stats[peer_id] = { "kills": 0, "deaths": 0, "assists": 0, "score": 0 }

func unregister_player(peer_id: int):
	players.erase(peer_id)

func get_player(peer_id: int) -> Node:
	return players.get(peer_id, null)

func get_player_by_node(node: Node) -> int:
	for id in players:
		if players[id] == node:
			return id
	return -1

func add_kill(peer_id: int, amount: int = 1):
	if session_stats.has(peer_id):
		session_stats[peer_id]["kills"] += amount

func get_player_spawn(peer_id: int) -> Vector3:
	var index: = peer_id % 8
	return Vector3((index - 3.5) * 2, 0, 0)

var is_dedicated_server := false
var port: int = 47283
var max_players: int = 16

func apply_cmdline(args: PackedStringArray) -> void:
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
	}
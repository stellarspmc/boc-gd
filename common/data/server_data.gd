class_name ServerData extends Node
# client-sided data

@export var source: ServerSource
@export var id: int # lobby id from steam / server id
@export var server_name: String
@export var players: int
@export var max_players: int
@export var ping: int
@export var address: = "" # "ip:port" eg "1.1.1.1:9999"

@export var map: String # should use map_data
@export var mode: String # should use gm_data

@export var game_type: GameType

func get_ip() -> String: return address.split(":")[0]
func get_port() -> int: return int(address.split(":")[1])

enum ServerSource { STEAM, DEDICATED }
enum GameType { DEFAULT, HARDCORE, CUSTOM, MODDED, CUSTOM_MODDED }
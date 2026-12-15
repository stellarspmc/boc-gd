extends Node3D
# this is the main scene, for networking / other purposes

@export var dev_net_mode: String = "host"   # "none" | "host" | "join"
@export var dev_join_address: String = "127.0.0.1"
@export var dev_port: int = NetworkManager.DEFAULT_PORT

func _ready():
	# Command-line override:  godot --path . -- --mode=join
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mode="): dev_net_mode = arg.split("=")[1]
		elif arg.begins_with("--addr="): dev_join_address = arg.split("=")[1]
		elif arg.begins_with("--port="): dev_port = int(arg.split("=")[1])

	await get_tree().process_frame
	NetworkManager.find_spawner()

	if not NetworkManager.has_online_peer():
		match dev_net_mode:
			"host": NetworkManager.host(dev_port)
			"join": NetworkManager.join(dev_join_address, dev_port)
	
	await get_tree().process_frame
	NetworkManager.ensure_local_player()

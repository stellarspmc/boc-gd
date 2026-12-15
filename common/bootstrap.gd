extends Node

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var headless := DisplayServer.get_name() == "headless"
	var is_server := headless or "--server" in args

	if is_server:
		MatchState.is_dedicated_server = true
		MatchState.apply_cmdline(args)
		NetworkManager.host(MatchState.port)
		get_tree().change_scene_to_file.call_deferred("res://main.tscn")
	else:
		get_tree().change_scene_to_file.call_deferred("res://client/ui/menu.tscn")

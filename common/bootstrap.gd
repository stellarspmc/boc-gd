extends Node

@onready var label: Label = $ProgressLabel

func _ready() -> void:
	var args: = OS.get_cmdline_user_args()
	var headless: = DisplayServer.get_name() == "headless"
	var is_server: = headless or "--server" in args

	if is_server:
		MatchState.is_dedicated_server = true
		MatchState.apply_cmdline(args)
		NetworkManager.host(MatchState.port)
		get_tree().change_scene_to_file.call_deferred("res://common/game.tscn")
	else:
		label.text = "Logging in..."
		await _wait_for_login()
		get_tree().change_scene_to_file.call_deferred("res://client/ui/menu.tscn")

func _wait_for_login() -> void:
	var result: Array[String] = [""]

	SteamManager.login_succeeded.connect(func(_profile): result[0] = "ok", CONNECT_ONE_SHOT)
	SteamManager.login_failed.connect(func(reason: String): result[0] = "fail:" + reason, CONNECT_ONE_SHOT)

	var elapsed: = .0
	while result[0] == "" and elapsed < 5:
		await get_tree().process_frame
		elapsed += get_process_delta_time()

	if result[0] == "ok":
		return
	if result[0].begins_with("fail:"):
		if SteamManager.local_profile:
			print("Login failed, using cached profile: ", result[0])
			return
		label.text = "Login failed:\n" + result[0].get_slice(":", 1)
		await _wait_for_any_key()
		return

	label.text = "Login timed out."
	await _wait_for_any_key()

func _wait_for_any_key() -> void:
	while not Input.is_anything_pressed():
		await get_tree().process_frame

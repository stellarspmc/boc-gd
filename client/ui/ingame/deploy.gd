extends Control

func _ready():
	SignalStates.GameStarted.connect(_on_game_start)

	# right now assume server state is correct
	$ServerIndicator/ServerDetails/RichTextLabel.text = "%s [color=#f7bf31]|[/color] %s" % [MatchState.current_mode.to_upper(), MatchState.current_map.to_upper()]
	
	(get_tree().current_scene.get_node("MapPreviewCamera") as Camera3D).make_current()

	if not MatchState.game_started:
		$ServerIndicator/Score.visible = false
		$ServerIndicator/PreGameLabel.visible = true

func _on_game_start(): 
	$ServerIndicator/Score.visible = true
	$ServerIndicator/PreGameLabel.visible = false
	pass
	 # do something ref

func _process(_d: float) -> void:
	# check if the serverstate is collected to player, if not idk do stuff
	# right now assume server state is correct

	if not MatchState.game_started:
		if MatchState.needs_players and not MatchState.game_starting_pretime:
			$ServerIndicator/PreGameLabel.text = "Waiting For Players: %d / %d" % [MatchState.players.size(), MatchState.max_players]
		elif MatchState.game_starting_pretime:
			$ServerIndicator/PreGameLabel.text = "Starting: %s" % seconds_to_timer(MatchState.pregame_time)
		return

	$ServerIndicator/Score/TimeLabel.text = seconds_to_timer(MatchState.match_time_left)
	pass

func seconds_to_timer(sec: float) -> String: return "%02d:%02d" % [floor(sec / 60), int(sec) % 60]
func _on_deploy(): 
	if not MatchState.game_started: return

	get_tree().current_scene.get_node("HUD/HUD").visible = true
	get_tree().current_scene.get_node("HUD/InServerDeploy").visible = false

	(get_tree().current_scene.get_node("MapPreviewCamera") as Camera3D).clear_current()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	NetworkManager.request("deploy")

	var local = ClientState.local_player
	if local and local.camera: local.camera.make_current()

	# i guess ill do this here
	var wep_manager: = local.get_node_or_null("WeaponsManager")
	if wep_manager: wep_manager.equip_weapon_by_index(0)
	SignalStates.UpdateHUD.emit()

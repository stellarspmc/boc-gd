extends Node

var mouse_mode_captured: = true

#func _ready(): Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED) # since the first menu is deploy, ignored
func _input(event: InputEvent): # todo add toggle aim?
	if ClientState.local_player == null or not ClientState.local_player.deployed: return # pre-deploy checks
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED: return

	if event.is_action_pressed("aim_mode"): SignalStates.AimInput.emit(true); NetworkManager.request("aim", [true])
	elif event.is_action_released("aim_mode"): SignalStates.AimInput.emit(false); NetworkManager.request("aim", [false])
	elif event.is_action_pressed("fire"): SignalStates.FireInput.emit(true); NetworkManager.request("fire", [true])
	elif event.is_action_released("fire"): SignalStates.FireInput.emit(false); NetworkManager.request("fire", [false])

	# since i didnt bind / didnt bother to bind, using this for now
	if event is InputEventKey and event.pressed and not event.echo and OS.is_debug_build():
		if event.keycode == KEY_F12: NetworkManager.leave()

func _process(_delta: float):
	if ClientState.local_player == null or not ClientState.local_player.deployed: return # pre-deploy checks
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED: return

	if Input.is_action_just_pressed("reload"): NetworkManager.request("reload")
	if Input.is_action_just_pressed("inspect"): NetworkManager.request("inspect")

	# if Input.is_action_just_pressed("weapon_change_next"): SignalStates.SwitchWeapon.emit()
	# if Input.is_action_just_pressed("activate"): SignalStates.activate_pressed.emit()
	if Input.is_action_just_pressed("fullscreen"):
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	
	#if Input.is_action_just_pressed("exit"):
		# todo: add hud overlay for settings
		#get_tree().change_scene_to_file("res://client/ui/menu.tscn")
		#if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED: Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		#else: Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

extends Node

signal login_succeeded(profile: PlayerData)
signal login_failed(reason: String)
signal cache_loaded(profile: PlayerData)

const PROFILE_KEY: = "profile"

var local_profile: PlayerData
var is_logged_in: = false
var _steam_auth_ticket: = {}
var _steam_ok: = false
var _is_server: = false

var _lobby_id: int

func _ready():

	local_profile = PlayerData.load_cache()
	if local_profile: cache_loaded.emit(local_profile)
	else: local_profile = PlayerData.new()

	_is_server = DisplayServer.get_name() == "headless" or "--server" in OS.get_cmdline_user_args()
	if _is_server: return

	var steam_response: = Steam.steamInitEx()
	_steam_ok = int(steam_response.get("status", 1)) <= Steam.STEAM_API_INIT_RESULT_OK
	if not _steam_ok: printerr("steam init failed: %s" % steam_response)

	PlayFabManager.client.api_error.connect(func(w: ApiErrorWrapper): login_failed.emit("PlayFab API error: %s" % w.errorMessage))
	PlayFabManager.client.server_error.connect(func(w: ApiErrorWrapper): login_failed.emit("PlayFab server error: %s" % w.errorMessage))
	PlayFabManager.client.logged_in.connect(func(login_result: LoginResult):
		print("PlayFab login OK: %s" % login_result)
		PlayFabManager.client.post_dict_auth({"Keys": [PROFILE_KEY]}, "/Client/GetUserData", PlayFab.AUTH_TYPE.SESSION_TICKET, func(response):
			local_profile = PlayerData.new()
			var had_remote: bool = response.data.has("Data") and response.data["Data"].has(PROFILE_KEY)
			if had_remote:
				var parsed = JSON.parse_string(response.data["Data"][PROFILE_KEY]["Value"])
				if parsed is Dictionary: local_profile.from_dict(parsed)

			var changed: = false
			if _steam_ok:
				if local_profile.steam_id == "":
					local_profile.steam_id = str(Steam.getSteamID())
					changed = true
				if local_profile.player_name == "" or local_profile.player_name == "Player":
					local_profile.player_name = Steam.getPersonaName()
					changed = true

			is_logged_in = true
			local_profile.save_cache()
			login_succeeded.emit(local_profile)

			if not had_remote or changed: save_profile()))

	# lobby stuff
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_data_update.connect(_on_lobby_update)

	# auth!!!!!!!!
	if is_logged_in or PlayFabManager.client.is_logged_in: return

	if OS.is_debug_build():
		print("dev auth: custom id = %s" % _dev_custom_id())
		PlayFabManager.client.login_with_custom_id(_dev_custom_id(), true, _make_info_params())
		return

	# real steam auth here (only when release)
	_steam_auth_ticket = Steam.getAuthSessionTicket()
	Steam.get_auth_session_ticket_response.connect(func(_ticket_id: int, result: int):
		if result != 1:
			printerr("Steam ticket failed") # its possible to not use steam, no need for login_failed.emit
			return
		var buf: PackedByteArray = _steam_auth_ticket.get("buffer", PackedByteArray())
		var hex: = ""
		for b in buf: hex += "%02X" % b
		PlayFabManager.client.login_with_steam(hex, false, true, _make_info_params()))

func _on_lobby_created(connect_status: Steam.Result, lobby_id: int): # since party and squad functions are both here, so putting here until todo
	if connect_status == Steam.Result.RESULT_OK:
		print("successfully created lobby %s" % lobby_id)
		_lobby_id = lobby_id
		
		if OS.is_debug_build(): Steam.setLobbyData(_lobby_id, "game", "spmc_boc")
		Steam.setLobbyData(_lobby_id, "version", ProjectSettings.get_setting("application/config/version"))
		Steam.setLobbyData(_lobby_id, "lobby_type", "party") # or "match"
		Steam.setLobbyData(_lobby_id, "lobby_name", "TestLobby")
		Steam.setLobbyData(_lobby_id, "owner_steam_id", str(Steam.getSteamID()))
		
		# if Steam.LobbyType() check lobby type is public -> match; else? party (but can have private games, todo)
		
		ClientRPC.set_state("In A Squad (%d/4)" % Steam.getNumLobbyMembers(_lobby_id))
	else: printerr("failed to create a lobby: %s" % connect_status)

func _on_lobby_update(connect_status: Steam.Result, __lobby_id: int, __member_id: int):
	if connect_status == Steam.Result.RESULT_OK:
		ClientRPC.set_state("In A Squad (%d/4)" % Steam.getNumLobbyMembers(_lobby_id))

func _process(_delta: float):
	if _is_server: return
	Steam.run_callbacks()

func _make_info_params() -> GetPlayerCombinedInfoRequestParams:
	var p: = GetPlayerCombinedInfoRequestParams.new()
	p.show_all()
	p.ProfileConstraints = PlayerProfileViewConstraints.new()
	return p

func _dev_custom_id() -> String:
	if _steam_ok:
		var sid: = str(Steam.getSteamID())
		if sid != "" and sid != "0": return "dev_" + sid
	var user: = OS.get_environment("USER")
	if user == "": user = OS.get_environment("USERNAME")
	if user == "": user = "local"
	return "dev_" + user

# should be ran whenever stuff happens
func save_profile():
	if not is_logged_in:
		return
	local_profile.save_cache()
	var body: = {"Data": {PROFILE_KEY: JSON.stringify(local_profile.to_dict())}}
	PlayFabManager.client.post_dict_auth(
		body, "/Client/UpdateUserData",
		PlayFab.AUTH_TYPE.SESSION_TICKET,
		func(_response): print("Profile saved")
	)

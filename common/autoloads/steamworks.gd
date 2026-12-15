extends Node

signal login_succeeded(profile: PlayerData)
signal login_failed(reason: String)
signal cache_loaded(profile: PlayerData)

const PROFILE_KEY := "profile"

var local_profile: PlayerData
var is_logged_in := false
var _steam_auth_ticket: Dictionary = {}

func _ready() -> void:
	local_profile = PlayerData.load_cache()
	if local_profile:
		cache_loaded.emit(local_profile)
	else:
		local_profile = PlayerData.new()

	var is_server := DisplayServer.get_name() == "headless" or "--server" in OS.get_cmdline_user_args()
	if is_server:
		return

	var steam_response: Dictionary = Steam.steamInitEx()
	if int(steam_response.get("status", 1)) > Steam.STEAM_API_INIT_RESULT_OK:
		login_failed.emit("Steam init failed: %s" % steam_response)
		return

	_steam_auth_ticket = Steam.getAuthSessionTicket()

	PlayFabManager.client.logged_in.connect(func(login_result: LoginResult):
		print("PlayFab login OK: %s" % login_result)
		var body := {"Keys": [PROFILE_KEY]}
		var on_get_data := func(response):
			local_profile = PlayerData.new()
			if response.data.has("Data") and response.data["Data"].has(PROFILE_KEY):
				var parsed = JSON.parse_string(response.data["Data"][PROFILE_KEY]["Value"])
				if parsed is Dictionary:
					local_profile.from_dict(parsed)
			if local_profile.steam_id == "":
				local_profile.steam_id = str(Steam.getSteamID())
			if local_profile.player_name == "":
				local_profile.player_name = Steam.getPersonaName()
			is_logged_in = true
			local_profile.save_cache()
			login_succeeded.emit(local_profile)
		PlayFabManager.client.post_dict_auth(
			body, "/Client/GetUserData",
			PlayFab.AUTH_TYPE.SESSION_TICKET, on_get_data
		)
	)
	PlayFabManager.client.api_error.connect(func(w: ApiErrorWrapper):
		login_failed.emit("PlayFab API error: %s" % w.errorMessage)
	)
	PlayFabManager.client.server_error.connect(func(w: ApiErrorWrapper):
		login_failed.emit("PlayFab server error: %s" % w.errorMessage)
	)

	Steam.get_auth_session_ticket_response.connect(func(_ticket_id: int, result: int):
		if result != 1:
			login_failed.emit("Steam ticket failed")
			return
		var buf: PackedByteArray = _steam_auth_ticket.get("buffer", PackedByteArray())
		var hex := ""
		for b in buf:
			hex += "%02X" % b
		var params := GetPlayerCombinedInfoRequestParams.new()
		params.show_all()
		params.ProfileConstraints = PlayerProfileViewConstraints.new()
		PlayFabManager.client.login_with_steam(hex, false, true, params)
	)

func _process(_delta: float) -> void:
	if DisplayServer.get_name() == "headless" or "--server" in OS.get_cmdline_user_args():
		return
	Steam.run_callbacks()

func save_profile() -> void:
	if not is_logged_in:
		return
	local_profile.save_cache()
	var body := {"Data": {PROFILE_KEY: JSON.stringify(local_profile.to_dict())}}
	PlayFabManager.client.post_dict_auth(
		body, "/Client/UpdateUserData",
		PlayFab.AUTH_TYPE.SESSION_TICKET,
		func(_response): print("Profile saved")
	)

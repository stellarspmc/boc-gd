extends Node

signal login_succeeded(profile: PlayerData)
signal login_failed(reason: String)
signal cache_loaded(profile: PlayerData)

const PROFILE_KEY: = "profile"

var local_profile: PlayerData
var is_logged_in: = false
var _steam_auth_ticket: Dictionary = {}
var _steam_ok: = false
var _is_server: = false

func _ready() -> void:
	login_failed.connect(func(a): print("error: ", a))

	local_profile = PlayerData.load_cache()
	if local_profile:
		cache_loaded.emit(local_profile)
	else:
		local_profile = PlayerData.new()

	_is_server = DisplayServer.get_name() == "headless" or "--server" in OS.get_cmdline_user_args()
	if _is_server: return

	var steam_response: Dictionary = Steam.steamInitEx()
	_steam_ok = int(steam_response.get("status", 1)) <= Steam.STEAM_API_INIT_RESULT_OK
	if not _steam_ok: login_failed.emit("Steam init failed: %s" % steam_response)

	# PlayFab wiring (must be before any login call)
	PlayFabManager.client.logged_in.connect(_on_playfab_logged_in)
	PlayFabManager.client.api_error.connect(func(w: ApiErrorWrapper): login_failed.emit("PlayFab API error: %s" % w.errorMessage))
	PlayFabManager.client.server_error.connect(func(w: ApiErrorWrapper): login_failed.emit("PlayFab server error: %s" % w.errorMessage))

	# auth!!!!!!!!
	if OS.is_debug_build():
		if _try_dev_email_login():
			return
		print("dev auth: custom id = %s" % _dev_custom_id())
		PlayFabManager.client.login_with_custom_id(_dev_custom_id(), true, _make_info_params())
		return

	# release: real Steam auth (requires a real App ID + PlayFab Steam addon configured)
	_steam_auth_ticket = Steam.getAuthSessionTicket()
	Steam.get_auth_session_ticket_response.connect(_on_steam_ticket)

func _process(_delta: float) -> void:
	if _is_server: return
	Steam.run_callbacks()

func _on_steam_ticket(_ticket_id: int, result: int) -> void:
	if result != 1:
		login_failed.emit("Steam ticket failed")
		return
	var buf: PackedByteArray = _steam_auth_ticket.get("buffer", PackedByteArray())
	var hex: = ""
	for b in buf:
		hex += "%02X" % b
	PlayFabManager.client.login_with_steam(hex, false, true, _make_info_params())

func _make_info_params() -> GetPlayerCombinedInfoRequestParams:
	var p: = GetPlayerCombinedInfoRequestParams.new()
	p.show_all()
	p.ProfileConstraints = PlayerProfileViewConstraints.new()
	return p

func _dev_custom_id() -> String:
	if _steam_ok:
		var sid: = str(Steam.getSteamID())
		if sid != "" and sid != "0":
			return "dev_" + sid
	var user: = OS.get_environment("USER")
	if user == "":
		user = OS.get_environment("USERNAME")
	if user == "":
		user = "local"
	return "dev_" + user

func _try_dev_email_login() -> bool:
	# Optional: set BOC_EMAIL / BOC_PASSWORD env vars to use email auth in debug builds.
	# The account must already exist in PlayFab (create it in the dashboard or via RegisterPlayFabUser).
	var email: = OS.get_environment("BOC_EMAIL")
	var password: = OS.get_environment("BOC_PASSWORD")
	if email == "" or password == "":
		return false
	print("dev auth: email = %s" % email)
	PlayFabManager.client.login_with_email(email, password, {}, _make_info_params())
	return true

func _on_playfab_logged_in(login_result: LoginResult) -> void:
	print("PlayFab login OK: %s" % login_result)
	var body: = {"Keys": [PROFILE_KEY]}
	PlayFabManager.client.post_dict_auth(
		body, "/Client/GetUserData",
		PlayFab.AUTH_TYPE.SESSION_TICKET,
		_on_get_user_data
	)

func _on_get_user_data(response) -> void:
	local_profile = PlayerData.new()
	var had_remote: bool = response.data.has("Data") and response.data["Data"].has(PROFILE_KEY)
	if had_remote:
		var parsed = JSON.parse_string(response.data["Data"][PROFILE_KEY]["Value"])
		if parsed is Dictionary:
			local_profile.from_dict(parsed)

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

	if not had_remote or changed: save_profile() # first-time user

func save_profile() -> void:
	if not is_logged_in:
		return
	local_profile.save_cache()
	var body: = {"Data": {PROFILE_KEY: JSON.stringify(local_profile.to_dict())}}
	PlayFabManager.client.post_dict_auth(
		body, "/Client/UpdateUserData",
		PlayFab.AUTH_TYPE.SESSION_TICKET,
		func(_response): print("Profile saved")
	)

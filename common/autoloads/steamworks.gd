extends Node

signal login_succeeded(profile: PlayerData)
signal login_failed(reason: String)

var local_profile: PlayerData
var is_logged_in: = false

var steam_auth_ticket: = {}
var _ticket_hex: = ""

func _ready():
	var response: Dictionary = Steam.steamInitEx()
	if response['status'] > Steam.STEAM_API_INIT_RESULT_OK:
		print("Failed to initialize Steam, shutting down: %s" % response)
		get_tree().quit()
	steam_auth_ticket = Steam.getAuthSessionTicket()
	
	PlayFabManager.client.logged_in.connect(func(login_result: LoginResult): print("PlayFab login OK: %s" % login_result); _load_profile())
	PlayFabManager.client.api_error.connect(func(w: ApiErrorWrapper): login_failed.emit("PlayFab API error: %s" % w.errorMessage))
	PlayFabManager.client.server_error.connect(func(w: ApiErrorWrapper): login_failed.emit("PlayFab server error: %s" % w.errorMessage))
	Steam.get_auth_session_ticket_response.connect(_on_auth_ticket)
	
func _process(_delta: float):
	Steam.run_callbacks()

func _on_auth_ticket(_ticket_id: int, result: int):
	if result != 1:
		login_failed.emit("Steam ticket failed")
		return
	_ticket_hex = ""
	for b in steam_auth_ticket.buffer: _ticket_hex += "%02X" % b
	var params: = GetPlayerCombinedInfoRequestParams.new()
	params.show_all()
	params.ProfileConstraints = PlayerProfileViewConstraints.new()
	PlayFabManager.client.login_with_steam(_ticket_hex, false, true, params) # false = session ticket, not Web API ticket



const PROFILE_KEY: = "profile"

func _load_profile():
	var body: = { "Keys": [PROFILE_KEY] }
	PlayFabManager.client.post_dict_auth(
		body, "/Client/GetUserData",
		PlayFab.AUTH_TYPE.SESSION_TICKET,
		Callable(self, "_on_get_user_data")
	)

func _on_get_user_data(response):
	local_profile = PlayerData.new()

	if response.data.has("Data") and response.data["Data"].has(PROFILE_KEY):
		var raw: String = response.data["Data"][PROFILE_KEY]["Value"]
		var parsed = JSON.parse_string(raw)
		if parsed is Dictionary:
			local_profile.from_dict(parsed)

	# Fill Steam identity if not yet saved
	if local_profile.steam_id == "": local_profile.steam_id = str(Steam.getSteamID())
	if local_profile.player_name == "": local_profile.player_name = Steam.getPersonaName()

	is_logged_in = true
	login_succeeded.emit(local_profile)   # signal type: PlayerProfile

func save_profile():
	if not is_logged_in: return
	var body := { "Data": { PROFILE_KEY: JSON.stringify(local_profile.to_dict()) } }
	PlayFabManager.client.post_dict_auth(
		body, "/Client/UpdateUserData",
		PlayFab.AUTH_TYPE.SESSION_TICKET,
		Callable(self, "_on_update_user_data")
	)

func _on_update_user_data(_response):
	print("Profile saved")

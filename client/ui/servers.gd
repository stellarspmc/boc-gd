extends Control

var server_id: = 0

var steam_servers: Array[ServerData]
var dedicated_servers: Array[ServerData]

func _ready():
	Steam.initRelayNetworkAccess()
	#Steam.relay_network_status

	SignalStates.PlayerSwitchedToBrowser.connect(_initial_search)
	Steam.lobby_match_list.connect(_on_lobby_match_list)
	Steam.lobby_joined.connect(_on_join)

func _initial_search(): # no filters
	Steam.addRequestLobbyListStringFilter("lobby_type", "match", Steam.LOBBY_COMPARISON_EQUAL)
	Steam.addRequestLobbyListStringFilter("version", ProjectSettings.get_setting("application/config/version"), Steam.LOBBY_COMPARISON_EQUAL)
	Steam.addRequestLobbyListStringFilter("game", "spmc_boc", Steam.LOBBY_COMPARISON_EQUAL)

	Steam.requestLobbyList()

func _on_lobby_match_list(lobbies: Array):
	steam_servers.clear()

	for lobby in lobbies:
		var new_server: = ServerData.new()
		new_server.id = lobby
		new_server.ping = -1 # Steam.estimatePingTimeBetweenTwoLocations()
		new_server.server_name = Utils.str_def(str(Steam.getLobbyData(lobby, "lobby_name")), "P2P Match")
		new_server.players = Steam.getNumLobbyMembers(lobby)
		new_server.max_players = Utils.str2int_def(Steam.getLobbyData(lobby, "max_players"), 64)
		new_server.source = ServerData.ServerSource.STEAM

		new_server.map = Utils.str_def(str(Steam.getLobbyData(lobby, "map")), "crane") # use id
		new_server.mode = Utils.str_def(str(Steam.getLobbyData(lobby, "mode")), "tdm") # use id
		new_server.game_type = ServerData.GameType.DEFAULT # default for now

		steam_servers.append(new_server)
	
	update_match_list()

func update_match_list():
	var list: VBoxContainer = $Container/List
	for a in list.get_children():
		if a.name != "Server1":
			list.remove_child(a)
			a.queue_free()

	var base_button: BaseButton = $Container/List/Server1
	for server: ServerData in (steam_servers + dedicated_servers):
		var new_server: BaseButton = base_button.duplicate()
		list.add_child(new_server) # when duplicated, it has no parent
		new_server.visible = true
		new_server.name = str(server.id)
		new_server.get_node("ServerName").text = Utils.str_def(server.server_name, "Untitled Server")
		new_server.get_node("PlayerCount").text = "%d / %d" % [server.players, server.max_players]
		new_server.get_node("ServerPing").text = "P2P" if server.ping == -1 else str(server.ping) # no ping displayable, just gonna give p2p 
		
		new_server.pressed.connect(func(): 
			server_id = server.id
			if server.source == ServerData.ServerSource.DEDICATED: NetworkManager.join(server.get_ip(), server.get_port())
			else: NetworkManager.join(str(server.id), -1)
			get_tree().change_scene_to_file("res://common/game.tscn")
		) # todo

func _on_join(id: int, _permissions: int, _locked: int, response: Steam.ChatRoomEnterResponse):
	print([id, _permissions, _locked, response])

	match response:
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_DOESNT_EXIST:
			printerr("Failed joining lobby %s, this lobby no longer exists.")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_NOT_ALLOWED:
			printerr("Failed joining lobby %s, you don't have permission to join this Lobbies.")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_FULL:
			printerr("Failed joining lobby %s, the lobby is now full.")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_ERROR:
			printerr("Failed joining lobby %s, something unexpected happened!")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_BANNED:
			printerr("Failed joining lobby %s, you are banned from this lobby.")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_LIMITED:
			printerr("Failed joining lobby %s, you cannot join due to having a limited account.")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_CLAN_DISABLED:
			printerr("Failed joining lobby %s, this lobby is locked or disabled.")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_COMMUNITY_BAN:
			printerr("Failed joining lobby %s, this lobby is community locked.")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_MEMBER_BLOCKED_YOU:
			printerr("Failed joining lobby %s, a user in the lobby has blocked you from joining.")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_YOU_BLOCKED_MEMBER:
			printerr("Failed joining lobby %s, a user you have blocked is in the lobby.")
		Steam.ChatRoomEnterResponse.CHAT_ROOM_ENTER_RESPONSE_RATE_LIMIT_EXCEEDED:
			printerr("Failed joining lobby %s, you have exceeded the rate limit.")

func _on_back_pressed():
	get_tree().current_scene.get_node("StartingFrame").visible = true
	get_tree().current_scene.get_node("ServerBrowser").visible = false

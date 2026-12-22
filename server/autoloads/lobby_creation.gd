extends Node

var _pending_lobby_kind: = -1 # -1: none, 0: party, 1: match
var _lobby_id: int = 0

func _ready():
    Steam.lobby_created.connect(_on_lobby_created)
    #Steam.lobby_data_update.connect(_on_lobby_update) todo: fix

func create_party_lobby(max_members: int = 4) -> void:
    _pending_lobby_kind = 0
    Steam.createLobby(Steam.LobbyType.LOBBY_TYPE_FRIENDS_ONLY, max_members)

func create_match_lobby(max_members: int = 32) -> void:
    _pending_lobby_kind = 1
    Steam.createLobby(Steam.LobbyType.LOBBY_TYPE_PUBLIC, max_members)

func _on_lobby_created(connect_status: int, lobby_id: int) -> void:
    var kind: = _pending_lobby_kind
    _pending_lobby_kind = -1

    if connect_status != Steam.Result.RESULT_OK:
        printerr("failed to create lobby %d: %s" % [kind, connect_status])
        return

    _lobby_id = lobby_id
    Steam.setLobbyData(lobby_id, "game", "spmc_boc")
    Steam.setLobbyData(lobby_id, "version", str(ProjectSettings.get_setting("application/config/version")))
    Steam.setLobbyData(lobby_id, "lobby_type", "party" if kind == 0 else "match") # ignroe none for now...
    Steam.setLobbyData(lobby_id, "lobby_name", "TestLobby")
    Steam.setLobbyData(lobby_id, "owner_steam_id", str(Steam.getSteamID()))

    match kind:
        0: ClientRPC.set_state("In A Squad (%d/4)" % Steam.getNumLobbyMembers(lobby_id))
        1: ClientRPC.set_state("Hosting Match (%d/32)" % Steam.getNumLobbyMembers(lobby_id))

#func _on_lobby_update(connect_status: Steam.Result, __lobby_id: int, __member_id: int):
   # if connect_status == Steam.Result.RESULT_OK:
        #ClientRPC.set_state("In A Squad (%d/4)" % Steam.getNumLobbyMembers(_lobby_id))
extends Node
# todo: generalization and abstraction

signal connected_to_server
signal connection_failed
signal server_disconnected

const DEFAULT_PORT: = 47283 # random number (40000-49151)
const PLAYER_SCENE: PackedScene = preload("res://common/player/player.tscn")

var _spawner: MultiplayerSpawner = null
var is_server: = false

# c2s table: client requests -> handler receives (sender: int, args: Array)
const C2S: = {
	"fire": "_c2s_fire",
	"reload": "_c2s_reload",
	"aim": "_c2s_aim",
	"inspect": "_c2s_inspect",
	"fire_mode": "_c2s_fire_mode",
	"switch_weapon": "_c2s_switch_weapon",
	"change_loadout": "_c2s_change_loadout",
	"deploy": "_c2s_deploy",
	"purchase": "_c2s_purchase",
}

const C2S_UNRELIABLE: = {
	"player_input": "_c2s_player_input",
	"head_rot": "_c2s_head_rot",
}

# s2c table: server notifies -> handler receives (args: Array)
const S2C: = {
	"jam": "_s2c_jam",
	"damaged": "_s2c_damaged",
	"dead": "_s2c_dead",
	"suppressed": "_s2c_suppressed",
	"exploiting": "_s2c_exploiting",
	"hud_update": "_s2c_hud_update",
	"ammo_update": "_s2c_ammo_update",
	"shot_fired": "_s2c_shot_fired",
	"player_joined": "_s2c_player_joined",
	"remove_player": "_s2c_remove_player",
	"sync_existing_players": "_s2c_sync_existing_players",
	"head_rot_broadcast": "_s2c_head_rot_broadcast",
	"deployed": "_s2c_deployed",
	"match_state": "_s2c_match_state",
	"match_started": "_s2c_match_started"
}

func _ready():
	# s2c connections
	multiplayer.connected_to_server.connect(func(): 
		print("mp_net: connected")
		connected_to_server.emit()
	)

	multiplayer.connection_failed.connect(func(): 
		print("mp_net: failed")
		connection_failed.emit()
	)

	multiplayer.server_disconnected.connect(func(): 
		print("mp_net: server gone")
		server_disconnected.emit()
	)

	# c2s connections
	multiplayer.peer_connected.connect(func(peer_id: int):
		if not is_server: return
		print("mp_net: spawning player for peer %d" % peer_id)
		_spawn_player(peer_id)

		var existing: Array = []
		for id in MatchState.players.keys():
			if id == peer_id: continue
			var p = MatchState.get_player(id)
			if p: existing.append({
				"id": id,
				"pos": p.net_position,
				"yaw": p.net_aim_yaw,
				"pitch": p.net_aim_pitch,
			})

		notify_to(peer_id, "match_state", [MatchState.to_dict()])
		if existing.size() > 0: 
			notify_to(peer_id, "sync_existing_players", [existing])
	)

	multiplayer.peer_disconnected.connect(func(peer_id: int):
		if not is_server: return
		notify("remove_player", [peer_id])
	)

	# !!! the code next is in res://common/main.gd

# !!!important functions
func host(port: int = DEFAULT_PORT) -> bool:
	if has_online_peer(): print("mp_net: already hosting"); return false
	var peer: MultiplayerPeer

	if port > 1:
		var enet: = ENetMultiplayerPeer.new()
		if enet.create_server(port) != OK: push_error("mp_net: host failed on port %d" % port); return false
		peer = enet
	else: 
		var steam: = SteamMultiplayerPeer.new()
		steam.create_host(0)
		steam.server_relay = true
		peer = steam
	
	multiplayer.multiplayer_peer = peer
	is_server = true
	print("mp_net: hosting %d" % port)
	return true

func join(address: String, port: int = DEFAULT_PORT):
	if has_online_peer(): print("mp_net: already connected"); return
	var peer: MultiplayerPeer
	if port > 1:
		var enet: = ENetMultiplayerPeer.new()
		if enet.create_client(address, port) != OK: push_error("mp_net: join failed %s:%d" % [address, port]); return
		peer = enet
	else: 
		var steam: = SteamMultiplayerPeer.new()
		if steam.connect_to_lobby(int(address)) != OK: push_error("steam_mp: join failed %s" % address); return
		peer = steam
	
	multiplayer.multiplayer_peer = peer
	is_server = false
	print("mp_net: joining %s:%d" % [address, port])

func leave():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	is_server = false
	_spawner = null

# lookup helpers
func _get_player(peer_id: int) -> Node:
	# Player nodes are named by their peer id (set this when spawning them)
	for p in get_tree().get_nodes_in_group("player"): if str(p.name) == str(peer_id): return p
	return null

func _get_weapon(player: Node) -> Weapon:
	if player == null: return null
	var wm = player.get_node_or_null("WeaponsManager")
	if wm == null: return null
	return wm.current_weapon

# c2s entries
func request(action: String, args: Array = []):
	if not C2S.has(action): push_warning("request: unknown action '%s'" % action); return
	if OS.is_debug_build(): print("c2s sent - peer: %s, host: %s, action: %s" % [str(has_online_peer()), str(is_server), action])
	if not has_online_peer() or is_server: call(C2S[action], 1, args); return
	rpc_request.rpc_id(1, action, args)

@rpc("any_peer", "call_remote", "reliable")
func rpc_request(action: String, args: Array):
	if not C2S.has(action): push_warning("rpc_request: unknown action '%s' from %d" % [action, multiplayer.get_remote_sender_id()]); return
	if OS.is_debug_build(): print("c2s recv - id: %s, action: %s" % [str(multiplayer.get_remote_sender_id()), action])
	call(C2S[action], multiplayer.get_remote_sender_id(), args)

func request_unreliable(action: String, args: Array = []):
	if not C2S_UNRELIABLE.has(action): push_warning("request_unreliable: unknown action '%s'" % action); return
	if OS.is_debug_build(): print("c2s unreliable sent - peer: %s, host: %s, action: %s" % [str(has_online_peer()), str(is_server), action])
	if not has_online_peer() or is_server: call(C2S_UNRELIABLE[action], 1, args); return
	rpc_request_unreliable.rpc_id(1, action, args)

@rpc("any_peer", "call_remote", "unreliable")
func rpc_request_unreliable(action: String, args: Array):
	if not C2S_UNRELIABLE.has(action): return
	if OS.is_debug_build(): print("c2s unreliable recv - id: %s, action: %s" % [str(multiplayer.get_remote_sender_id()), action])
	call(C2S_UNRELIABLE[action], multiplayer.get_remote_sender_id(), args)

# s2c entries
func notify(action: String, args: Array = []):
	if not is_server: return
	if not S2C.has(action):
		push_warning("notify: unknown action '%s'" % action); return
	if OS.is_debug_build(): print("s2c global sent - action: %s" % action)
	rpc_notify.rpc(action, args)

@rpc("authority", "call_local", "reliable")
func rpc_notify(action: String, args: Array):
	if not S2C.has(action): return
	if OS.is_debug_build(): print("s2c global recv - action: %s" % action)
	call(S2C[action], args)

func notify_to(peer_id: int, action: String, args: Array = []):
	if not is_server: return
	if not S2C.has(action): return
	if OS.is_debug_build(): print("s2c sent - target: %s, action: %s" % [str(peer_id), action])
	if peer_id == multiplayer.get_unique_id():
		call(S2C[action], args)
	else:
		rpc_notify_id.rpc_id(peer_id, action, args)

@rpc("authority", "call_remote", "reliable")
func rpc_notify_id(action: String, args: Array):
	if not S2C.has(action): return
	if OS.is_debug_build(): print("s2c recv - me: %s, from: %s, action: %s" % [
		str(multiplayer.get_unique_id()),
		str(multiplayer.get_remote_sender_id()),
		action
	])
	call(S2C[action], args)

# actual c2s handlers
# sender = peer_id of the client that sent this
# args = raw client-controlled array (can't trust types: client could send anything)
func _c2s_inspect(_sender: int, _args: Array): SignalStates.InspectInput.emit()
func _c2s_switch_weapon(_sender: int, args: Array): SignalStates.SwitchWeapon.emit(_arg_int(args, 0, SignalStates.WeaponType.PRIMARY))
func _c2s_change_loadout(_sender: int, args: Array): SignalStates.ChangeLoadout.emit(_arg_str(args, 0), _arg_str(args, 1), _arg_str(args, 2), _arg_str(args, 3))
func _c2s_purchase(_sender: int, args: Array): SignalStates.WeaponPurchase.emit(_arg_str(args, 0))

func _c2s_deploy(sender: int, _args: Array) -> void:
	if player_deployed(sender): return
	if not MatchState.game_started: return
	var p = MatchState.get_player(sender)
	p.deployed = true
	p.visible = true
	var spawn: = MatchState.get_player_spawn()
	p.global_position = spawn
	p.net_position = spawn
	notify_to(sender, "deployed", [sender]) # notify("deployed", [sender]) probably dont need to tell anyone they deployed

func _c2s_fire(sender: int, args: Array):
	if not player_deployed(sender): return
	var w: = _get_active_weapon(sender)
	if w == null: return
	w.fire_module._on_fire(_arg_bool(args, 0))

func _c2s_reload(sender: int, _args: Array):
	if not player_deployed(sender): return
	var w: = _get_active_weapon(sender)
	if w: w.reload_module._on_reload()

func _c2s_aim(sender: int, args: Array):
	if not player_deployed(sender): return
	var p: = MatchState.get_player(sender)
	var aim: bool = _arg_bool(args, 0)
	p.is_aiming = aim
	var w: = _get_active_weapon(sender)
	if w: w.aim_module._on_aim(aim)

func _c2s_fire_mode(sender: int, args: Array):
	if not player_deployed(sender): return
	var w: = _get_active_weapon(sender)
	if w: w.current_fm = _arg_int(args, 0, WeaponData.FireMode.A) as WeaponData.FireMode

func _c2s_head_rot(sender: int, args: Array):
	if not player_deployed(sender): return
	if args.size() < 2: return
	# todo: filter out sender too far BUT if scoped then different story (only relay the ones in cone of sight)
	notify("head_rot_broadcast", [sender, args[0], args[1]])

func _c2s_player_input(sender: int, args: Array):
	if not player_deployed(sender): return
	if args.size() < 5: return
	#if not multiplayer.is_server(): return
	var p: = MatchState.get_player(sender)

	var dir = args[0]
	if dir is Vector2: if dir.length() > 1: dir = dir.normalized()
	else: dir = Vector2.ZERO

	p._remote_input_dir = dir
	# accumulate jump because multiple packets can arrive in one physics tick
	p._remote_jump = p._remote_jump or bool(args[1])
	p._remote_sprint = bool(args[2])
	p._remote_aim_yaw = float(args[3])
	p._remote_aim_pitch = clampf(float(args[4]), deg_to_rad(-60), deg_to_rad(60))

# actual s2c handlers (safe)
func _s2c_dead(args: Array): SignalStates.PlayerDead.emit(args[0] if args.size() > 0 else null)
func _s2c_suppressed(args: Array): SignalStates.PlayerSuppressed.emit(float(args[0]) if args.size() > 0 else 0.0)
func _s2c_exploiting(args: Array): SignalStates.PlayerExploiting.emit(_arg_bool(args, 0))
func _s2c_hud_update(_args: Array): SignalStates.UpdateHUD.emit()
func _s2c_jam(args: Array): SignalStates.WeaponJam.emit(_arg_bool(args, 0))
func _s2c_player_joined(args: Array): SignalStates.PlayerJoined.emit(args[0] if args.size() > 0 else null)
func _s2c_shot_fired(_args: Array): pass # TODO
func _s2c_match_started(_args: Array): SignalStates.GameStarted.emit()

func _s2c_deployed(args: Array):
	if args.is_empty(): return
	if not MatchState.game_started: return
	var peer_id: int = int(args[0])
	SignalStates.PlayerDeploy.emit(peer_id)

	if ClientState.local_player and peer_id == multiplayer.get_unique_id():
		if multiplayer.has_multiplayer_peer(): pass

		# actually, these are all done in _on_deploy
		# Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		# var local = ClientState.local_player
		# if local: local.camera.make_current()

func _s2c_damaged(args: Array):
	if args.size() < 3: return
	SignalStates.PlayerDamaged.emit(float(args[0]), float(args[1]), args[2])

func _s2c_ammo_update(args: Array):
	if args.size() < 2: return
	var p: = ClientState.local_player
	if p == null: return
	var wm = p.get_node_or_null("WeaponsManager")
	if wm and wm.current_weapon:
		wm.current_weapon.current_mag = int(args[0])
		wm.current_weapon.reserve = int(args[1])

	#print("s2c: %d/%d" % [int(args[0]), int(args[1])])
	SignalStates.UpdateHUD.emit()

func _s2c_remove_player(args: Array):
	if args.size() < 1: return
	var peer_id: int = int(args[0])
	var p: = get_tree().current_scene.get_node_or_null("Players/%d" % peer_id)
	if p: p.queue_free()
	MatchState.unregister_player(peer_id)

func _s2c_sync_existing_players(args: Array):
	if args.size() < 1: return
	var entries: Array = args[0]
	var container: = get_tree().current_scene.get_node_or_null("Players")
	if container == null: return
	for e in entries:
		var id: int = e["id"]
		if container.get_node_or_null(str(id)) != null: continue
		var p: = _spawn_player_node(id)
		p.position = e["pos"]
		p.net_position = e["pos"]
		p.net_aim_yaw = e["yaw"]
		p.net_aim_pitch = e["pitch"]
		container.add_child(p)
		p.global_position = e["pos"]
		p.rotation.y = e["yaw"]
		MatchState.register_player(id, p)
		print("mp_net: late-synced player %d" % id)

func _s2c_head_rot_broadcast(args: Array):
	if args.size() < 3: return
	SignalStates.PlayerHeadRot.emit(args[1], args[2])
	# TODO: route to specific player model with args[0] (peer_id)

func _s2c_match_state(args: Array):
	if args.size() < 1 or not (args[0] is Dictionary): return
	var d: Dictionary = args[0]
	MatchState.current_mode = str(d.get("mode", MatchState.current_mode))
	MatchState.current_map = str(d.get("map", MatchState.current_map))
	MatchState.server_name = str(d.get("server_name", MatchState.server_name))
	MatchState.max_players = int(d.get("max_players", MatchState.max_players))
	MatchState.match_time_left = float(d.get("match_time_left", MatchState.match_time_left))

# helper argument functions
func _arg_bool(args: Array, idx: int) -> bool: return bool(args[idx]) if args.size() > idx else false
func _arg_int(args: Array, idx: int, fallback: int = 0) -> int: return int(args[idx]) if args.size() > idx else fallback
func _arg_str(args: Array, idx: int) -> String: return str(args[idx]) if args.size() > idx else ""

# helper functions
func has_online_peer() -> bool:
	var p: = multiplayer.multiplayer_peer
	if p == null: return false
	if p is OfflineMultiplayerPeer: return false
	return true

func _get_active_weapon(sender: int) -> Weapon:
	var p: = MatchState.get_player(sender)
	if p == null: return null
	var wm = p.get_node_or_null("WeaponsManager")
	return wm.current_weapon if wm else null

func player_deployed(sender: int) -> bool: return MatchState.get_player(sender) != null and MatchState.get_player(sender).deployed

# helper spawn functions
func ensure_local_player():
	if MatchState.is_dedicated_server: return
	if _spawner == null: find_spawner()
	if _spawner == null: push_error("mp_net: no spawner"); return
	# client connected to server: wait for server's peer_connected spawn to replicate
	if has_online_peer() and not is_server: print("mp_net: client waiting for server spawn"); return
	var my_id: = multiplayer.get_unique_id()
	if get_tree().current_scene.get_node_or_null("Players/%d" % my_id) != null: return
	_spawn_player(my_id)

func find_spawner():
	var cs: = get_tree().current_scene
	if OS.is_debug_build(): print("current scene: ", cs)
	if OS.is_debug_build(): print("current tree scene child: ", cs.get_children())
	
	if cs == null: push_error("mp_net: no current scene"); return
	_spawner = cs.get_node_or_null("Players/MultiplayerSpawner")
	if _spawner == null: _spawner = cs.get_node_or_null("MultiplayerSpawner")
	if _spawner:
		_spawner.spawn_function = _spawn_player_node
		print("mp_net: spawner ready")
	else: push_error("mp_net: spawner NOT found in %s" % cs.name)

func _spawn_player_node(peer_id: int) -> Node:
	var p: = PLAYER_SCENE.instantiate()
	p.name = str(peer_id)
	p.owner_peer_id = peer_id
	p.set_multiplayer_authority(1) # set server to own the player, not the client
	var pos: = Vector3(peer_id % 32, -15, 0)
	p.position = pos
	if "net_position" in p: p.net_position = pos
	return p

func _spawn_player(peer_id: int):
	if _spawner == null:
		push_error("mp_net: no spawner found; cannot spawn player")
		return
	_spawner.spawn(peer_id)
	
	var p: = get_tree().current_scene.get_node_or_null("Players/%d" % peer_id)
	if p: MatchState.register_player(peer_id, p)

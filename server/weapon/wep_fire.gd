class_name WeaponFireModule extends Node

@export var firing_vfx: PackedScene
@export var muzzle_flash_position: Marker3D
@export var bullet_decal: PackedScene
@onready var projectile: = preload("res://common/weapon/projectile.tscn")

@onready var CooldownTimer: Timer = $CooldownTimer

var weapon: Weapon
var cooldown: = 60 as float / 700
func setup(w: Weapon):
	weapon = w
	if OS.is_debug_build(): print("weapon (wep_fire.gd): %s" % w)
	if OS.is_debug_build(): print("weapon_data (wep_fire.gd): %s" % w.weapon_data)
	if w.weapon_data: cooldown = 60 as float / w.weapon_data.rpm_fm.values()[0] as float
	
	CooldownTimer.timeout.connect(_on_timeout)
	if weapon.owner_player and weapon.owner_player.is_multiplayer_authority():
		SignalStates.FireInput.connect(_on_fire)

func _try_start_firing():
	if not can_fire or weapon.is_reloading or weapon.jammed: return

	if weapon.current_mag < weapon.weapon_data.burst_rounds:
		weapon.reload_module._on_reload()
		weapon.sfx_module.play_empty()
		return

	match weapon.current_fm:
		WeaponData.FireMode.S: _fire_once()
		WeaponData.FireMode.A: _fire_once()
		WeaponData.FireMode.B:
			burst_shots_left = weapon.weapon_data.burst_rounds - 1
			_fire_once()

var can_fire: = true
var trigger_held: = false
var burst_shots_left: = 0
func _on_fire(held: bool):
	trigger_held = held
	if held: _try_start_firing()
	else: if weapon.current_fm == WeaponData.FireMode.B: burst_shots_left = 0

var current_shooter_id: = 0
#var _server_origin: = Vector3.ZERO
#var _server_dir: = Vector3.ZERO
#func set_shooter(peer_id: int, origin: Vector3, dir: Vector3):
#	current_shooter_id = peer_id
#	_server_origin = origin
#	_server_dir = dir

func _on_timeout():
	can_fire = true

	if not trigger_held or weapon.is_reloading or not is_inside_tree() or weapon.jammed:
		burst_shots_left = 0
		return

	if weapon.current_mag < weapon.weapon_data.burst_rounds:
		trigger_held = false
		burst_shots_left = 0
		weapon.reload_module._on_reload()
		weapon.sfx_module.play_empty()
		return

	if burst_shots_left > 0:
		burst_shots_left -= 1
		_fire_once()
	elif weapon.current_fm == WeaponData.FireMode.A: _fire_once()

func _fire_once():
	var shooter: Node = weapon.owner_player
	var shooter_peer: int = 0
	if shooter != null:
		shooter_peer = shooter.get_multiplayer_authority()
		if shooter_peer <= 0:
			shooter_peer = multiplayer.get_unique_id()

	if shooter_peer > 0: NetworkManager.notify_to(shooter_peer, "ammo_update", [weapon.current_mag, weapon.reserve])
	else: SignalStates.UpdateHUD.emit()

	weapon.current_mag -= 1 # todo: maybe a gun can fire 2+ bullets at the same time?

	if projectile and muzzle_flash_position:
		var bullet = projectile.instantiate()
		bullet.wep_id = weapon.weapon_id
		get_tree().current_scene.add_child(bullet)

		var origin: Vector3
		var dir: Vector3
		if shooter and shooter.has_method("get_eye_position"):
			origin = shooter.get_eye_position()
			dir = shooter.get_aim_direction()
		elif ClientState.local_player and ClientState.local_player.camera:
			origin = ClientState.local_player.camera.global_position
			dir = -ClientState.local_player.camera.global_transform.basis.z
		else:
			origin = muzzle_flash_position.global_position
			dir = -muzzle_flash_position.global_transform.basis.z

		bullet.global_position = origin
		bullet.look_at(origin + dir, Vector3.UP)
		bullet.shooter = shooter
	
	weapon.sfx_module.play_firing()
	if muzzle_flash_position and firing_vfx:
		var muzzle_instance = firing_vfx.instantiate()
		muzzle_flash_position.add_child(muzzle_instance)

	can_fire = false
	CooldownTimer.start(cooldown)
	
	var tilt: Vector2 = weapon.weapon_data.recoil["Tilt"]
	var yaw: Vector2 = weapon.weapon_data.recoil["Yaw"]
	SignalStates.WeaponRecoil.emit(Vector2(randf_range(tilt.x, tilt.y), randf_range(yaw.x, yaw.y)))
	if randf() > .95:
		weapon.jammed = true
		SignalStates.WeaponJam.emit(true)

func set_gun_spread():
	pass
	# change crosshair

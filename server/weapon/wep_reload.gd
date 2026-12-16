class_name WeaponReloadModule extends Node

@onready var ReloadTimer: Timer = $ReloadTimer
@onready var JamTimer: Timer = $JamTimer

var weapon: Weapon
var data: WeaponData
func setup(w: Weapon):
	weapon = w # no checks cuz fuck u
	data = w.weapon_data
	
	ReloadTimer.timeout.connect(_on_timeout)
	JamTimer.timeout.connect(_on_jam)

	if weapon.owner_player and weapon.owner_player.has_method("_is_local_player") and weapon.owner_player._is_local_player():
		SignalStates.ReloadInput.connect(_on_reload)

func _max_capacity() -> int:
	return data.mag_size + (1 if data.chamber else 0)

func _can_reload() -> bool:
	var mag: = weapon.get_mag()
	var reserve: = weapon.get_reserve()
	if mag >= _max_capacity(): return false # already at absolute max
	if reserve != -1 and reserve <= 0: return false # nothing to load
	return true

func _on_reload():
	if weapon.is_reloading: return
	if not _can_reload(): return

	weapon.is_reloading = true
	weapon.sfx_module.play_reload()

	var mag: = weapon.get_mag()
	if weapon.jammed and mag != 0: JamTimer.start(data.jam_time)
	else: ReloadTimer.start(data.reload_time if mag != 0 else data.reload_time + data.jam_time)

func _on_timeout():
	weapon.is_reloading = false
	weapon.jammed = false

	var mag: = weapon.get_mag()
	var reserve: = weapon.get_reserve()

	if reserve == -1:
		# top off to chambered max
		weapon.current_mag = _max_capacity()
	elif mag == data.mag_size and data.chamber and reserve >= 1:
		# mag is full, chamber the extra round
		weapon.current_mag += 1
		weapon.reserve -= 1
	else:
		# fill to mag_size from reserve
		var needed: = data.mag_size - mag
		var loaded: int = min(needed, reserve)
		weapon.current_mag += loaded
		weapon.reserve -= loaded

	SignalStates.WeaponJam.emit(false)
	SignalStates.UpdateHUD.emit()
	var pid: = _get_owner_peer_id()
	if pid > 0:
		NetworkManager.notify_to(pid, "ammo_update", [weapon.current_mag, weapon.reserve])

func _on_jam():
	weapon.jammed = false
	weapon.is_reloading = false
	SignalStates.WeaponJam.emit(false)
	SignalStates.UpdateHUD.emit()
	var pid: = _get_owner_peer_id()
	if pid > 0:
		NetworkManager.notify_to(pid, "ammo_update", [weapon.current_mag, weapon.reserve])

func _get_owner_peer_id() -> int:
	if weapon.owner_player and str(weapon.owner_player.name).is_valid_int():
		return int(weapon.owner_player.name)
	return 0
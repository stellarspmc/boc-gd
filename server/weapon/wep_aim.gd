class_name WeaponAimModule extends Node

var weapon: Weapon
func setup(w: Weapon):
	weapon = w

	if weapon.owner_player and weapon.owner_player.is_multiplayer_authority():
		SignalStates.AimInput.connect(_on_aim)


func _on_aim(aim_mode:bool): weapon.aim = aim_mode

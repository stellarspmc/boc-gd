class_name WeaponAimModule extends Node

var weapon: Weapon
func setup(w: Weapon):
	weapon = w

	if weapon.owner_player and weapon.owner_player.has_method("_is_local_player") and weapon.owner_player._is_local_player():
		SignalStates.AimInput.connect(_on_aim)

func _on_aim(aim:): weapon.aim = aim
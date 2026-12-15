class_name WeaponSFXModule extends Node3D
# should be client side

@export var firing_sfx: AudioStreamPlayer3D
@export var reload_sfx: AudioStreamPlayer3D
@export var empty_mag_sfx: AudioStreamPlayer3D

var weapon: Weapon
func setup(w: Weapon): weapon = w

func play_firing(): if firing_sfx: firing_sfx.play()
func play_reload(): if reload_sfx: reload_sfx.play()
func play_empty(): if empty_mag_sfx: empty_mag_sfx.play()

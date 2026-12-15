class_name Weapon extends Node3D
# do remember this is server-side

@export var weapon_id: String
var weapon_data: WeaponData

var aim: bool = false
var jammed: bool = false
var is_reloading: bool = false
var current_mag: int = 0
var reserve: int = 0
var played_empty_sound_this_press: bool = false
var can_fire: bool = true

var current_fm: WeaponData.FireMode
var owner_player: Node = null

@onready var fire_module: WeaponFireModule = $FireModule
@onready var reload_module: WeaponReloadModule = $ReloadModule
@onready var aim_module: WeaponAimModule = $AimModule
@onready var sfx_module: WeaponSFXModule = $SFXModule

func _ready():
	initialize()
	fire_module.setup(self)
	reload_module.setup(self)
	aim_module.setup(self)

func initialize():
	if not weapon_data and weapon_id != "": weapon_data = WeaponDB.get_weapon_data(weapon_id)
	if weapon_data:
		current_fm = convert_fm(weapon_data.rpm_fm.keys()[0])
		current_mag = weapon_data.mag_size
		reserve = weapon_data.reserve_ammo

func activate():
	visible = true
	can_fire = true
	is_reloading = false

func deactivate(): visible = false

func get_mag() -> int: return current_mag
func get_reserve() -> int: return reserve 
func get_max() -> int: return weapon_data.reserve_ammo 

func convert_fm(fm: String) -> WeaponData.FireMode:
	match fm:
		"B": return WeaponData.FireMode.B
		"C": return WeaponData.FireMode.C
		"S": return WeaponData.FireMode.S
	return WeaponData.FireMode.A
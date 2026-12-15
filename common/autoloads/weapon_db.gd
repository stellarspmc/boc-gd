extends Node

# This simulates the nested tables in your Lua script
var weapon_db: Dictionary = {
	"Primary": {
		"AR": [],
		"Carbine": [],
		"LMG": [],
		"SMG": [],
		"Shotgun": [],
		"Sniper": [],
		"Developer": []
	},
	"Secondary": {
		"Pistol": [],
		"Revolver": [],
		"Others": [],
		"Developer": []
	},
	"Melee": {},
	"Grenade": {}
}

# A flat dictionary for instant lookups by ID (weaponId -> WeaponData)
var weapon_lookup: Dictionary = {}

func _ready():
	_register_weapons()

func _register(cat: String, cat2: String, res: WeaponData):
	weapon_db[cat][cat2].append(res)
	weapon_lookup[res.weapon_id] = res

# register!!!!!!!!!!!!!
func _register_weapons():
	_register("Primary", "AR", preload("res://common/data/weapons/primary/ar/aek.gd").new())

func get_weapon_data(weapon_id: String) -> WeaponData: # o(1) search
	return weapon_lookup.get(weapon_id, null)

func get_weapon_type(weapon_id: String) -> String:
	for category in weapon_db:
		for sub_category in weapon_db[category]:
			for weapon in weapon_db[category][sub_category]:
				if weapon.weapon_id == weapon_id: return category
	return "Unknown"

func is_weapon_gun(weapon_id: String) -> bool:
	var w_type = get_weapon_type(weapon_id)
	return w_type != "Grenade" and w_type != "Melee"

func is_weapon_admin(weapon_id: String) -> bool:
	return get_weapon_type(weapon_id) == "Developer"

func get_weapon_price(player_rank: int, weapon_data: WeaponData) -> int:
	var main_rpm = weapon_data.rpm_fm.values()[0] as float
	var avg_damage = (weapon_data.base_damage.x + weapon_data.base_damage.y) / 2.0
	var price = (weapon_data.rank - player_rank) * ((main_rpm / 60) * avg_damage) + (avg_damage * weapon_data.mag_size)
	
	return ceili(price)

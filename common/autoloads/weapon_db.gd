extends Node

# constants for autoload
const SLOT_FOLDER_MAP: = {
	"prim": "Primary",
	"secn": "Secondary",
	"mele": "Melee",
	"gren": "Grenade",
}

const SUBCAT_FOLDER_MAP: = {
	"ar": "AR",
	"carbine": "Carbine",
	"lmg": "LMG",
	"smg": "SMG",
	"shotgun": "Shotgun",
	"dmr": "DMR",
	"sniper": "Sniper",
	"pistol": "Pistol",
	"revolver": "Revolver",
	"other": "Others",
	"others": "Others",
	"dev": "Developer",
	"developer": "Developer",
}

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

# type: { "data": WeaponData, "category": String, "sub_category": String }
var weapon_lookup: Dictionary = {} # used for o(1) search 

func _ready(): _scan_weapon_dir("res://resources/wep_data", "", "")
#_register("Primary", "AR", preload("res://common/data/weapons/primary/ar/aek.gd").new())

func _scan_weapon_dir(dir_path: String, current_cat: String, current_subcat: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null: push_warning("Weapon folder not found: %s" % dir_path); return

	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry.begins_with("."): entry = dir.get_next(); continue

		var full_path := dir_path.path_join(entry)
		if dir.current_is_dir():
			var lower := entry.to_lower()
			var next_cat := current_cat
			var next_subcat := current_subcat

			if SLOT_FOLDER_MAP.has(lower):
				next_cat = SLOT_FOLDER_MAP[lower]
				next_subcat = "General" if next_cat in ["Melee", "Grenade"] else "Others"
			elif SUBCAT_FOLDER_MAP.has(lower): next_subcat = SUBCAT_FOLDER_MAP[lower]

			_scan_weapon_dir(full_path, next_cat, next_subcat)
		elif entry.ends_with(".tres"):
			var loaded := ResourceLoader.load(full_path)
			if loaded is WeaponData and not current_cat.is_empty():
				var sub := current_subcat if not current_subcat.is_empty() else "General"
				_register(current_cat, sub, loaded)

		entry = dir.get_next()

func _register(cat: String, cat2: String, res: WeaponData):
	if res == null or res.weapon_id.is_empty(): return
	if not weapon_db.has(cat): weapon_db[cat] = {}
	if not weapon_db[cat].has(cat2): weapon_db[cat][cat2] = []

	weapon_db[cat][cat2].append(res)
	weapon_lookup[res.weapon_id] = {
		"data": res,
		"category": cat,
		"sub_category": cat2,
	}

	if OS.is_debug_build(): print("registered weapon: %s" % res.name)

func get_weapon_data(weapon_id: String) -> WeaponData: return weapon_lookup.get(weapon_id, {}).get("data", null)
func get_weapon_type(weapon_id: String) -> String: return weapon_lookup.get(weapon_id, {}).get("category", "Unknown")
func get_weapon_sub_type(weapon_id: String) -> String: return weapon_lookup.get(weapon_id, {}).get("sub_category", "Unknown")
func is_weapon_gun(weapon_id: String) -> bool: return get_weapon_type(weapon_id) == "Primary" or get_weapon_type(weapon_id) == "Secondary"
func is_weapon_admin(weapon_id: String) -> bool: return get_weapon_sub_type(weapon_id) == "Developer"

func get_weapon_price(player_rank: int, weapon_id: String) -> int:
	var data: = get_weapon_data(weapon_id)
	if data == null: return -1

	var main_rpm = data.rpm_fm.values()[0] as float
	var avg_damage = (data.base_damage.x + data.base_damage.y) / 2.0
	var price = (data.rank - player_rank) * ((main_rpm / 60) * avg_damage) + (avg_damage * data.mag_size)
	
	return ceili(price)

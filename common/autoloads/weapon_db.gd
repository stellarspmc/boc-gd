extends Node

# constants for autoload
const SLOT_FOLDER_MAP: = {
	"prim": "Primary",
	"secn": "Secondary",
	"mele": "Melee",
	"gren": "Grenade",
}

const SUBCAT_FOLDER_MAP: = {
	# prim
	"ar": "AR", "smg": "SMG", "dmr": "DMR", "prim_other": "Other", "prim_dev": "Developer",
	"carbine": "Carbine", "shotgun": "Shotgun", "sniper": "Sniper", "lmg": "LMG",
	# secn
	"mpistol": "MachinePistol", "derringer": "Derringer", "msg": "MiniShotgun", "secn_others": "Other", "secn_dev": "Developer",
	"pistol": "Pistol", "revolver": "Revolver", "launcher": "Launcher", "bow": "Bow",
	# mele
	"sword": "Sword", "crange": "CloseRange", "blunt": "Blunt", "mele_others": "Other", "mele_dev": "Developer",
	"dagger": "Dagger", "katana": "Katana", "bgeon": "BGeon", "hybrid": "Hybrid",
	# gren
	"inc": "Fire","flash": "Flash", "light": "Light", "gren_others": "Other", "gren_dev": "Developer",
	"frag": "Frag","smoke": "Smoke", "gas": "Gas", "rc": "RC"
}

var weapon_db: = {
	"Primary": {
		"AR": [], "SMG": [], "DMR": [], "Other": [], "Developer": [],
		"Carbine": [], "Shotgun": [], "Sniper": [], "LMG": []
	}, 
	"Secondary": {
		"MachinePistol": [], "Derringer": [], "MiniShotgun": [], "Other": [], "Developer": [],
		"Pistol": [], "Revolver": [], "Launcher": [], "Bow": []
	}, 
	"Melee": {
		"Sword": [], "CloseRange": [], "Blunt": [], "Other": [], "Developer": [],
		"Dagger": [], "Katana": [], "BGeon": [], "Hybrid": []
	},
	"Grenade": {
		"Fire": [], "Flash": [], "Light": [], "Other": [], "Developer": [],
		"Frag": [], "Smoke": [], "Gas": [], "RC": []
	}
}

var weapon_variant_db: = {}

var weapon_lookup: = {} # use the helper functions below
var weapon_variant_lookup: = {} # "original": String (wep_id), "data": WeaponData

var is_variant_regex: = RegEx.create_from_string("\\-\\d+\\.tres")
var variant_get_regex = RegEx.create_from_string("-\\d+$")

func _ready(): _scan_weapon_dir("res://resources/wep_data", "", "")
func _scan_weapon_dir(dir_path: String, current_cat: String, current_subcat: String):
	var dir: = DirAccess.open(dir_path)
	if dir == null: push_warning("Weapon folder not found: %s" % dir_path); return
	
	dir.list_dir_begin()
	var entry: = dir.get_next()
	while entry != "":
		if entry.begins_with("."): entry = dir.get_next(); continue

		var full_path: = dir_path.path_join(entry)
		if dir.current_is_dir():
			var lower: = entry.to_lower()
			var next_cat: = current_cat
			var next_subcat: = current_subcat

			if SLOT_FOLDER_MAP.has(lower): next_cat = SLOT_FOLDER_MAP[lower]; next_subcat = "Others"
			elif SUBCAT_FOLDER_MAP.has(lower): next_subcat = SUBCAT_FOLDER_MAP[lower]

			_scan_weapon_dir(full_path, next_cat, next_subcat)
		elif entry.contains(".tres"): # after comp, becomes .tres.remap
			var variant: = (is_variant_regex.search(entry) != null)
			var loaded: = ResourceLoader.load(full_path.trim_suffix(".remap"))
			if loaded is WeaponData and not current_cat.is_empty():
				var sub: = current_subcat if not current_subcat.is_empty() else "Others"
				_register(current_cat, sub, loaded, variant)

		entry = dir.get_next()

func _register(cat: String, cat2: String, res: WeaponData, is_variant: bool = false):
	if res == null or res.weapon_id.is_empty(): return
	if not FileAccess.file_exists(res.model): return # just a failsafe for now
	if is_variant:
		var original_name: = variant_get_regex.sub(res.weapon_id, "")
		if not weapon_variant_db.has(original_name): weapon_variant_db[original_name] = []

		weapon_variant_db[original_name].append(res)
		weapon_variant_lookup[res.weapon_id] = {"original": original_name, "data": res}

		if OS.is_debug_build(): print("registered variant: %s" % res.name)
	else:
		if not weapon_db.has(cat): weapon_db[cat] = {}
		if not weapon_db[cat].has(cat2): weapon_db[cat][cat2] = []

		weapon_db[cat][cat2].append(res)
		weapon_lookup[res.weapon_id] = {"data": res, "category": cat, "sub_category": cat2}

		if OS.is_debug_build(): print("registered weapon: %s" % res.name)

func get_weapon_data(weapon_id: String) -> WeaponData: return weapon_lookup.get(weapon_id, {}).get("data")
func get_weapon_type(weapon_id: String) -> String: return weapon_lookup.get(weapon_id, {}).get("category")
func get_weapon_sub_type(weapon_id: String) -> String: return weapon_lookup.get(weapon_id, {}).get("sub_category")
func is_weapon_gun(weapon_id: String) -> bool: return get_weapon_type(weapon_id) == "Primary" or get_weapon_type(weapon_id) == "Secondary"
func is_weapon_admin(weapon_id: String) -> bool: return get_weapon_sub_type(weapon_id) == "Developer"

func get_all_type_weapons(cat: String, cat2: String) -> Array[WeaponData]:
	var output: Array[WeaponData] = []
	for i: String in weapon_lookup.keys():
		var val: Dictionary = weapon_lookup[i]
		if val.get("category") == cat and val.get("sub_category") == cat2: output.append(val.get("data"))

	output.sort_custom(func(a: WeaponData,b: WeaponData)-> bool: return a.rank < b.rank)
	return output

func get_weapon_price(player_rank: int, weapon_id: String) -> int:
	var data: = get_weapon_data(weapon_id)
	if data == null: return -1

	var main_rpm = data.rpm_fm.values()[0] as float
	var avg_damage = (data.base_damage.x + data.base_damage.y) / 2.0
	var price = (data.rank - player_rank) * ((main_rpm / 60) * avg_damage) + (avg_damage * data.mag_size)
	
	return ceili(price)

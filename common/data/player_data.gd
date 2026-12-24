class_name PlayerData extends Resource

enum SkinRarity { COMMON, UNCOMMON, RARE }

class WeaponSkin extends Resource:
	@export var skin_id: = ""
	@export var rarity: = 0 # SkinRarity
	@export var offset: = Vector2.ZERO
	@export var scale: = Vector2.ONE

	func to_dict() -> Dictionary:
		return {
			"skin_id": skin_id,
			"rarity": rarity,
			"offset": [offset.x, offset.y],
			"scale": [scale.x, scale.y],
		}

	func from_dict(data: Dictionary):
		skin_id = str(data.get("skin_id", skin_id))
		rarity = int(data.get("rarity", rarity))
		var o = data.get("offset", [offset.x, offset.y])
		if o is Array and o.size() >= 2:
			offset = Vector2(float(o[0]), float(o[1]))
		var s = data.get("scale", [scale.x, scale.y])
		if s is Array and s.size() >= 2:
			scale = Vector2(float(s[0]), float(s[1]))

class PlayerWeapon extends Resource:
	@export var optics: Array[String] = []
	@export var muzzle: Array[String] = []
	@export var barrel: Array[String] = []
	@export var underb: Array[String] = []
	@export var ammoty: Array[String] = []
	@export var others: Array[String] = []
	@export var varint: Array[String] = []
	@export var stats: = {}
	@export var skins: Array[WeaponSkin] = []

	func to_dict() -> Dictionary:
		var skin_arr: = []
		for s in skins:
			skin_arr.append(s.to_dict() if s is WeaponSkin else {})
		return {
			"optics": optics.duplicate(),
			"muzzle": muzzle.duplicate(),
			"barrel": barrel.duplicate(),
			"underb": underb.duplicate(),
			"ammoty": ammoty.duplicate(),
			"others": others.duplicate(),
			"varint": varint.duplicate(),
			"stats": stats.duplicate(true),
			"skins": skin_arr,
		}

	func from_dict(data: Dictionary):
		optics = _str_array(data.get("optics", []))
		muzzle = _str_array(data.get("muzzle", []))
		barrel = _str_array(data.get("barrel", []))
		underb = _str_array(data.get("underb", []))
		ammoty = _str_array(data.get("ammoty", []))
		others = _str_array(data.get("others", []))
		varint = _str_array(data.get("varint", []))
		var st = data.get("stats", {})
		stats = st.duplicate(true) if st is Dictionary else {}
		var new_skins: Array[WeaponSkin] = []
		var raw_skins = data.get("skins", [])
		if raw_skins is Array:
			for item in raw_skins:
				if item is Dictionary:
					var sk: = WeaponSkin.new()
					sk.from_dict(item)
					new_skins.append(sk)
				elif item is WeaponSkin:
					new_skins.append(item)
		skins = new_skins

	func _str_array(v) -> Array[String]:
		var arr: Array[String] = []
		if v is Array:
			for item in v:
				arr.append(str(item))
		return arr

class PlayerLoadout extends Resource:
	@export var primary: = {}
	@export var secondary: = {}
	@export var melee: = {}
	@export var grenade: = {}

	func to_dict() -> Dictionary:
		return {
			"primary": primary.duplicate(true),
			"secondary": secondary.duplicate(true),
			"melee": melee.duplicate(true),
			"grenade": grenade.duplicate(true),
		}

	func from_dict(data: Dictionary):
		primary = _dict(data.get("primary", {}))
		secondary = _dict(data.get("secondary", {}))
		melee = _dict(data.get("melee", {}))
		grenade = _dict(data.get("grenade", {}))

	func _dict(v) -> Dictionary:
		return v.duplicate(true) if v is Dictionary else {}

# ---- PlayerData fields ----

@export var steam_id: = ""
@export var player_name: = "Player"
@export var level: = 1
@export var xp: = 0
@export var money: = 0
@export var loadouts: Array[PlayerLoadout] = []
@export var weapon_list: = ["ak12", "m4a1", "mp5sd", "p250"] # actually just save the wep id
@export var player_card: = ""
@export var player_banner: = ""
@export var is_admin: = false
@export var kills: = 0
@export var deaths: = 0
@export var assists: = 0
@export var revives: = 0

const CACHE_PATH: = "user://profile_cache.json"

func to_dict() -> Dictionary:
	var lo_arr: = []
	for lo in loadouts:
		lo_arr.append(lo.to_dict() if lo is PlayerLoadout else {})
	return {
		"steam_id": steam_id,
		"player_name": player_name,
		"level": level,
		"xp": xp,
		"money": money,
		"loadouts": lo_arr,
		"weapon_list": weapon_list.duplicate(true),
		"player_card": player_card,
		"player_banner": player_banner,
		"is_admin": is_admin,
		"kills": kills,
		"deaths": deaths,
		"assists": assists,
		"revives": revives,
	}

func from_dict(data: Dictionary):
	if OS.is_debug_build(): print(data) # debugs only!!!

	steam_id = str(data.get("steam_id", steam_id))
	player_name = str(data.get("player_name", player_name))
	level = int(data.get("level", level))
	xp = int(data.get("xp", xp))
	money = int(data.get("money", money))
	player_card = str(data.get("player_card", player_card))
	player_banner = str(data.get("player_banner", player_banner))
	is_admin = bool(data.get("is_admin", is_admin))
	kills = int(data.get("kills", kills))
	deaths = int(data.get("deaths", deaths))
	assists = int(data.get("assists", assists))
	revives = int(data.get("revives", revives))

	var wl: Array = data.get("weapon_list", ["ak12", "m4a1", "mp5sd", "p250"])
	weapon_list = ["ak12", "m4a1", "mp5sd", "p250"] if wl.is_empty() else wl.duplicate(true)

	var new_loadouts: Array[PlayerLoadout] = []
	var raw_lo = data.get("loadouts", [])
	if raw_lo is Array:
		for item in raw_lo:
			if item is Dictionary:
				var lo: = PlayerLoadout.new()
				lo.from_dict(item)
				new_loadouts.append(lo)
			elif item is PlayerLoadout:
				new_loadouts.append(item)
	loadouts = new_loadouts

func save_cache():
	var f: = FileAccess.open(CACHE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(to_dict()))
	f.close()

static func load_cache() -> PlayerData:
	if not FileAccess.file_exists(CACHE_PATH):
		return null
	var f: = FileAccess.open(CACHE_PATH, FileAccess.READ)
	if f == null:
		return null
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var p: = PlayerData.new()
		p.from_dict(parsed)
		return p
	return null

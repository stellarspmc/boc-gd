class_name PlayerData extends Resource

@export var steam_id: = "" # "235463462345634"
@export var player_name: = "Player" # "not_tcfplayz"
@export var level: = 1 # start at level 1
@export var xp: = 0
@export var money: = 0
@export var loadouts: Array[PlayerLoadout] = [] # idk how many loadouts u can have
#{
#        primary = { # blank for unavailable
#            weapon = "aek",
#            optics = "", muzzle = "", barrel = "", underb = "", ammoty = "", others = "", varint = "", apskin = ""
#        },
#        secondary = {
#            weapon = "f7",
#            optics = "", muzzle = "", barrel = "", underb = "", ammoty = "", others = "", varint = "", apskin = ""
#        }, # same for melee and grenades, but not typing out cuz pointless (but they dont have attachment customization)
#    }, # same for loadout 2+
#}

@export var weapon_list: Dictionary = {}
#aek = {
#        optics = ["optic_a"],
#        muzzle = ["muzzle_a"],
#        barrel = ["14.8_barrel"],
#        underb = ["sus_grip"], # stands for underbarrel
#        ammoty = ["556_conv"], # etc
#        others = [], # idk
#        varint = ["aek-1", "aek-2"],
#
#        stats = {
#            kills = 0,
#            used_time = 1, # in seconds
#            serial = 1
#        },
#
#        skins = [] # haha no skins
#        # etc
#    }

# purely cosmetic
@export var player_card: = "" # not added until later
@export var player_banner: = "" # same with above

@export var kills: int = 0
@export var deaths: int = 0
# kd should be calculated in-runtime

@export var assists: int = 0
@export var revives: int = 0

func to_dict() -> Dictionary:
    var d: = {}
    for p in get_property_list():
        if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
            d[p.name] = get(p.name)
    return d

func from_dict(data: Dictionary):
    for p in get_property_list():
        if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE): continue
        if not data.has(p.name):
            continue  # field missing -> keep default
        var v = data[p.name]
        match p.type:
            TYPE_INT: set(p.name, int(v))
            TYPE_FLOAT: set(p.name, float(v))
            TYPE_BOOL: set(p.name, bool(v))
            TYPE_STRING: set(p.name, str(v))
            _: set(p.name, v)

class PlayerLoadout extends Resource:
    @export var primary: = {}
    @export var secondary: = {}
    @export var melee: = {}
    @export var grenade: = {}

    func to_dict() -> Dictionary:
        var d := {}
        for p in get_property_list():
            if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
                d[p.name] = get(p.name)
        return d

    func from_dict(data: Dictionary) -> void:
        # same pattern, or explicit field list
        for k in ["primary", "secondary", "melee", "grenade"]:
            if data.has(k): set(k, data[k])

class PlayerWeapon extends Resource: # either dictionary or array?
    # if array: @export var wep_id: = ""

    @export var optics: Array[String] = []
    @export var muzzle: Array[String] = []
    @export var barrel: Array[String] = []
    @export var underb: Array[String] = []
    @export var ammoty: Array[String] = []
    @export var others: Array[String] = []
    @export var varint: Array[String] = []

    @export var stats: = {}
    @export var skins: Array[WeaponSkin] = []

enum SkinRarity { COMMON, UNCOMMON } # later write
class WeaponSkin extends Resource:
    @export var skin_id: = ""
    @export var rarity: SkinRarity
    @export var offset: Vector2 # maybe u would love some offset?
    @export var scale: Vector2 # scale in both directions
extends Node

var lookup: = {}
var gm_db: = { # lookup
    prod = [],
    test = []
}

func _register(data: GamemodeData, cat: String):
    gm_db[cat].append(data)
    lookup[data.id] = data

func _ready():
    _register(GamemodeData.new("tdm", "Team Deathmatch", 2, []), "prod")
    _register(GamemodeData.new("ffa", "Free For All", 0, []), "prod")
    _register(GamemodeData.new("conquest", "Conquest Small", 2, ["A", "B", "C"]), "prod")

func get_gm(id: String) -> GamemodeData: return lookup.get(id, null)
extends Node

var lookup: = {}
var map_db: = { # lookup
    prod = [],
    test = []
}

func _register(data: MapData, cat: String):
    map_db[cat].append(data)
    lookup[data.id] = data

func _ready():
    _register(MapData.new("test_map", "Default Map", Vector2(64, 100), 0, "bukkbeek", true), "test")

func get_map(id: String) -> MapData: return lookup.get(id, null)
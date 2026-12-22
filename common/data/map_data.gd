class_name MapData extends Resource

var name: = ""
var id: = ""

var size: = Vector2.ZERO
var y_location: = .0

var creator: = ""
var random_spawn: = false

var scene: = "res://resources/maps/scenes/"

func _init(i, n, s, y, c, r = false): id = i; name = n; size = s; y_location = y; creator = c; random_spawn = r; scene += "%s.tscn" % id

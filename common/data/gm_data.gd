class_name GamemodeData extends Resource

var id: = "tdm"
var name: = "Team Deathmatch"
var team_count: = 2 # 0 is ffa
var time_limit: = 600

var objectives: = [] # nothing is tdm

func _init(i, n, tc, obj, tl = 600): id = i; name = n; team_count = tc; objectives = obj; time_limit = tl
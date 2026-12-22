extends Control

func _ready():
	# right now assume server state is correct
	$ServerIndicator/ServerDetails/RichTextLabel.text = "%s [color=#f7bf31]|[/color] %s" % [MatchState.current_mode.to_upper(), MatchState.current_map.to_upper()]
	
	if MatchState.needs_players:
		$ServerIndicator/Score.visible = false
		$ServerIndicator/PreGameLabel.visible = true
		$ServerIndicator/PreGameLabel.text = "Waiting For Players: %d / %d" % [MatchState.players.size(), MatchState.max_players]

func _process(_d: float) -> void:
	# check if the serverstate is collected to player, if not idk do stuff
	# right now assume server state is correct
	$ServerIndicator/Score/TimeLabel.text = seconds_to_timer(MatchState.match_time_left)

	pass

func seconds_to_timer(sec: float) -> String: return "%2d:%2d" % [floor(sec / 60), int(sec) % 60]
func _on_deploy() -> void: NetworkManager.request("deploy")

extends Node

func _ready():
	var presence: = DiscordRichPresence.new()
	presence.app_id = "942368160047300618"
	add_child(presence)

	presence.set_activity({
		"details": "something",
		"state": "TDM 12/64",
		"timestamps": {"start": int(Time.get_unix_time_from_system())},
		"assets": {"large_image": "boc"},
	})

extends Node

@onready var presence: = DiscordRichPresence.new()

func _ready():
	presence.app_id = "942368160047300618"
	add_child(presence)

	presence.set_activity({
		#"details": "lol hi",
		"state": "In The Menus",
		"timestamps": {"start": int(Time.get_unix_time_from_system())},
		"assets": {"large_image": "boc"},
	})

func set_rpc(details: String, state: String, small_image: String, large_image: = "boc"):
	presence.set_activity({
		"details": details,
		"state": state,
		"assets": {"large_image": large_image, "small_image": small_image}
	})
extends Node

@onready var presence: = DiscordRichPresence.new()

@onready var _timestamp: = int(Time.get_unix_time_from_system())
@onready var _details: String = "Version %s" % ProjectSettings.get_setting("application/config/version")
var _state: String = "In The Menus"
var _large_image: String = "boc"
var _small_image: String = ""

func _ready():
	presence.app_id = "942368160047300618"
	add_child(presence)
	_update()

func set_details(details: String): _details = details; _update()
func set_state(state: String): _state = state; _update()
func set_large(img: String): _large_image = img; _update()
func set_small(img: String): _small_image = img; _update()
func _update(): 
	var assets: = {}
	if not _large_image.is_empty(): assets["large_image"] = _large_image
	if not _small_image.is_empty(): assets["small_image"] = _small_image
	var activity: = {"details": _details, "state": _state, "timestamps": {"start": _timestamp}, "assets": assets}
	if OS.is_debug_build(): print(activity)
	presence.set_activity(activity)
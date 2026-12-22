extends Control

func _ready():
	$VersionLabel.text = "Version: %s%s" % [ProjectSettings.get_setting("application/config/version"), " - DEV BUILD " if OS.is_debug_build() else "" ]
	
	SteamManager.cache_loaded.connect(apply_profile)
	SteamManager.login_succeeded.connect(apply_profile)
	if SteamManager.local_profile: apply_profile(SteamManager.local_profile)

func apply_profile(data: PlayerData):
	$XPIndicator/LevelContainer/LevelBox/CenterContainer/LevelLabel.text = str(data.level)
	
	var xp: = data.xp
	var xp_required: = Utils.get_xp_required(data.level)
	$XPIndicator/XPText.text = "{0} / {1} XP".format([xp, xp_required])
	$XPIndicator/XPBar/Frame.anchor_right = xp as float / xp_required

	$StartingFrame/Information/Money/CenterContainer/Label.text = "${0}".format([data.money])
	update_squad(data)

func update_squad(data: PlayerData):
	var number_of_players: = 1
	$StartingFrame/Squad/Title/Count.text = "[{0}/4]".format([number_of_players])
	# since you are always the first player:
	
	$StartingFrame/Squad/Mate1/Text.text = data.player_name
	$StartingFrame/Squad/Mate1/LevelContainer/LevelBox/CenterContainer/LevelLabel.text = str(data.level)

	# todo: add squad functionality
	
func update_match(): # get match map and mode
	pass # todo

func _on_ip(ip: String) -> void: # TEMP TEMP TEMP
	ClientState.ip = ip

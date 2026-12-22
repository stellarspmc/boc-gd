extends Control

# this file only handles the buttons of the starting_page
# for any information go to menu.gd

func _on_deploy_pressed():
	LobbyCreation.create_party_lobby(4)
	
	get_tree().current_scene.get_node("MatchIndicator").visible = true

func _on_retrieve_pressed(): pass

func _on_battle_pressed():
	pass

func _on_server_list_pressed():
	SignalStates.PlayerSwitchedToBrowser.emit()
	get_tree().current_scene.get_node("ServerBrowser").visible = true
	get_tree().current_scene.get_node("StartingFrame").visible = false
	# no need for any networking stuff, all done within servers.gd

func _on_host_match_pressed():
	if not NetworkManager.host(-1): return # use steam
	LobbyCreation.create_match_lobby(32)
	get_tree().change_scene_to_file("res://common/game.tscn")

func _on_money_pressed(): pass # todo: idk lol since no micro-transations (maybe?)

func _on_stage_pressed(): pass # not stage, because not in match, can be used for something else

func _on_loadouts_pressed():
	SignalStates.PlayerSwitchedToLoadout.emit()
	get_tree().current_scene.get_node("Loadouts").visible = true
	get_tree().current_scene.get_node("StartingFrame").visible = false

func _on_player_card_pressed(): # TODO TODO TODO TODO
	return
	# todo: SignalStates.PlayerSwitchedToPCard.emit()
	get_tree().current_scene.get_node("PlayerCard").visible = true
	get_tree().current_scene.get_node("StartingFrame").visible = false

func _on_inventory_pressed(): # TODO TODO TODO TODO
	return
	# todo: SignalStates.PlayerSwitchedToInventory.emit()
	get_tree().current_scene.get_node("Inventory").visible = true # only show skins in inventory
	get_tree().current_scene.get_node("StartingFrame").visible = false

func _on_shop_pressed(): # TODO TODO TODO TODO
	return
	# todo: SignalStates.PlayerSwitchedToShop.emit()
	get_tree().current_scene.get_node("Shop").visible = true
	get_tree().current_scene.get_node("StartingFrame").visible = false

func _on_settings_pressed(): # TODO TODO TODO TODO
	return
	# todo: SignalStates.PlayerSwitchedToSettings.emit()
	get_tree().current_scene.get_node("Settings").visible = true
	get_tree().current_scene.get_node("StartingFrame").visible = false

func _on_invite_pressed():
	if LobbyCreation._lobby_id: Steam.activateGameOverlayInviteDialog(LobbyCreation._lobby_id)
	else: 
		$BottomMenu/Invite/Label.text = "no lobby id!"
		get_tree().create_timer(1.25).timeout.connect(func(): $BottomMenu/Invite/Label.text = "Invite")
	# todo: test?

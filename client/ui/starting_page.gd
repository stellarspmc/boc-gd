extends Control

# this file only handles the buttons of the starting_page
# for any information go to menu.gd

func _on_deploy_pressed():
	Steam.createLobby(Steam.LobbyType.LOBBY_TYPE_FRIENDS_ONLY, 4)
	
	get_tree().current_scene.get_node("MatchIndicator").visible = true
	
	#get_tree().change_scene_to_file("res://common/game.tscn")
	#NetworkManager.request("deploy")

func _on_retrieve_pressed():
	pass

func _on_battle_pressed():
	pass

func _on_server_list_pressed():
	get_tree().current_scene.get_node("ServerBrowser").visible = true
	get_tree().current_scene.get_node("StartingFrame").visible = false
	# no need for any networking stuff, all done within servers.gd

func _on_host_match_pressed():
	pass

func _on_money_pressed():
	pass

func _on_stage_pressed():
	pass # Replace with function body.

func _on_loadouts_pressed():
	SignalStates.PlayerSwitchedToLoadout.emit()
	get_tree().current_scene.get_node("Loadouts").visible = true
	get_tree().current_scene.get_node("StartingFrame").visible = false

func _on_player_card_pressed():
	pass # Replace with function body.

func _on_inventory_pressed():
	pass # Replace with function body.

func _on_shop_pressed():
	pass # Replace with function body.

func _on_settings_pressed():
	pass # Replace with function body.

func _on_invite_pressed():
	Steam.activateGameOverlayInviteDialog(SteamManager._lobby_id)
	# todo: test?

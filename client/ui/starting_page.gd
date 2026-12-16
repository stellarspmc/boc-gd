extends Control

# this file only handles the buttons of the starting_page
# for any information go to menu.gd


func _on_deploy_pressed():
	NetworkManager.request("deploy")
	get_tree().change_scene_to_file("res://common/game.tscn")

func _on_retrieve_pressed():
	pass

func _on_battle_pressed():
	pass

func _on_server_list_pressed():
	pass

func _on_money_pressed():
	pass

func _on_stage_pressed():
	pass # Replace with function body.

func _on_loadouts_pressed():
	get_tree().change_scene_to_file("res://client/ui/loadouts.tscn")

func _on_player_card_pressed():
	pass # Replace with function body.

func _on_inventory_pressed():
	pass # Replace with function body.

func _on_shop_pressed():
	pass # Replace with function body.

func _on_settings_pressed():
	pass # Replace with function body.

func _on_invite_pressed():
	Steam.activateGameOverlayInviteDialog(1)
	# todo: test?

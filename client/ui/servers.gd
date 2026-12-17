extends Control

func _on_back_pressed() -> void:
	get_tree().current_scene.get_node("StartingFrame").visible = true
	get_tree().current_scene.get_node("ServerBrowser").visible = false

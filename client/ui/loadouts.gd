extends Control

#var highlighted_weapon: = "ak12" # change this to persist highlight
var category: Array[bool] = [false, false, false, false] # exactly 4 category slots, no more, no less, A is false, B is true
var weapon_type: = "prim" # prim, secn, mele, gren

var sub_cate_present: = 1 # 1 - 4, <1 / 4> false

func _ready(): SignalStates.PlayerSwitchedToLoadout.connect(update_cate)

# weapon-sub-cate changes, since names change, using booleans instead
func _on_carbine_pressed(): category[0] = false; sub_cate_present = 1; update_subcate()
func _on_ar_pressed(): category[0] = true; sub_cate_present = 1; update_subcate()
func _on_shotgun_pressed(): category[1] = false; sub_cate_present = 2; update_subcate()
func _on_smg_pressed(): category[1] = true; sub_cate_present = 2; update_subcate()
func _on_sniper_pressed(): category[2] = false; sub_cate_present = 3; update_subcate()
func _on_dmr_pressed(): category[2] = true; sub_cate_present = 3; update_subcate()
func _on_lmg_pressed(): category[3] = false; sub_cate_present = 4; update_subcate()
func _on_others_pressed(): category[3] = true; sub_cate_present = 4; update_subcate() # holding some button unlocks dev weapons (exclusively for admins)

func update_subcate():
	match weapon_type:
		"prim": 
			change_cate_weapons(1, WeaponDB.get_all_type_weapons("Primary", "AR" if category[0] else "Carbine"))
			change_cate_weapons(2, WeaponDB.get_all_type_weapons("Primary", "SMG" if category[1] else "Shotgun"))
			change_cate_weapons(3, WeaponDB.get_all_type_weapons("Primary", "DMR" if category[2] else "Sniper"))
			change_cate_weapons(4, WeaponDB.get_all_type_weapons("Primary", "Developer" if category[3] else "LMG")) # add case for dev weapons
		"secn": 
			change_cate_weapons(1, WeaponDB.get_all_type_weapons("Secondary", "MachinePistol" if category[0] else "Pistol"))
			change_cate_weapons(2, WeaponDB.get_all_type_weapons("Secondary", "Derringer" if category[1] else "Revolver"))
			change_cate_weapons(3, WeaponDB.get_all_type_weapons("Secondary", "MiniShotgun" if category[2] else "Launcher"))
			change_cate_weapons(4, WeaponDB.get_all_type_weapons("Secondary", "Other" if category[3] else "Bow")) # add case for dev weapons
		"mele": 
			change_cate_weapons(1, WeaponDB.get_all_type_weapons("Melee", "Sword" if category[0] else "Dagger"))
			change_cate_weapons(2, WeaponDB.get_all_type_weapons("Melee", "CloseRange" if category[1] else "Katana"))
			change_cate_weapons(3, WeaponDB.get_all_type_weapons("Melee", "Blunt" if category[2] else "BGeon"))
			change_cate_weapons(4, WeaponDB.get_all_type_weapons("Melee", "Other" if category[3] else "Hybrid")) # add case for dev weapons
		"gren": 
			change_cate_weapons(1, WeaponDB.get_all_type_weapons("Grenade", "Fire" if category[0] else "Frag"))
			change_cate_weapons(2, WeaponDB.get_all_type_weapons("Grenade", "Flash" if category[1] else "Smoke"))
			change_cate_weapons(3, WeaponDB.get_all_type_weapons("Grenade", "Light" if category[2] else "Gas"))
			change_cate_weapons(4, WeaponDB.get_all_type_weapons("Grenade", "Other" if category[3] else "RC")) # add case for dev weapons

	set_weapon(ClientState.default_selected_weapon)

func change_cate_weapons(row: int, wep_datum: Array[WeaponData]):
	var list: VBoxContainer = $Weapons.get_node("Row%d/List" % row)
	for a in list.get_children():
		if a.name != "Weapon1":
			list.remove_child(a)
			a.queue_free()

	if sub_cate_present != row: return
	if row > 4 or row < 1: return
	if wep_datum.is_empty(): return

	var max_rank: = wep_datum[wep_datum.size() - 1].rank
	var base_button: BaseButton = $Weapons/Row1/List/Weapon1
	for wep_data in wep_datum:
		var new_wep: BaseButton = base_button.duplicate()
		list.add_child(new_wep) # when duplicated, it has no parent
		new_wep.visible = true
		new_wep.name = wep_data.weapon_id
		new_wep.get_node("WeaponLabel").text = wep_data.name
		new_wep.get_node("LevelContainer/LevelBox/CenterContainer/LevelLabel").text = str(wep_data.rank)
		new_wep.get_node("LevelContainer/LevelBox").color = Color(.424, .753, .988).lerp(Color(.545, .424, .988), clampf(wep_data.rank/float(max_rank), 0, 1))
		new_wep.pressed.connect(func(): set_weapon(wep_data.weapon_id))

# weapon-cate changes
func _on_primary_pressed() : weapon_type = "prim"; update_cate()
func _on_secondary_pressed() : weapon_type = "secn"; update_cate()
func _on_melee_pressed() : weapon_type = "mele"; update_cate()
func _on_grenade_pressed() : weapon_type = "gren"; update_cate()

var update_text: = [
	["Carbine", "Assault Rifle", "Shotguns", "SMG", "Snipers", "DMR", "LMG", "Others"],
	["Pistols", "Machine Pistols", "Revolvers", "Derringers", "Launchers", "Mini-Shotguns", "Bows", "Others"],
	["Daggers", "Swords", "Katanas", "Close-Range", "Bludgeoning", "Blunt", "Hybrid", "Others"],
	["Fragmentation", "Incendiary", "Smoke", "Concussion", "Gas", "Illumination", "Remote-Control", "Others"]
]

func _update_text(index: int):
	for text_name in update_text[index - 1]:
		var i: int = update_text[index - 1].find(text_name) + 1 # 1 - 8, 0 if not found
		if i == 0: return
		var button: BaseButton = $WeaponSubCategory.get_node("Sub%s/%s%d" % [2 if i % 2 == 0 else 1, "B" if i % 2 == 0 else "A", round(i / 2.)])
		button.text = text_name

func update_cate():
	match weapon_type:
		"prim": _update_text(1)
		"secn": _update_text(2)
		"mele": _update_text(3)
		"gren": _update_text(4)

	update_subcate()

# highlighted weapon
var purchase_wep: = ClientState.default_selected_weapon
func set_weapon(w_id: String):
	$WeaponPurchase.visible = not SteamManager.local_profile.weapon_list.has(w_id)

	var data: = WeaponDB.get_weapon_data(w_id)
	if data == null: return
	
	$WeaponDisplay/WepName.text = data.name
	$WeaponDisplay/Description.text = data.description

	#if FileAccess.file_exists(data.model):
	var loaded_res = ResourceLoader.load(data.model)
	var gun_model: Node3D

	var node3d: Node3D = $WeaponViewportContainer/Viewport/Node3D
	var original_model = node3d.get_node_or_null("weapon")
	if original_model != null:
		node3d.remove_child(original_model)
		original_model.queue_free()
		
	# original_model is discarded because gun_model is here
	if loaded_res is PackedScene: gun_model = (loaded_res as PackedScene).instantiate()
	elif loaded_res is Node3D: gun_model = (loaded_res as Node3D).duplicate()
	else:
		push_warning("Unsupported model resource type for %s: %s" % [data.weapon_id, str(loaded_res)])
		return
		
	node3d.add_child(gun_model)
	gun_model.name = "weapon"
	gun_model.position = Vector3(.07, -.02, -.65)
	gun_model.scale = Vector3(data.model_scale, data.model_scale, data.model_scale) # use this to scale weapons
	
	# unified rotation, barrel facing left, pointing up 
	if data.model_rotation.y == -90: gun_model.rotation_degrees = Vector3(0, 0, -25)
	if data.model_rotation.y == 90: gun_model.rotation_degrees = Vector3(0, 180, 25)
	# for other orientations, todo

	if SteamManager.local_profile.weapon_list.has(w_id): ClientState.default_selected_weapon = w_id
	else: $WeaponPurchase.text = "Purchase for $%s" % Utils.format_number(WeaponDB.get_weapon_price(SteamManager.local_profile.level, w_id))
	purchase_wep = w_id

func _on_purchase(): pass

# weapon-cate but misc buttons
func _on_skin_pressed(): pass
func _on_attachments_pressed(): pass
func _on_variants_pressed(): pass
func _on_weapon_stats_pressed(): pass

func _on_back_pressed():
	get_tree().current_scene.get_node("StartingFrame").visible = true
	get_tree().current_scene.get_node("Loadouts").visible = false

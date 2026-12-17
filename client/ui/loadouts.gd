extends Control

var highlighed_weapon: = ""
var category: Array[bool] = [false, false, false, false] # exactly 4 category slots, no more, no less, A is false, B is true
var weapon_type: = "prim" # prim, secn, mele, gren

func _ready() -> void: SignalStates.PlayerSwitchedToLoadout.connect(update_cate)

# weapon-sub-cate changes, since names change, using booleans instead
func _on_carbine_pressed(): category[0] = false; update_subcate()
func _on_ar_pressed(): category[0] = true; update_subcate()
func _on_shotgun_pressed(): category[1] = false; update_subcate()
func _on_smg_pressed(): category[1] = true; update_subcate()
func _on_sniper_pressed(): category[2] = false; update_subcate()
func _on_dmr_pressed(): category[2] = true; update_subcate()
func _on_others_pressed(): category[3] = false; update_subcate() # holding some button unlocks dev weapons (exclusively for admins)
func _on_lmg_pressed(): category[3] = true; update_subcate()

func update_subcate():
	match weapon_type:
		"prim": 
			change_cate_weapons(1, WeaponDB.get_all_type_weapons("Primary", "AR" if category[0] else "Carbine"))
			change_cate_weapons(2, WeaponDB.get_all_type_weapons("Primary", "SMG" if category[1] else "Shotgun"))
			change_cate_weapons(3, WeaponDB.get_all_type_weapons("Primary", "DMR" if category[2] else "Sniper"))
			change_cate_weapons(4, WeaponDB.get_all_type_weapons("Primary", "Other" if category[3] else "LMG")) # add case for dev weapons

		"secn": pass
		"mele": pass
		"gren": pass
	pass

func change_cate_weapons(row: int, wep_datum: Array[WeaponData]):
	var base_button: BaseButton = $Weapons/Row1/Weapon1
	if row > 4 or row < 1: return
	for wep_data in wep_datum:
		var new_wep: = base_button.duplicate()
		$Weapons.get_node("Row%d" % row).add_child(new_wep) # when duolicated, it has no parent
		new_wep.visible = true
		new_wep.get_node("WeaponLabel").text = wep_data.name
		new_wep.get_node("LevelContainer/LevelBox/CenterContainer/LevelLabel").text = str(wep_data.rank)

# weapon-cate changes
func _on_primary_pressed() -> void: weapon_type = "prim"; update_cate()
func _on_secondary_pressed() -> void: weapon_type = "secn"; update_cate()
func _on_melee_pressed() -> void: weapon_type = "mele"; update_cate()
func _on_grenade_pressed() -> void: weapon_type = "gren"; update_cate()

@onready var A1: BaseButton = $WeaponSubCategory/Sub1/A1; @onready var B1: BaseButton = $WeaponSubCategory/Sub2/B1
@onready var A2: BaseButton = $WeaponSubCategory/Sub1/A2; @onready var B2: BaseButton = $WeaponSubCategory/Sub2/B2
@onready var A3: BaseButton = $WeaponSubCategory/Sub1/A3; @onready var B3: BaseButton = $WeaponSubCategory/Sub2/B3
@onready var A4: BaseButton = $WeaponSubCategory/Sub1/A4; @onready var B4: BaseButton = $WeaponSubCategory/Sub2/B4
func update_cate():
	match weapon_type:
		"prim": 
			A1.text = "Carbine"; B1.text = "Assault Rifle"
			A2.text = "Shotguns"; B2.text = "SMG"
			A3.text = "Snipers"; B3.text = "DMR"
			A4.text = "LMG"; B4.text = "Others"

		"secn": 
			A1.text = "Pistols"; B1.text = "Machine Pistols"
			A2.text = "Revolvers"; B2.text = "Derringers"
			A3.text = "Launchers"; B3.text = "Mini-Shotguns"
			A4.text = "Bows"; B4.text = "Others"
		"mele": 
			A1.text = "Daggers"; B1.text = "Swords"
			A2.text = "Katanas"; B2.text = "Close-Range"
			A3.text = "Bludgeoning"; B3.text = "Blunt"
			A4.text = "Hybrid"; B4.text = "Others"
		"gren": 
			A1.text = "Fragmentation"; B1.text = "Incendiary"
			A2.text = "Smoke"; B2.text = "Concussion"
			A3.text = "Gas"; B3.text = "Illumination"
			A4.text = "Remote-Controlled"; B4.text = "Others"

	update_subcate()

# weapon-cate but misc buttons
func _on_skin_pressed() -> void:
	pass # Replace with function body.


func _on_attachments_pressed() -> void:
	pass # Replace with function body.


func _on_variants_pressed() -> void:
	pass # Replace with function body.


func _on_weapon_stats_pressed() -> void:
	pass # Replace with function body.


func _on_back_pressed() -> void:
	pass # Replace with function body.

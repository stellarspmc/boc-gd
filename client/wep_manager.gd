class_name WeaponManager extends Node3D
# this is a client side script

@onready var main_camera: Camera3D = %MainCamera
@onready var weapon_root: Node3D = $WeaponRoot

@onready var arm_instance: Node3D = $Arm
@onready var gun_mount: Node3D = $Arm/Right/GunMount
@onready var anim_player: AnimationPlayer = $Arm/AnimationPlayer

@export var equipped_weapon_ids: Array[String] = ["aek"] # todo: change this lol
var current_weapon_index: = 0
var current_weapon: Weapon

var is_aiming: = false

var bob_time: = .0
var current_sway: = Vector3.ZERO
var _arm_base_pos: = Vector3.ZERO

@export var weapon_logic_scene: PackedScene = preload("res://common/weapon/weapon_base.tscn")

func _ready(): 
	equip_weapon_by_index(0)
	var p: = get_parent()
	if p and p.has_method("_is_local_player") and p._is_local_player(): SignalStates.AimInput.connect(func(aim: bool): is_aiming = aim)

func equip_weapon_by_index(index: int):
	if index < 0 or index >= equipped_weapon_ids.size(): return
	
	# cleanup old
	if current_weapon: current_weapon.queue_free()
	for child in gun_mount.get_children(): child.queue_free()
	
	var w_id: = equipped_weapon_ids[index]
	var data: = WeaponDB.get_weapon_data(w_id)
	
	if not data:
		push_error("Weapon ID not found in DB: " + w_id)
		return
		
	current_weapon = weapon_logic_scene.instantiate()
	current_weapon.weapon_id = data.weapon_id
	current_weapon.owner_player = get_parent() 
	weapon_root.add_child(current_weapon)

	if data.model.is_empty():
		push_warning("Missing model path for weapon: %s" % data.weapon_id)
		return

	if not ResourceLoader.exists(data.model):
		push_warning("Model file not found: %s" % data.model)
		return
	
	var loaded_res = ResourceLoader.load(data.model)
	var gun_model: Node3D

	if loaded_res is PackedScene: gun_model = (loaded_res as PackedScene).instantiate()
	elif loaded_res is Node3D: gun_model = (loaded_res as Node3D).duplicate()
	else:
		push_warning("Unsupported model resource type for %s: %s" % [data.weapon_id, str(loaded_res)])
		return
		
	gun_mount.add_child(gun_model)
	gun_model.name = "weapon"
	gun_model.scale = Vector3(data.model_scale, data.model_scale, data.model_scale)

	current_weapon_index = index
	
	if data.anim_idle: anim_player.play(data.anim_idle)

func _process(delta: float):
	global_position = global_position.lerp(main_camera.global_position, 50 * delta)
	global_rotation = main_camera.global_rotation
	
	var target_pos: = current_weapon.weapon_data.aim_position if is_aiming else Vector3(0, -.215, 0)
	var target_rot: = current_weapon.weapon_data.aim_rotation if is_aiming else current_weapon.weapon_data.model_rotation # use degrees!!!!!

	_arm_base_pos = _arm_base_pos.lerp(target_pos, 12.0 * delta)
	arm_instance.rotation_degrees = arm_instance.rotation_degrees.lerp(target_rot, 12 * delta)

	var player: = ClientState.local_player
	var speed: = player.net_velocity.length() as float if player else .0

	var bob_requirement: bool = (speed > .1 and player.net_on_floor)
	bob_time += delta * (speed * .5 if bob_requirement else 1.)

	arm_instance.position = _arm_base_pos + (Vector3(sin(bob_time) * .002, cos(bob_time * 2) * .002, 0) if bob_requirement else Vector3(0, sin(bob_time) * .002, 0))
	#(weapon_root.get_node("Weapon/FireModule/MuzzlePosition") as Marker3D).position = global_position
	#(weapon_root.get_node("Weapon/FireModule/MuzzlePosition") as Marker3D).rotation = global_rotation

# Helper functions to get weapon state
func get_current_mag() -> int: return current_weapon.get_mag() if current_weapon else 0
func get_current_ammo() -> int: return current_weapon.get_reserve() if current_weapon else 0
func get_max_ammo() -> int: return current_weapon.get_max() if current_weapon else 0

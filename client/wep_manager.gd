class_name WeaponManager extends Node3D
# this is a client side script

@onready var main_camera: Camera3D = %MainCamera
@onready var weapon_root: Node3D = $WeaponRoot

@onready var arm_instance: Node3D = $Arm
@onready var gun_mount: Node3D = $Arm/Right/GunMount
@onready var anim_player: AnimationPlayer = $Arm/AnimationPlayer

# Weapon index for switching
# todo: change to server saved database?
@export var equipped_weapon_ids: Array[String] = ["aek"] 
var current_weapon_index: int = 0
var current_weapon: Weapon

var aim_marker: Marker3D = null # only present within the weapon ($StandardAimPosition)
var is_aiming: bool = false

var bob_time: float = 0.0
var current_sway: Vector3 = Vector3.ZERO

@export var weapon_logic_scene: PackedScene = preload("res://common/weapon/weapon_base.tscn")

func _ready(): equip_weapon_by_index(0)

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

	if loaded_res is PackedScene:
		gun_model = (loaded_res as PackedScene).instantiate()
	elif loaded_res is Node3D:
		gun_model = (loaded_res as Node3D).duplicate()
	else:
		push_warning("Unsupported model resource type for %s: %s" % [data.weapon_id, str(loaded_res)])
		return
		
	gun_mount.add_child(gun_model)
	gun_model.name = "weapon"
	gun_model.scale = data.model_scale
	# weird anim issues?

	aim_marker = Marker3D.new()
	aim_marker.name = "DynamicAimMarker"
	gun_mount.add_child(aim_marker)
		
	aim_marker.position = data.aim_position
	aim_marker.rotation_degrees = data.aim_rotation
	
	current_weapon_index = index
	
	if data.anim_idle: anim_player.play(data.anim_idle)

func _process(delta: float):
	global_position = global_position.lerp(main_camera.global_position, 50.0 * delta)
	global_rotation = main_camera.global_rotation
	
	var target_pos: = Vector3(0, -.215, 0)
	if is_aiming and aim_marker: target_pos = aim_marker.position
	arm_instance.position = arm_instance.position.lerp(target_pos, 12.0 * delta)
	
	var speed: = ClientState.local_player.velocity.length()
	if speed > 0.1 and ClientState.local_player.is_on_floor():
		bob_time += delta * speed * 0.5
		arm_instance.position += Vector3(sin(bob_time) * .002, cos(bob_time * 2) * .002, 0)
	else:
		bob_time += delta
		arm_instance.position.y += sin(bob_time) * .002

	(weapon_root.get_node("Weapon/FireModule/MuzzlePosition") as Marker3D).position = global_position
	(weapon_root.get_node("Weapon/FireModule/MuzzlePosition") as Marker3D).rotation = global_rotation

# Helper functions to get weapon state
func get_current_mag() -> int: return current_weapon.get_mag() if current_weapon else 0
func get_current_ammo() -> int: return current_weapon.get_reserve() if current_weapon else 0
func get_max_ammo() -> int: return current_weapon.get_max() if current_weapon else 0

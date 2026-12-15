extends Node3D

var target_fov: float = PlayerSettings.FOV
var is_sprinting: bool = false
var is_aiming: bool = false

@onready var camera_holder: Node3D = $CameraHolder
@onready var main_camera: Camera3D = %MainCamera
@onready var recoil_node: Node3D = $CameraHolder/RecoilNode

var recoil_target: Vector2 = Vector2.ZERO
var recoil_current: Vector2 = Vector2.ZERO
@export var recoil_recovery_speed: float = 15
@export var recoil_snap_speed: float = 20

func _ready():
	var p: = get_parent()
	var is_auth: = p != null and p.has_method("is_multiplayer_authority") and p.is_multiplayer_authority()
	if is_auth:
		SignalStates.PlayerRunning.connect(_on_sprint)
		SignalStates.WeaponRecoil.connect(_on_recoil)
		SignalStates.AimInput.connect(_on_aim)

func _process(delta: float):
	# interpolate camera FOV
	main_camera.fov = lerp(main_camera.fov, target_fov, delta * 10)

	recoil_target = recoil_target.lerp(Vector2.ZERO, recoil_recovery_speed * delta)
	recoil_current = recoil_current.lerp(recoil_target, recoil_snap_speed * delta)

	recoil_node.rotation_degrees.x = recoil_current.x
	recoil_node.rotation_degrees.y = recoil_current.y

func _on_recoil(v: Vector2): recoil_target += v * (.2 if is_aiming else 1.0)
func _on_sprint(sprinting: bool):
	is_sprinting = sprinting
	_update_target_fov()

func _on_aim(aim: bool):
	is_aiming = aim
	_update_target_fov()

func _update_target_fov():
	if is_aiming: target_fov = PlayerSettings.FOV - 15
	elif is_sprinting: target_fov = PlayerSettings.FOV + 10
	else: target_fov = PlayerSettings.FOV

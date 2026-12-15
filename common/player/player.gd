extends CharacterBody3D
# common? not sure

@export var walk_speed: float = 5 # in meters
@export var sprint_speed: float = 12
@export var jump_velocity: float = 6.25
@export var jump_delay_time: float = .2
var speed: float = 0
const GRAVITY: float = -20

var jump_cooldown: float = 0

var inertia_air: float = 7.5
var inertia_ground: float = 10

var is_aiming: bool = false

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera_holder: Node3D = $CameraPivot/CameraHolder
@onready var camera: Camera3D = %MainCamera
@onready var audio_manager: Node3D = $AudioManager
@onready var weapons_manager: Node3D = $WeaponsManager
@onready var player_model: = $PlayerModel

@export var weapon: Node3D
var walk_anim: float = 0
var sprint_anim: float = 0

# Animation blend speeds
const ANIM_BLEND_SPEED: float = 20

# Audio tracking
var was_on_floor: bool = false
var footstep_timer: float = 0
const FOOTSTEP_INTERVAL_WALK: float = .5
const FOOTSTEP_INTERVAL_SPRINT: float = .3

const MAX_HEALTH: float = 100
var current_health: float = 100
var is_alive: bool = true
const HIT_STAGGER: float = 40

func _ready():
	var is_auth: = is_multiplayer_authority()
	if is_auth:
		ClientState.local_player = self
		SignalStates.AimInput.connect(_on_aim)
		player_model.visible = false
		camera.make_current()
		SignalStates.UpdateHUD.emit()
	else:
		player_model.visible = true
		weapons_manager.visible = false
		weapons_manager.set_process(false)
		weapons_manager.set_physics_process(false)
		camera_pivot.process_mode = Node.PROCESS_MODE_DISABLED
		if camera: camera.current = false
		set_process_unhandled_input(false)

var net_aim_yaw: float = 0
var net_aim_pitch: float = 0
var net_position: Vector3 = Vector3.ZERO
var radians_per_count: float = (2 * PI) / (PlayerSettings.CM_360 * PlayerSettings.DPI / 2.54)
func _unhandled_input(event: InputEvent):
	if not is_multiplayer_authority(): return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:

		var rel: Vector2 = event.screen_relative
		if abs(rel.x) > 200 or abs(rel.y) > 200: return
		camera_pivot.rotate_y(-rel.x * radians_per_count)
		camera_holder.rotate_x(-rel.y * radians_per_count)
		camera_holder.rotation.x = clamp(camera_holder.rotation.x, deg_to_rad(-60), deg_to_rad(60))

		net_aim_yaw = camera_pivot.rotation.y
		net_aim_pitch = camera_holder.rotation.x
		SignalStates.PlayerHeadRot.emit(camera.position, camera.quaternion) # only used for player models

func _physics_process(delta: float):
	#if Engine.get_physics_frames() % 60 == 0:
		#print("cam pitch=%f net_pitch=%f yaw=%f" % [camera_holder.rotation.x, net_aim_pitch, net_aim_yaw])

	if not is_multiplayer_authority(): 
		global_position = net_position
		rotation.y = net_aim_yaw
		if player_model: player_model.rotation.x = -net_aim_pitch # todo: change to only head, when correct model exists
		return
	if not is_on_floor(): velocity.y += GRAVITY * delta
	if is_on_floor() and not was_on_floor: if audio_manager: audio_manager.play_footstep(true)
	was_on_floor = is_on_floor()

	# fall damage: todo

	# handle jumping
	if jump_cooldown > 0: jump_cooldown -= delta
	if Input.is_action_just_pressed("jump") and is_on_floor() and jump_cooldown <= 0: 
		velocity.y = jump_velocity
		jump_cooldown = jump_delay_time

	# handle sprinting
	if Input.is_action_pressed("sprint"): handle_sprint()
	else: handle_walk()

	# walking velocity
	var input_dir: = Input.get_vector("left", "right", "forward", "backward")
	var direction: = (camera_pivot.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if is_on_floor():
		if direction:
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
		else:
			velocity.x = lerp(velocity.x, direction.x * speed, delta * inertia_ground)
			velocity.z = lerp(velocity.z, direction.z * speed, delta * inertia_ground)
	else: if direction:
		velocity.x = lerp(velocity.x, direction.x * speed, delta * inertia_air)
		velocity.z = lerp(velocity.z, direction.z * speed, delta * inertia_air)

	_handle_footsteps(delta)
	move_and_slide()
	net_position = global_position

func _handle_footsteps(delta: float):
	if is_on_floor() and velocity.length() > 0.1:
		footstep_timer -= delta
		
		if footstep_timer <= 0.0:
			var interval = FOOTSTEP_INTERVAL_SPRINT if Input.is_action_pressed("sprint") else FOOTSTEP_INTERVAL_WALK
			footstep_timer = interval
			
			if audio_manager: audio_manager.play_footstep(false)
	else: footstep_timer = 0.0

func handle_walk():
	speed = walk_speed
	SignalStates.PlayerRunning.emit(false)

func handle_sprint():
	if is_aiming:
		handle_walk()
		return
	
	speed = sprint_speed
	SignalStates.PlayerRunning.emit(true)

func _on_aim(aim: bool):
	is_aiming = aim
	if aim and Input.is_action_pressed("sprint"): handle_walk()

func get_damage(damage: float, direction: Vector3, type: SignalStates.DamagedType = SignalStates.DamagedType.ENEMY):
	if not multiplayer.is_server(): return
	current_health -= damage
	if current_health <= 0:
		current_health = 0
		is_alive = false
		NetworkManager.notify_to(get_multiplayer_authority(), "dead", [null])
	else: velocity += direction * HIT_STAGGER
	NetworkManager.notify_to(get_multiplayer_authority(), "damaged", [current_health, -damage, type])

func get_eye_position() -> Vector3: return net_position + Vector3(0, 1.7, 0)
func get_aim_direction() -> Vector3: return -Basis.from_euler(Vector3(net_aim_pitch, net_aim_yaw, 0)).z.normalized()

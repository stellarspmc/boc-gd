extends CharacterBody3D
# server for host, client for peers

@export var owner_peer_id: = 0
@export var walk_speed: = 5. # in meters
@export var sprint_speed: = 12.
@export var jump_velocity: = 6.25
@export var jump_delay_time: = .2
var speed: = .0
const GRAVITY: = -20.

var jump_cooldown: = .0

var inertia_air: = 7.5
var inertia_ground: = 10.

var is_aiming: = false

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera_holder: Node3D = $CameraPivot/CameraHolder
@onready var camera: Camera3D = %MainCamera
@onready var audio_manager: Node3D = $AudioManager
@onready var weapons_manager: Node3D = $WeaponsManager
@onready var player_model: = $PlayerModel

@export var weapon: Node3D
var walk_anim: = .0
var sprint_anim: = .0

# anim blend speeds
const ANIM_BLEND_SPEED: = 20.

# audio tracking
var was_on_floor: = false
var footstep_timer: = .0
const FOOTSTEP_INTERVAL_WALK: = .5
const FOOTSTEP_INTERVAL_SPRINT: = .3

const MAX_HEALTH: = 100.
var current_health: = 100.
var is_alive: = true
const HIT_STAGGER: = 40.

# remotes
var _remote_input_dir: = Vector2.ZERO
var _remote_jump: = false
var _remote_sprint: = false
var _remote_aim_yaw: = .0
var _remote_aim_pitch: = .0

var net_aim_yaw: = .0
var net_aim_pitch: = .0
var net_position: = Vector3.ZERO
var net_velocity: = Vector3.ZERO
var net_on_floor: = false

func _is_local_player() -> bool: return owner_peer_id == multiplayer.get_unique_id()

func _ready():
	if _is_local_player():
		ClientState.local_player = self
		SignalStates.AimInput.connect(_on_aim)
		player_model.visible = false
		camera.make_current()
		SignalStates.UpdateHUD.emit()
	else:
		player_model.visible = true
		weapons_manager.visible = true
		var arm: = weapons_manager.get_node_or_null("Arm")
		if arm: # only keeping the weapon
			var l: = arm.get_node_or_null("Left")
			var r: = arm.get_node_or_null("Right")
			if l is MeshInstance3D: l.transparency = 1
			if r is MeshInstance3D: r.transparency = 1
		weapons_manager.position = Vector3(0.2, 1.2, -0.2)
		weapons_manager.set_process(false)
		weapons_manager.set_physics_process(false)
		camera_pivot.process_mode = Node.PROCESS_MODE_DISABLED
		if camera: camera.current = false
		set_process_unhandled_input(false)

var radians_per_count: float = (2 * PI) / (PlayerSettings.CM_360 * PlayerSettings.DPI / 2.54)
func _unhandled_input(event: InputEvent):
	if not _is_local_player(): return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var rel: Vector2 = event.screen_relative
		if abs(rel.x) > 200 or abs(rel.y) > 200: return
		camera_pivot.rotate_y(-rel.x * radians_per_count)
		camera_holder.rotate_x(-rel.y * radians_per_count)
		camera_holder.rotation.x = clamp(camera_holder.rotation.x, deg_to_rad(-60), deg_to_rad(60))

		#net_aim_yaw = camera_pivot.rotation.y
		#net_aim_pitch = camera_holder.rotation.x
		SignalStates.PlayerHeadRot.emit(camera.position, camera.quaternion) # only used for player models

func _physics_process(delta: float):
	if multiplayer.is_server():
		var input_dir: = Vector2.ZERO
		var jump_pressed: = false
		var sprint_held: = false

		if _is_local_player():
			# Host player: read Input directly
			input_dir = Input.get_vector("left", "right", "forward", "backward")
			jump_pressed = Input.is_action_just_pressed("jump")
			sprint_held = Input.is_action_pressed("sprint")
			net_aim_yaw = camera_pivot.rotation.y
			net_aim_pitch = camera_holder.rotation.x
		else:
			# Remote client: use RPC-received input
			input_dir = _remote_input_dir
			jump_pressed = _remote_jump
			sprint_held = _remote_sprint
			_remote_jump = false
			net_aim_yaw = _remote_aim_yaw
			net_aim_pitch = _remote_aim_pitch

		if not is_on_floor(): velocity.y += GRAVITY * delta
		if is_on_floor() and not was_on_floor and audio_manager:
			audio_manager.play_footstep(true)
		was_on_floor = is_on_floor()

		if jump_cooldown > 0: jump_cooldown -= delta
		if jump_pressed and is_on_floor() and jump_cooldown <= 0:
			velocity.y = jump_velocity
			jump_cooldown = jump_delay_time

		var cur_speed: = sprint_speed if (sprint_held and not is_aiming) else walk_speed

		# Direction relative to synced aim yaw (camera_pivot on server doesn't rotate)
		var yaw_basis: = Basis(Vector3.UP, net_aim_yaw)
		var direction: = (yaw_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

		if is_on_floor():
			if direction:
				velocity.x = direction.x * cur_speed
				velocity.z = direction.z * cur_speed
			else:
				velocity.x = lerp(velocity.x, .0, delta * inertia_ground)
				velocity.z = lerp(velocity.z, .0, delta * inertia_ground)
		else:
			if direction:
				velocity.x = lerp(velocity.x, direction.x * cur_speed, delta * inertia_air)
				velocity.z = lerp(velocity.z, direction.z * cur_speed, delta * inertia_air)

		move_and_slide()
		net_position = global_position
		net_velocity = velocity
		net_on_floor = is_on_floor()
		return

	if _is_local_player():
		var input_dir: = Input.get_vector("left", "right", "forward", "backward")
		var jump: = Input.is_action_just_pressed("jump")
		var sprint: = Input.is_action_pressed("sprint")
		NetworkManager.request_unreliable("player_input", [
			input_dir, jump, sprint,
			camera_pivot.rotation.y,
			camera_holder.rotation.x
		])

	var t: = 1 - exp(-25 * delta)
	global_position = global_position.lerp(net_position, t)
	if not _is_local_player():
		rotation.y = lerp_angle(rotation.y, net_aim_yaw, t)
		if player_model: player_model.rotation.x = -net_aim_pitch

#func _physics_process(delta: float):
#	#if Engine.get_physics_frames() % 60 == 0:
#		#print("cam pitch=%f net_pitch=%f yaw=%f" % [camera_holder.rotation.x, net_aim_pitch, net_aim_yaw])
#
#	if not _is_local_player(): 
#		global_position = net_position
#		rotation.y = net_aim_yaw
#		if player_model: player_model.rotation.x = -net_aim_pitch # todo: change to only head, when correct model exists
#		return
#	if not is_on_floor(): velocity.y += GRAVITY * delta
#	if is_on_floor() and not was_on_floor: if audio_manager: audio_manager.play_footstep(true)
#	was_on_floor = is_on_floor()
#
#	# fall damage: todo
#
#	# handle jumping
#	if jump_cooldown > 0: jump_cooldown -= delta
#	if Input.is_action_just_pressed("jump") and is_on_floor() and jump_cooldown <= 0: 
#		velocity.y = jump_velocity
#		jump_cooldown = jump_delay_time
#
#	# handle sprinting
#	if Input.is_action_pressed("sprint"): handle_sprint()
#	else: handle_walk()
#
#	# walking velocity
#	var input_dir: = Input.get_vector("left", "right", "forward", "backward")
#	var direction: = (camera_pivot.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
#	
#	if is_on_floor():
#		if direction:
#			velocity.x = direction.x * speed
#			velocity.z = direction.z * speed
#		else:
#			velocity.x = lerp(velocity.x, direction.x * speed, delta * inertia_ground)
#			velocity.z = lerp(velocity.z, direction.z * speed, delta * inertia_ground)
#	else: if direction:
#		velocity.x = lerp(velocity.x, direction.x * speed, delta * inertia_air)
#		velocity.z = lerp(velocity.z, direction.z * speed, delta * inertia_air)
#
#	_handle_footsteps(delta)
#	move_and_slide()
#	net_position = global_position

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
		NetworkManager.notify_to(owner_peer_id, "dead", [null])
	else: velocity += direction * HIT_STAGGER
	NetworkManager.notify_to(owner_peer_id, "damaged", [current_health, -damage, type])

func get_eye_position() -> Vector3: return net_position + Vector3(0, 1.7, 0)
func get_aim_direction() -> Vector3: return -Basis.from_euler(Vector3(net_aim_pitch, net_aim_yaw, 0)).z.normalized()

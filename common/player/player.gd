extends CharacterBody3D
# server for host, client for peers

@export var owner_peer_id: = 0

const WALK_SPEED: = 5. # in meters
const SPRINT_SPEED: = 12.
const JUMP_VELOCITY: = 6.25
const JUMP_DELAY_TIME: = .2
const GRAVITY: = -20.
const MAX_HEALTH: = 100.
const HIT_STAGGER: = 40.
const FOOTSTEP_INTERVAL_WALK: = .5
const FOOTSTEP_INTERVAL_SPRINT: = .3
#const ANIM_BLEND_SPEED: = 20.

var speed: = .0
var jump_cooldown: = .0
var inertia_air: = 7.5
var inertia_ground: = 10.

var is_aiming: = false
var deployed: = false

var was_on_floor: = false
var footstep_timer: = .0
var _was_sprinting: = false

var current_health: = MAX_HEALTH
var is_alive: = true

# remote input
var _remote_input_dir: = Vector2.ZERO
var _remote_jump: = false
var _remote_sprint: = false
var _remote_aim_yaw: = .0
var _remote_aim_pitch: = .0

# replicated state
var net_aim_yaw: = .0
var net_aim_pitch: = .0
var net_position: = Vector3.ZERO
var net_velocity: = Vector3.ZERO
var net_on_floor: = false

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera_holder: Node3D = $CameraPivot/CameraHolder
@onready var camera: Camera3D = %MainCamera
@onready var audio_manager: Node3D = $AudioManager
@onready var weapons_manager: Node3D = $WeaponsManager
@onready var player_model: = $PlayerModel

var radians_per_count: float = (2.0 * PI) / (PlayerSettings.CM_360 * PlayerSettings.DPI / 2.54)

func _is_local_player() -> bool: return owner_peer_id == multiplayer.get_unique_id()

func _ready():
	if _is_local_player():
		ClientState.local_player = self
		SignalStates.AimInput.connect(_on_aim)
		player_model.visible = false

		if deployed: camera.make_current()
		SignalStates.UpdateHUD.emit()
	else:
		player_model.visible = true
		_setup_remote_visual()

func _setup_remote_visual():
	weapons_manager.visible = true
	var arm: = weapons_manager.get_node_or_null("Arm")
	if arm:
		var l: = arm.get_node_or_null("Left")
		var r: = arm.get_node_or_null("Right")
		if l is MeshInstance3D: l.transparency = 1
		if r is MeshInstance3D: r.transparency = 1

	weapons_manager.position = Vector3(.2, 1.2, -.2)
	weapons_manager.set_process(false)
	weapons_manager.set_physics_process(false)

	camera_pivot.process_mode = Node.PROCESS_MODE_DISABLED

	if camera: camera.current = false # for deploy screen
	set_process_unhandled_input(false)

func _unhandled_input(event: InputEvent):
	if not _is_local_player(): return
	if not deployed: return
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED: return

	if event is InputEventMouseMotion:
		var rel: Vector2 = event.screen_relative
		if abs(rel.x) > 200 or abs(rel.y) > 200: return
		camera_pivot.rotate_y(-rel.x * radians_per_count)
		camera_holder.rotate_x(-rel.y * radians_per_count)
		camera_holder.rotation.x = clamp(camera_holder.rotation.x, deg_to_rad(-60), deg_to_rad(60))
		SignalStates.PlayerHeadRot.emit(camera.position, camera.quaternion) # only used for player models

func _physics_process(delta: float):
	if multiplayer.is_server(): _server_physics(delta)
	else: _client_physics(delta)

func _server_physics(delta: float):
	if not deployed: return

	var input_dir: = Vector2.ZERO
	var jump_pressed: = false
	var sprint_held: = false

	if _is_local_player(): # host / server
		input_dir = Input.get_vector("left", "right", "forward", "backward")
		jump_pressed = Input.is_action_just_pressed("jump")
		sprint_held = Input.is_action_pressed("sprint")
		net_aim_yaw = camera_pivot.rotation.y
		net_aim_pitch = camera_holder.rotation.x
	else: # client
		input_dir = _remote_input_dir
		jump_pressed = _remote_jump
		sprint_held = _remote_sprint
		_remote_jump = false
		net_aim_yaw = _remote_aim_yaw
		net_aim_pitch = _remote_aim_pitch

	_update_sprint_state(sprint_held and not is_aiming)

	if not is_on_floor(): velocity.y += GRAVITY * delta
	else: if not was_on_floor and audio_manager: audio_manager.play_footstep(true)

	was_on_floor = is_on_floor()

	if jump_cooldown > .0: jump_cooldown -= delta

	if jump_pressed and is_on_floor() and jump_cooldown <= .0:
		velocity.y = JUMP_VELOCITY
		jump_cooldown = JUMP_DELAY_TIME

	var cur_speed: = SPRINT_SPEED if (sprint_held and not is_aiming) else WALK_SPEED
	speed = cur_speed

	# move relative to aim yaw (camera_pivot on server does not rotate)
	var yaw_basis: = Basis(Vector3.UP, net_aim_yaw)
	var direction: = (yaw_basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if is_on_floor():
		velocity.x = lerp(velocity.x, .0, delta * inertia_ground) if direction == Vector3.ZERO else direction.x * cur_speed
		velocity.z = lerp(velocity.z, .0, delta * inertia_ground) if direction == Vector3.ZERO else direction.z * cur_speed
	else: if direction != Vector3.ZERO:
		velocity.x = lerp(velocity.x, direction.x * cur_speed, delta * inertia_air)
		velocity.z = lerp(velocity.z, direction.z * cur_speed, delta * inertia_air)

	_handle_footsteps(delta, sprint_held)
	move_and_slide()

	if global_position.y < -30: pass # you are dead

	net_position = global_position
	net_velocity = velocity
	net_on_floor = is_on_floor()

func _client_physics(delta: float):
	if _is_local_player():
		if deployed:
			var input_dir: = Input.get_vector("left", "right", "forward", "backward")
			var jump: = Input.is_action_just_pressed("jump")
			var sprint: = Input.is_action_pressed("sprint")

			_update_sprint_state(sprint and not is_aiming)
			NetworkManager.request_unreliable("player_input", [
				input_dir,
				jump,
				sprint,
				camera_pivot.rotation.y,
				camera_holder.rotation.x
			])
		else: _update_sprint_state(false)

	# snap on respawn/teleport, otherwise interpolate
	var dist_sq: = global_position.distance_squared_to(net_position)
	global_position = net_position if dist_sq > 9 else global_position.lerp(net_position, 1 - exp(-25 * delta)) # > 3 meters

	if not _is_local_player():
		rotation.y = lerp_angle(rotation.y, net_aim_yaw, 1 - exp(-25 * delta))
		if player_model: player_model.rotation.x = -net_aim_pitch

func _update_sprint_state(sprinting: bool):
	if _was_sprinting == sprinting: return
	_was_sprinting = sprinting
	SignalStates.PlayerRunning.emit(sprinting)

func _handle_footsteps(delta: float, sprinting: bool):
	if is_on_floor() and velocity.length() > .1:
		footstep_timer -= delta

		if footstep_timer <= .0:
			var interval: = FOOTSTEP_INTERVAL_SPRINT if sprinting else FOOTSTEP_INTERVAL_WALK
			footstep_timer = interval

			if audio_manager: audio_manager.play_footstep(false)
	else: footstep_timer = .0

func _on_aim(aim: bool): is_aiming = aim
func get_damage(damage: float, direction: Vector3, type: SignalStates.DamagedType = SignalStates.DamagedType.ENEMY):
	if not multiplayer.is_server(): return
	current_health -= damage
	if current_health <= 0:
		var pos: = Vector3(owner_peer_id % 32, -15, 0)
		current_health = 0
		is_alive = false
		position = pos
		net_position = pos
		NetworkManager.notify_to(owner_peer_id, "dead")
	else: velocity += direction * HIT_STAGGER
	NetworkManager.notify_to(owner_peer_id, "damaged", [current_health, -damage, type])

func get_eye_position() -> Vector3: return net_position + Vector3(0, 1.7, 0)
func get_aim_direction() -> Vector3: return -Basis.from_euler(Vector3(net_aim_pitch, net_aim_yaw, 0)).z.normalized()

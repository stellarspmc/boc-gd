extends Control

# Dynamic crosshair elements
@onready var crosshair_top: ColorRect = $CrosshairTop
@onready var crosshair_bottom: ColorRect = $CrosshairBottom
@onready var crosshair_left: ColorRect = $CrosshairLeft
@onready var crosshair_right: ColorRect = $CrosshairRight
@onready var crosshair_center: ColorRect = $CrosshairCenter

# Crosshair settings
const LINE_WIDTH: = 3.
const LINE_LENGTH: = 10.
const CENTER_DOT_SIZE: = 2.

# spread settings
const SPREAD_SMOOTHING = 10. # visual catch-up speed
const FIRE_SPREAD_STEP = 5.5 # added per shot (px)
const FIRE_RECOVERY_PER_SEC = 14. # decay when not firing (px/sec)
const MOVEMENT_INFLUENCE = .35 # walking/sprint base fraction of max-min
const SPRINT_EXTRA_INFLUENCE = .25 # extra when near sprint speed
const AIR_INFLUENCE = .5 # extra when airborne

var MIN_SPREAD: = 20.
var MAX_SPREAD: = 45.

var current_spread: = MIN_SPREAD
var fire_spread: = .0
var target_spread: = MIN_SPREAD
var is_aiming: = false

var weapons_manager: WeaponManager = null

func _ready():
	SignalStates.AimInput.connect(_on_aim)
	SignalStates.WeaponRecoil.connect(_on_fire)

	if ClientState.local_player: weapons_manager = ClientState.local_player.get_node_or_null("WeaponsManager")
	_refresh_weapon_spread()
	current_spread = MIN_SPREAD
	target_spread = MIN_SPREAD
	_update_crosshair_positions()

func _refresh_weapon_spread():
	if weapons_manager and weapons_manager.current_weapon and weapons_manager.current_weapon.weapon_data:
		var data: WeaponData = weapons_manager.current_weapon.weapon_data
		MIN_SPREAD = data.spread.x
		MAX_SPREAD = data.spread.y
	else:
		MIN_SPREAD = 10
		MAX_SPREAD = 20

func _process(delta: float):
	_refresh_weapon_spread() # handles weapon switching
	_update_target_spread(delta)

	current_spread = lerp(current_spread, target_spread, 1 - exp(-SPREAD_SMOOTHING * delta))

	_update_crosshair_positions()

func _update_target_spread(delta: float):
	# fire spread decays over time
	fire_spread = move_toward(fire_spread, 0, 1 - exp(-FIRE_RECOVERY_PER_SEC * delta))

	# movement contribution (recomputed every frame)
	var movement_factor: float = 0
	if ClientState.local_player and not is_aiming:
		var player = ClientState.local_player
		var vel: Vector3 = player.net_velocity
		var horiz: = Vector2(vel.x, vel.z).length()
		var sprint_speed: float = player.sprint_speed if player.get("sprint_speed") else 12
		var ratio: float = clamp(horiz / sprint_speed, 0, 1)

		if not player.is_on_floor(): movement_factor = MOVEMENT_INFLUENCE + AIR_INFLUENCE
		elif ratio > 0.6: movement_factor = MOVEMENT_INFLUENCE + SPRINT_EXTRA_INFLUENCE * ratio
		else: movement_factor = MOVEMENT_INFLUENCE * (ratio / .6)

	var movement_spread: float = lerp(MIN_SPREAD, MAX_SPREAD, clamp(movement_factor, 0, 1))

	# combine and clamp
	target_spread = clamp(movement_spread + fire_spread, MIN_SPREAD, MAX_SPREAD)

func _on_fire(_vec:):
	if is_aiming: return
	fire_spread = min(fire_spread + FIRE_SPREAD_STEP, MAX_SPREAD - MIN_SPREAD)

func _on_aim(aim:):
	is_aiming = aim
	crosshair_top.visible = not aim
	crosshair_bottom.visible = not aim
	crosshair_left.visible = not aim
	crosshair_right.visible = not aim
	crosshair_center.visible = not aim

func _update_crosshair_positions():
	var center_x: = size.x / 2
	var center_y: = size.y / 2
	
	crosshair_top.position = Vector2(center_x - LINE_WIDTH / 2, center_y - current_spread - LINE_LENGTH)
	crosshair_top.size = Vector2(LINE_WIDTH, LINE_LENGTH)
	
	crosshair_bottom.position = Vector2(center_x - LINE_WIDTH / 2, center_y + current_spread)
	crosshair_bottom.size = Vector2(LINE_WIDTH, LINE_LENGTH)
	
	crosshair_left.position = Vector2(center_x - current_spread - LINE_LENGTH, center_y - LINE_WIDTH / 2)
	crosshair_left.size = Vector2(LINE_LENGTH, LINE_WIDTH)
	
	crosshair_right.position = Vector2(center_x + current_spread, center_y - LINE_WIDTH / 2)
	crosshair_right.size = Vector2(LINE_LENGTH, LINE_WIDTH)
	
	crosshair_center.position = Vector2(center_x - CENTER_DOT_SIZE / 2, center_y - CENTER_DOT_SIZE / 2)
	crosshair_center.size = Vector2(CENTER_DOT_SIZE, CENTER_DOT_SIZE)

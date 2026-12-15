extends Control

# Dynamic crosshair elements
@onready var crosshair_top: ColorRect = $CrosshairTop
@onready var crosshair_bottom: ColorRect = $CrosshairBottom
@onready var crosshair_left: ColorRect = $CrosshairLeft
@onready var crosshair_right: ColorRect = $CrosshairRight
@onready var crosshair_center: ColorRect = $CrosshairCenter

# Crosshair settings
const LINE_WIDTH: float = 3
const LINE_LENGTH: float = 10
const CENTER_DOT_SIZE: float = 2

# spread settings
@export var spread_smoothing: float = 10 # visual catch-up speed
@export var fire_spread_step: float = 5.5 # added per shot (px)
@export var fire_recovery_per_sec: float = 14 # decay when not firing (px/sec)
@export var movement_influence: float = .35 # walking/sprint base fraction of max-min
@export var sprint_extra_influence: float = .25 # extra when near sprint speed
@export var air_influence: float = .5 # extra when airborne

var MIN_SPREAD: float = 20
var MAX_SPREAD: float = 45

var current_spread: float = MIN_SPREAD
var fire_spread: float = 0
var target_spread: float = MIN_SPREAD
var is_aiming: bool = false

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

	# frame-rate independent
	var t: float = 1 - exp(-spread_smoothing * delta)
	current_spread = lerp(current_spread, target_spread, t)

	_update_crosshair_positions()

func _update_target_spread(delta: float):
	# fire spread decays over time
	fire_spread = move_toward(fire_spread, 0, fire_recovery_per_sec * delta)

	# movement contribution (recomputed every frame)
	var movement_factor: float = 0
	if ClientState.local_player and not is_aiming:
		var player = ClientState.local_player
		var vel: Vector3 = player.velocity
		var horiz: float = Vector2(vel.x, vel.z).length()
		var sprint_speed: float = player.sprint_speed if player.get("sprint_speed") else 12
		var ratio: float = clamp(horiz / sprint_speed, 0, 1)

		if not player.is_on_floor(): movement_factor = movement_influence + air_influence
		elif ratio > 0.6: movement_factor = movement_influence + sprint_extra_influence * ratio
		else: movement_factor = movement_influence * (ratio / .6)

	var movement_spread: float = lerp(MIN_SPREAD, MAX_SPREAD, clamp(movement_factor, 0, 1))

	# combine and clamp
	target_spread = clamp(movement_spread + fire_spread, MIN_SPREAD, MAX_SPREAD)

func _on_fire(_vec: Vector2):
	if is_aiming: return
	fire_spread = min(fire_spread + fire_spread_step, MAX_SPREAD - MIN_SPREAD)

func _on_aim(aim: bool):
	is_aiming = aim
	crosshair_top.visible = not aim
	crosshair_bottom.visible = not aim
	crosshair_left.visible = not aim
	crosshair_right.visible = not aim
	crosshair_center.visible = not aim

func _update_crosshair_positions():
	var center_x = size.x / 2.0
	var center_y = size.y / 2.0
	
	crosshair_top.position = Vector2(center_x - LINE_WIDTH / 2.0, center_y - current_spread - LINE_LENGTH)
	crosshair_top.size = Vector2(LINE_WIDTH, LINE_LENGTH)
	
	crosshair_bottom.position = Vector2(center_x - LINE_WIDTH / 2.0, center_y + current_spread)
	crosshair_bottom.size = Vector2(LINE_WIDTH, LINE_LENGTH)
	
	crosshair_left.position = Vector2(center_x - current_spread - LINE_LENGTH, center_y - LINE_WIDTH / 2.0)
	crosshair_left.size = Vector2(LINE_LENGTH, LINE_WIDTH)
	
	crosshair_right.position = Vector2(center_x + current_spread, center_y - LINE_WIDTH / 2.0)
	crosshair_right.size = Vector2(LINE_LENGTH, LINE_WIDTH)
	
	crosshair_center.position = Vector2(center_x - CENTER_DOT_SIZE / 2.0, center_y - CENTER_DOT_SIZE / 2.0)
	crosshair_center.size = Vector2(CENTER_DOT_SIZE, CENTER_DOT_SIZE)

class_name WeaponData extends Resource

@export var rank: int = 1
@export var name: String = ""
@export var weapon_id: String = ""
@export var description: String = ""
@export var weight: float

@export var ads_time: float
@export var muzzle_velocity: float

@export var ammo_type: BulletType = BulletType._556x45
@export var mag_size: int = 30
@export var reserve_ammo: int = 120
@export var reload_time: float
@export var jam_time: float
@export var chamber: bool = true

@export var rpm_fm: Dictionary = { A = 900, S = 900 } # no need to define as float, done in code
@export var burst_rounds: int = 1 # 1 = semi/auto depending on other logic
@export var pellet_count: int = 1 # >1 for shotguns
@export var is_bolted: bool = false

@export var base_damage: Vector2
@export var damage_falloff: Vector2
@export var head_multiplier: float = 1.1
@export var limb_multiplier: float = 0.95

@export var spread: Vector2 = Vector2(45, 165)
@export var recoil: Dictionary = {
	Yaw = Vector2(-2.2, 3.2),
	Tilt = Vector2(-1.8, 2.2)
}


@export var model: PackedScene
@export var anim_idle: String = "anim/rifle_idle" # requires key / anim? not sure
@export var anim_reload: String
@export var anim_sprint: String
@export var anim_jammed: String
@export var anim_inspect: String

@export var model_scale: Vector3 = Vector3(.12, .12, .12)
@export var aim_position: Vector3 = Vector3(0, 0, 0)
@export var aim_rotation: Vector3 = Vector3(0, 0, 0)

@export var weapon_source: String # credits

enum FireMode { A, S, B, C }
enum BulletType { # ammo that are the same diameter are grouped, todo: incompatible ammo -> less damage?
	_556x45, _556x39, _223REM,
	_762x51, _762x39, _308W, _30_06S, _300BLK, _300L, # technically all lie within .308 - .309 (plz dont put .300 into 7.62x51)
	_50BMG, _1270x55, # take this as a grain of salt, .50 is 12.7mm so it technically fits, tho .50 is 12.7x99 (so no fit, but game)
	_900x19, _900x39, _900x18, _900x25,
	_338L, # .338-339
	_408CT, # .408
	_650x50, # .261
	_32ACP, # .312, i will haunt you if you put .303 here
	_792x57, # .319
	_473x33, # caseless	
	_570x28, # p90 ammo
	_2000x42, _2000x110, # .78
	_762x54R, _303B, # 7.62x54 is .31 while .303 is .312 (despite 7.62 being .308)
	_12G, _20G, _410B, # shotgun ammunition
	_69NW, SHELL, # custom ammunition
}

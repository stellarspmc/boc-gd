extends Node3D

@onready var ray_cast: RayCast3D = $RayCast3D

@onready var mesh: Node3D = $mesh # just placebo, will switch
@onready var decal: Node3D = $decal
@onready var sparks: GPUParticles3D = $ElectricSparks_1

var wep_id: String
var weapon: WeaponData
var speed: float # in meters / second!
var shooter: Node3D = null

var bullet_hit: bool = false

func _ready():
	decal.visible = false
	if shooter: ray_cast.add_exception(shooter)
	if wep_id: 
		weapon = WeaponDB.get_weapon_data(wep_id)
		speed = weapon.muzzle_velocity

func _physics_process(delta: float):
	if bullet_hit: return
	
	ray_cast.target_position = Vector3(0, 0, -(speed * delta))
	ray_cast.force_raycast_update()
	
	if ray_cast.is_colliding(): bullet_impact()
	else: position += global_transform.basis * Vector3(0, 0, -speed) * delta

# since this is a server-side script, any damage reduction SHOULD be done here
func bullet_impact():
	var collider = ray_cast.get_collider()
	# todo: any wallbang / ricochet

	bullet_hit = true
	var distance: float = global_position.distance_to(ray_cast.get_collision_point())
	var damage: float = weapon.base_damage.x

	if distance > weapon.damage_falloff.x:
		var falloff_ratio = clamp((distance - weapon.damage_falloff.x) / (weapon.damage_falloff.y - weapon.damage_falloff.x), 0, 1)
		damage = lerp(weapon.base_damage.y, weapon.base_damage.x, falloff_ratio)
	if collider and collider.has_method("get_damage"): collider.get_damage(damage, global_transform.basis.z)

	if OS.is_debug_build(): print("collider: %s" % collider)
	if OS.is_debug_build(): print("distance: %d" % distance)
	if OS.is_debug_build(): print("damage: %d" % damage)
	
	mesh.visible = false
	decal.visible = true
	sparks.emitting = true

	await get_tree().create_timer(5).timeout
	queue_free()

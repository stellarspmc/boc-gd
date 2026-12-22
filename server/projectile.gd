extends Node3D

@onready var ray_cast: RayCast3D = $RayCast3D

@onready var mesh: Node3D = $mesh # just placebo, will switch
@onready var decal: Node3D = $decal
@onready var sparks: GPUParticles3D = $ElectricSparks_1

var wep_id: String
var spawn_origin: Vector3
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

func _physics_process(delta: float) -> void:
	if bullet_hit: return

	var step: = speed * delta
	var prev_pos: = global_position
	var dir: = -global_transform.basis.z

	ray_cast.global_position = prev_pos
	ray_cast.target_position = to_local(prev_pos + dir * step)
	ray_cast.force_raycast_update()

	if ray_cast.is_colliding():
		var hit: = ray_cast.get_collision_point()
		global_position = hit
		bullet_impact()
	else: global_position = prev_pos + dir * step

# since this is a server-side script, any damage reduction SHOULD be done here
func bullet_impact():
	var collider = ray_cast.get_collider()
	var hit_point: = ray_cast.get_collision_point()
	global_position = hit_point # just in case
	# todo: any wallbang / ricochet

	bullet_hit = true
	var distance: = spawn_origin.distance_to(hit_point)
	var damage: = weapon.base_damage.x

	if distance > weapon.damage_falloff.x:
		var falloff_ratio = clamp((distance - weapon.damage_falloff.x) / (weapon.damage_falloff.y - weapon.damage_falloff.x), 0, 1)
		damage = lerp(weapon.base_damage.x, weapon.base_damage.y, falloff_ratio)
	if collider and collider.has_method("get_damage"): collider.get_damage(damage, global_transform.basis.z)

	if OS.is_debug_build(): print("collider: %s" % collider)
	if OS.is_debug_build(): print("distance: %d" % distance)
	if OS.is_debug_build(): print("damage: %2.1f" % damage)
	
	mesh.visible = false
	decal.visible = true
	sparks.emitting = true
	_orient_decal_to_normal(decal, hit_point, ray_cast.get_collision_normal()) # todo: fix!!!!!
	decal.reparent(get_tree().current_scene, true) # bullet holes can stay, todo: should they?
	await get_tree().create_timer(5).timeout
	queue_free()

func _orient_decal_to_normal(node: Node3D, point: Vector3, normal: Vector3) -> void:
	var n: = normal.normalized()
	var ref: = Vector3.UP if abs(n.dot(Vector3.UP)) < .99 else Vector3.FORWARD
	var right: = ref.cross(n).normalized()
	var fwd: = n.cross(right).normalized()

	# Decal projects along local -Y, so put local +Y along the normal,
	# and offset slightly outward to avoid Z-fighting / clipping.
	node.global_transform = Transform3D(Basis(right, n, fwd),point + n * .005)
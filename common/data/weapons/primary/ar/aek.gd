extends WeaponData

func _init():
	rank = 98
	name = "AEK-971"
	weapon_id = "aek" # dont be lazy
	description = "The AEK-971 is a select-fire assault rifle, chambered for the 5.45×39mm round..."
	weight = 3.3
	
	ads_time = .1
	muzzle_velocity = 812
	
	ammo_type = BulletType._556x39
	reload_time = 2.1
	jam_time = .7
	
	base_damage = Vector2(29, 17)
	damage_falloff = Vector2(60, 110)

	recoil = {
		Yaw = Vector2(3.2, 3.6),
		Tilt = Vector2(-2, 2)
	}
	
	model = preload("res://common/data/weapons/primary/ar/aek.glb")
	weapon_source = ""

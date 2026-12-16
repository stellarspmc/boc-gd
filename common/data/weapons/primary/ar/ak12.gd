extends WeaponData

func _init():
	rank = 1
	name = "AK-12"
	weapon_id = "ak12" # dont be lazy
	description = "The AEK-971 is a select-fire assault rifle, chambered for the 5.45×39mm round..."
	weight = 3.3
	
	ads_time = .1
	muzzle_velocity = 812
	
	ammo_type = BulletType._556x39
	reload_time = 2.1
	jam_time = .7

	rpm_fm = { A = 600, S = 600, B = 1000 } 
	burst_rounds = 3
	
	base_damage = Vector2(34, 19)
	damage_falloff = Vector2(50, 95)

	recoil = {
		Yaw = Vector2(3.2, 3.6),
		Tilt = Vector2(-2, 2)
	}
	
	model = preload("res://common/data/weapons/primary/ar/aek.glb")
	weapon_source = ""

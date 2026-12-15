class_name Utils extends Node

static func get_xp_required(lvl: int) -> int: # please give this level (im lvl 3 -> get_xp_required(3) xp to level 4)
		@warning_ignore("NARROWING_CONVERSION")
		return (lvl * 1000) ** 1.1
class_name Utils extends Node

static func get_xp_required(lvl: int) -> int: # please give this level (im lvl 3 -> get_xp_required(3) xp to level 4)
		@warning_ignore("NARROWING_CONVERSION")
		return (lvl * 1000) ** 1.1

static func format_number(number: int) -> String:
	var num_str: String = str(abs(number))
	var result: String = ""
	var count: int = 0

	for i in range(num_str.length() - 1, -1, -1):
		result = num_str[i] + result
		count += 1
		if count % 3 == 0 and i != 0:
			result = "," + result

	if number < 0:
		result = "-" + result

	return result
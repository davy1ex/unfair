extends StaticBody3D

@export var dice_path: NodePath = NodePath("../Dice")


func get_interaction_prompt() -> String:
	return "E — Бросить кубик"


func interact() -> String:
	var dice := get_node_or_null(dice_path)
	if dice == null or not dice.has_method("roll_normally"):
		return ""
	if not bool(dice.call("roll_normally")):
		return "Бросок уже идёт"
	return "Бросок начался"

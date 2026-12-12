extends Node

const TYPE_ID: String = "die_face_equals"

@export_node_path("RigidBody3D") var die_path: NodePath
@export_range(1, 6, 1) var expected_face: int = 6


func is_satisfied() -> bool:
	var die := get_node_or_null(die_path)
	return die != null and int(die.get("result")) == expected_face

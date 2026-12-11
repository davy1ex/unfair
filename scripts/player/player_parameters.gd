class_name PlayerParameters
extends Resource

@export_range(0.0, 20.0, 0.1, "or_greater") var move_speed: float = 5.2
@export_range(0.0, 10.0, 0.1, "or_greater") var jump_velocity: float = 5.4
@export_range(0.0, 30.0, 0.1, "or_greater") var gravity: float = 12.0
@export_range(0.0001, 0.01, 0.0001, "or_greater") var mouse_sensitivity: float = 0.0025
@export_range(-89.0, -15.0, 1.0) var min_pitch_degrees: float = -85.0
@export_range(15.0, 89.0, 1.0) var max_pitch_degrees: float = 85.0

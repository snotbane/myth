@icon("res://addons/myth/Boid/MultiBoid.svg")
@tool
class_name MultiBoid
extends MultiMesh

@export
var base_speed: float


func get_instance_direction_2d(instance: int) -> Vector2:
	var c := get_instance_custom_data(instance)
	return Vector2(c.r, c.g)


func set_instance_direction_2d(instance: int, vector: Vector2) -> void:
	set_instance_custom_data(instance, Color(vector.x, vector.y, 0.0, 1.0))

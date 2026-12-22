@icon("res://addons/myth/Boid/MultiBoid.svg")
@tool
class_name MultiBoid
extends MultiMesh

@export
var base_speed: float = 1.0:
	set(value):
		base_speed = value
		boid_repel_strength_degrees = boid_repel_strength_degrees
		boid_align_strength_degrees = boid_align_strength_degrees
		boid_cohere_strength_degrees = boid_cohere_strength_degrees

@export_group("Repulsion", "boid_repel_")

@export_storage
var boid_repel_strength: float = deg_to_rad(1.0)
## Avoidance strength, in degrees per second.
@export
var boid_repel_strength_degrees: float = 1.0:
	set(value):
		boid_repel_strength_degrees = value
		boid_repel_strength = deg_to_rad(value) * base_speed

@export_storage
var boid_repel_angle: float = TAU
@export_range(0.0, 360.0, 0.1)
var boid_repel_angle_degrees: float = 360.0:
	get: return rad_to_deg(boid_repel_angle)
	set(value): boid_repel_angle = deg_to_rad(value)

@export_storage
var boid_repel_range_squared: float = 1.0
@export_range(0.0, 100.0, 0.01, "or_greater")
var boid_repel_range: float = 1.0:
	get: return sqrt(boid_repel_range_squared)
	set(value): boid_repel_range_squared = value * value

@export_group("Alignment", "boid_align_")

@export_storage
var boid_align_strength: float = deg_to_rad(1.0)
## Avoidance strength, in degrees per second.
@export
var boid_align_strength_degrees: float = 1.0:
	set(value):
		boid_align_strength_degrees = value
		boid_align_strength = deg_to_rad(value) * base_speed

@export_storage
var boid_align_angle: float = TAU
@export_range(0.0, 360.0, 0.1)
var boid_align_angle_degrees: float = 360.0:
	get: return rad_to_deg(boid_align_angle)
	set(value): boid_align_angle = deg_to_rad(value)

@export_storage
var boid_align_range_squared: float = 1.0
@export_range(0.0, 100.0, 0.01, "or_greater")
var boid_align_range: float = 1.0:
	get: return sqrt(boid_align_range_squared)
	set(value): boid_align_range_squared = value * value


@export_group("Cohesion", "boid_cohere_")

@export_storage
var boid_cohere_strength: float = deg_to_rad(1.0)
## Avoidance strength, in degrees per second.
@export
var boid_cohere_strength_degrees: float = 1.0:
	set(value):
		boid_cohere_strength_degrees = value
		boid_cohere_strength = deg_to_rad(value) * base_speed

@export_storage
var boid_cohere_angle: float = TAU
@export_range(0.0, 360.0, 0.1)
var boid_cohere_angle_degrees: float = 360.0:
	get: return rad_to_deg(boid_cohere_angle)
	set(value): boid_cohere_angle = deg_to_rad(value)

@export_storage
var boid_cohere_range_squared: float = 1.0
@export_range(0.0, 100.0, 0.01, "or_greater")
var boid_cohere_range: float = 1.0:
	get: return sqrt(boid_cohere_range_squared)
	set(value): boid_cohere_range_squared = value * value


func get_instance_direction_2d(instance: int) -> Vector2:
	var c := get_instance_custom_data(instance)
	return Vector2(c.r, c.g)


func set_instance_direction_2d(instance: int, vector: Vector2) -> void:
	set_instance_custom_data(instance, Color(vector.x, vector.y, 0.0, 1.0))

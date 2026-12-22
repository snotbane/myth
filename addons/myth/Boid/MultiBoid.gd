@icon("res://addons/myth/Boid/MultiBoid.svg")
@tool
class_name MultiBoid
extends MultiMesh

## The base time scale of the simulation.
@export
var base_speed: float = 1.0:
	set(value):
		base_speed = value
		boid_repel_strength_degrees = boid_repel_strength_degrees
		boid_align_strength_degrees = boid_align_strength_degrees
		boid_cohere_strength_degrees = boid_cohere_strength_degrees

@export_group("Repulsion", "boid_repel_")

@export_storage
var boid_repel_strength: float = deg_to_rad(10.0)
## Repulsion strength, or how much each boid should avoid other nearby boids, in degrees per second.
@export
var boid_repel_strength_degrees: float = 10.0:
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
var boid_align_strength: float = deg_to_rad(60.0)
## Alignment strength, or how much each boid should try to align their direction with other nearby boids, in degrees per second.
@export
var boid_align_strength_degrees: float = 60.0:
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
## Cohesion strength, or how much each boid should move towards the center of its neighbors, in degrees per second.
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


@export_group("Collision", "collision_")

## Defines the maximum length of a collision raycast.
@export_range(0.0, 100.0, 0.1, "or_greater")
var collision_range: float = 1.0

## Arbitrary value which defines how precise collision avoidance should be. Higher values increase precision at the cost of performance. 1.0 is a good balance.
@export_range(0.0, 2.0, 0.001, "or_greater")
var collision_fidelity: float = 1.0



func get_instance_direction_2d(instance: int) -> Vector2:
	var c := get_instance_custom_data(instance)
	return Vector2(c.r, c.g)


func set_instance_direction_2d(instance: int, vector: Vector2) -> void:
	set_instance_custom_data(instance, Color(vector.x, vector.y, 0.0, 1.0))

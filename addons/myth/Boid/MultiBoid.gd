@icon("res://addons/myth/Boid/MultiBoid.svg")
@tool
class_name MultiBoid
extends MultiMesh



## The base time scale of the simulation.
@export
var base_speed: float = 1.0:
	set(value):
		base_speed = value
		repulsion = repulsion
		alignment = alignment
		cohesion = cohesion
		collision_avoidance = collision_avoidance
		homing = homing

## Defines speed range for each individual boid.
@export_range(0.0, 100.0, 0.01, "or_greater")
var speed_variance: float = 0.0


@export_storage
var view_angle_radians: float = PI
@export_range(0.0, 360.0, 0.1)
var view_angle: float = 180.0:
	get: return rad_to_deg(view_angle_radians)
	set(value): view_angle_radians = deg_to_rad(value)

@export_storage
var view_range_squared: float = 1.0
@export_range(0.0, 100.0, 0.01, "or_greater")
var view_range: float = 1.0:
	get: return sqrt(view_range_squared)
	set(value): view_range_squared = value * value


@export_storage
var collision_radius_squared: float = 1.0
@export
var collision_radius: float = 1.0:
	get: return sqrt(collision_radius_squared)
	set(value): collision_radius_squared = value * value

@export_storage
var collision_avoidance_radians: float = deg_to_rad(100.0)
## Repulsion strength, or how much each boid should avoid other nearby boids, in degrees per second.
@export
var collision_avoidance: float = 100.0:
	set(value):
		collision_avoidance = value
		collision_avoidance_radians = deg_to_rad(value) * base_speed


## If enabled, an instance will be invalidated and a signal will be emitted when a single agent collides with a body.
@export
var destroy_on_collide: bool = false


@export_storage
var home_radius_squared: float = 100.0
## Defines the size of the home. If a boid is within this radius, it will not make any effort to move towards its home. Smaller values create a hive-like effect; larger values define a loose region for boids to return to if they go astray.
@export
var home_radius: float = 10.0:
	get: return sqrt(home_radius_squared)
	set(value): home_radius_squared = value * value


@export_storage
var homing_radians: float = deg_to_rad(10.0)
## Defines the speed at which boids turn to return home. Higher values are stricter and more hive-like. Lower values are looser.
@export
var homing: float = 10.0:
	set(value):
		homing = value
		homing_radians = deg_to_rad(value) * base_speed


@export_storage
var repulsion_radians: float = deg_to_rad(10.0)
## Repulsion strength, or how much each boid should avoid other nearby boids, in degrees per second. Lower values create tighter clumps of boids. Higher values make the boids more evenly distributed amongst each other (and chaotic).
@export
var repulsion: float = 10.0:
	set(value):
		repulsion = value
		repulsion_radians = deg_to_rad(value) * base_speed


@export_storage
var alignment_radians: float = deg_to_rad(30.0)
## Alignment strength, or how much each boid should try to align their direction with other nearby boids, in degrees per second. Lower values make the boids act more chaotic (like bees) and increases the number of clumps. Higher values make the boids more harmonious (like fish) and decreases the number of clumps.
@export
var alignment: float = 30.0:
	set(value):
		alignment = value
		alignment_radians = deg_to_rad(value) * base_speed


@export_storage
var cohesion_radians: float = deg_to_rad(50.0)
## Cohesion strength, or how much each boid should move towards the center of its neighbors, in degrees per second. Lower values tend to make the boids form fewer groups (eventually forming a single group which circles itself forever). Higher values make the boids form more groups, and the groups are more chaotic.
@export
var cohesion: float = 50.0:
	set(value):
		cohesion = value
		cohesion_radians = deg_to_rad(value) * base_speed


func get_instance_direction_2d(instance: int) -> Vector2:
	var c := get_instance_custom_data(instance)
	return Vector2(c.r, c.g)


func set_instance_direction_2d(instance: int, vector: Vector2) -> void:
	set_instance_custom_data(instance, Color(vector.x, vector.y, 0.0, 1.0))

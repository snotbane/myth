@icon("res://addons/myth/Boid/MultiBoidInstance3D.svg")
@tool
class_name MultiBoidInstance3D
extends MultiMeshInstance3D

const SCALAR_3D := 0.01

signal boid_collided(idx: int, result: PhysicsIntersectRayResult3D)


@export_tool_button("Restart Simulation")
var restart_simulation: Callable = initialize_boids


var _home: Node3D
@export
var home: Node3D:
	set(value):
		home = value
		_home = value if value else self

		if _home != self:
			_home.tree_exiting.connect(reset_home)

func reset_home() -> void:
	_home = self

## Defines a collision mask which the boids will avoid. Setting this to any value other than 0 comes with a significant performance cost. NOTE: boids will still sometimes pass through solid objects, particularly if their [MultiBoid.repulsion] forces them to.
@export_flags_3d_physics
var collision_mask: int = 0:
	get: return collision_ray_query.collision_mask
	set(value): collision_ray_query.collision_mask = value


var random: RandomNumberGenerator
var collision_ray_query : PhysicsRayQueryParameters3D
var collision_ray_result : PhysicsIntersectRayResult3D

var position_cache: PackedVector3Array
var motion_vectors: PackedVector3Array
var collisions: PackedByteArray
var collision_normals: PackedVector3Array

var global_transform_prev : Transform3D


func _init() -> void:
	reset_home()

	random = RandomNumberGenerator.new()

	collision_ray_query = PhysicsRayQueryParameters3D.new()
	collision_ray_query.collide_with_bodies = true
	collision_ray_query.collide_with_areas = false
	collision_ray_query.hit_from_inside = true
	collision_ray_query.collision_mask = 0

	collision_ray_result = PhysicsIntersectRayResult3D.new()


func _ready() -> void:
	global_transform_prev = global_transform

	if multimesh is not MultiBoid or multimesh.transform_format != MultiMesh.TRANSFORM_3D:
		set_process(false)
		return

	initialize_boids()


func initialize_boids() -> void:
	motion_vectors.resize(multimesh.instance_count)
	position_cache.resize(multimesh.instance_count)
	collisions.resize(multimesh.instance_count)

	for i in multimesh.instance_count:
		var tform := Transform3D.IDENTITY.rotated(Vector3(
				randf_range(-1.0, 1.0),
				randf_range(-1.0, 1.0),
				randf_range(-1.0, 1.0),
			).normalized(), randf() * TAU
		)
		tform = tform.translated_local(Vector3.FORWARD)

		multimesh.set_instance_transform(i, tform)
		multimesh.set_instance_direction(i, -tform.basis.z)
		motion_vectors[i] = -tform.basis.z

	collision_normals = motion_vectors.duplicate()


func teleport(to: Vector3) -> void:
	pass


func _physics_process(delta: float) -> void:
	if collision_mask == 0:
		return

	collision_ray_query.hit_from_inside = true
	# collision_ray_query.hit_from_inside = multimesh.destroy_on_collide
	var dss := get_world_3d().direct_space_state

	for idx in multimesh.instance_count:
		collision_ray_query.from = position_cache[idx]
		collision_ray_query.to = collision_ray_query.from + motion_vectors[idx] * multimesh.view_range

		if not dss.intersect_ray_into(collision_ray_query, collision_ray_result):
			collisions[idx] = 0
			continue

		collisions[idx] = 1

		if collision_ray_result.normal:
			collision_normals[idx] = collision_ray_result.normal

		var distance_squared := collision_ray_query.from.distance_squared_to(collision_ray_result.position)
		if distance_squared < multimesh.collision_radius_squared:
			if multimesh.destroy_on_collide:
				boid_collided.emit(idx, collision_ray_result)
				motion_vectors[idx] = Vector3.ZERO
				continue

		var distance_fract := inverse_lerp(multimesh.view_range_squared, 0.0, distance_squared)
		motion_vectors[idx] = motion_vectors[idx].slerp(
			(motion_vectors[idx] + collision_normals[idx]).normalized(),
			multimesh.collision_avoidance_radians
			* distance_fract
			* delta
		)


func _process(delta: float) -> void:
	global_basis = Basis.IDENTITY

	for i in multimesh.instance_count:
		position_cache[i] = to_global(multimesh.get_instance_transform(i).origin)

	for idx in multimesh.instance_count:
		var rogue_factor := signf((float(idx) / multimesh.instance_count) + 0.00001 - multimesh.chaos)

		random.seed = hash(idx)
		var motion := motion_vectors[idx]
		var neighbor_count := 0
		var neighbor_center := Vector3.ZERO

		for j in multimesh.instance_count:
			if idx == j:
				continue

			var neighbor_distance_squared := position_cache[idx].distance_squared_to(position_cache[j])
			if neighbor_distance_squared > multimesh.view_range_squared:
				continue

			var neighbor_angle := absf(motion.angle_to(position_cache[j] - position_cache[idx]))
			# var neighbor_angle := absf(position_cache[i].angle_to(position_cache[j] - position_cache[i]))
			if neighbor_angle * 2.0 > multimesh.view_angle_radians:
				continue

			neighbor_count += 1

			var distance_fract := inverse_lerp(multimesh.view_range_squared, 0.0, neighbor_distance_squared)

			## REPULSION
			var repel_direction := position_cache[idx].direction_to(position_cache[j])
			motion = motion.rotated(
				motion.cross(repel_direction).normalized(),
				multimesh.repulsion_radians
				* -motion.dot(repel_direction)
				* distance_fract
				* delta
				# * SCALAR_3D
			)

			## ALIGNMENT
			var align_direction := motion_vectors[j]
			motion = motion.rotated(
				motion.cross(align_direction).normalized(),
				multimesh.alignment_radians
				* distance_fract
				* delta
				* rogue_factor
				* SCALAR_3D
			)

			## COHESION
			neighbor_center += position_cache[j]


		if neighbor_count:
			## COHESION
			neighbor_center /= neighbor_count

			var cohere_direction := position_cache[idx].direction_to(neighbor_center)
			motion = motion.rotated(
				motion.cross(cohere_direction).normalized(),
				multimesh.cohesion_radians
				* delta
				* (1.0 - multimesh.chaos * 2.0)
				# * SCALAR_3D
			)


		## HOMING
		if multimesh.home_radius_squared > 0.0:
			var distance_from_home_squared := position_cache[idx].distance_squared_to(_home.global_position)
			if distance_from_home_squared > multimesh.home_radius_squared:
				var homing_direction := position_cache[idx].direction_to(_home.global_position)
				var homing_axis := motion.cross(homing_direction).normalized()
				if homing_axis == Vector3.ZERO:
					homing_axis = basis.y

				var homing_scalar := 1.0 - maxf(0.0, motion_vectors[idx].dot(homing_direction))

				motion = motion.rotated(
					homing_axis,
					multimesh.homing_radians
					* homing_scalar
					* delta
					# * SCALAR_3D
				)

		## FLATTEN
		if multimesh.vertical_flatten > 0.0:

			var flatten_scalar := asin(motion.dot(global_basis.y))
			if absf(flatten_scalar) > multimesh.vertical_angle_limit_radians:
				motion = motion.slerp(motion.slide(global_basis.y).normalized(), multimesh.vertical_flatten)

		## APPLICATION
		motion_vectors[idx] = motion

		position_cache[idx] += motion_vectors[idx] * ((multimesh.base_speed * SCALAR_3D) + random.randf() * multimesh.speed_variance)

		var tform := (Transform3D.IDENTITY
			.looking_at(motion_vectors[idx])
			.translated(to_local(position_cache[idx]))
		)

		multimesh.set_instance_transform(idx, tform)

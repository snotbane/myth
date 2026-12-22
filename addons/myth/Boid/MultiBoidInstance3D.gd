@icon("res://addons/myth/Boid/MultiBoidInstance3D.svg")
@tool
class_name MultiBoidInstance3D
extends MultiMeshInstance3D

const SCALAR_3D := 1.0

signal boid_collided(idx: int, result: PhysicsIntersectRayResult3D)


@export_tool_button("Restart Simulation")
var restart_simulation: Callable = initialize_boids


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


func _init() -> void:
	random = RandomNumberGenerator.new()

	collision_ray_query = PhysicsRayQueryParameters3D.new()
	collision_ray_query.collide_with_bodies = true
	collision_ray_query.collide_with_areas = false
	collision_ray_query.hit_from_inside = true
	collision_ray_query.collision_mask = 0

	collision_ray_result = PhysicsIntersectRayResult3D.new()


func _ready() -> void:
	if multimesh is not MultiBoid or multimesh.transform_format != MultiMesh.TRANSFORM_3D:
		set_process(false)
		return

	initialize_boids()


func initialize_boids() -> void:
	motion_vectors.resize(multimesh.instance_count)
	position_cache.resize(multimesh.instance_count)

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



func _physics_process(delta: float) -> void:
	if collision_mask == 0:
		return

	collision_ray_query.hit_from_inside = multimesh.destroy_on_collide
	var dss := get_world_3d().direct_space_state

	# for i in multimesh.instance_count:
	# 	home_agent(i, delta)
	# 	collide_agent(i, dss, delta)


func _process(delta: float) -> void:
	for i in multimesh.instance_count:
		position_cache[i] = to_global(multimesh.get_instance_transform(i).origin)

	for i in multimesh.instance_count:
		random.seed = hash(i)

		var motion := motion_vectors[i]

		# var right := motion_vectors[i].rotated(global_basis.y, PI * 0.5)

		var neighbor_count := 0
		var neighbor_center := Vector3.ZERO

		for j in multimesh.instance_count:
			if i == j:
				continue

			var neighbor_distance_squared := position_cache[i].distance_squared_to(position_cache[j])
			if neighbor_distance_squared > multimesh.view_range_squared:
				continue

			var neighbor_angle := absf(motion.angle_to(position_cache[j] - position_cache[i]))
			# var neighbor_angle := absf(position_cache[i].angle_to(position_cache[j] - position_cache[i]))
			if neighbor_angle * 2.0 > multimesh.view_angle_radians:
				continue

			neighbor_count += 1

			var distance_fract := inverse_lerp(multimesh.view_range_squared, 0.0, neighbor_distance_squared)

			## REPULSION
			var repel_direction := position_cache[i].direction_to(position_cache[j])
			motion = motion.rotated(
				motion.cross(repel_direction).normalized(),
				multimesh.repulsion_radians
				* -motion.dot(repel_direction)
				* distance_fract
				* delta
				* SCALAR_3D
			)

			## ALIGNMENT
			var align_direction := motion_vectors[j]
			motion = motion.rotated(
				motion.cross(align_direction).normalized(),
				multimesh.alignment_radians
				* distance_fract
				* delta
				# * SCALAR_3D
			)

			## COHESION
			neighbor_center += position_cache[j]


		if neighbor_count:
			## COHESION
			neighbor_center /= neighbor_count

			var cohere_direction := position_cache[i].direction_to(neighbor_center)
			motion = motion.rotated(
				motion.cross(cohere_direction).normalized(),
				multimesh.cohesion_radians
				* delta
				* SCALAR_3D
			)


		## HOMING
		if multimesh.home_radius_squared > 0.0:
			var distance_from_home_squared := position_cache[i].distance_squared_to(global_position)
			if distance_from_home_squared > multimesh.home_radius_squared:
				var homing_direction := position_cache[i].direction_to(global_position)
				var homing_axis := motion.cross(homing_direction).normalized()
				if homing_axis == Vector3.ZERO:
					homing_axis = basis.y

				var homing_scalar := 1.0 - maxf(0.0, position_cache[i].dot(homing_direction))

				motion = motion.rotated(
					homing_axis,
					multimesh.homing_radians
					* homing_scalar
					* delta
					* SCALAR_3D
				)

		# ## FLATTEN
		# var flatten_scalar := asin(motion.dot(global_basis.y))
		# if absf(flatten_scalar) > multimesh.vertical_angle_limit_radians:
		# 	var flatten_axis := motion.cross(global_basis.y).normalized()
		# 	motion = motion.rotated(
		# 		flatten_axis,
		# 		multimesh.vertical_flatten_radians
		# 		* -flatten_scalar
		# 		* delta
		# 		* SCALAR_3D
		# 	)


		## APPLICATION
		# motion_vectors[i] = motion_vectors[i].rotated(angle_accum * delta)
		# motion_vectors[i] = motion_vectors[i].normalized()
		# motion_vectors[i] = motion_accum
		motion_vectors[i] = motion

		position_cache[i] += motion_vectors[i] * (multimesh.base_speed + random.randf() * multimesh.speed_variance)

		var tform := (Transform3D.IDENTITY
			.looking_at(motion_vectors[i])
			.translated(to_local(position_cache[i]))
		)

		multimesh.set_instance_transform(i, tform)

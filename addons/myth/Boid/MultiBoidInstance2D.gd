@icon("res://addons/myth/Boid/MultiBoidInstance2D.svg")
@tool
class_name MultiBoidInstance2D
extends MultiMeshInstance2D


signal boid_collided(idx: int, result: PhysicsIntersectRayResult2D)


@export_tool_button("Restart Simulation")
var restart_simulation: Callable = initialize_boids


## Defines a collision mask which the boids will avoid. Setting this to any value other than 0 comes with a significant performance cost. NOTE: boids will still sometimes pass through solid objects, particularly if their [MultiBoid.repulsion] forces them to.
@export_flags_2d_physics
var collision_mask: int = 0:
	get: return collision_ray_query.collision_mask
	set(value): collision_ray_query.collision_mask = value


var random: RandomNumberGenerator
var collision_ray_query : PhysicsRayQueryParameters2D
var collision_ray_result : PhysicsIntersectRayResult2D

var position_cache: PackedVector2Array
var motion_vectors: PackedVector2Array


func _init() -> void:
	random = RandomNumberGenerator.new()

	collision_ray_query = PhysicsRayQueryParameters2D.new()
	collision_ray_query.collide_with_bodies = true
	collision_ray_query.collide_with_areas = false
	collision_ray_query.hit_from_inside = true
	collision_ray_query.collision_mask = 0

	collision_ray_result = PhysicsIntersectRayResult2D.new()



func _ready() -> void:
	if multimesh is not MultiBoid or multimesh.transform_format != MultiMesh.TRANSFORM_2D:
		set_process(false)
		return

	initialize_boids()


func initialize_boids() -> void:
	motion_vectors.resize(multimesh.instance_count)
	position_cache.resize(multimesh.instance_count)

	for i in multimesh.instance_count:
		var rect := get_viewport_rect()
		var tform := Transform2D.IDENTITY.rotated_local(
			randf() * TAU
		)

		multimesh.set_instance_transform_2d(i, tform)
		multimesh.set_instance_direction_2d(i, tform.x)
		motion_vectors[i] = tform.x



func _physics_process(delta: float) -> void:
	if collision_mask == 0:
		return

	collision_ray_query.hit_from_inside = multimesh.destroy_on_collide
	var dss := get_world_2d().direct_space_state

	for i in multimesh.instance_count:
		collide_agent(i, dss, delta)



func _process(delta: float) -> void:
	for i in multimesh.instance_count:
		position_cache[i] = to_global(multimesh.get_instance_transform_2d(i).origin)


	for i in multimesh.instance_count:
		random.seed = hash(i)

		var right := motion_vectors[i].rotated(PI * 0.5)

		var angle_accum := 0.0
		var neighbor_count := 0
		var neighbor_center := Vector2.ZERO
		home_agent(i, delta)

		for j in multimesh.instance_count:
			if i == j:
				continue

			var neighbor_distance_squared := position_cache[i].distance_squared_to(position_cache[j])
			if neighbor_distance_squared > multimesh.view_range_squared:
				continue

			# var neighbor_angle := absf(position_cache[i].angle_to_point(position_cache[j]))
			# if neighbor_angle * 2.0 > multimesh.view_angle_radians:
			# 	continue

			neighbor_count += 1

			var distance_fract := inverse_lerp(multimesh.view_range_squared, 0.0, neighbor_distance_squared)

			## REPULSION
			var repel_direction := position_cache[i].direction_to(position_cache[j])
			var right_dot_look := right.dot(repel_direction)
			angle_accum += (
				- right_dot_look
				* multimesh.repulsion_radians
				* distance_fract
			)

			## ALIGNMENT
			var right_dot_neighbor_forward := right.dot(motion_vectors[j])
			angle_accum += (
				right_dot_neighbor_forward
				* multimesh.alignment_radians
				* distance_fract
			)

			## COHESION
			neighbor_center += position_cache[j]

		if neighbor_count:
			angle_accum /= neighbor_count

			## COHESION
			neighbor_center /= neighbor_count

			var cohere_direction := position_cache[i].direction_to(neighbor_center)
			var right_dot_cohere := right.dot(cohere_direction)

			angle_accum += (
				right_dot_cohere
				* multimesh.cohesion_radians
			)


		## APPLICATION
		motion_vectors[i] = motion_vectors[i].rotated(angle_accum * delta)

		position_cache[i] += motion_vectors[i] * (multimesh.base_speed + random.randf() * multimesh.speed_variance)

		var tform := Transform2D.IDENTITY.looking_at(motion_vectors[i])
		tform.origin = to_local(position_cache[i])

		multimesh.set_instance_transform_2d(i, tform)


func collide_agent(idx: int, dss: PhysicsDirectSpaceState2D, delta: float) -> void:
	collision_ray_query.from = position_cache[idx]
	collision_ray_query.to = collision_ray_query.from + motion_vectors[idx] * multimesh.view_range

	if not dss.intersect_ray_into(collision_ray_query, collision_ray_result):
		return

	var distance_squared := collision_ray_query.from.distance_squared_to(collision_ray_result.position)
	if distance_squared < multimesh.collision_radius_squared:
		if multimesh.destroy_on_collide:
			boid_collided.emit(idx, collision_ray_result)
			print("Hit boid ", idx)
			motion_vectors[idx] = Vector2.ZERO
			return

	var look_dot_right := motion_vectors[idx].rotated(PI * 0.5).dot(collision_ray_result.normal)
	# var distance_fract := inverse_lerp(multimesh.view_range_squared, 0.0, distance_squared)

	motion_vectors[idx] = motion_vectors[idx].rotated(
		signf(look_dot_right)
		* multimesh.collision_avoidance_radians
		# * distance_fract
		* delta
	)


func home_agent(idx: int, delta: float) -> void:
	if multimesh.home_radius_squared > 0.0:
		var distance_from_home_squared := position_cache[idx].distance_squared_to(global_position)
		if distance_from_home_squared < multimesh.home_radius_squared:
			return

	var home_direction := position_cache[idx].direction_to(global_position)
	var look_dot_right := motion_vectors[idx].rotated(PI * 0.5).dot(home_direction)

	motion_vectors[idx] = motion_vectors[idx].rotated(
		signf(look_dot_right)
		* multimesh.homing_radians
		# * distance_fract
		* delta
	)

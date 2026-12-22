@icon("res://addons/myth/Boid/MultiBoidInstance2D.svg")
@tool
class_name MultiBoidInstance2D
extends MultiMeshInstance2D


signal boid_collided(idx: int, result: PhysicsIntersectRayResult2D)


@export_tool_button("Restart Simulation")
var restart_simulation: Callable = initialize_boids


## Defines a collision mask which the boids will avoid. Setting this to any value other than 0 comes with a significant performance cost.
@export_flags_2d_physics
var collision_mask: int = 0:
	get: return collision_ray_query.collision_mask
	set(value): collision_ray_query.collision_mask = value


var position_cache: PackedVector2Array
var motion_vectors: PackedVector2Array
var collision_ray_query : PhysicsRayQueryParameters2D
var collision_ray_result : PhysicsIntersectRayResult2D
var random: RandomNumberGenerator


func _init() -> void:
	collision_ray_query = PhysicsRayQueryParameters2D.new()
	collision_ray_query.collide_with_bodies = true
	collision_ray_query.collide_with_areas = false
	collision_ray_query.hit_from_inside = true
	collision_ray_query.collision_mask = 0

	collision_ray_result = PhysicsIntersectRayResult2D.new()

	random = RandomNumberGenerator.new()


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
		var tform := Transform2D.IDENTITY
		tform = tform.translated_local(Vector2(
			rect.size.x * randf(),
			rect.size.y * randf(),
		)).rotated_local(
			randf() * TAU
		)

		multimesh.set_instance_transform_2d(i, tform)
		multimesh.set_instance_direction_2d(i, tform.x)
		motion_vectors[i] = tform.x



func _physics_process(delta: float) -> void:
	if collision_mask == 0:
		return

	collision_ray_query.hit_from_inside = true
	var dss := get_world_2d().direct_space_state

	for i in multimesh.instance_count:
		home_agent(i, delta)
		collide_agent(i, dss, delta)



func _process(delta: float) -> void:
	process_motion(delta)


func process_motion(delta: float) -> void:
	# var rect := get_viewport_rect()
	var rect := Rect2(
		0.0, 0.0,
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"),

	)
	var margin = 20.0
	rect.position -= Vector2.ONE * margin
	rect.size += Vector2.ONE * margin * 2.0

	for i in multimesh.instance_count:
		position_cache[i] = to_global(multimesh.get_instance_transform_2d(i).origin)


	for i in multimesh.instance_count:
		repel_agent(i, delta)
		align_agent(i, delta)
		cohere_agent(i, delta)

		random.seed = hash(i)

		position_cache[i] += motion_vectors[i] * (multimesh.base_speed + random.randf() * multimesh.speed_variance)

		var tform := Transform2D.IDENTITY.looking_at(motion_vectors[i])
		tform.origin = to_local(position_cache[i])

		multimesh.set_instance_transform_2d(i, tform)


func repel_agent(idx: int, delta: float) -> void:
	for i in multimesh.instance_count:
		if idx == i:
			continue

		var neighbor_distance_squared := position_cache[idx].distance_squared_to(position_cache[i])
		if neighbor_distance_squared > multimesh.view_range_squared:
			continue

		var distance_fract := inverse_lerp(multimesh.view_range_squared, 0.0, neighbor_distance_squared)

		var look_direction := position_cache[idx].direction_to(position_cache[i])
		# var look_dot_forward := motion_vectors[idx].dot(look_direction)
		var look_dot_left := -motion_vectors[idx].rotated(PI * 0.5).dot(look_direction)
		# var view_angle_radians := asin(absf(look_dot_right)) + (0.0 if signf(look_dot_forward) >= 0.0 else PI)

		# if asin(absf(look_dot_right)) > multimesh.view_angle_radians:
		# 	continue


		# var repel_direction := position_cache[idx].direction_to(position_cache[i]).reflect(motion_vectors[idx])

		motion_vectors[idx] = motion_vectors[idx].rotated(
			look_dot_left
			* multimesh.repulsion_radians
			* distance_fract
			* delta
		)


func align_agent(idx: int, delta: float) -> void:
	var contributor_count := 0
	var angle_accum := 0.0

	for i in multimesh.instance_count:
		if idx == i:
			continue

		var neighbor_distance_squared := position_cache[idx].distance_squared_to(position_cache[i])
		if neighbor_distance_squared > multimesh.view_range_squared:
			continue

		var distance_fract := inverse_lerp(multimesh.view_range_squared, 0.0, neighbor_distance_squared)
		var self_right_dot_neighbor_forward := motion_vectors[idx].rotated(PI * 0.5).dot(motion_vectors[i])

		angle_accum += self_right_dot_neighbor_forward * distance_fract
		contributor_count += 1


	if contributor_count == 0:
		return

	angle_accum /= contributor_count

	motion_vectors[idx] = motion_vectors[idx].rotated(
		angle_accum
		* multimesh.alignment_radians
		* delta
	)


func cohere_agent(idx: int, delta: float) -> void:
	var contributor_count := 0
	var neighbor_center := Vector2.ZERO

	for i in multimesh.instance_count:
		if idx == i:
			continue

		var neighbor_distance_squared := position_cache[idx].distance_squared_to(position_cache[i])
		if neighbor_distance_squared > multimesh.view_range_squared:
			continue

		neighbor_center += position_cache[i]
		contributor_count += 1

	if contributor_count == 0:
		return

	neighbor_center /= contributor_count

	var look_direction := position_cache[idx].direction_to(neighbor_center)
	var look_dot_right := motion_vectors[idx].rotated(PI * 0.5).dot(look_direction)

	motion_vectors[idx] = motion_vectors[idx].rotated(
		look_dot_right
		* multimesh.cohesion_radians
		* delta
	)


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

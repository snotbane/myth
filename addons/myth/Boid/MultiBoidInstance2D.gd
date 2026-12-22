@icon("res://addons/myth/Boid/MultiBoidInstance2D.svg")
@tool
class_name MultiBoidInstance2D
extends MultiMeshInstance2D

## Defines a collision mask which the boids will avoid. Setting this to any value other than 0 comes with a significant performance cost.
@export_flags_2d_physics
var collision_mask: int = 0

## Defines a node which the boids will be attracted to.
@export
var hive: Node2D


var position_cache: PackedVector2Array
var motion_vectors: PackedVector2Array


func _ready() -> void:
	if multimesh is not MultiBoid or multimesh.transform_format != MultiMesh.TRANSFORM_2D:
		set_process(false)
		return

	randomize_starting_positions()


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
		position_cache[i] = multimesh.get_instance_transform_2d(i).origin


	for i in multimesh.instance_count:
		repel_agent(i, delta)
		align_agent(i, delta)
		cohere_agent(i, delta)


		position_cache[i] += motion_vectors[i] * multimesh.base_speed
		position_cache[i] = Vector2(
			wrapf(position_cache[i].x, rect.position.x, rect.size.x),
			wrapf(position_cache[i].y, rect.position.y, rect.size.y),
		)

		var tform := Transform2D.IDENTITY.looking_at(motion_vectors[i])
		tform.origin = position_cache[i]

		multimesh.set_instance_transform_2d(i, tform)


func repel_agent(idx: int, delta: float) -> void:
	for i in multimesh.instance_count:
		if idx == i:
			continue

		var neighbor_distance_squared := position_cache[idx].distance_squared_to(position_cache[i])
		if neighbor_distance_squared > multimesh.boid_repel_range_squared:
			continue

		var distance_fract := inverse_lerp(multimesh.boid_repel_range_squared, 0.0, neighbor_distance_squared)

		var look_direction := position_cache[idx].direction_to(position_cache[i])
		# var look_dot_forward := motion_vectors[idx].dot(look_direction)
		var look_dot_left := -motion_vectors[idx].rotated(PI * 0.5).dot(look_direction)
		# var view_angle := asin(absf(look_dot_right)) + (0.0 if signf(look_dot_forward) >= 0.0 else PI)

		# if asin(absf(look_dot_right)) > multimesh.boid_repel_angle:
		# 	continue


		# var repel_direction := position_cache[idx].direction_to(position_cache[i]).reflect(motion_vectors[idx])

		motion_vectors[idx] = motion_vectors[idx].rotated(
			look_dot_left
			* multimesh.boid_repel_strength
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
		if neighbor_distance_squared > multimesh.boid_align_range_squared:
			continue

		var distance_fract := inverse_lerp(multimesh.boid_align_range_squared, 0.0, neighbor_distance_squared)
		var self_right_dot_neighbor_forward := motion_vectors[idx].rotated(PI * 0.5).dot(motion_vectors[i])

		angle_accum += self_right_dot_neighbor_forward * distance_fract
		contributor_count += 1


	if contributor_count == 0:
		return

	angle_accum /= contributor_count

	motion_vectors[idx] = motion_vectors[idx].rotated(
		angle_accum
		* multimesh.boid_align_strength
		* delta
	)


func cohere_agent(idx: int, delta: float) -> void:
	var contributor_count := 0
	var neighbor_center := Vector2.ZERO

	for i in multimesh.instance_count:
		if idx == i:
			continue

		var neighbor_distance_squared := position_cache[idx].distance_squared_to(position_cache[i])
		if neighbor_distance_squared > multimesh.boid_cohere_range_squared:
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
		* multimesh.boid_cohere_strength
		* delta
	)



func randomize_starting_positions() -> void:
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

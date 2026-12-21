@icon("res://addons/myth/Boid/MultiBoidInstance2D.svg")
@tool
class_name MultiBoidInstance2D
extends MultiMeshInstance2D


var motion_vectors: PackedVector2Array


func _ready() -> void:
	if multimesh is not MultiBoid or multimesh.transform_format != MultiMesh.TRANSFORM_2D:
		set_process(false)
		return

	randomize_starting_positions()


func _process(delta: float) -> void:
	process_motion(delta)


func process_motion(delta: float) -> void:
	var rect := get_viewport_rect()

	for i in multimesh.instance_count:
		var tform := multimesh.get_instance_transform_2d(i)
		var direction : Vector2 = multimesh.get_instance_direction_2d(i)
		var position : Vector2 = tform.origin + direction * multimesh.base_speed
		position = Vector2(
			wrapf(position.x, 0.0, rect.size.x),
			wrapf(position.y, 0.0, rect.size.y),
		)

		tform.origin = position
		# tform

		multimesh.set_instance_transform_2d(i, tform)


func randomize_starting_positions() -> void:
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

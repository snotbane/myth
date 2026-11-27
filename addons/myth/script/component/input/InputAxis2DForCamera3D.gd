## Handles common 1st-person and 3rd-person [Camera3D] rotation configurations.
class_name InputAxis2DForCamera3D
extends InputAxis2D

## If unset, use the parent.
@export var pitch_node: NodePath

## If unset, use the parent.
@export var yaw_node: NodePath


@export var pitch_limit: Vector2 = Vector2(-89.999, 89.999)


func _ready() -> void:
	super._ready()

	if yaw_node.is_empty():
		yaw_node = get_path_to(parent)

	if pitch_node.is_empty():
		pitch_node = get_path_to(parent)


func _process(delta: float) -> void:
	super._process(delta)

	get_node(yaw_node).rotation_degrees.y += input_vector.x * delta

	var new_head_pitch_degrees : float = get_node(pitch_node).rotation_degrees.x
	new_head_pitch_degrees += input_vector.y * delta
	new_head_pitch_degrees = Myth.range_clampf(new_head_pitch_degrees, pitch_limit)
	get_node(pitch_node).rotation_degrees.x = new_head_pitch_degrees

	input_vector = Vector2.ZERO

## Separates its own rotation across multiple nodes.
##
## Useful for things like character camera roots.
@icon("res://addons/myth/Character/SplitRotator3D.svg")
class_name SplitRotator3D
extends Node3D

@export
var pitch_limited: bool = true

@export
var pitch_limits := Vector2(-89.999, +89.999)

@export_node_path("Node3D")
var pitch_node_path: NodePath
var pitch_node: Node3D:
	get: return get_node(pitch_node_path)
	set(value): pitch_node_path = get_path_to(value) if value else ^"."

@export_node_path("Node3D")
var yaw_node_path: NodePath
var yaw_node: Node3D:
	get: return get_node(yaw_node_path)
	set(value): yaw_node_path = get_path_to(value) if value else ^"."

@export_node_path("Node3D")
var roll_node_path: NodePath
var roll_node: Node3D:
	get: return get_node(roll_node_path)
	set(value): roll_node_path = get_path_to(value) if value else ^"."


var rotation_degrees_split: Vector3:
	get: return Vector3(
		pitch_node.rotation_degrees.x,
		yaw_node.rotation_degrees.y,
		roll_node.rotation_degrees.z,
	)
	set(value):
		rotation_degrees = Vector3.ZERO
		pitch_node.rotation_degrees = Vector3.ZERO
		yaw_node.rotation_degrees = Vector3.ZERO
		roll_node.rotation_degrees = Vector3.ZERO

		pitch_node.rotation_degrees.x = Myth.range_clampf(value.x, pitch_limits) if pitch_limited else value.x
		yaw_node.rotation_degrees.y = value.y
		roll_node.rotation_degrees.z = value.z

func set_rotation_degrees(rot: Vector3) -> void:
	rotation_degrees_split = rot

func add_rotation_degrees(rot: Vector3) -> void:
	rotation_degrees_split += rot


func _init() -> void:
	pitch_node_path = ^"."
	yaw_node_path = ^"."
	roll_node_path = ^"."


func _process(delta: float) -> void:
	add_rotation_degrees(Myth.xy2_to_yx3(input_vector) * delta)


func _enter_tree() -> void:
	if not is_node_ready():
		return

	# rotation_degrees_split = rotation_degrees

# func _exit_tree() -> void:
# 	rotation_degrees = rotation_degrees_split


var input_vector: Vector2


func _on_desired_input_2d(vector: Vector2) -> void:
	input_vector = vector

## Pushes a [Control] [member source_control]'s center position to a [RayCast3D] or [ShapeCast3D] [member target_cast], using a [Camera3D] as a reference. This allows you to, for example, offset the player's reticle such that they do not aim in the center of the screen.
@icon("res://addons/myth/Input/ReticleProjector3D.svg")
class_name ReticleProjector3D
extends Component

@export
var source_control: Control:
	set(value):
		if source_control == value:
			return

		if source_control and source_control.item_rect_changed.is_connected(_update_target_position):
			source_control.item_rect_changed.disconnect(_update_target_position)

		source_control = value

		if source_control and not source_control.item_rect_changed.is_connected(_update_target_position):
			source_control.item_rect_changed.connect(_update_target_position)

@export
var source_camera: Camera3D


@export_custom(PROPERTY_HINT_NODE_TYPE, "RayCast3D,ShapeCast3D")
var target_cast: Node3D



func _update_target_position() -> void:
	target_cast.target_position = (
		(
			source_camera.project_local_ray_normal(
				source_control.get_global_rect().get_center()
			) if source_control
			else Vector3.FORWARD
		) * target_cast.target_position.length()
	)

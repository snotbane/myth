## Sets up a connection between a [Control]'s position and a [RayCast3D]'s target position.
##
## Intended for use in first-person games, where the cast is at the same position as a camera. The target position's length is never affected. Also works on [ShapeCast3D]s. This ensures the cast target position is always in the center of the reticle, and additionally allows you to for example offset the player's reticle such that they do not aim in the center of the screen.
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
var cast: Node3D


var cast_target_length: float:
	get: return cast.target_position.length()
	set(value):
		value = maxf(0.001, absf(value))
		cast.target_position = cast.target_position.normalized() * value


func set_cast_target_length(value: float) -> void:
	cast_target_length = value


func _update_target_position() -> void:
	cast.target_position = (
		(
			source_camera.project_local_ray_normal(
				source_control.get_global_rect().get_center()
			) if source_control
			else Vector3.FORWARD
		) * cast.target_position.length()
	)

## Handles a 1D input action.
@icon("res://addons/myth/script/component/input/InputAxis1D.svg")
class_name InputAxis1D
extends InputComponent

## Emits when a motion is desired via input.
signal desired_input(vector: float)


var action_vector: float


## -X input action name.
@export_custom(PROPERTY_HINT_INPUT_NAME, "")
var action_left: StringName:
	set(value):
		action_left = value
		validate_actions()

## +X input action name.
@export_custom(PROPERTY_HINT_INPUT_NAME, "")
var action_right: StringName:
	set(value):
		action_right = value
		validate_actions()


## Final scalar which is applied after everything. NOTE: This ignores [member constrained] and allows the input to desire values greater than 1.0.
@export_range(-1.0, 1.0, 0.001, "or_greater", "or_less")
var scalar: float = 1.0


@export_group("Use Mouse", "mouse_")

var mouse_vector: float

## If enabled, the mouse motion (see [member InputEventMouseMotion.screen_relative]) will also be used to handle this input, in addition to the input actions.
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "")
var mouse_enabled: bool = false

@export_enum("X", "Y")
var mouse_axis_to_use: int = 0


@export
var mouse_sensitivity_setting: StringName


func get_mouse_sensitivity() -> float:
	return SystemPrefs.get_sensitivity_1d(mouse_sensitivity_setting)


## Higher values make [member desired_input] output higher values.
@export
var mouse_scalar: float = 1.0


@export_group("")


## The current input vector exerted by either the actions and the mouse (mouse takes priority).
var input_vector: float
var _input_vector_prev: float

func set_actions(
	left: StringName,
	right: StringName,
) -> void:
	action_left = left
	action_right = right


func _process(delta: float) -> void:
	if mouse_vector:
		input_vector = mouse_vector
		mouse_vector = 0.0

	elif action_vector:
		input_vector = action_vector


	if input_vector == _input_vector_prev: return
	_input_vector_prev = input_vector

	desired_input.emit(input_vector * scalar)


func _validate_actions() -> bool:
	return (
		validate_action_name(action_left)
		and validate_action_name(action_right)
	)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or input_callback != 0:
		return

	if actions_are_valid:
		component_input(event)


func _input(event: InputEvent) -> void:
	if _mouse_input(event):
		return

	if not enabled or input_callback != 1:
		return

	if actions_are_valid:
		component_input(event)


func _mouse_input(event: InputEvent) -> bool:
	if (
		mouse_enabled
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		and event is InputEventMouseMotion
	):
		match mouse_axis_to_use:
			0:
				mouse_vector -= event.screen_relative.x * get_mouse_sensitivity() * mouse_scalar
			1:
				mouse_vector -= event.screen_relative.y * get_mouse_sensitivity() * mouse_scalar

		if consume:
			get_viewport().set_input_as_handled()

		return true

	return false


func _component_input(event: InputEvent) -> bool:
	if (
		event.is_action(action_left)
		or event.is_action(action_right)
	):
		action_vector = Input.get_axis(action_left, action_right)

		return true

	return false


func _window_focus_lost() -> void:
	action_vector = 0.0

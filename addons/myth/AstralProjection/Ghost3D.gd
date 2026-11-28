@icon("res://addons/myth/AstralProjection/Ghost3D.svg")
extends Camera3D

## If enabled,
@export
var relative_basis: bool

@export
var move_speed: float = 4.0

@export
var move_speed_sprint: float = 16.0

# const PITCH_RANGE := Vector2(-89.999, +89.999)
# const HANDLED_KEYS := [
# 	KEY_A, KEY_D, KEY_Q, KEY_E, KEY_S, KEY_W, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_SHIFT
# ]

# var handler: MythAstral
# var mouse_component: MouseComponent
# var light: OmniLight3D


# var sprint_count: int:
# 	set(value):
# 		sprint_count = maxi(value, 0)
# var mouse_vector: Vector2

# @onready
# var parent: Node3D = get_parent()

# func _init() -> void:
# 	mouse_component = MouseComponent.new()
# 	mouse_component.mouse_mode = Input.MouseMode.MOUSE_MODE_CAPTURED
# 	mouse_component.priority = MythAstral.MOUSE_PRIORITY
# 	add_child(mouse_component)

# 	light = OmniLight3D.new()
# 	add_child(light)


# func _ready() -> void:
# 	light.visible = handler.light_enabled
# 	light.light_color = handler.light_color
# 	light.light_energy = handler.light_energy
# 	light.omni_range = handler.light_radius


var camera: Camera3D
var sprinting: bool

func _ready() -> void:
	child_entered_tree.connect(_child_entered_tree)

func _child_entered_tree(node: Node) -> void:
	if node is Camera3D:
		camera = node

var move_input_vector : Vector3

func _process(delta: float) -> void:
	# if Myth.is_gui_focused(self): return

	var move_basis := camera.global_basis if camera else global_basis

	if relative_basis:
		move_basis = Basis.looking_at(
			-move_basis.z.slide(global_basis.y).normalized(),
			global_basis.y
		)

	global_position += move_basis * move_input_vector * (move_speed_sprint if sprinting else move_speed) * delta

# 	var turn_input_vector := Vector3(
# 		+ MythAstral.get_axis(KEY_DOWN, KEY_UP, JOY_AXIS_RIGHT_Y),
# 		- MythAstral.get_axis(KEY_LEFT, KEY_RIGHT, JOY_AXIS_RIGHT_X),
# 		0.0
# 	) * handler.turn_speed_degrees

# 	var turn_input_mouse_vector := Vector3(
# 		- mouse_vector.y,
# 		- mouse_vector.x,
# 		0.0
# 	) * handler.turn_speed_mouse_degrees

# 	var new_rotation_degrees = rotation_degrees + ((turn_input_vector + turn_input_mouse_vector) * delta)

# 	new_rotation_degrees.x = Myth.range_clampf(new_rotation_degrees.x, PITCH_RANGE)
# 	rotation_degrees = new_rotation_degrees

# 	mouse_vector = Vector2.ZERO


# func _input(event: InputEvent) -> void:
# 	if Myth.is_gui_focused(self): return

# 	if event is InputEventMouseMotion:
# 		mouse_vector = event.screen_relative
# 		get_viewport().set_input_as_handled()


# func _unhandled_input(event: InputEvent) -> void:
# 	if Myth.is_gui_focused(self) or event.is_echo(): return

# 	elif event is InputEventJoypadMotion:
# 		get_viewport().set_input_as_handled()

# 	elif event is InputEventJoypadButton:
# 		if event.button_index == JoyButton.JOY_BUTTON_LEFT_STICK:
# 			sprint_count += 1 if event.is_pressed() else -1
# 			get_viewport().set_input_as_handled()

# 	elif event is InputEventKey:
# 		if event.physical_keycode == KEY_SHIFT:
# 			sprint_count += 1 if event.is_pressed() else -1
# 			get_viewport().set_input_as_handled()

# 		elif event.physical_keycode in HANDLED_KEYS:
# 			get_viewport().set_input_as_handled()


func _on_move_desired_input(vector: Vector3) -> void:
	move_input_vector = vector


func _on_sprint_changed(new_pressed: bool) -> void:
	sprinting = new_pressed

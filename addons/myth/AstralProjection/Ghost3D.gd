@icon("res://addons/myth/AstralProjection/Ghost3D.svg")
extends SplitRotator3D

## If enabled,
@export
var relative_basis: bool

@export
var move_speed: float = 4.0

@export
var move_speed_sprint: float = 16.0


var actual_camera: Camera3D
var sprinting: bool

func _ready() -> void:
	child_entered_tree.connect(_child_entered_tree)

func _child_entered_tree(node: Node) -> void:
	if node is Camera3D:
		actual_camera = node

var move_input_vector : Vector3


func _process(delta: float) -> void:
	super._process(delta)

	var move_basis := actual_camera.global_basis if actual_camera else global_basis

	if relative_basis:
		move_basis = Basis.looking_at(
			-move_basis.z.slide(global_basis.y).normalized(),
			global_basis.y
		)

	global_position += move_basis * move_input_vector * (move_speed_sprint if sprinting else move_speed) * delta


func _on_move_desired_input(vector: Vector3) -> void:
	move_input_vector = vector


func _on_sprint_changed(new_pressed: bool) -> void:
	sprinting = new_pressed

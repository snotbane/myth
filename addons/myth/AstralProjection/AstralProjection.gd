@icon("res://addons/myth/AstralProjection/AstralProjection.svg")
extends Component

const GROUP := "astral_projection_root"
const INPUT_TOGGLE := "_myth_astral_toggle"


static var PLUGIN_ENABLED : bool :
	get: return ProjectSettings.get_setting("myth/astral/_plugin_enabled", false)

static var RELEASE_ENABLED : bool :
	get: return ProjectSettings.get_setting("myth/astral/release_enabled", false)

static var INDEPENDENT: bool:
	get: return false


static var SCENE_2D: PackedScene

static var SCENE_3D: PackedScene

static func _static_init() -> void:
	SCENE_2D = Myth.load_project_setting("myth/astral/2d_scene", "res://addons/myth/AstralProjection/Ghost2D.tscn")

	SCENE_3D = Myth.load_project_setting("myth/astral/3d_scene", "res://addons/myth/AstralProjection/Ghost3D.tscn")


var asp_toggle: AudioStreamPlayer


func _init() -> void:
	if PLUGIN_ENABLED and (RELEASE_ENABLED or OS.is_debug_build()):
		var command_astral := Myth.Terminal.add_command([ "ghost", "noclip", "astral", "v" ], (func() -> void:
			toggle_projection()
		))
		# command_astral.description = "Creates an astral projection to view the world from a debug flying camera."

		asp_toggle = AudioStreamPlayer.new()
		asp_toggle.stream = preload("res://addons/myth/_asset/sfx/system/hl2_success.ogg")
		add_child(asp_toggle)
	else:
		queue_free()


static var current_projection: Node
static var current_camera: Node
static var previous_camera_transform
static var previous_camera: Node
static var previous_camera_parent: Node


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(INPUT_TOGGLE):
		toggle_projection()
		get_viewport().set_input_as_handled()


func toggle_projection() -> void:
	if current_projection:
		destroy_projection()
	else:
		create_projection()

func create_projection() -> void:
	if current_projection:
		destroy_projection()

	previous_camera = get_viewport().get_camera_2d()
	if previous_camera is not Camera2D:
		previous_camera = get_viewport().get_camera_3d()
		if previous_camera is not Camera3D:
			printerr("Couldn't find a valid camera to create an astral projection from.")
			previous_camera = null
			return

	previous_camera_parent = previous_camera.get_parent()

	var root: Node = Myth.find_ancestor_in_group(previous_camera, GROUP)
	if root == null:
		root = get_tree().root

	current_projection = (SCENE_2D if previous_camera is Camera2D else SCENE_3D).instantiate()

	root.add_child(current_projection)
	current_projection.global_position = previous_camera.global_position

	if INDEPENDENT:
		current_camera = previous_camera.duplicate(DUPLICATE_DEFAULT & ~DUPLICATE_SIGNALS)
		Myth.clear_children(current_camera)
		current_projection.add_child(current_camera)
		current_camera.make_current()
	else:
		current_camera = previous_camera
		previous_camera_transform = current_camera.global_transform

		current_projection.global_position = current_camera.global_position
		current_camera.reparent(current_projection)
		current_camera.position = Vector2.ZERO if current_camera is Node2D else Vector3.ZERO

	asp_toggle.play()



func destroy_projection() -> void:
	if INDEPENDENT:
		previous_camera.make_current()
	else:
		current_camera.reparent(previous_camera_parent)
		current_camera.global_transform = previous_camera_transform


	current_projection.queue_free()
	current_projection = null

@icon("res://addons/myth/AstralProjection/AstralProjection.svg")
extends Component

const GROUP_ROOT := "astral_projection_root"
const GROUP_BODY := "astral_projection_body"

const INPUT_TOGGLE := "_myth_astral_toggle"


const SFX_TOGGLE_ON: Resource = preload("res://addons/myth/_asset/sfx/system/hl2_button24.ogg")
# const SFX_TOGGLE_OFF: Resource = preload("res://addons/myth/_asset/sfx/system/hl2_null.ogg")



static var PLUGIN_ENABLED : bool :
	get: return ProjectSettings.get_setting("myth/astral_projection/_plugin_enabled", false)

static var RELEASE_ENABLED : bool :
	get: return ProjectSettings.get_setting("myth/astral_projection/release_enabled", false)

static var DUPLICATE_CAMERA_TREE: bool:
	get: return ProjectSettings.get_setting("myth/astral_projection/duplicate_camera_tree", false)

static var TELEPORT_BY_DEFAULT: bool:
	get: return ProjectSettings.get_setting("myth/astral_projection/teleport_by_default", true)


static var SCENE_2D: PackedScene

static var SCENE_3D: PackedScene

static func _static_init() -> void:
	SCENE_2D = Myth.load_project_setting("myth/astral_projection/2d_scene", "res://addons/myth/AstralProjection/Ghost2D.tscn")

	SCENE_3D = Myth.load_project_setting("myth/astral_projection/3d_scene", "res://addons/myth/AstralProjection/Ghost3D.tscn")


var asp_toggle: AudioStreamPlayer

var holder_2d: Node2D
var holder_3d: Node3D


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if PLUGIN_ENABLED and (RELEASE_ENABLED or OS.is_debug_build()):
		var command_astral := Myth.Terminal.add_command([ "ghost", "noclip", "astral", "v" ], (func() -> void:
			toggle_projection()
		))
		# command_astral.description = "Creates an astral projection to view the world from a debug flying camera."

		asp_toggle = AudioStreamPlayer.new()
		asp_toggle.stream = SFX_TOGGLE_ON
		add_child(asp_toggle)

		holder_2d = Node2D.new()
		add_child(holder_2d)

		holder_3d = Node3D.new()
		add_child(holder_3d)

	else:
		queue_free()


static var current_holder: Node
static var current_projection: Node
static var current_remote: Node
static var current_camera: Node
static var previous_camera: Node


func _parent_ready() -> void:
	parent.remove_child(self)
	parent.add_child(self, false, INTERNAL_MODE_BACK)


func _unhandled_input(event: InputEvent) -> void:
	if current_projection:
		if event.is_action_pressed("ui_cancel"):
			toggle_projection(false)
			get_viewport().set_input_as_handled()
			return

		if event.is_action_pressed("ui_accept"):
			toggle_projection(true)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed(INPUT_TOGGLE):
		toggle_projection()
		get_viewport().set_input_as_handled()
		return


func toggle_projection(teleport: bool = TELEPORT_BY_DEFAULT) -> void:
	if current_projection:
		if teleport:
			teleport_body_to_projection()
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

	var root: Node = Myth.find_ancestor_in_group(previous_camera, GROUP_ROOT)
	if root == null:
		root = get_tree().root


	var body: Node = Myth.find_ancestor_in_group(previous_camera, GROUP_BODY)
	if body:
		for input: InputComponent in Myth.find_descendants_of_type(root, "InputComponent"):
			input._focus_lost()

	current_projection = (SCENE_2D if previous_camera is Camera2D else SCENE_3D).instantiate()

	current_holder = holder_2d if previous_camera is Node2D else holder_3d

	current_remote = RemoteTransform2D.new() if previous_camera is Node2D else RemoteTransform3D.new()
	current_remote.name = "_myth_projection_remote"
	current_remote.update_position = true
	current_remote.update_rotation = true
	current_remote.update_scale = false
	root.add_child(current_remote)

	current_remote.remote_path = current_remote.get_path_to(current_holder)

	current_holder.add_child(current_projection)
	current_projection.global_position = previous_camera.global_position

	current_camera = previous_camera.duplicate(DUPLICATE_DEFAULT)
	if not DUPLICATE_CAMERA_TREE:
		Myth.clear_children(current_camera)


	current_projection.add_child(current_camera, false, INTERNAL_MODE_BACK)
	current_camera.make_current()

	if previous_camera.get_parent() is SplitRotator3D and current_projection is SplitRotator3D:
		current_projection.rotation_degrees_split = previous_camera.get_parent().rotation_degrees_split
		current_projection.global_position = previous_camera.global_position
		current_camera.position = Vector2.ZERO if current_camera is Node2D else Vector3.ZERO
	else:
		current_projection.global_transform = previous_camera.global_transform
		current_camera.transform = Transform2D.IDENTITY if current_camera is Node2D else Transform3D.IDENTITY


	asp_toggle.stream = SFX_TOGGLE_ON
	asp_toggle.play()


func destroy_projection() -> void:
	previous_camera.make_current()

	current_remote.queue_free()

	current_projection.queue_free()
	current_projection = null

	# asp_toggle.stream = SFX_TOGGLE_OFF
	# asp_toggle.play()


func teleport_body_to_projection() -> void:
	var body: Node = Myth.find_ancestor_in_group(previous_camera, GROUP_BODY)
	if body == null:
		print("Attempted to teleport body to astral projection, but no body was found.")
		return

	## Apply camera/body rotation
	##
	if previous_camera.get_parent() is SplitRotator3D and current_projection is SplitRotator3D:
		previous_camera.get_parent().rotation_degrees_split = current_projection.rotation_degrees_split
	else:
		previous_camera.global_rotation = current_camera.global_rotation

	## Apply body position
	body.global_position = current_camera.global_position - body.to_local(previous_camera.global_position)

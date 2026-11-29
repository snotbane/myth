## Helps manage the [member Input.mouse_mode] via independent [Node]s. Can be extended to implement mouse input.
@icon("res://addons/myth/Mouse/MouseComponent.svg")
class_name MouseComponent
extends GloballyOrderedComponent

const CLASS_KEY : StringName = &"MouseComponent"
func _get_class_key() -> StringName:
	return CLASS_KEY

static var PLUGIN_ENABLED : bool :
	get: return ProjectSettings.get_setting("myth/mouse/_plugin_enabled", false)

static var DEFAULT_MODE : Input.MouseMode :
	get: return ProjectSettings.get_setting("myth/mouse/mouse_mode_default", Input.MOUSE_MODE_VISIBLE)



## The [Input.MouseMode] to use when the component's parent [member is_visible_in_tree]. Using Ignore ensures that this node will never change the mouse mode.
@export_enum("Visible", "Hidden", "Captured", "Confined", "Confined Hidden", "Ignore")
var mouse_mode: int = Input.MOUSE_MODE_VISIBLE:
	set(value):
		mouse_mode = value
		if not is_node_ready(): return

		if current: _became_current()


var parent_visible_in_tree: bool:
	get: return not parent.has_method(&"is_visible_in_tree") or parent.is_visible_in_tree()



func _can_be_active() -> bool:
	return mouse_mode != Input.MOUSE_MODE_MAX and parent_visible_in_tree


func _became_current() -> void:
	if not PLUGIN_ENABLED or mouse_mode == Input.MOUSE_MODE_MAX:
		return

	Input.mouse_mode = mouse_mode


func _fallback_became_current() -> void:
	Input.mouse_mode = DEFAULT_MODE


func _init() -> void:
	if PLUGIN_ENABLED:
		super._init()
	else:
		queue_free()


func _enter_tree() -> void:
	if PLUGIN_ENABLED:
		super._enter_tree()


func _exit_tree() -> void:
	if PLUGIN_ENABLED:
		super._exit_tree()


func _ready() -> void:
	if PLUGIN_ENABLED:
		super._ready()

		if parent.has_signal(&"visibility_changed"):
			parent.visibility_changed.connect(refresh_current)


func _input(event: InputEvent) -> void:
	if not current:
		return

	if event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT:
		_became_current()

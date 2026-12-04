## Simple node which can pauses the scene tree.
@icon("res://addons/myth/Pause/PauseComponent.svg")
class_name PauseComponent
extends GloballyOrderedComponent

const CLASS_KEY : StringName = &"PauseComponent"
func _get_class_key() -> StringName:
	return CLASS_KEY


static var PLUGIN_ENABLED : bool :
	get: return ProjectSettings.get_setting("myth/pause/_plugin_enabled", false)


signal pause_changed(new_value: bool)


## If set, we'll pause if the parent node changes visibility.
@export_enum("Ignore", "Pause When Visible", "Pause When Hidden")
var parent_visibility_mode: int


var parent_visible_in_tree: bool:
	get: return parent == null or not parent.has_method(&"is_visible_in_tree") or parent.is_visible_in_tree()


var paused: bool:
	set(value):
		if paused == value:
			return

		paused = value
		refresh_current()
		pause_changed.emit(paused)


func _can_be_active() -> bool:
	return paused and enabled and parent_visible_in_tree


func _became_current() -> void:
	if not PLUGIN_ENABLED:
		return

	get_tree().paused = true

func _fallback_became_current() -> void:
	if not PLUGIN_ENABLED:
		return

	get_tree().paused = false


func pause() -> void:
	paused = true


func unpause() -> void:
	paused = false


func toggle_paused() -> void:
	paused = not paused


func set_paused(value: bool) -> void:
	paused = value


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

		process_mode = Node.PROCESS_MODE_ALWAYS

		if parent != get_tree().root and parent.has_signal(&"visibility_changed"):
			parent.visibility_changed.connect(refresh_current)

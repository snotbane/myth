## Node which directly modifies a list of very commonly used system preferences which differ between systems and are rarely synced.
@icon("res://addons/myth/Setting/system_prefs/SystemPrefs.svg")
class_name SystemSettings
extends Node

static var INITIAL_MODE_EDITOR : Window.Mode :
	get: return ProjectSettings.get_setting("myth/window_handler/initial_mode_editor", Window.Mode.MODE_WINDOWED)

static var INITIAL_MODE_TEMPLATE : Window.Mode :
	get: return ProjectSettings.get_setting("myth/window_handler/initial_mode_template", Window.Mode.MODE_FULLSCREEN)


static var inst: SystemSettings


@export_storage
var ui_scale: float = 1.0:
	get: return root_window.content_scale_factor
	set(value): root_window.content_scale_factor = value


@export_storage
var window_mode: Window.Mode:
	get: return root_window.mode
	set(value):
		root_window.mode = value
		match value:
			Window.Mode.MODE_FULLSCREEN, \
			Window.Mode.MODE_EXCLUSIVE_FULLSCREEN:
				window_last_fullscreen_mode = value

			Window.Mode.MODE_WINDOWED, \
			Window.Mode.MODE_MAXIMIZED:
				window_last_windowed_mode = value

@export_storage
var window_last_fullscreen_mode := Window.Mode.MODE_FULLSCREEN

@export_storage
var window_last_windowed_mode := Window.Mode.MODE_WINDOWED

var window_fullscreen: bool:
	get: return window_mode >= 3
	set(value): window_mode = window_last_fullscreen_mode if value else window_last_windowed_mode




var root_window: Window
var root_viewport: Viewport


func _ready() -> void:
	root_window = get_tree().root
	root_viewport = root_window.get_viewport()


func toggle_fullscreen() -> void:
	window_fullscreen = not window_fullscreen


func _on_data_changed(key: StringName, value: Variant) -> void:
	print("SystemSettings :: ")
	print("%s -> %s" % [key, str(value)])


func _on_data_loaded(data: DataNode) -> void:
	if not is_node_ready():
		await ready

	window_mode = data.get_data("settings.window_mode", Window.Mode.MODE_WINDOWED)
	ui_scale = data.get_data("settings.ui_scale", 1.0)

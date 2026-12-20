## Allows you to control [SystemPrefs] via input.
@icon("res://addons/myth/WindowHandler/WindowHandler.svg")
extends Node

const INPUT_FULLSCREEN_TOGGLE := "_myth_window_fullscreen_toggle"


static var INITIAL_MODE_EDITOR : Window.Mode :
	get: return ProjectSettings.get_setting("myth/window_handler/initial_mode_editor", Window.Mode.MODE_WINDOWED)

static var INITIAL_MODE_TEMPLATE : Window.Mode :
	get: return ProjectSettings.get_setting("myth/window_handler/initial_mode_template", Window.Mode.MODE_FULLSCREEN)


var window_mode: Window.Mode:
	get: return get_window().mode
	set(value):
		get_window().mode = value
		mode_changed.emit()


var is_fullscreen: bool:
	get:
		if SystemSettings.inst:
			return SystemSettings.inst.is_fullscreen
		else:
			return window_mode >= Window.Mode.MODE_FULLSCREEN
	set(value):
		if SystemSettings.inst:
			SystemSettings.inst.is_fullscreen = value
		else:
			window_mode = Window.Mode.MODE_FULLSCREEN if value else Window.Mode.MODE_WINDOWED



func toggle_fullscreen() -> void:
	is_fullscreen = not is_fullscreen


signal mode_changed


func _ready() -> void:
	var command_window_mode := Myth.Terminal.add_command(
		[ "windowmode", "wm" ], (
		func(mode: int = -1) -> void:
			match mode:
				-1:
					toggle_fullscreen()
					Myth.Terminal.log_quiet("Set the window mode to %s" % window_mode)
				0, 1, 2, 3, 4:
					window_mode = mode
					Myth.Terminal.log_quiet("Set the window mode to %s" % window_mode)
				_:
					Myth.Terminal.log_error("Window mode must be between 0 - 4.")
	))
	command_window_mode.description = "Sets the window mode."
	command_window_mode.add_argument(
		"mode",
		"
		\t(None) : toggle between most recent fullscreen/windowed modes
		\t(0) : Windowed
		\t(1) : Minimized
		\t(2) : Maximized
		\t(3) : Fullscreen
		\t(4) : Exclusive Fullscreen",
		true
	)

	if SystemPrefs.inst == null:
		_on_system_prefs_loaded(null)


# func _notification(what: int) -> void:
# 	match what:
# 		NOTIFICATION_WM_POSITION_CHANGED:
# 			print("The window was moved to %s." % DisplayServer.window_get_position())
# 			print("New display: %s" % DisplayServer.window_get_current_screen())


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return

	if event.is_action_pressed(INPUT_FULLSCREEN_TOGGLE):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func _on_system_prefs_loaded(prefs: Resource) -> void:
	if Engine.is_editor_hint():
		return

	if not is_node_ready():
		await ready
		await get_tree().process_frame


	if prefs is SystemPrefs: # If system preferences already exists
		window_mode = prefs.window_mode
	else:
		window_mode = INITIAL_MODE_EDITOR if OS.has_feature("editor_runtime") else INITIAL_MODE_TEMPLATE

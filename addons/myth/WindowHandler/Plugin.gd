@tool
extends MythPlugin

func _get_myth_plugin_id() -> String:
	return "window_handler"


func _enable_plugin() -> void:
	add_autoload_singleton("myth_window_handler", "res://addons/myth/WindowHandler/WindowHandler.gd")

	var toggle_input_0 := InputEventKey.new()
	toggle_input_0.keycode = KEY_F11
	var toggle_input_1 := InputEventKey.new()
	toggle_input_1.keycode = KEY_F
	toggle_input_1.command_or_control_autoremap = true
	toggle_input_1.shift_pressed = true
	add_project_input(Myth.WindowHandler.INPUT_FULLSCREEN_TOGGLE, [
		toggle_input_0,
		toggle_input_1,
	])


func _disable_plugin() -> void:
	remove_autoload_singleton("myth_window_handler")

	remove_project_input(Myth.WindowHandler.INPUT_FULLSCREEN_TOGGLE)


func _enter_tree() -> void:
	add_project_setting(
		"myth/window_handler/initial_mode_editor",
		TYPE_INT,
		Window.Mode.MODE_WINDOWED,
		PROPERTY_HINT_ENUM,
		"Windowed:0,Minimized:1,Maximized:2,Fullscreen:3,Exclusive Fullscreen:4",
	)

	add_project_setting(
		"myth/window_handler/initial_mode_template",
		TYPE_INT,
		Window.Mode.MODE_FULLSCREEN,
		PROPERTY_HINT_ENUM,
		"Windowed:0,Minimized:1,Maximized:2,Fullscreen:3,Exclusive Fullscreen:4",
	)


func _exit_tree() -> void:
	pass

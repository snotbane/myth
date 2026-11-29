@tool
extends MythPlugin


func _enable_plugin() -> void:
	add_autoload_singleton("myth_game_pauser", "res://addons/myth/GamePauser/GamePauserAutoload.tscn")

	var toggle_input_0 := InputEventJoypadButton.new()
	toggle_input_0.button_index = JOY_BUTTON_START
	var toggle_input_1 := InputEventKey.new()
	toggle_input_1.keycode = KEY_ESCAPE
	var toggle_input_2 := InputEventKey.new()
	toggle_input_2.keycode = KEY_P
	add_project_input("pause", [
		toggle_input_0,
		toggle_input_1,
		toggle_input_2,
	])


func _disable_plugin() -> void:
	remove_autoload_singleton("myth_game_pauser")


func _enter_tree() -> void:
	# Initialization of the plugin goes here.
	pass


func _exit_tree() -> void:
	# Clean-up of the plugin goes here.
	pass

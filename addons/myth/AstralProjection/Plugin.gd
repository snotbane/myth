@tool
extends MythPlugin

func _enable_plugin() -> void:
	add_autoload_singleton("myth_astral_projection", "res://addons/myth/AstralProjection/AstralProjection.gd")

	add_global_group(
		Myth.AstralProjection.GROUP,
		"When an astral projection is requested, the active camera will look for its first ancestor belonging to this group to attach the astral projection to. Typically used for gigantic moving scenes, e.g. vehicles.")


func _disable_plugin() -> void:
	remove_autoload_singleton("myth_astral_projection")

	set_project_setting("myth/astral/_plugin_enabled", false)

	remove_project_input(Myth.AstralProjection.INPUT_TOGGLE)

	remove_global_group(Myth.AstralProjection.GROUP)


func _enter_tree() -> void:
	add_project_setting(
		"myth/astral/_plugin_enabled",
		TYPE_BOOL,
		false,
	)
	set_project_setting("myth/astral/_plugin_enabled", true)

	add_project_setting(
		"myth/astral/release_enabled",
		TYPE_BOOL,
		false,
	)

	add_project_setting(
		"myth/astral/2d_scene",
		TYPE_STRING,
		"res://addons/myth/AstralProjection/Ghost2D.tscn",
		PROPERTY_HINT_FILE,
		"*.tscn,*.scn"
	)

	add_project_setting(
		"myth/astral/3d_scene",
		TYPE_STRING,
		"res://addons/myth/AstralProjection/Ghost3D.tscn",
		PROPERTY_HINT_FILE,
		"*.tscn,*.scn"
	)

	var toggle_input_0 := InputEventKey.new()
	toggle_input_0.keycode = KEY_G
	toggle_input_0.shift_pressed = true
	add_project_input(Myth.AstralProjection.INPUT_TOGGLE, [
		toggle_input_0,
	])

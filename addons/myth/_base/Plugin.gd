@icon("res://addons/myth/_base/Plugin.svg")
@tool
extends MythPlugin


func _enter_tree() -> void:
	super._enter_tree()

	add_project_setting(
		"myth/rescue/group_default",
		TYPE_STRING_NAME,
		&"",
	)

	add_autoload_singleton("myth_base", "res://addons/myth/_base/Myth.gd")

	Myth.__editor_interface_safe = get_editor_interface()


func _exit_tree() -> void:
	super._exit_tree()

	# Myth.__editor_interface_safe = null

	remove_autoload_singleton("myth_base")

	if _get_myth_plugin_id():
		set_project_setting(setting_plugin_enabled, false)

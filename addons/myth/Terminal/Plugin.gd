@tool
extends MythPlugin


func _enable_plugin() -> void:
	add_autoload_singleton("myth_terminal", "res://addons/myth/Terminal/Terminal.tscn")


func _disable_plugin() -> void:
	remove_autoload_singleton("myth_terminal")


func _enter_tree() -> void:
	add_project_setting(
		"myth/terminal/_plugin_enabled",
		TYPE_BOOL,
		false,
	)
	set_project_setting("myth/terminal/_plugin_enabled", true)


func _exit_tree() -> void:
	set_project_setting("myth/terminal/_plugin_enabled", false)

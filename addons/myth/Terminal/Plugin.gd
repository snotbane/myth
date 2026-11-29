@tool
extends MythPlugin

func _get_myth_plugin_id() -> String:
	return "terminal"


func _enable_plugin() -> void:
	add_autoload_singleton("myth_terminal", "res://addons/myth/Terminal/Terminal.tscn")


func _disable_plugin() -> void:
	remove_autoload_singleton("myth_terminal")

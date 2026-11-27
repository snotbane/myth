@tool
class_name MythPlugin
extends EditorPlugin


## Adds a new input binding to the project settings.
static func add_input_binding(__name__: String, __events__: Array = [], __deadzone__ : float = 0.2) -> void:
	if not __name__.begins_with("input/"):
		__name__ = "input/" + __name__

	if ProjectSettings.get_setting(__name__) != null: return

	ProjectSettings.set_setting(__name__, {
		"deadzone": __deadzone__,
		"events": __events__,
	})

static func add_project_setting(
	__name__: StringName,
	__type__: Variant.Type,
	__default_value__: Variant,
	__hint__: PropertyHint = PROPERTY_HINT_NONE,
	__hint_string__: String = ""
) -> void:
	if not ProjectSettings.has_setting(__name__):
		ProjectSettings.set_setting(__name__, __default_value__)
		ProjectSettings.save.call_deferred()

	var property_info := {
		"name": __name__,
		"type": __type__,
	}

	if __hint__:
		property_info["hint"] = __hint__

	if __hint_string__:
		property_info["hint_string"] = __hint_string__

	ProjectSettings.add_property_info(property_info)
	ProjectSettings.set_initial_value(__name__, __default_value__)


func _enter_tree() -> void:
	add_autoload_singleton("MythAutoload", "res://addons/myth/_base/Myth.gd")

	Myth.__editor_interface_safe = get_editor_interface()


func _exit_tree() -> void:
	Myth.__editor_interface_safe = null

	remove_autoload_singleton("MythAutoload")

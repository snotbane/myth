@icon("res://addons/myth/_base/Plugin.svg")
@tool
class_name MythPlugin
extends EditorPlugin

static func set_project_setting(
	__name__: StringName,
	__value__: Variant,
) -> void:
	ProjectSettings.set_setting(__name__, __value__)
	ProjectSettings.save.call_deferred()


static func add_project_setting(
	__name__: StringName,
	__type__: Variant.Type,
	__default_value__: Variant,
	__hint__: PropertyHint = PROPERTY_HINT_NONE,
	__hint_string__: String = "",
	__force_set__: bool = false,
) -> void:
	if not ProjectSettings.has_setting(__name__):
		set_project_setting(__name__, __default_value__)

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


## Adds a new input binding to the project settings.
static func add_project_input(
	__name__: String,
	__events__: Array = [],
	__deadzone__ : float = 0.2
) -> void:
	if not __name__.begins_with("input/"):
		__name__ = "input/" + __name__

	if ProjectSettings.get_setting(__name__) != null:
		return

	ProjectSettings.set_setting(__name__, {
		"deadzone": __deadzone__,
		"events": __events__,
	})


static func remove_project_input(__name__: String) -> void:
	if not __name__.begins_with("input/"):
		__name__ = "input/" + __name__

	if ProjectSettings.get_setting(__name__) == null:
		return

	ProjectSettings.set_setting(__name__, null)



static func add_global_group(__name__: String, __description__: String = "") -> void:
	if not __name__.begins_with("global_group/"):
		__name__ = "global_group/" + __name__

	if ProjectSettings.has_setting(__name__):
		return

	ProjectSettings.set_setting(__name__, __description__)


static func remove_global_group(__name__: String) -> void:
	if not __name__.begins_with("global_group/"):
		__name__ = "global_group/" + __name__

	if not ProjectSettings.has_setting(__name__):
		return

	ProjectSettings.set_setting(__name__, null)


func _get_myth_plugin_id() -> String:
	return ""

var setting_plugin_enabled : String:
	get: return "myth/" + _get_myth_plugin_id() + "/_plugin_enabled"

func _enter_tree() -> void:
	if _get_myth_plugin_id():
		add_project_setting(
			setting_plugin_enabled,
			TYPE_BOOL,
			false,
		)
		set_project_setting(setting_plugin_enabled, true)

	add_autoload_singleton("myth_base", "res://addons/myth/_base/Myth.gd")

	Myth.__editor_interface_safe = get_editor_interface()


func _exit_tree() -> void:
	Myth.__editor_interface_safe = null

	remove_autoload_singleton("myth_base")

	if _get_myth_plugin_id():
		set_project_setting(setting_plugin_enabled, false)

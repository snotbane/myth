## Base class for any Component of which there are many, and only one in the entire game instance can be active.
@abstract
@icon("res://addons/myth/_base/_misc/GloballyOrderedComponent.svg")
class_name GloballyOrderedComponent
extends Component

static var CLASS_REGISTRIES: Dictionary[StringName, Array]
static var CLASS_CURRENTS: Dictionary[StringName, GloballyOrderedComponent]


static func get_current(class_key: StringName) -> GloballyOrderedComponent:
	return CLASS_CURRENTS.get(class_key)


## A unique key to group tributes together. Best practice is to use the class name.
@abstract
func _get_class_key() -> StringName


var registry: Array:
	get: return CLASS_REGISTRIES[_get_class_key()]

var current_node: GloballyOrderedComponent:
	get: return CLASS_CURRENTS[_get_class_key()]
	set(value): CLASS_CURRENTS[_get_class_key()] = value


@export_range(-128, 128, 1, "or_greater", "or_less")
var priority: int = 0:
	set(value):
		priority = value
		sort_registry()
		if not is_node_ready(): return

		refresh_current()


var current: bool:
	get: return self == current_node


func _init() -> void:
	if not CLASS_REGISTRIES.has(_get_class_key()):
		CLASS_REGISTRIES[_get_class_key()] = []

	if not CLASS_CURRENTS.has(_get_class_key()):
		CLASS_CURRENTS[_get_class_key()] = null


func _enter_tree() -> void:
	super._enter_tree()

	registry.push_back(self)
	sort_registry()


func _exit_tree() -> void:
	registry.erase(self)
	refresh_current()


func _ready() -> void:
	super._ready()

	refresh_current()


func _can_be_active() -> bool: return true


func sort_registry() -> void:
	registry.sort_custom(_sort_registry)

func _sort_registry(a: GloballyOrderedComponent, b: GloballyOrderedComponent) -> bool:
	return a.priority > b.priority


func _get_current() -> GloballyOrderedComponent:
	for component in registry:
		if not (component.enabled and component._can_be_active()): continue

		return component

	return null


func refresh_current() -> void:
	var new_current := _get_current()
	if CLASS_CURRENTS[_get_class_key()] == new_current: return

	CLASS_CURRENTS[_get_class_key()] = new_current

	if new_current:
		new_current._became_current()
	else:
		_fallback_became_current()

func _became_current() -> void: pass


## This function is called when there are no other valid nodes (determined by [member _can_be_active]).
func _fallback_became_current() -> void: pass

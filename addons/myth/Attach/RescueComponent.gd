## Immediately remits the parent back into the [SceneTree] when it is removed.
@icon("res://addons/myth/Attach/RescueComponent.svg")
class_name RescueComponent
extends AttachComponent

static var GROUP_DEFAULT: StringName


static func _static_init() -> void:
	GROUP_DEFAULT = ProjectSettings.get_setting("myth/rescue/group_default", &"")


## Emits once the parent has been successfully added back into the [SceneTree].
signal rescued

## If enabled, this component will disable itself after its first use (it cannot be rescued again until being re-enabled).
@export
var one_shot: bool


## Fallback to the root node if no others are available. Disabling this will force the node to be destroyed if no other fallbacks are found.
@export
var fallback_root: bool = true


## The name of the group which can rescue the parent. The parent will search up its ancestry for a node belonging to this group. This allows you to define a group which nodes should attach themselves to. If unset, the parent will be rescued by the nearest ancestor not queued for deletion.
@export
var fallback_group: StringName


## A list of specific nodes which the parent can be readded to when needing to be rescued. These take priority over [member fallback_group].
@export
var fallback_nodes: Array[Node]


var _cached_rescuer : Node


func _parent_removed() -> void:
	rescue()


func rescue() -> void:
	if _cached_rescuer == null:
		_cached_rescuer = get_rescue_parent()

	if _cached_rescuer == grandparent or _cached_rescuer == null:
		return

	if grandparent.is_ancestor_of(parent):
		grandparent.remove_child(parent)

	_cached_rescuer.add_child.call_deferred(parent)
	_cached_rescuer = null

	await parent.tree_entered

	_rescued()
	rescued.emit()

	if one_shot:
		disable()


func _rescued() -> void:
	pass


func _cache_transform() -> void:
	super._cache_transform()

	_cached_rescuer = get_rescue_parent()


func get_rescue_parent() -> Node:
	for fallback in fallback_nodes:
		if fallback and not fallback.is_queued_for_deletion():
			return fallback

	var result := parent.get_parent()
	if fallback_group:
		while result and (result.is_queued_for_deletion() or not result.is_in_group(fallback_group)):
			result = result.get_parent()
	elif GROUP_DEFAULT:
		while result and (result.is_queued_for_deletion() or not result.is_in_group(GROUP_DEFAULT)):
			result = result.get_parent()
	else:
		while result and result.is_queued_for_deletion():
			result = result.get_parent()

	if result == null and fallback_root:
		result = parent.get_tree().root

	return result

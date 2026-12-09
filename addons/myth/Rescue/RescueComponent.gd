## Ensures the parent node is destroyed only when explicitly told to.
@icon("res://addons/myth/Rescue/RescueComponent.svg")
class_name RescueComponent
extends Component

## Emits once the parent has been successfully added back into the [SceneTree].
signal rescued

## If enabled, this component will disable itself after its first use (it cannot be rescued again until being re-enabled).
@export
var one_shot: bool

@export_group("Fallbacks", "fallback_")

## If enabled, you may define a list of priority nodes for the parent to be rescued by.
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "")
var fallback_enabled: bool

## If enabled, only nodes in [member fallbacks] can be used to rescue this node. If none of these are available, the rescue will fail and the parent will be freed.
@export
var fallback_limit_to_fallbacks_only: bool

## A list of nodes which the parent can be readded to when needing to be rescued.
@export
var fallback_nodes: Array[Node]


var grandparent: Node:
	set(value):
		if grandparent == value:
			return

		if grandparent:
			grandparent.tree_exiting.disconnect(_grandparent_tree_exiting)

		grandparent = value

		if grandparent:
			grandparent.tree_exiting.connect(_grandparent_tree_exiting)


var rescue_parent: Node


func _init() -> void:
	tree_exited.connect(_tree_exited)


func _enter_tree() -> void:
	super._enter_tree()

	grandparent = parent.get_parent()


func _tree_exited() -> void:
	grandparent = null


func _grandparent_tree_exiting() -> void:
	if not enabled:
		return

	if grandparent.is_queued_for_deletion():
		rescue()
	# elif parent.is_queued_for_deletion():
	# 	_parent_freed_directly()
	# elif is_queued_for_deletion():
	# 	_self_freed_directly()


func rescue() -> void:
	rescue_parent = get_rescue_parent()

	if rescue_parent == grandparent:
		print("Attempting to rescue, but the rescuer is the same as the current grandparent. aborting.")
		return

	var tform = get_rescue_global_transform()
	if grandparent:
		grandparent.remove_child(parent)

	if tform:
		parent.transform = tform

	rescue_parent.add_child.call_deferred(parent)
	rescue_parent = null

	await parent.tree_entered

	_rescued()
	rescued.emit()

	if one_shot:
		disable()


func _rescued() -> void:
	pass


func get_rescue_parent() -> Node:
	if fallback_enabled:
		for fallback in fallback_nodes:
			if fallback and not fallback.is_queued_for_deletion():
				return fallback

		if fallback_limit_to_fallbacks_only:
			return null

	var result := parent.get_parent()
	while result and result.is_queued_for_deletion():
		result = result.get_parent()

	return result


func get_rescue_global_transform() -> Variant:
	if parent is Node2D:
		var result : Transform2D = parent.transform
		if not parent.top_level:
			var cursor := parent.get_parent()
			while cursor is Node2D:
				result = cursor.transform * result
				if cursor.top_level:
					break

				cursor = cursor.get_parent()

			if rescue_parent is Node2D:
				result = rescue_parent.global_transform.inverse() * result

		return result

	elif parent is Node3D:
		var result : Transform3D = parent.transform
		if not parent.top_level:
			var cursor := parent.get_parent()
			while cursor is Node3D:
				result = cursor.transform * result
				if cursor.top_level:
					break

				cursor = cursor.get_parent()

			if rescue_parent is Node3D:
				result = rescue_parent.global_transform.inverse() * result

		return result

	return null

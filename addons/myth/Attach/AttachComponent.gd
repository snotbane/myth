## Provides additional data and capabilites for how its parent behaves when entering and exiting the tree.
##
## Primarily for use on [Node2D]s or [Node3D]s which never snap positions. Parents with one of these will always maintain their global transform when changing parents.
@icon("res://addons/myth/Attach/AttachComponent.svg")
class_name AttachComponent
extends Component

## Emits whenever the parent enters the tree, after it is already ready.
signal reparented

## Emits when a smooth reset begins.
signal reset_started

## Emits when a smooth reset finish (can be on the same frame as [member reset_started] if [member reset_duration] is zero).
signal reset_finished


@export_group("Smooth Reset", "reset_")


## If enabled, the parent will smoothly reset its transform to the appropriate transform identity whenever the parent is directly removed and readded to the scene.
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "")
var reset_enabled: bool

@export
var reset_position: bool = true


@export
var reset_rotation: bool = true

@export
var reset_scale: bool = false

@export
var reset_duration: float = 1.0

@export
var reset_ease: Tween.EaseType = Tween.EASE_IN_OUT

@export
var reset_transition: Tween.TransitionType = Tween.TRANS_LINEAR

@export
var reset_curve: Curve


var reset_tween: Tween


var reset_valid: bool:
	get: return parent is Node2D or parent is Node3D


func _get_reset_position_value() -> Variant:
	return Vector3.ZERO if parent is Node3D else Vector2.ZERO

func _get_reset_rotation_value() -> Variant:
	return Vector3.ZERO if parent is Node3D else 0.0

func _get_reset_scale_value() -> Variant:
	return Vector3.ONE if parent is Node3D else Vector2.ONE


var _cached_transform: Variant


var grandparent_prev: Node
var grandparent: Node:
	set(value):
		if grandparent == value:
			return

		if grandparent:
			grandparent.tree_exiting.disconnect(__grandparent_tree_exiting__)

		grandparent_prev = grandparent
		grandparent = value

		if grandparent:
			grandparent.tree_exiting.connect(__grandparent_tree_exiting__)


func _ready() -> void:
	super._ready()


func _enter_parent() -> void:
	parent.tree_entered.connect(_parent_tree_entered)
	parent.tree_exiting.connect(_parent_tree_exiting)
	_parent_tree_entered()


func _exit_parent() -> void:
	parent.tree_entered.disconnect(_parent_tree_entered)
	parent.tree_exiting.disconnect(_parent_tree_exiting)


func _parent_tree_entered() -> void:
	grandparent = parent.get_parent()
	_consume_cached_transform()
	if grandparent.is_node_ready():
		__reparented__()


func _parent_tree_exiting() -> void:
	_cache_transform()


func __grandparent_tree_exiting__() -> void:
	if not enabled:
		return

	if grandparent.is_queued_for_deletion():
		_parent_removed()
	elif parent.is_queued_for_deletion():
		_parent_freed()
	elif is_queued_for_deletion():
		_self_freed()


## Called when the [member grandparent] is freed, but the [member parent] is not queued for deletion.
func _parent_removed() -> void:
	print("_parent_removed")
	pass

## Called when the [member parent] is directly freed.
func _parent_freed() -> void:
	pass

## Called when this [Component] is directly freed.
func _self_freed() -> void:
	pass


## Occurs when [member grandparent] changed from one Node to a different, equally valid Node (the new grandparent must be inside the tree).
func __reparented__() -> void:
	reparented.emit()

	if reset_enabled:
		reset_transform.call_deferred()


func reset_transform() -> void:
	if not reset_valid:
		return

	if reset_tween and reset_tween.is_valid():
		if reset_tween.finished.is_connected(reset_finished.emit):
			reset_tween.finished.disconnect(reset_finished.emit)

		reset_tween.kill()

	reset_started.emit()
	var needs_finish := true

	if reset_duration > 0.0:
		reset_tween = create_tween().set_parallel()

		if reset_position:
			__create_reset_tweener__("position", _get_reset_position_value())
			needs_finish = false

		if reset_rotation:
			__create_reset_tweener__("rotation", _get_reset_rotation_value())
			needs_finish = false

		if reset_scale:
			__create_reset_tweener__("scale", _get_reset_scale_value())
			needs_finish = false

		if needs_finish:
			reset_finished.emit()
		else:
			reset_tween.finished.connect(reset_finished.emit, CONNECT_ONE_SHOT)

	else:
		if reset_position:
			parent.position = _get_reset_position_value()

		if reset_rotation:
			parent.rotation = _get_reset_rotation_value()

		if reset_scale:
			parent.scale = _get_reset_scale_value()

	if needs_finish:
		reset_finished.emit()


func __create_reset_tweener__(prop_name: String, prop_value: Variant) -> PropertyTweener:
	var result := (reset_tween
		.tween_property(parent, prop_name, prop_value, reset_duration)
		.set_ease(reset_ease)
		.set_trans(reset_transition)
	)
	if reset_curve:
		result.set_custom_interpolator(__tween_curve__)

	return result


func __tween_curve__(x: float) -> float:
	return reset_curve.sample(x)



func _cache_transform() -> void:
	if parent is Node2D:
		var result : Transform2D = parent.transform
		if not parent.top_level:
			var cursor := parent.get_parent()
			while cursor is Node2D:
				result = cursor.transform * result
				if cursor.top_level:
					break

				cursor = cursor.get_parent()

		_cached_transform = result

	elif parent is Node3D:
		var result : Transform3D = parent.transform
		if not parent.top_level:
			var cursor := parent.get_parent()
			while cursor is Node3D:
				result = cursor.transform * result
				if cursor.top_level:
					break

				cursor = cursor.get_parent()

		_cached_transform = result

	else:
		_cached_transform = null


func _consume_cached_transform() -> void:
	if _cached_transform == null:
		return

	parent.global_transform = _cached_transform

	_cached_transform = null

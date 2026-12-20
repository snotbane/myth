## Tracks and saves nodes and properties within a scene.
##
## Works hierarchically across multiple scenes.
## NOTE: Must be a direct child of the scene root, and only one can exist in any given scene.
@icon("res://addons/myth/Data/DataNode.svg")
class_name DataNode
extends Node

const BUILTIN_SCENE_EXISTS := "scene_exists"
const BUILTIN_SCENE_PATH := "scene_path"
const BUILTIN_SCENE_INTERNAL := "scene_internal"
const BUILTIN_SCENE_TRANSFORM := "scene_transform"

static func get_node_path_changed_signal_path(path: NodePath, custom_suffix := "_changed") -> NodePath:
	return NodePath(String(path) + custom_suffix) if path.get_subname_count() > 0 else ""


signal data_loaded

signal data_changed(key: StringName, value: Variant)



var resource: DataResource

var data_parent: DataNode


## If enabled, this will automatically save the resource file (up the tree) whenever a property changes.
@export
var auto_save: bool = false


@export_group("Save as File", "file_")

## If enabled, this node's resource will be saved and loaded from a file.
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "")
var file_enabled: bool

## If set, the contained [Resource] can be saved and loaded to a file, and other [DataNode]s storing this node's resource will refer to that path (rather than storing the entire resource dictionary). If unset, it is assumed that the [Resource] will exist as a nested [Resource].
@export_global_file
var file_path: String = "user://"


## If enabled, this will automatically attempt to load a [Resource] at [member file_path] on ready.
@export
var file_auto_load: bool = true

## If enabled, this will automatically create a [Resource] at [member file_path], at the time of loading, if it does not already exist.
@export
var file_auto_touch: bool = true



@export_group("Scene Data", "scene_")

## If enabled, this node will be able to save properties from the scene it belongs to.
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "")
var scene_enabled: bool

## If enabled, this Node will save whether or not it exists. If disabled, do not save this data. Use for things like player items or constructions.
@export
var scene_track_existence: bool


## Use this to manually set the internal mode of this scene, when it is instantiated as the child of another.
@export
var scene_internal: Node.InternalMode = INTERNAL_MODE_DISABLED


@export
var scene_mappings: Dictionary[String, NodePath]


var scene_exists: bool = true

var scene_owned: bool:
	get: return get_parent().owner != null and get_parent().owner.scene_file_path

var scene_path: String:
	get: return get_parent().scene_file_path

var scene_transform: Variant:
	get: return get_parent().get(&"transform")
	set(value):
		if value == null:
			return

		get_parent().transform = value


var self_key_cached: String
## The name of the key of this [DataNode] in an ancestor's [DataNode]'s resource.
func get_self_key() -> String:
	assert(data_parent != null)

	var parent_path : NodePath = data_parent.get_path_to(get_parent()).slice(1)

	if parent_path in data_parent.scene_mappings.values():
		self_key_cached = data_parent.scene_mappings.find_key(parent_path)
	else:
		self_key_cached = String(parent_path)

	return self_key_cached



func get_self_data() -> Dictionary:
	assert(data_parent != null)
	if file_enabled or data_parent == null:
		return resource.data
	else:
		if data_parent.resource.data.has(self_key_cached):
			return data_parent.resource.data[self_key_cached]
	return {}


func get_data(keys: String, default: Variant = null) -> Variant:
	var result: Variant = resource.data
	for key in keys.split("."):
		if result is not Dictionary:
			return default

		result = result.get(key, default)

	return result


func _init() -> void:
	resource = DataResource.new()


func _ready() -> void:
	if file_enabled:
		if file_auto_load:
			load_resource()

	if data_parent == null:
		data_parent = Myth.find_ancestor_sibling_of_type(self, "DataNode")
		if data_parent and not scene_owned:
			## We've just created a node manually (not via scene instantiation)
			while data_parent.resource.data.has(get_self_key()):
				## We have now entered a situation in which we (this node) is no longer owned by any scene, but its name matches a node which belongs to the parent scene. This is a problem because it will think we are talking about that node, rather than a new node. So, change the name so it gets saved as a different node.
				get_parent().name = str(absi(randi()))

			__data_changed__(null, get_self_key())

	if data_parent != null:
		get_self_key()

	push_data_to_scene()

	if scene_enabled:
		for key: String in scene_mappings:
			var sig_path := get_node_path_changed_signal_path(scene_mappings[key])
			if sig_path.is_empty():
				continue

			var sig = Myth.get_node_path_value(self, sig_path)
			if sig is Signal:
				sig.connect(__data_changed__.bind(key))

	get_parent().ready.connect(_parent_ready, CONNECT_ONE_SHOT)


func _parent_ready() -> void:
	push_scene_to_data()
	save_resource.call_deferred()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PREDELETE when scene_exists and scene_track_existence:
			if get_parent() == null:
				__freed_directly__()
				return

			var grandparent := get_parent().get_parent()
			if grandparent and grandparent.is_queued_for_deletion():
				__freed_indirectly__()
			else:
				__freed_directly__()


func __freed_indirectly__() -> void:
	pass


func __freed_directly__() -> void:
	if scene_owned:
		scene_exists = false
		__data_changed__(scene_exists, name + ":scene_exists")
	else:
		clear_self_in_data_parent()


func clear_self_in_data_parent() -> void:
	if data_parent:
		data_parent.resource.data.erase(self_key_cached)
		if auto_save:
			data_parent.save_resource()


func clear_path(path: NodePath) -> void:
	if data_parent:
		resource.data.erase("")


func save_resource():
	if file_enabled:
		var err := ResourceSaver.save(resource, file_path)
		if err:
			printerr(error_string(err))
	elif data_parent:
		data_parent.save_resource()


func load_resource():
	if FileAccess.file_exists(file_path):
		resource = ResourceLoader.load(file_path)

	elif file_auto_touch:
		save_resource()

	if resource == null:
		printerr("Error while loading resource at path: ", file_path)
		return

	manifest_data()

	data_loaded.emit()


func localize_key_to_path(key: String) -> String:
	return scene_mappings.get(key, key)


## Happens at the root data node level, when a file is loaded.
func manifest_data() -> void:
	for key: String in resource.data:
		var path := NodePath("../" + localize_key_to_path(key))

		if get_node_or_null(path) == null or path.get_subname_count() > 0:
			continue

		var node : Node = get_node_or_null(path)
		var value = resource.data[key]
		var sub_data : Dictionary

		if node == null:
			if value is String:
				sub_data = (load(value) as DataResource).data

			elif value is Dictionary:
				sub_data = value

			else:
				assert(false, "Unimplemented data value type (expected String or Dictionary).")

			var parent: Node = get_node(path.slice(0, -1))
			var child_scene: PackedScene = load(sub_data[name + ":" + BUILTIN_SCENE_PATH])
			node = child_scene.instantiate()
			node.name = path.get_name(path.get_name_count() - 1)
			parent.add_child.call_deferred(
				node,
				false,
				sub_data.get(
					name + ":" + BUILTIN_SCENE_INTERNAL,
					INTERNAL_MODE_DISABLED
				)
			)

		var key_data_node : DataNode = Myth.find_child_of_type(node, "DataNode")
		if key_data_node == null:
			continue

		key_data_node.data_parent = self

		if value is String:
			key_data_node.file_enabled = true
			key_data_node.file_path = value
			if sub_data:
				key_data_node.resource.data = sub_data
				key_data_node.file_auto_load = false
			else:
				key_data_node.file_auto_load = true

		elif value is Dictionary:
			key_data_node.resource.data = value
			key_data_node.manifest_data()

		else:
			assert(false, "Unimplemented data value type (expected String or Dictionary).")


func push_data_to_scene() -> void:
	if resource == null:
		printerr("DataResource for '%s' is null while pushing resource to scene." % self_key_cached)
		return

	if scene_enabled:
		for key: String in resource.data:
			push_data_to_path(key)

		if scene_track_existence and not scene_exists:
			get_parent().queue_free()


func push_data_to_path(key: String) -> void:
	var value = resource.data[key]
	if value is NodePath:
		value = get_node(value)

	var path := NodePath(localize_key_to_path(key)).slice(1)

	if path.get_subname_count() > 0:
		Myth.set_node_path_value(get_parent(), path, value)
	elif value is Dictionary:
		var node := get_parent().get_node_or_null(path)
		if node == null:
			return

		_push_node_data_dictionary(node, value)


func push_scene_to_data() -> void:
	if resource == null:
		printerr("DataResource for '%s' is null while pushing scene to resource." % self_key_cached)
		return

	resource.data = {}

	if scene_track_existence:
		if scene_owned:
			_push_path_to_data_internal(BUILTIN_SCENE_EXISTS)
		else:
			_push_path_to_data_internal(BUILTIN_SCENE_INTERNAL)
			_push_path_to_data_internal(BUILTIN_SCENE_PATH)

		if scene_transform != null:
			_push_path_to_data_internal(BUILTIN_SCENE_TRANSFORM)

	for key: String in scene_mappings:
		push_path_to_data(scene_mappings[key])


func _push_path_to_data_internal(prop_name: String) -> void:
	resource.data[String(name + ":" + prop_name)] = Myth.get_node_path_value(self, NodePath(".:" + prop_name))


func push_path_to_data(path: NodePath) -> void:
	var value: Variant

	if path.get_subname_count():
		value = Myth.get_node_path_value(self, path)
		## This is talking about a path to a value inside a node (we want to store the reference to the node).
		if value is Node:
			value = get_path_to(value)
	else:
		value = get_node_or_null(path)
		## This is talking about a path to an actual node (we want to store the node's values).
		if value is Node:
			value = _get_node_data_dictionary(value)


	var key = scene_mappings.find_key(path)
	if key == null:
		key = String(path.slice(1))

	resource.data[key] = value


func _get_node_data_dictionary(node: Node) -> Dictionary:
	var result := {}
	for prop in node.get_property_list():
		if not _filter_node_prop(prop):
			continue

		var value = node.get(prop.name)

		if value is Node:
			value = node.get_path_to(value)

		result[prop.name] = value
	return result


## Override this method to filter a property's usage. The default method filters for [PROPERTY_USAGE_STORAGE] and [PROPERTY_USAGE_SCRIPT_VARIABLE].
func _filter_node_prop(prop: Dictionary) -> bool:
	var USAGE := PROPERTY_USAGE_STORAGE | PROPERTY_USAGE_SCRIPT_VARIABLE
	return prop.usage & USAGE == USAGE


func _push_node_data_dictionary(node: Node, dict: Dictionary) -> void:
	for prop_name: String in dict:
		var value = dict[prop_name]

		if value is NodePath:
			value = node.get_node_or_null(value)

		node.set(prop_name, value)


func __data_changed__(value: Variant, key: String) -> void:
	if is_inside_tree():
		push_scene_to_data()

	data_parent.resource.data[self_key_cached] = resource.data

	if auto_save:
		save_resource()

	data_changed.emit(key, value)

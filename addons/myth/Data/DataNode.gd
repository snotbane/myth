## Allows you to save specific Node properties in a resource to be transferred between sessions or scenes.
@icon("res://addons/myth/Data/DataNode.svg")
# @tool
class_name DataNode
extends Node

const BUILTIN_SCENE_EXISTS := "scene_exists"
const BUILTIN_PROPERTY_NAMES : PackedStringArray = []

static func get_node_path_changed_signal_path(path: NodePath, custom_suffix := "_changed") -> NodePath:
	return NodePath(String(path) + custom_suffix)


signal data_changed


var scene_exists: bool = true
var scene_path: String
var scene_transform: Variant = null


var data_parent: DataNode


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

## If enabled, this node will be able to save resource from the scene it belongs to.
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "")
var scene_enabled: bool

## If enabled, this Node will save whether or not it exists. If disabled, do not save this data. Use for things like player items or constructions.
@export
var scene_track_existence: bool

@export
var scene_paths: Array[NodePath]


var parent_is_scene_root: bool:
	get: return not get_parent().scene_file_path.is_empty()

var parent_key: String:
	get: return String(data_parent.get_path_to(get_parent()).slice(1) if data_parent else "<ROOT>")

var resource: DataResource


func _init() -> void:
	resource = DataResource.new()


func _get_configuration_warnings() -> PackedStringArray:
	var result := PackedStringArray()

	if not parent_is_scene_root:
		result.push_back("DataNode must be the direct child of a scene root.")

	var sibling_count: int = Myth.find_children_of_type(get_parent(), "DataNode").size()
	if sibling_count > 1:
		result.push_back("DataNode must be the only one in the scene.")

	return result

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
	scene_exists = false
	__data_changed__()


func _enter_tree() -> void:
	if file_enabled:
		if file_auto_load:
			load_resource()


func _ready() -> void:
	if data_parent == null:
		data_parent = Myth.find_ancestor_sibling_of_type(self, "DataNode")

	get_parent().ready.connect(_parent_ready, CONNECT_ONE_SHOT)

	push_resource_to_scene()

	if scene_enabled:
		for path in scene_paths:
			var sig_path := get_node_path_changed_signal_path(path)
			var sig = Myth.get_node_path_value(self, sig_path)
			if sig is Signal:
				sig.connect(__data_changed__)



func _parent_ready() -> void:
	print(parent_key, " node ready")


func load_resource():
	if FileAccess.file_exists(file_path):
		resource = ResourceLoader.load(file_path)

	elif file_auto_touch:
		resource = DataResource.new()
		save_resource()

	if resource == null:
		printerr("Error while loading resource at path: ", file_path)
		return

	push_data_to_children()


func save_resource():
	var err := ResourceSaver.save(resource, file_path)
	if err:
		printerr(error_string(err))


func push_data_to_children() -> void:
	print(parent_key, " data ready")

	for k: String in resource.data:
		var k_path := NodePath("../" + k)
		if k.contains(":"):
			continue

		var k_node : Node = get_node_or_null(k_path)
		var value = resource.data[k]

		if k_node == null:
			var parent_path := NodePath

			## Needs instantiation
			pass

			k_node = get_node_or_null(k_path)
			if k_node == null:
				printerr("Node '%s' not found, this entry will be deleted." % k)
				continue

			# k_node.name = k_path.get_name(k_path.get_name_count() - 1)
		assert(k_node != null)

		var k_data : DataNode = Myth.find_child_of_type(k_node, "DataNode")

		if k_data is DataNode:
			k_data.data_parent = self

			if value is String:
				k_data.file_enabled = true
				k_data.file_auto_load = true
				k_data.file_path = value

			elif value is Dictionary:
				k_data.resource.data = value
				k_data.push_data_to_children()

			else:
				assert(false, "Unimplemented data value type (expected String or Dictionary).")


		else:
			assert(false, "Unimplemented node key type (expected DataNode).")


func push_resource_to_scene() -> void:
	if resource == null:
		printerr("DataResource for '%s' is null while pushing resource to scene." % parent_key)
		return

	if scene_enabled:
		for key: String in resource.data:
			push_resource_to_path(key)

		if scene_track_existence and not scene_exists:
			get_parent().queue_free()


func push_resource_to_path(key: String) -> void:
	var value = resource.data[key]
	if value is NodePath:
		value = get_node(value)

	Myth.set_node_path_value(get_parent(), NodePath(key), value)


func push_scene_to_resource() -> void:
	if resource == null:
		printerr("DataResource for '%s' is null while pushing scene to resource." % parent_key)
		return

	resource.data = {}

	if scene_track_existence:
		resource.data[String(name + ":" + BUILTIN_SCENE_EXISTS)] = Myth.get_node_path_value(self, NodePath(".:" + BUILTIN_SCENE_EXISTS))

	for prop_name in BUILTIN_PROPERTY_NAMES:
		resource.data[String(name + ":" + prop_name)] = Myth.get_node_path_value(self, NodePath(".:" + prop_name))

	for path in scene_paths:
		push_path_to_resource(path)


func push_path_to_resource(path: NodePath) -> void:
	var value = Myth.get_node_path_value(self, path)
	if value is Node:
		value = get_path_to(value)

	resource.data[String(path.slice(1))] = value


func __data_changed__(_value = null) -> void:
	print(parent_key, " data changed")

	push_scene_to_resource()
	data_parent.resource.data[parent_key] = resource.data
	data_parent.save_resource()

	data_changed.emit()


func clear_all_data() -> void:
	if data_parent:
		data_parent.resource.data.erase(parent_key)
		data_parent.save_resource()


func clear_path(path: NodePath) -> void:
	if data_parent:
		resource.data.erase("")

class_name Saveable
extends Component

static func get_node_path_changed_signal_path(path: NodePath, custom_suffix := "_changed") -> NodePath:
	return NodePath(String(path) + custom_suffix)


signal data_changed


@export var property_paths: Array[NodePath]

var parent_is_scene_root: bool:
	get: return not get_parent().scene_file_path.is_empty()

## Used to destroy the parent if it does exist in the scene, but not in the save file. Only valid if [member parent_is_scene_root] is true.
@export_storage
var parent_exists: bool = true


var data_node: DataNode

var self_key: String:
	get: return String(data_node.get_path_to(get_parent()))

func push_data() -> Dictionary:
	var result := {}

	for path in property_paths:
		result[String(path)] = Myth.get_node_path_value(self, path)

	return result


func pull_data(data: Dictionary) -> void:
	for path in property_paths:
		if data.has(String(path)):
			Myth.set_node_path_value(self, path, data[String(path)])


func _ready() -> void:
	super._ready()

	for path in property_paths:
		var sig_path := get_node_path_changed_signal_path(path)
		var sig = Myth.get_node_path_value(self, sig_path)
		if sig is Signal:
			sig.connect(__data_changed__)

	data_node = Myth.find_ancestor_sibling_of_type(self, "DataNode")

	if data_node and data_node.resource.props.has(self_key):
		pull_data(data_node.resource.props[self_key])


func __data_changed__(_value = null) -> void:
	if data_node:
		data_node.resource.props[self_key] = push_data()
		data_node.save_data()
		print("Pushed data to ", data_node)

	data_changed.emit()

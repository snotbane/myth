## Creates a connection to a [Resource] located on the device (usually `user://`).
@icon("res://addons/myth/Data/DataNode.svg")
class_name DataNode
extends Node

@export_global_file
var file_path: String


## If enabled, this will automatically attempt to load a [Resource] at [member file_path] on ready.
@export
var auto_load: bool

## If enabled, this will automatically create a [Resource] at [member file_path], at the time of loading, if it does not already exist.
@export
var auto_touch: bool


var data: Resource


func _ready() -> void:
	if auto_load:
		load_data()


func load_data():
	if FileAccess.file_exists(file_path):
		data = ResourceLoader.load(file_path)

	elif auto_touch:
		data = create_data()
		save_data()


func create_data() -> Resource:
	return DataResource.new()


func save_data():
	ResourceSaver.save(data, file_path)

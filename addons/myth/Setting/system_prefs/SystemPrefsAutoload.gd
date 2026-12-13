@icon("res://addons/myth/Setting/system_prefs/SystemPrefs.svg")
extends Node

func _on_data_changed(key: StringName, value: Variant) -> void:
	print("SystemPrefs :: ")
	print("%s -> %s" % [key, str(value)])


func _on_data_loaded(data: DataNode) -> void:
	var root_window := get_tree().root
	var root_viewport := root_window.get_viewport()

	root_window.mode = data.get_data()
	root_window.content_scale_factor = data.get_data("ui_scale", 1.0)

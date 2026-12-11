@icon("res://addons/myth/Setting/system_prefs/SystemPrefs.svg")
extends Node

func _on_data_changed(key: StringName, value: Variant) -> void:
	print("SystemPrefs :: ")
	print("%s -> %s" % [key, str(value)])


func _on_data_loaded(data: DataNode) -> void:
	print("SystemPrefs :: ")

	print(data.resource.data)

	print("get_tree(): ", get_tree())
	print("get_tree().root: ", get_tree().root)

	get_tree().root.content_scale_factor = data.get_data("ui_scale", 1.0)

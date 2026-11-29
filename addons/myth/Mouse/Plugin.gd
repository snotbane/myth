@tool
extends MythPlugin

func _get_myth_plugin_id() -> String:
	return "mouse"

func _enter_tree() -> void:
	super._enter_tree()

	add_project_setting(
		"myth/mouse/mouse_mode_default",
		TYPE_INT,
		Input.MOUSE_MODE_VISIBLE,
		PROPERTY_HINT_ENUM,
		"Visible:0,Hidden:1,Captured:2,Confined:3,Confined Hidden:4"
	)

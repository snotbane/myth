@tool
extends MythPlugin

func _enter_tree() -> void:
	add_project_setting(
		"myth/mouse/_plugin_enabled",
		TYPE_BOOL,
		false,
	)

	set_project_setting("myth/mouse/_plugin_enabled", true)

	add_project_setting(
		"myth/mouse/mouse_mode_default",
		TYPE_INT,
		Input.MOUSE_MODE_VISIBLE,
		PROPERTY_HINT_ENUM,
		"Visible:0,Hidden:1,Captured:2,Confined:3,Confined Hidden:4"
	)


func _exit_tree() -> void:
	set_project_setting("myth/mouse/_plugin_enabled", false)

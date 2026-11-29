## Simple node which can pauses the scene tree.
@icon("res://addons/myth/GamePauser/GamePauser.svg")
class_name GamePauser
extends Component

signal pause_changed(new_value: bool)


var paused: bool:
	get: return get_tree().paused
	set(value):
		if not enabled or paused == value:
			return

		get_tree().paused = value
		pause_changed.emit(value)


func pause() -> void:
	paused = true

func unpause() -> void:
	paused = false

func toggle_paused() -> void:
	paused = not paused

func set_paused(value: bool) -> void:
	paused = value


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

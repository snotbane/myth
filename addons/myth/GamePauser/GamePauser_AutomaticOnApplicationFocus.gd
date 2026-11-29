extends GamePauser

var already_paused: bool

func _notification(what: int) -> void:
	if not enabled:
		return

	match what:
		NOTIFICATION_APPLICATION_FOCUS_IN:
			if not already_paused:
				unpause()

		NOTIFICATION_APPLICATION_FOCUS_OUT:
			already_paused = paused
			if not already_paused:
				pause()

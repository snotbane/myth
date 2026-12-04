extends PauseComponent

func _notification(what: int) -> void:
	if not enabled:
		return

	match what:
		NOTIFICATION_APPLICATION_FOCUS_IN:
			unpause()

		NOTIFICATION_APPLICATION_FOCUS_OUT:
			pause()

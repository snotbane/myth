## Plays audio when a node is destroyed, and then delete the [AudioStreamPlayer] when it is finished.
##
## If the parent is an [AudioStreamPlayer] of some kind, this automatically sets up connections such that (1) the audio plays when rescued, and (2) the player is destroyed once finished.
class_name RescueComponent_For_AudioStreamPlayer
extends RescueComponent


## If enabled, this will also control the visibility of the node. It will be hidden only when playing audio.
@export
var hide_and_show: bool


func _ready() -> void:
	super._ready()

	if (
		parent is not AudioStreamPlayer
		and parent is not AudioStreamPlayer2D
		and parent is not AudioStreamPlayer3D
	):
		disable()

	if hide_and_show and parent.has_method(&"hide"):
		parent.hide()


func _rescued() -> void:
	if hide_and_show and parent.has_method(&"show"):
		parent.show()

	parent.play()
	parent.finished.connect(parent.queue_free, CONNECT_ONE_SHOT)

## [Component] that instantly destroys its parent if conditions are not met, trying as best as it can to act as if the parent never existed.
@abstract
@icon("res://addons/myth/_base/Qualification/QualifyingComponent.svg")
class_name QualifyingComponent
extends Component

enum {
	ANY_PRESENT,
	ALL_PRESENT,
	NANY_PRESENT,
	NONE_PRESENT,
}


## Determines if this [Component]'s parent should be active
@export_enum("Any present", "All present", "Any not present", "All not present")
var active_when: int = ANY_PRESENT

## This determines which action to perform on [member parent], if the criteria are not met.
@export_enum("Queue Free", "Hide", "Do Nothing")
var inactive_action: int = 0


func _activate(active: bool) -> void:
	match inactive_action:
		0 when not active:
			parent.queue_free()
		1:
			assert(parent.get(&"visible") is bool, "The parent must have a [visible: bool] property.")
			parent.visible = active


func _ready() -> void:
	if enabled and _features_are_valid():
		_activate(_features_are_active())

	if _get_queue_free_on_ready():
		queue_free()


func _get_queue_free_on_ready() -> bool:
	return true


@abstract
func _features_are_valid() -> bool


@abstract
func _features_are_active() -> bool

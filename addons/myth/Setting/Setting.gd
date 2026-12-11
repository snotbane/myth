## A unifiable Control to handle user-defined values.
##
## Supports a handful of child controls.
@icon("res://addons/myth/Setting/Setting.svg")
@tool
class_name Setting
extends HBoxContainer


class ChildHandler \
extends Object:
	var setup: Callable
	var get_value: Callable
	var set_value: Callable
	var qualify: Callable

	func _init(
		__setup__: Callable,
		__get_value__: Callable,
		__set_value__: Callable,
		__qualify__: Callable = Callable(),
	) -> void:
		setup = __setup__
		get_value = __get_value__
		set_value = __set_value__
		qualify = __qualify__


## Use this to define custom implementations for setting up a child. Each entry in the dictionary should be a [String] key with a [Callable] value. The [Callable] should be a static function set up like so: `func(this: Setting, child: Control) -> void`
func _get_custom_child_handlers() -> Dictionary:
	return {}


static var CHILD_HANDLERS : Dictionary = {
	"OptionButton": ChildHandler.new(
		## setup
		(func(this: Setting, child: OptionButton) -> void:
			child.item_selected.connect(this.__on_child_value_changed__.unbind(1))
			),

		## get_value
		(func(child: OptionButton) -> Variant:
			return child.get_selected_id()
			),

		## set_value
		(func(child: OptionButton, value: Variant) -> void:
			for opt in child.item_count:
				if child.get_item_id(opt) == value:
					child.selected = opt
					child.item_selected.emit(child.selected)
					break
			),
		),


	"Range": ChildHandler.new(
		## setup
		(func(this: Setting, child: Range) -> void:
			if child is Slider:
				child.drag_ended.connect(this.__on_child_value_changed__.unbind(1))
			else:
				child.value_changed.connect(this.__on_child_value_changed__.unbind(1))
			),

		## get_value
		(func(child: Range) -> Variant:
			return child.value
			),

		## set_value
		(func(child: Range, value: Variant) -> void:
			child.value = value
			),
	),


	"BaseButton": ChildHandler.new(
		## setup
		(func(this: Setting, child: BaseButton) -> void:
			child.toggled.connect(this.__on_child_value_changed__.unbind(1))
			),

		## get_value
		(func(child: BaseButton) -> Variant:
			return child.button_pressed
			),

		## set_value
		(func(child: BaseButton, value: Variant) -> void:
			child.button_pressed = value
			),

		## qualify
		(func(this: Setting, child: BaseButton) -> bool:
			return child.toggle_mode
			),
	),

	"InputBinder": ChildHandler.new(
		## setup
		(func(this: Setting, child: InputBinder) -> void:
			child.action_data_changed.connect(this.__on_child_value_changed__)
			),

		## get_value
		(func(child: InputBinder) -> Variant:
			return child.action_data
			),

		## set_value
		(func(child: InputBinder, value: Variant) -> void:
			child.action_data = value
			),
	),


	"SensitivityBinder": ChildHandler.new(
		## setup
		(func(this: Setting, child: SensitivityBinder) -> void:
			child.dynamic_value_changed.connect(this.__on_child_value_changed__)
			),

		## get_value
		(func(child: SensitivityBinder) -> Variant:
			return child.dynamic_value
			),

		## set_value
		(func(child: SensitivityBinder, value: Variant) -> void:
			child.dynamic_value = value
			),
	),
}


signal reseted

signal child_value_changed(value: Variant)


func _init() -> void:
	label = Label.new()
	label.name = &"setting_label"
	label.text = "New Setting"
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label, false, INTERNAL_MODE_FRONT)

	separator = HSeparator.new()
	separator.self_modulate = Color.TRANSPARENT
	separator.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(separator, false, INTERNAL_MODE_FRONT)

	reset_button = TextureButton.new()
	reset_button.stretch_mode = TextureButton.STRETCH_KEEP_CENTERED
	reset_button.texture_normal = preload("res://addons/myth/_asset/icon/Reset.svg")
	reset_button.texture_hover = preload("res://addons/myth/_asset/icon/ResetHover.svg")
	reset_button.texture_disabled = preload("res://addons/myth/_asset/icon/ResetDisabled.svg")
	reset_button.add_theme_icon_override("disabled_icon", Texture2D.new())
	add_child(reset_button, false, INTERNAL_MODE_BACK)

	reset_button.pressed.connect(reset)


var child_handler: ChildHandler

var child: Control:
	set(value):
		if child == value:
			return

		child = value
		child_handler = null

		if child == null:
			return

		var handlers := _get_custom_child_handlers().merged(CHILD_HANDLERS)
		for type: String in handlers:
			if not Myth.is_value_of_type(child, type, false):
				continue

			if not (
				handlers[type].qualify.is_null()
				or handlers[type].qualify.call(self, child)
			):
				continue

			child_handler = handlers[type]
			child_handler.setup.call(self, child)

			break


var initial_value: Variant

var child_value: Variant:
	get:
		return child_handler.get_value.call(child) if child_handler else null

	set(value):
		if child_value == value:
			return

		if not is_node_ready():
			await ready

		if child_handler:
			child_handler.set_value.call(child, value)

		__on_child_value_changed__()


func __on_child_value_changed__() -> void:
	refresh_reset()
	child_value_changed.emit(child_value)


@export_group("Reset", "reset_")

var reset_button: BaseButton

## If enabled, a reset_button button will be available to reset_button the child's value to the value as defined in the scene. The button will become visible if the value changes.
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "")
var reset_enabled: bool = true:
	get: return reset_button.visible
	set(value): reset_button.visible = value

var reset_available: bool = false:
	get: return not reset_button.disabled
	set(value): reset_button.disabled = not value


@export_group("Label", "label_")

var label: Label
var separator: HSeparator

@export_custom(PROPERTY_HINT_GROUP_ENABLE, "")
var label_enabled: bool = true:
	get: return label.visible
	set(value): label.visible = value

@export
var label_text: String = "New Setting":
	get: return label.text
	set(value): label.text = value


@export
var label_label_settings: LabelSettings:
	get: return label.label_settings
	set(value): label.label_settings = value


func _ready() -> void:
	for c in get_children():
		if c is not Control:
			continue

		child = c
		if child_handler != null:
			break

	if child_handler == null:
		printerr("No valid child (or associated handler) could be found for Setting '%s'" % name)
		return

	initial_value = child_value

	if Engine.is_editor_hint():
		return

	refresh_reset()


func reset() -> void:
	child_value = initial_value


func refresh_reset() -> void:
	reset_available = not deep_equals(initial_value, child_value)


static func deep_equals(a: Variant, b: Variant) -> bool:
	if a is Array and b is Array:
		if a.size() != b.size():
			return false

		for i in a.size():
			if not deep_equals(a[i], b[i]):
				return false

		return true

	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false

		var ak : Array = a.keys()
		var bk : Array = b.keys()

		for k in ak:
			if not bk.has(k) or not deep_equals(a[k], b[k]):
				return false

		return true

	if a is InputEvent and b is InputEvent:
		return a.is_match(b)

	return a == b

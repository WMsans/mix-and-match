@tool
class_name LevelBrush
extends HBoxContainer
## Material brush bar and pure stroke operations for the level editor.

enum Tool { NONE, BRUSH, RECT, LINE, FILL, PICK }

const AIR := Color(0, 0, 0, 0)
const TOOL_LABELS := {
	Tool.BRUSH: "Brush",
	Tool.RECT: "Rect",
	Tool.LINE: "Line",
	Tool.FILL: "Fill",
	Tool.PICK: "Pick",
}

var tool: Tool = Tool.NONE
# Control already has `size: Vector2`; brush width uses brush_size.
var brush_size: int = 1:
	set(value):
		brush_size = clampi(value, 1, 64)
var color: Color = Color.WHITE

var _palette: Dictionary = {}
var _swatches: HBoxContainer
var _tool_buttons: Dictionary = {}
var _size_box: SpinBox
var _built := false


static func apply(img: Image, tool: Tool, from: Vector2i, to: Vector2i, size: int, color: Color) -> Rect2i:
	match tool:
		Tool.BRUSH:
			return MatterPaint.brush(img, to, size, color)
		Tool.RECT:
			var lo := Vector2i(mini(from.x, to.x), mini(from.y, to.y))
			var hi := Vector2i(maxi(from.x, to.x), maxi(from.y, to.y))
			return MatterPaint.rect(img, Rect2i(lo, hi - lo + Vector2i.ONE), color)
		Tool.LINE:
			return MatterPaint.line(img, from, to, size, color)
		Tool.FILL:
			return MatterPaint.fill(img, to, color)
		_:
			return Rect2i()


func set_palette(palette: Dictionary) -> void:
	_palette = palette.duplicate()
	_ensure_built()
	_rebuild_swatches()


func _ready() -> void:
	_ensure_built()
	_rebuild_swatches()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_swatches = HBoxContainer.new()
	add_child(_swatches)
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for value: Tool in [Tool.BRUSH, Tool.RECT, Tool.LINE, Tool.FILL, Tool.PICK]:
		var button := Button.new()
		button.text = TOOL_LABELS[value]
		button.toggle_mode = true
		button.button_group = group
		button.toggled.connect(_on_tool_toggled.bind(value))
		add_child(button)
		_tool_buttons[value] = button
	var separator := VSeparator.new()
	add_child(separator)
	var label := Label.new()
	label.text = "Size"
	add_child(label)
	_size_box = SpinBox.new()
	_size_box.min_value = 1
	_size_box.max_value = 64
	_size_box.value = brush_size
	_size_box.value_changed.connect(_on_size_changed)
	add_child(_size_box)


func _rebuild_swatches() -> void:
	if _swatches == null:
		return
	for child: Node in _swatches.get_children():
		child.free()
	_swatches.add_child(_swatch_button(AIR, "Air"))
	for swatch: Variant in _palette:
		var c: Color = swatch
		var material: StringName = _palette[swatch]
		_swatches.add_child(_swatch_button(c, String(material)))


func _swatch_button(c: Color, label: String) -> Button:
	var button := Button.new()
	button.tooltip_text = label
	button.custom_minimum_size = Vector2(20, 20)
	if c.a == 0.0:
		button.text = label
		button.custom_minimum_size = Vector2(32, 20)
	var style := StyleBoxFlat.new()
	style.bg_color = c
	style.border_color = Color(0, 0, 0, 0.6)
	style.set_border_width_all(1)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(_on_swatch_pressed.bind(c))
	return button


func _on_swatch_pressed(c: Color) -> void:
	color = c


func _on_tool_toggled(pressed: bool, value: Tool) -> void:
	if pressed:
		tool = value
	elif tool == value:
		tool = Tool.NONE


func _on_size_changed(value: float) -> void:
	brush_size = int(value)

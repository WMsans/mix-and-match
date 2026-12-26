@tool
class_name WordText
extends RefCounted
## The text on a word tile, as big as fits. AutoSizeLabel picks the font size; the text is then drawn straight
## onto the tile, so carried words and home glyphs, which have no nodes of their own, look the same.

## Words this long always take two lines, as in Baba Is You; one letter shorter, only if that makes them bigger.
const SPLIT_FROM := 5
const MAX_FONT := 12
## Words are all capitals: the second line moves up into the room under the first one's letters.
const LINE_SPACING := -3
## Cells kept clear left and right, so letters never touch the tile's outline.
const MARGIN := 1.0
## Height of a capital, in font sizes.
const CAPITAL := 0.72

static var _layouts := {}  # [text, box] -> [lines, font size]


static func lines(text: String, box: Vector2) -> PackedStringArray:
	return _layout(text, box)[0]


static func font_size(text: String, box: Vector2) -> int:
	return _layout(text, box)[1]


static func draw(item: CanvasItem, rect: Rect2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var size := font_size(text, rect.size)
	var parts := lines(text, rect.size)
	var step := font.get_height(size) + LINE_SPACING
	var capital := CAPITAL * size
	var y := rect.get_center().y + (capital - step * (parts.size() - 1)) / 2.0
	for part in parts:
		item.draw_string(font, Vector2(rect.position.x, y), part, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, color)
		y += step


## Call it while drawing or later: sizing needs the scene tree, which takes no children while it is being set up.
static func _layout(text: String, box: Vector2) -> Array:
	var key := [text, box]
	if not _layouts.has(key):
		var half := text.length() / 2
		var room := box - Vector2(2.0 * MARGIN, 0)
		var whole := PackedStringArray([text])
		var split := PackedStringArray([text.left(half), text.substr(half)])
		var best := whole if text.length() < SPLIT_FROM else split
		var size := _fit(best, room)
		if text.length() == SPLIT_FROM - 1 and _fit(split, room) > size:
			best = split
			size = _fit(split, room)
		_layouts[key] = [best, size]
	return _layouts[key]


static func _fit(parts: PackedStringArray, box: Vector2) -> int:
	var label := AutoSizeLabel.new()
	label.force_default_settings()  # wrapping and clipping before the size, or the label grows to its text
	label.add_theme_font_override("font", ThemeDB.fallback_font)
	label.add_theme_constant_override("line_spacing", LINE_SPACING)
	label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())  # the editor's theme pads its labels
	label.min_font_size = 1
	label.max_font_size = MAX_FONT
	label.text = "\n".join(parts)
	(Engine.get_main_loop() as SceneTree).root.add_child(label)  # outside the tree it lays out no lines
	label.size = box
	label.do_resize_text()
	var size := label.get_theme_font_size("font_size")
	# It takes a line broken inside a word (DOW/N) for a fit as long as every line shows: go on down.
	while size > 2 and label.get_line_count() > parts.size():
		label.max_font_size = size - 1
		label.do_resize_text()
		size = label.get_theme_font_size("font_size")
	label.free()
	return size

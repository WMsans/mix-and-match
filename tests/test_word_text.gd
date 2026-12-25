extends RefCounted

const BOX := Vector2(16, 16)


func test_long_words_split_evenly() -> bool:
	return (WordText.lines("1", BOX) == PackedStringArray(["1"]) and WordText.lines("JUMP", BOX) == PackedStringArray(["JUMP"])
		and WordText.lines("GROUND", BOX) == PackedStringArray(["GRO", "UND"])
		and WordText.lines("NEEDS", BOX) == PackedStringArray(["NE", "EDS"])
		and WordText.lines("DOWN", BOX) == PackedStringArray(["DO", "WN"]))  # bigger than on one line


## Every word fits the tile it is drawn on, line by line, and stays big enough to read.
func test_every_word_fits() -> bool:
	var ok := true
	for word: StringName in LevelLoader.VOCABULARY:
		var size := WordText.font_size(String(word), BOX)
		var lines := WordText.lines(String(word), BOX)
		var font := ThemeDB.fallback_font
		if size < 6 or font.get_height(size) * lines.size() + WordText.LINE_SPACING * (lines.size() - 1) > BOX.y:
			print("  %s: font %d, %d lines" % [word, size, lines.size()])
			ok = false
		for line in lines:
			var width := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			if width > BOX.x:
				print("  %s: '%s' is %s wide at %d" % [word, line, width, size])
				ok = false
	return ok


func test_short_words_are_bigger() -> bool:
	return WordText.font_size("IS", BOX) > WordText.font_size("COYOTE", BOX)

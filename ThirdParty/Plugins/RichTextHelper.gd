extends RefCounted
## Static utility class for stripping Unity rich text tags.
## Ported from the C# WordFilter.StringExt class.

const KNOWN_COLORS := [
	"black",
	"orange",
	"purple",
	"yellow",
	"red",
	"green",
	"blue",
	"white"
]

const KNOWN_OPENING_TAGS := [
	"i",
	"b",
	"br",
	"s",
	"strikethrough",
	"sub",
	"sup",
	"u"
]

const KNOWN_CLOSING_TAGS := [
	"color",
	"i",
	"b",
	"s",
	"strikethrough",
	"sub",
	"sup",
	"u"
]


static func _parser_trim(current: int, text: String) -> int:
	## Returns the index of the next '<' or '>' at or after `current`.
	for i in range(current, text.length()):
		var char_code: int = text.unicode_at(i)
		if char_code == 60 or char_code == 62:  # '<' or '>'
			return i
	return text.length()


static func _try_parse_start_color_tag(tag: String) -> bool:
	## Checks if a tag is a valid color start tag like 'color=red' or 'color=#FFFFFF'.
	if not tag.begins_with("color") or not tag.contains("="):
		return false
	var eq_index: int = tag.find("=")
	var color: String = tag.substr(eq_index + 1, tag.length() - eq_index - 1)
	color = color.strip_edges()
	if color.begins_with("\"") and color.ends_with("\""):
		color = color.substr(1, color.length() - 2)
	if color in KNOWN_COLORS:
		return true
	if color.length() != 7 and color.length() != 9:
		return false
	if color[0] != "#":
		return false
	return _try_parse_hex(color)


static func _try_parse_hex(color: String) -> bool:
	## Validates a hex color string like '#RRGGBB' or '#RRGGBBAA'.
	if color.length() != 7 and color.length() != 9:
		return false
	if color[0] != "#":
		return false
	for i in range(1, color.length()):
		var c: int = color.unicode_at(i)
		# 0-9
		if c >= 48 and c <= 57:
			continue
		# A-Z
		if c >= 65 and c <= 90:
			continue
		# a-z
		if c >= 97 and c <= 122:
			continue
		return false
	return true


static func _parse_start_tag(tag: String) -> bool:
	## Checks if a tag is a valid opening tag (including color or hex).
	if _try_parse_hex(tag):
		return true
	if tag.begins_with("color"):
		return _try_parse_start_color_tag(tag)
	return tag in KNOWN_OPENING_TAGS


static func _parse_end_tag(tag: String) -> bool:
	## Checks if a tag is a valid closing tag.
	return tag in KNOWN_CLOSING_TAGS


static func strip_rich_text(text: String) -> String:
	## Removes Unity rich text tags from the input string.
	var result := ""
	var i := 0
	while i < text.length():
		var character: String = text[i]
		var next_index: int = _parser_trim(i + 1, text)
		if next_index < text.length() and character == "<" and text[next_index] == ">":
			if text[i + 1] == "/":
				var tag: String = text.substr(i + 2, next_index - (i + 2))
				if _parse_end_tag(tag):
					i = next_index + 1
					continue
			else:
				var tag: String = text.substr(i + 1, next_index - (i + 1))
				if _parse_start_tag(tag):
					i = next_index + 1
					continue
		result += text.substr(i, next_index - i)
		i = next_index
	return result
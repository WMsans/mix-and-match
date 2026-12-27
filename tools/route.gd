class_name Route
extends RefCounted
## A playtest route: one step per line, `#` starts a comment. Coordinates are cells of the room the
## player is in when the step starts; a word, slot, door, lift or crate is named <room>/<node>.
## `HELP` lists every step. Parsing only; RouteRunner plays it.

const HELP := """Setup, before `begin`:
  start <room> <entrance>
  put <room>/<word> <room>/<slot>      put <room>/<word> hands
  put <room>/<word> <x> <y>            (loose, its centre in cells of the start room)
  add <WORD> <room>/<slot>             add <WORD> hands
      (a loose word no room holds; later steps name it <start room>/Added1, Added2, ...; its home is the
      free spot nearest the start entrance)
  set <room>/<door, lift or crate> <x> <y>
  begin [deaths=N]                     (from here on, only key presses; N deaths are allowed)
Moves:
  walk <x>    walk left|right          (left, right: until blocked)
  jump [left|right] [short]            (until landing)
  jump <x>    leap <from x> <to x>     (steer to x; leap: run up and jump at from x)
  dash <dir>    duck <ticks>    climb <dir> <ticks>    look <dir> <ticks>
  grab [WORD] [alone]    throw <dir>    setdown
  restart [long]                       (long: held on until the room's loose words go home)
  keys <key+key> <ticks>               (left right up down jump dash grab look restart)
Waits (each step fails after 10 seconds):
  wait <ticks>    until ground    until live|gone <SENTENCE>    until room <room>
  until home <room>/<word>    until still <room>/<door or lift>
Checks:
  expect room <room>    expect near <x> <y> [distance]   (the player's feet)
  expect word <room>/<word> <x> <y> [distance]           (a loose word's centre, in cells of the player's room)
  expect live|gone <SENTENCE>    expect slot <room>/<word> <room>/<slot>    expect home <room>/<word>
  expect hands <WORD ...>|empty    expect object <room>/<node> <x> <y>
  expect cell <x> <y> <material>    expect lit|dark <room>/<beacon>    expect deaths <n>
  never room <room>    never area <room> <x> <y> <w> <h>   (from here to the end)
Picture:
  shot <name>
<dir>: left right up down up-left up-right down-left down-right"""

const DIRS := {"left": Vector2i(-1, 0), "right": Vector2i(1, 0), "up": Vector2i(0, -1), "down": Vector2i(0, 1),
	"up-left": Vector2i(-1, -1), "up-right": Vector2i(1, -1), "down-left": Vector2i(-1, 1), "down-right": Vector2i(1, 1)}
const KEYS := {"left": &"move_left", "right": &"move_right", "up": &"move_up", "down": &"move_down", "jump": &"jump",
	"dash": &"dash", "grab": &"grab", "look": &"look", "restart": &"reload"}

const SETUP_FORMS := {
	"start": ["<room> <entrance>"],
	"put": ["<path> hands", "<path> <x> <y>", "<path> <path>"],
	"add": ["<WORD> hands", "<WORD> <path>"],
	"set": ["<path> <x> <y>"],
}
## In a form, <...> takes a value by its name and anything else is itself. The first form that fits wins.
const FORMS := {
	"walk": ["<x>", "left", "right"],
	"jump": ["", "short", "<x>", "left", "right", "left short", "right short"],
	"leap": ["<x> <to>"],
	"dash": ["<dir>"],
	"duck": ["<ticks>"],
	"climb": ["<dir> <ticks>"],
	"look": ["<dir> <ticks>"],
	"grab": ["", "alone", "<WORD>", "<WORD> alone"],
	"throw": ["<dir>"],
	"setdown": [""],
	"restart": ["", "long"],
	"keys": ["<key+key> <ticks>"],
	"wait": ["<ticks>"],
	"until": ["ground", "live <SENTENCE>", "gone <SENTENCE>", "room <room>", "home <path>", "still <path>"],
	"expect": ["room <room>", "near <x> <y>", "near <x> <y> <distance>", "live <SENTENCE>", "gone <SENTENCE>",
		"slot <path> <path>", "home <path>", "word <path> <x> <y>", "word <path> <x> <y> <distance>",
		"hands empty", "hands <WORDS>", "object <path> <x> <y>", "lit <path>", "dark <path>", "cell <x> <y> <material>",
		"deaths <n>"],
	"never": ["room <room>", "area <room> <x> <y> <w> <h>"],
	"shot": ["<name>"],
}

## Each {line: int, text: String, verb: String, args: PackedStringArray}.
var setup: Array[Dictionary] = []
var steps: Array[Dictionary] = []
## How many deaths the route allows.
var deaths := 0
## `line N: ...` each; a route with errors must not be played.
var errors := PackedStringArray()


static func parse(source: String) -> Route:
	var r := Route.new()
	var begun := false
	var checks := false
	var n := 0
	for raw in source.replace("\r", "").split("\n"):
		n += 1
		var text := raw.get_slice("#", 0).replace("\t", " ").strip_edges()
		if text == "":
			continue
		var args := text.split(" ", false)
		var verb := args[0]
		args = args.slice(1)
		if verb == "begin":
			if begun:
				r.errors.append("line %d: a second 'begin'" % n)
			begun = true
			if args.size() == 1 and args[0].begins_with("deaths=") and _is(args[0].trim_prefix("deaths="), "<n>"):
				r.deaths = args[0].to_int()
			elif not args.is_empty():
				r.errors.append("line %d: begin: expected [deaths=N]" % n)
			continue
		var is_setup := SETUP_FORMS.has(verb)
		if not is_setup and not FORMS.has(verb):
			r.errors.append("line %d: unknown step '%s'" % [n, verb])
			continue
		if is_setup and begun:
			r.errors.append("line %d: '%s' is setup: it goes before 'begin'" % [n, verb])
		elif not is_setup and not begun:
			r.errors.append("line %d: '%s' goes after 'begin'" % [n, verb])
		var forms: Array = SETUP_FORMS[verb] if is_setup else FORMS[verb]
		if not forms.any(func(form: String) -> bool: return _fits(args, form)):
			r.errors.append("line %d: %s: expected %s" % [n, verb, " | ".join(forms.map(func(f: String) -> String: return f if f else "nothing"))])
		checks = checks or verb in ["expect", "never"]
		(r.setup if is_setup else r.steps).append({line = n, text = text, verb = verb, args = args})
	if not r.setup.any(func(s: Dictionary) -> bool: return s.verb == "start"):
		r.errors.append("the route has no 'start <room> <entrance>'")
	if not begun:
		r.errors.append("the route has no 'begin'")
	if not checks:
		r.errors.append("the route checks nothing: add an 'expect' or a 'never'")
	return r


static func _fits(args: PackedStringArray, form: String) -> bool:
	var tokens := form.split(" ", false)
	var rest := form.ends_with("<SENTENCE>") or form.ends_with("<WORDS>")
	if args.size() != tokens.size() and not (rest and args.size() > tokens.size()):
		return false
	for i in tokens.size():
		if not _is(args[i], tokens[i]):
			return false
	return true


static func _is(value: String, token: String) -> bool:
	match token:
		"<x>", "<y>", "<to>":
			return value.is_valid_int()
		"<ticks>", "<n>", "<distance>", "<w>", "<h>":
			return value.is_valid_int() and value.to_int() >= 0
		"<dir>":
			return DIRS.has(value)
		"<path>":
			return value.count("/") == 1 and not value.begins_with("/") and not value.ends_with("/")
		"<key+key>":
			return Array(value.split("+")).all(func(k: String) -> bool: return KEYS.has(k))
	return token.begins_with("<") or value == token

extends RefCounted
# Objects placed by tests that have no room file; preload it, no class_name.


## An instance of the scene of `kind` (crate, word, ...), to put in a room or, by the functions below, in a system.
static func make(kind: String) -> Node2D:
	var folder := "words" if kind in ["word", "slot"] else "objects"
	var scene: PackedScene = load("res://game/%s/%s/%s.tscn" % [folder, kind, kind])
	return scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)


static func add_word(words: WordSystem, text: StringName, top_left: Vector2, room: StringName) -> Word:
	return _add_word(words, text, false, top_left, room)


static func add_fixed(words: WordSystem, text: StringName, top_left: Vector2) -> FixedWord:
	return _add_word(words, text, true, top_left, &"")


static func _add_word(words: WordSystem, text: StringName, anchored: bool, top_left: Vector2, room: StringName) -> Node2D:
	var node: RoomWord = make("word")
	node.text = text
	node.anchored = anchored
	node.position = top_left
	words.add_child(node)
	return words.adopt_word(node, room)


static func add_slot(words: WordSystem, top_left: Vector2) -> WordSlot:
	var node: RoomSlot = make("slot")
	node.position = top_left
	words.add_child(node)
	return words.adopt_slot(node)


static func add_slider(objects: ObjectSystem, kind: StringName, rect: Rect2i, axis: RoomObject.Axis, bolted: bool,
		track: Vector2i, room: StringName) -> ObjectSlider:
	var node := make(String(kind).to_lower())
	node.set("axis", axis)
	node.set("bolted", bolted)
	node.set("track", track)
	_place(objects, node, rect, room)
	return node.get("slider")


static func add_crate(objects: ObjectSystem, rect: Rect2i, matter: StringName, room: StringName) -> Crate:
	var node: RoomCrate = make("crate")
	node.matter = matter
	_place(objects, node, rect, room)
	return node.body


static func add_spring(objects: ObjectSystem, cell: Vector2i, emits: StringName, rate: float, room: StringName) -> RoomSpring:
	var node: RoomSpring = make("spring")
	node.emits = emits
	node.rate = rate
	node.position = Vector2(cell)
	objects.add_child(node)
	objects.adopt(node, room)
	return node


static func add_crusher(objects: ObjectSystem, rect: Rect2i, room: StringName) -> void:
	_place(objects, make("crusher"), rect, room)


static func add_grate(objects: ObjectSystem, rect: Rect2i, drop: bool, room: StringName) -> void:
	var node: RoomGrate = make("grate")
	node.drop = drop
	_place(objects, node, rect, room)


static func _place(objects: ObjectSystem, node: Node2D, rect: Rect2i, room: StringName) -> void:
	node.set("size", rect.size)
	node.position = Vector2(rect.position)
	objects.add_child(node)
	objects.adopt(node, room)

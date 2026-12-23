extends RefCounted

const Fixture := preload("res://tests/world_fixture.gd")

var tree: SceneTree


## 512x128 world, rock floor rows 100-127 (plus an optional rock `ceiling`), a player standing at (40, 100), a WordSystem.
func _setup(ceiling := Rect2i()) -> Array:
	var img := Fixture.image(512, 128)
	img.fill_rect(Rect2i(0, 100, 512, 28), Fixture.ROCK)
	img.fill_rect(ceiling, Fixture.ROCK)
	var player := Player.new()
	player.position = Vector2(40, 92)
	var world := Fixture.make(tree, img, player)  # adds the player first
	var ws := WordSystem.new()
	ws.world = world
	tree.root.add_child(ws)
	player.words = ws
	return [player, ws]


## Presses `actions`, waits `n` physics frames, releases them; always releases.
func _hold(actions: Array[StringName], n: int) -> void:
	for a in actions:
		Input.action_press(a)
	await Fixture.frames(tree, n)
	for a in actions:
		Input.action_release(a)


func _tap(action: StringName) -> void:
	await _hold([action], 2)
	await Fixture.frames(tree, 1)


func test_pick_up_and_drop() -> bool:
	var s := _setup()
	var player: Player = s[0]
	var ws: WordSystem = s[1]
	var w := ws.add_word(&"2", Vector2(32, 92), &"r")
	await Fixture.frames(tree, 20)
	await _tap(&"grab")
	var picked := player.carried == [w] and not w.is_inside_tree()
	await _hold([&"move_down", &"grab"], 2)
	return picked and player.carried.is_empty() and w.is_inside_tree() and not w.carried


func test_throw_forward_lands_ahead() -> bool:
	var s := _setup()
	var player: Player = s[0]
	var ws: WordSystem = s[1]
	var w := ws.add_word(&"2", Vector2(32, 92), &"r")
	await Fixture.frames(tree, 20)
	await _tap(&"grab")
	if player.carried != [w]:
		return false
	await _hold([&"move_right"], 3)  # face right, then stop
	await Fixture.frames(tree, 5)
	var x0 := player.position.x
	await _tap(&"grab")
	await Fixture.frames(tree, 90)
	var dx := w.global_position.x - x0
	return player.carried.is_empty() and dx >= 80.0 and dx <= 200.0


func test_carried_group_passes_crawlway() -> bool:
	var s := _setup(Rect2i(100, 0, 100, 84))  # a 16c gap above the floor from x=100 to 200
	var player: Player = s[0]
	var ws: WordSystem = s[1]
	ws.add_word(&"JUMP", Vector2(32, 92), &"r")
	ws.add_word(&"IS", Vector2(49, 92), &"r")
	ws.add_word(&"2", Vector2(66, 92), &"r")
	await Fixture.frames(tree, 30)
	await _tap(&"grab")
	if player.carried.size() != 3:
		return false
	await _hold([&"move_right"], 60)
	return player.position.x > 220.0


func test_grab_while_moving_pulls_one() -> bool:
	var s := _setup()
	var player: Player = s[0]
	var ws: WordSystem = s[1]
	player.position = Vector2(100, 92)
	var jump := ws.add_word(&"JUMP", Vector2(60, 92), &"r")
	ws.add_word(&"IS", Vector2(77, 92), &"r")
	var two := ws.add_word(&"2", Vector2(94, 92), &"r")
	await Fixture.frames(tree, 30)
	if ws.rules.describe() != PackedStringArray(["JUMP IS 2"]):
		return false
	await _hold([&"move_right", &"grab"], 2)
	return player.carried == [two] and jump.is_inside_tree()

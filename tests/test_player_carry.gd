extends RefCounted

const Objects := preload("res://tests/object_fixture.gd")
const Fixture := preload("res://tests/world_fixture.gd")

var tree: SceneTree


## 512x128 world, rock floor rows 100-127 (plus an optional rock `ceiling`), a player standing at (`px`, 100)
## under GRAVITY IS DOWN, a WordSystem.
func _setup(ceiling := Rect2i(), px := 40.0) -> Array:
	var img := Fixture.image(512, 128)
	img.fill_rect(Rect2i(0, 100, 512, 28), Fixture.ROCK)
	img.fill_rect(ceiling, Fixture.ROCK)
	var player: Player = Fixture.player()
	player.position = Vector2(px, 92)
	var world := Fixture.make(tree, img, player)  # adds the player first
	player.rules = Fixture.table(["GRAVITY IS DOWN"])
	var ws := WordSystem.new()
	ws.world = world
	tree.root.add_child(ws)
	player.words = ws
	return [player, ws]


## Presses `actions`, waits `n` physics frames, releases them; always releases.
func _hold(actions: Array, n: int) -> void:
	for a in actions:
		Input.action_press(a)
	await Fixture.frames(tree, n)
	for a in actions:
		Input.action_release(a)


func _tap(action: StringName) -> void:
	await _hold([action], 2)
	await Fixture.frames(tree, 1)


## Player at `px` holding one word; returns [player, ws, word].
func _carrying(px: float, ceiling := Rect2i()) -> Array:
	var s := _setup(ceiling, px)
	var w: Word = Objects.add_word(s[1], &"2", Vector2(px + 5, 84), &"r")  # just beside the player
	await Fixture.frames(tree, 20)
	await _tap(&"grab")
	await Fixture.frames(tree, 20)  # the lift holds the player still, and the word was under the feet: land again
	return [s[0], s[1], w]


## Walks `first` then `second` for 3 frames each and stops, so `facing` is the last one.
func _face(first: StringName, second: StringName) -> void:
	await _hold([first], 3)
	await _hold([second], 3)
	await Fixture.frames(tree, 8)


func test_pick_up_and_drop() -> bool:
	var s := await _carrying(40.0)
	var player: Player = s[0]
	var w: Word = s[2]
	var picked := player.carried == [w] and not w.is_inside_tree()
	var x0 := player.position.x
	await _hold([&"move_down", &"grab"], 2)
	var landed := w.is_inside_tree() and not w.carried and player.carried.is_empty()
	await Fixture.frames(tree, 30)
	return (picked and landed and absf(w.global_position.x - (x0 + 12)) <= 3.0
			and w.linear_velocity.length() < 20.0 and w.global_position.y > 90.0)


func test_drop_faces_left() -> bool:
	var s := await _carrying(300.0)
	var player: Player = s[0]
	var w: Word = s[2]
	await _face(&"move_right", &"move_left")
	var x0 := player.position.x
	await _hold([&"move_down", &"grab"], 2)
	await Fixture.frames(tree, 30)
	return (w.is_inside_tree() and absf(w.global_position.x - (x0 - 12)) <= 3.0
			and w.linear_velocity.length() < 20.0)


## Walks left, then right, so a stale `facing` would show; the throw goes right.
func test_throw_forward_lands_ahead() -> bool:
	var s := await _carrying(200.0)
	var player: Player = s[0]
	var w: Word = s[2]
	await _face(&"move_left", &"move_right")
	var x0 := player.position.x
	await _tap(&"grab")
	await Fixture.frames(tree, 90)
	var dx := w.global_position.x - x0
	return player.carried.is_empty() and dx >= 80.0 and dx <= 200.0


func test_throw_forward_faces_left() -> bool:
	var s := await _carrying(300.0)
	var player: Player = s[0]
	var w: Word = s[2]
	await _face(&"move_right", &"move_left")
	var x0 := player.position.x
	await _tap(&"grab")
	await Fixture.frames(tree, 90)
	var dx := w.global_position.x - x0
	return player.carried.is_empty() and dx >= -200.0 and dx <= -80.0


## Picks a word up, throws it holding `actions` and returns what happened: dx from the player
## when it let go, and the rise above the release point, over 90 frames.
func _throw_held(actions: Array[StringName]) -> Dictionary:
	var s := await _carrying(200.0)
	var player: Player = s[0]
	var w: Word = s[2]
	await _hold(actions + [&"grab" as StringName], 2)
	var flying := w.thrown  # a drop is never `thrown`
	var x0 := player.position.x
	var y0 := player.position.y - 12.0
	var top := y0
	for i in 90:
		await Fixture.frames(tree, 1)
		top = minf(top, w.global_position.y)
	return {"dx": w.global_position.x - x0, "rise": y0 - top, "thrown": flying and w.is_inside_tree() and player.carried.is_empty(), "player_y": player.position.y}


func test_throw_up_goes_straight_up() -> bool:
	var r := await _throw_held([&"move_up"])
	return r.thrown and r.rise > 55.0 and absf(r.dx) < 12.0


func test_throw_up_diagonal_is_steeper_and_shorter() -> bool:
	var flat := await _throw_held([&"move_right"])
	var diag := await _throw_held([&"move_right", &"move_up"])
	return (flat.thrown and diag.thrown and flat.dx > 80.0 and diag.dx > 40.0
			and diag.dx < flat.dx - 25.0 and diag.rise > flat.rise + 15.0)


## Drop needs standing still on the floor; moving and holding down throws.
func test_down_while_moving_throws() -> bool:
	var r := await _throw_held([&"move_down", &"move_right"])
	return r.thrown and r.dx > 8.0


## Throwing down from above the head hit the player's own body (it stopped the word and shoved the
## player), so a downward throw starts below the feet: the word keeps its speed and ends up below.
func test_down_throw_in_air_clears_the_player() -> bool:
	var s := await _carrying(200.0)
	var player: Player = s[0]
	var w: Word = s[2]
	player.rules = Fixture.table(["GRAVITY IS DOWN", "JUMP IS 1"])  # no count sentence, no jump
	await _hold([&"jump"], 12)  # a full rise, so the word has room below
	if player.is_on_floor():
		return false
	await _hold([&"move_down", &"grab"], 2)
	var slowest := INF
	for i in 3:
		await Fixture.frames(tree, 1)
		slowest = minf(slowest, w.linear_velocity.y)
	return slowest >= player.throw_speed - 50.0 and w.global_position.y > player.position.y + 8.0 and absf(player.position.x - 200.0) < 1.0


## Down-right in the air starts beside and below the player, and flies right and down.
func test_down_diagonal_throw_in_air() -> bool:
	var s := await _carrying(200.0)
	var player: Player = s[0]
	var w: Word = s[2]
	player.rules = Fixture.table(["GRAVITY IS DOWN", "JUMP IS 1"])  # no count sentence, no jump
	await _hold([&"jump"], 1)
	await Fixture.frames(tree, 4)
	await _hold([&"move_down", &"move_right", &"grab"], 2)
	await Fixture.frames(tree, 2)
	return player.carried.is_empty() and w.linear_velocity.x > 250.0 and w.linear_velocity.y > 250.0 and w.global_position.x > player.position.x + 8.0


func test_carried_group_passes_crawlway() -> bool:
	var s := _setup(Rect2i(100, 0, 100, 84))  # a 16c gap above the floor from x=100 to 200
	var player: Player = s[0]
	var ws: WordSystem = s[1]
	Objects.add_word(ws, &"JUMP", Vector2(32, 84), &"r")
	Objects.add_word(ws, &"IS", Vector2(49, 84), &"r")
	Objects.add_word(ws, &"2", Vector2(66, 84), &"r")
	await Fixture.frames(tree, 30)
	await _tap(&"grab")
	if player.carried.size() != 3:
		return false
	await _hold([&"move_right"], 110)  # 10 of them lifting the piece
	return player.position.x > 220.0


## JUMP IS 2 on the floor with the player over the 2; returns [player, ws, jump, two].
func _sentence() -> Array:
	var s := _setup()
	var player: Player = s[0]
	var ws: WordSystem = s[1]
	player.position = Vector2(100, 92)
	var jump := Objects.add_word(ws, &"JUMP", Vector2(60, 84), &"r")
	Objects.add_word(ws, &"IS", Vector2(77, 84), &"r")
	var two := Objects.add_word(ws, &"2", Vector2(94, 84), &"r")
	await Fixture.frames(tree, 30)
	return [player, ws, jump, two]


func test_down_grab_pulls_one() -> bool:
	var s := await _sentence()
	var player: Player = s[0]
	if s[1].rules.describe() != PackedStringArray(["JUMP IS 2"]):
		return false
	var outlined := false
	Input.action_press(&"move_down")
	await Fixture.frames(tree, 2)
	outlined = player._target == [s[3]]
	await _hold([&"grab"], 2)
	await Fixture.frames(tree, 5)  # down still held: the pickup stood the player up, and it doesn't re-duck
	Input.action_release(&"move_down")
	return outlined and player.carried == [s[3]] and s[2].is_inside_tree() and not player._ducking


## Moving no longer pulls one word: grab takes the whole sentence, the one the outline showed.
func test_grab_while_moving_takes_group() -> bool:
	var s := await _sentence()
	var player: Player = s[0]
	var outlined: bool = player._target.size() == 3 and player._target[0] == s[3]
	await _hold([&"move_right", &"grab"], 2)
	return outlined and player.carried.size() == 3 and player.carried[0] == s[3] and player._target.is_empty()


## A sideways throw flies flat (Celeste's Theo), comes to rest about 140 cells out after hopping once off
## the floor, and pushes the player back.
func test_throw_recoils_and_hops() -> bool:
	var s := await _carrying(100.0)
	var player: Player = s[0]
	var w: Word = s[2]
	await _face(&"move_left", &"move_right")
	var x0 := player.position.x
	await _hold([&"grab"], 2)
	var recoil := player.velocity.x < -100.0
	var landed := false
	var hopped := false
	for i in 70:
		await Fixture.frames(tree, 1)
		landed = landed or w.global_position.y > 91.0
		hopped = hopped or (landed and w.linear_velocity.y < -100.0)
	var dx := w.global_position.x - x0
	return recoil and hopped and player.position.x < x0 and dx > 130.0 and dx < 156.0


## Picking up holds the player still while the piece swings overhead, then the run carries on.
func test_pickup_holds_still() -> bool:
	var s := _setup(Rect2i(), 40.0)
	var player: Player = s[0]
	var w: Word = Objects.add_word(s[1], &"2", Vector2(90, 84), &"r")
	await Fixture.frames(tree, 20)
	Input.action_press(&"move_right")
	while player.position.distance_to(w.global_position) > 15.0:
		await Fixture.frames(tree, 1)
	await _hold([&"grab"], 1)
	var x0 := player.position.x
	await Fixture.frames(tree, 6)
	var still := absf(player.position.x - x0) < 0.5 and player.carried.size() == 1
	await Fixture.frames(tree, 12)
	Input.action_release(&"move_right")
	return still and player.position.x > x0 + 15.0


## A grab pressed just before a word comes into reach waits briefly and catches it; one pressed long
## before does not.
func test_grab_buffers_briefly() -> bool:
	var s := _setup(Rect2i(), 40.0)
	var player: Player = s[0]
	var w: Word = Objects.add_word(s[1], &"2", Vector2(90, 84), &"r")
	await Fixture.frames(tree, 20)
	Input.action_press(&"move_right")
	while player.position.distance_to(w.global_position) > player.grab_reach + 4.0:
		await Fixture.frames(tree, 1)
	var early := player.position.distance_to(w.global_position) > player.grab_reach
	await _hold([&"grab"], 1)
	await Fixture.frames(tree, 6)
	var caught := player.carried == [w]
	Input.action_release(&"move_right")
	# far away: the press is forgotten before the word is reached
	var s2 := _setup(Rect2i(), 40.0)
	var p2: Player = s2[0]
	var w2: Word = Objects.add_word(s2[1], &"2", Vector2(140, 84), &"r")
	await Fixture.frames(tree, 20)
	await _hold([&"grab"], 1)
	Input.action_press(&"move_right")
	await Fixture.frames(tree, 50)
	Input.action_release(&"move_right")
	return early and caught and p2.carried.is_empty() and w2.is_inside_tree()

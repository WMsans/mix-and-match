extends RefCounted

const Fixture := preload("res://tests/world_fixture.gd")

var tree: SceneTree


func _world() -> PixelWorld:
	var follow := Node2D.new()
	follow.position = Vector2(128, 64)
	return Fixture.make(tree, Fixture.image(256, 128), follow)


func _body(world: PixelWorld, pos: Vector2, gravity := 0.0) -> PixelRigidBody:
	var img := Image.create_empty(16, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var body := PixelRigidBody.new()
	body.texture = ImageTexture.create_from_image(img)
	body.pixel_material = &"rock"
	body.lock_rotation = true
	body.gravity_scale = gravity
	body.position = pos
	world.add_child(body)
	return body


func _weld(world: PixelWorld, a: PixelRigidBody, b: PixelRigidBody, rest: Vector2) -> PixelWeldJoint:
	var joint := PixelWeldJoint.new()
	joint.rest_offset = rest
	world.add_child(joint)
	joint.body_a = joint.get_path_to(a)
	if b:
		joint.body_b = joint.get_path_to(b)
	return joint


func test_weld_pulls_into_line() -> bool:
	var world := _world()
	var a := _body(world, Vector2(60, 40))
	var b := _body(world, Vector2(78, 42))
	_weld(world, a, b, Vector2(16, 0))
	await Fixture.frames(tree, 60)
	return (b.global_position - a.global_position).distance_to(Vector2(16, 0)) < 0.5


func test_static_weld_holds_under_gravity() -> bool:
	var world := _world()
	var a := _body(world, Vector2(60, 40), 1.0)
	var joint := _weld(world, a, null, Vector2.ZERO)
	joint.global_position = Vector2(60, 40)
	await Fixture.frames(tree, 120)
	return a.global_position.distance_to(Vector2(60, 40)) < 1.5


func test_weld_rejoins_after_leave_and_return() -> bool:
	var world := _world()
	var a := _body(world, Vector2(60, 40))
	var b := _body(world, Vector2(78, 42))
	_weld(world, a, b, Vector2(16, 0))
	await Fixture.frames(tree, 60)
	world.remove_child(b)
	await Fixture.frames(tree, 10)
	b.position = a.global_position + Vector2(22, 0)
	world.add_child(b)
	await Fixture.frames(tree, 60)
	return (b.global_position - a.global_position).distance_to(Vector2(16, 0)) < 0.5

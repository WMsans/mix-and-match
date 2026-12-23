extends RefCounted


func test_extension_loaded() -> bool:
	return ClassDB.class_exists("PixelWorld") and ClassDB.class_exists("PixelRigidBody")

class_name Player
extends PixelCharacter
## The player: walks and makes one hard-coded jump (step 2 replaces it with rules).

const RUN_SPEED := 480.0
const JUMP_SPEED := 960.0  # sqrt(2 * 6400 * 72): a 72-cell rise under the world's gravity

## Follows the player; main.gd sets its limits to the world bounds.
var camera := Camera2D.new()


func _init() -> void:
	super()
	var sprite := ColorRect.new()
	sprite.color = Color(0.3, 0.6, 1.0)
	sprite.size = Vector2(hitbox_size)
	sprite.position = -sprite.size / 2.0  # position is the box centre
	add_child(sprite)
	add_child(camera)


func _physics_process(_delta: float) -> void:
	var v := velocity
	v.x = Input.get_axis("move_left", "move_right") * RUN_SPEED
	if Input.is_action_just_pressed("jump") and is_on_floor():
		v.y = -JUMP_SPEED
	velocity = v

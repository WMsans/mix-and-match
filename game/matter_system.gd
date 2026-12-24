class_name MatterSystem
extends Node
## Pushes the matter rules into the world and the words: engine settings when the rules change,
## word heat every physics tick, WEAK crumbling when a thrown word hits terrain.

## A thrown word hitting terrain this fast crumbles WEAK matter.
const IMPACT_SPEED := 300.0
const CRUMBLE_RADIUS := 8

## Set before adding to the tree.
var world: PixelWorld
var words: WordSystem
var matter := MatterRules.build(RuleTable.build([]))


func _ready() -> void:
	words.word_hit_terrain.connect(_on_word_hit_terrain)


func apply(table: RuleTable) -> void:
	matter = MatterRules.build(table)
	world.set_matter_rules(matter.materials)
	var direction := Vector2(matter.word_direction).normalized()
	var damping := MatterRules.STILL_DAMPING if matter.word_direction == Vector2i.ZERO else 0.0
	for tile in words.tiles():
		if tile is Word:
			tile.gravity_direction = direction
			tile.linear_damping = damping
			tile.body_collision = not matter.word_not_solid


func _physics_process(_delta: float) -> void:
	if not matter.word_hot and not matter.word_cold:
		return
	var temperature := MatterRules.HOT_TEMP if matter.word_hot else MatterRules.COLD_TEMP
	for tile in words.tiles():
		if tile is Word and not tile.carried:
			world.set_temperature_rect(Rect2i(Vector2i(tile.global_position) - Word.SIZE / 2, Word.SIZE).grow(1), temperature)


func _on_word_hit_terrain(word: Word, point: Vector2, speed: float) -> void:
	if word.thrown and speed >= IMPACT_SPEED:
		world.crumble(Vector2i(point), CRUMBLE_RADIUS)

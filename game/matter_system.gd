class_name MatterSystem
extends Node
## Pushes the matter rules into the world and the words: engine settings when the rules change,
## word heat every physics tick, WEAK crumbling when a thrown or falling word hits terrain.

## A thrown word hitting terrain crumbles WEAK matter, and so does any word hitting it this fast: a fall of
## about 20 cells under the world's gravity (sqrt(2 * 1800 * 20) = 268), so a word set down does not.
const IMPACT_SPEED := 265.0
@export var impact_speed := IMPACT_SPEED
const CRUMBLE_RADIUS := 8
@export var crumble_radius := CRUMBLE_RADIUS

## Set before adding to the tree.
@export var world: PixelWorld
@export var words: WordSystem
var matter := MatterRules.build(RuleTable.build([]))


func _ready() -> void:
	words.word_hit_terrain.connect(_on_word_hit_terrain)


## Words added after this get no gravity, damping or collision until the next call: call it after adding words.
func apply(table: RuleTable) -> void:
	matter = MatterRules.build(table)
	world.set_matter_rules(matter.materials.merged(ObjectRules.build(table).cell_rules()))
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
	if word.thrown or speed >= impact_speed:
		world.crumble(Vector2i(point), crumble_radius)

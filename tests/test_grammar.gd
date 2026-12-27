extends RefCounted


func test_can_neighbour() -> bool:
	return (Grammar.can_neighbour(&"JUMP", &"IS") and Grammar.can_neighbour(&"IS", &"NOT")
		and Grammar.can_neighbour(&"NOT", &"1") and Grammar.can_neighbour(&"DASH", &"IS") and Grammar.can_neighbour(&"IS", &"COYOTE")
		and not Grammar.can_neighbour(&"JUMP", &"DOOR") and not Grammar.can_neighbour(&"2", &"IS")
		and not Grammar.can_neighbour(&"IS", &"IS"))


func test_fits() -> bool:
	return (Grammar.fits(&"JUMP", &"IS", &"2") and Grammar.fits(&"JUMP", &"NEED", &"WATER")
		and Grammar.fits(&"DOOR", &"IS", &"DOOR") and Grammar.fits(&"COYOTE", &"IS", &"COYOTE")
		and Grammar.fits(&"ICE", &"HAS", &"LAVA") and not Grammar.fits(&"LIFT", &"IS", &"2")
		and not Grammar.fits(&"COYOTE", &"IS", &"UP") and not Grammar.fits(&"JUMP", &"NEED", &"2")
		and not Grammar.fits(&"JUMP", &"HAS", &"SAND"))


func test_fits_table_rows() -> bool:
	return (Grammar.fits(&"DASH", &"IS", &"BLINK") and Grammar.fits(&"JUMP", &"IS", &"LEFT")
		and Grammar.fits(&"JUMP", &"NEED", &"GROUND") and Grammar.fits(&"DASH", &"NEED", &"CRATE")
		and Grammar.fits(&"GRAVITY", &"IS", &"UP") and not Grammar.fits(&"GRAVITY", &"IS", &"1")
		and Grammar.fits(&"WATER", &"IS", &"COLD") and Grammar.fits(&"WATER", &"IS", &"ICE")
		and Grammar.fits(&"WATER", &"IS", &"DOWN") and not Grammar.fits(&"WATER", &"NEED", &"ROCK")
		and Grammar.fits(&"WORD", &"HAS", &"WOOD")
		and Grammar.fits(&"DOOR", &"IS", &"LIFT") and Grammar.fits(&"LIFT", &"IS", &"DOOR")
		and not Grammar.fits(&"DOOR", &"IS", &"CRATE") and not Grammar.fits(&"DOOR", &"IS", &"GROUND"))


func test_solid_matter_directions_inert() -> bool:
	return (not Grammar.fits(&"ICE", &"IS", &"LEFT") and not Grammar.fits(&"ROCK", &"IS", &"FLOAT")
		and not Grammar.fits(&"WOOD", &"IS", &"UP")
		and Grammar.fits(&"WATER", &"IS", &"LEFT") and Grammar.fits(&"ICE", &"IS", &"WATER")
		and Grammar.fits(&"ICE", &"IS", &"SOLID"))


func test_object_sentences() -> bool:
	return (not Grammar.fits(&"DOOR", &"IS", &"FLOAT") and not Grammar.fits(&"LIFT", &"IS", &"SOLID")
		and Grammar.fits(&"DOOR", &"IS", &"LIFT") and Grammar.fits(&"LIFT", &"IS", &"DOOR")
		and not Grammar.fits(&"SPRING", &"IS", &"UP")
		and not Grammar.fits(&"SPRING", &"IS", &"HOT") and not Grammar.fits(&"SPRING", &"HAS", &"SAND")
		and Grammar.fits(&"DOOR", &"IS", &"UP") and Grammar.fits(&"LIFT", &"IS", &"WEAK")
		and Grammar.fits(&"DOOR", &"HAS", &"SAND") and Grammar.fits(&"SPRING", &"IS", &"LAVA")
		and Grammar.fits(&"SPRING", &"IS", &"SPRING") and Grammar.fits(&"CRATE", &"IS", &"FLOAT")
		and Grammar.fits(&"CRATE", &"IS", &"SOLID"))

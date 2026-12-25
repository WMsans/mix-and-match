#pragma once
#include <cstdint>

#include "FastNoiseLite/FastNoiseLite.h"
#include "gen_pass.h"
#include "material.h"

// A continuous crust for painted worlds: flags the cells of every Solid with a crust texture that
// lie within 2 to 6 cells of open space (Empty/Liquid/Gas; Powder is not open). The depth follows
// noise. Deterministic per seed and world position, so it is seamless across chunks. CrustPass is
// the generated worlds' patchy version.
class EdgeCrustPass : public GenPass {
public:
	static constexpr int MAX_DEPTH = 6;

	EdgeCrustPass(const MaterialTable& table, uint32_t seed);
	int margin() const override { return MAX_DEPTH + 1; }
	void apply(GenRegion& region) const override;

private:
	const MaterialTable& table_;
	uint32_t seed_;
	FastNoiseLite noise_;
};

#pragma once
#include <cstdint>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "cell.h"

enum class MatClass : uint8_t { Empty, Solid, Powder, Liquid, Gas };

constexpr int16_t NO_TEMP = INT16_MAX;
constexpr MatId NO_MAT = 0xFFFF;

// Authored material, as written by hand or loaded from data files. Every field left
// unset means "not reactive / no special behaviour" (see the defaults below).
struct MaterialDef {
	std::string name;
	MatClass cls = MatClass::Empty;
	float density = 1.0f;
	uint32_t color_rgba = 0xFFFFFFFF;
	float shade_amount = 0.1f;  // brightness jitter 0..1
	std::vector<uint32_t> texture_rgba;  // 16x16 texels, row-major y*16+x; empty = untextured
	std::vector<uint32_t> crust_rgba;    // generated crust variant, same layout
	bool scatter_texture = false;  // texel per cell by hash, not by position: sparse specks never tile
	uint8_t dispersion = 0;     // sideways cells/tick, liquid/gas, <= 16
	float emission_r = 0, emission_g = 0, emission_b = 0, emission_energy = 0;
	float light_opacity = 1.0f;
	bool collision_solid = false;
	float conductivity = 0.1f;
	bool fixed_temp = false;
	int16_t base_temp = AMBIENT_TEMP;
	int16_t ignite_temp = NO_TEMP;
	uint8_t burn_life = 0;
	int16_t burn_heat = 0;
	std::string burns_into;
	int16_t high_temp = NO_TEMP;
	std::string high_into;
	int16_t low_temp = NO_TEMP;
	std::string low_into;
	uint8_t lifetime = 0;  // 0 = permanent
	std::string decays_into;
};

struct ReactionDef {
	std::string a, b, a_into, b_into;
	float probability;
	int16_t min_temp = -273, max_temp = 5000;
};

// MaterialDef with every *_into name resolved to a MatId (NO_MAT when unset).
struct CompiledMaterial {
	std::string name;  // setup-time only, never touched by the sim loop
	MatClass cls;
	float density;
	uint32_t color_rgba;
	float shade_amount;
	std::vector<uint32_t> texture_rgba;  // 16x16 texels, row-major y*16+x; empty = untextured
	std::vector<uint32_t> crust_rgba;
	bool scatter_texture;
	uint8_t dispersion;
	float emission_r, emission_g, emission_b, emission_energy, light_opacity;
	bool collision_solid;
	float conductivity;
	bool fixed_temp;
	int16_t base_temp;
	int16_t ignite_temp;
	uint8_t burn_life;
	int16_t burn_heat;
	MatId burns_into;
	int16_t high_temp;
	MatId high_into;
	int16_t low_temp;
	MatId low_into;
	uint8_t lifetime;
	MatId decays_into;
	bool has_reactions;
};

// One orientation of a reaction pair: a_into applies to `a`, b_into to `b`.
struct Reaction {
	MatId a_into, b_into;
	float probability;
	int16_t min_temp, max_temp;
};

// What a sentence makes of a material at runtime. The engine never sees words: the game
// pushes these through PixelWorld.set_matter_rules, and compile() starts every material at
// default_rule.
struct MatterRule {
	int8_t dx = 0, dy = 0;          // net direction, each -1/0/1; (0,0) = still
	bool solid = false;             // X IS SOLID: powders/liquids stop and collide
	bool not_solid = false;         // X IS NOT SOLID: nothing collides with X
	bool weak = false;              // crumbles
	bool unfix = false;             // NOT HOT: ignore fixed_temp
	int16_t hold_temp = NO_TEMP;    // HOT/COLD
	std::vector<MatId> into;        // transform targets
	std::vector<MatId> leaves;      // HAS targets
};

// Powder/liquid fall (0,1), gas rises (0,-1), everything else stays put.
MatterRule default_rule(const CompiledMaterial& m);

class MaterialTable {
public:
	// Air (id 0, Empty, density 0) is implicit; defs get ids 1..n in order.
	// Returns false and fills `error` on an unknown *_into name or a duplicate pair; on false
	// `out` is left unchanged (a previous successful table stays usable, and a fresh one is
	// never half-built) — `out` holds a usable table only when this returns true.
	static bool compile(const std::vector<MaterialDef>& defs,
	                    const std::vector<ReactionDef>& reactions, MaterialTable& out,
	                    std::string& error);

	MatId id_of(std::string_view name) const;  // NO_MAT if unknown
	// An out-of-range id (including NO_MAT) reads as the air entry rather than UB, which is
	// why a cell holding NO_MAT looks harmless here and must be fixed where it is spawned.
	// get() and reaction() run per simulated cell, so they live here to inline.
	const CompiledMaterial& get(MatId id) const {
		static const CompiledMaterial kNone{};
		if (mats.empty()) return kNone;
		return mats[id < mats.size() ? id : 0];  // unknown id reads as air rather than UB
	}
	const std::string& name_of(MatId id) const;
	// Null when the pair has no reaction. Returned orientation has a_into for `self`.
	const Reaction* reaction(MatId self, MatId other) const {
		const size_t n = mats.size();
		if (self >= n || other >= n) return nullptr;
		if (rxn_index.size() != n * n) return nullptr;  // never trust a table compile did not build
		const int32_t idx = rxn_index[self * n + other];
		return idx < 0 ? nullptr : &rxs[(size_t)idx];
	}
	size_t size() const { return mats.size(); }

	// An out-of-range id reads as air's rule.
	const MatterRule& rule(MatId id) const {
		static const MatterRule kNone{};
		if (rules.empty()) return kNone;
		return rules[id < rules.size() ? id : 0];
	}
	// Replaces every rule; ignored unless rules.size() == size().
	void set_rules(std::vector<MatterRule> new_rules) {
		if (new_rules.size() == mats.size()) rules = std::move(new_rules);
	}
	// What a chemistry product becomes: one of `into`'s transform targets (picked by `hash`)
	// when its rule has any, else `into` itself. The targets are not followed further.
	MatId produced(MatId into, uint32_t hash) const {
		const MatterRule& r = rule(into);
		return r.into.empty() ? into : r.into[hash % r.into.size()];
	}
	// Terrain collision: solid powder/liquid collide like terrain, NOT SOLID turns it off.
	bool collides(MatId id) const {
		const CompiledMaterial& m = get(id);
		const MatterRule& r = rule(id);
		if (r.not_solid) return false;
		return m.collision_solid || (r.solid && (m.cls == MatClass::Powder || m.cls == MatClass::Liquid));
	}
	// What character queries see: NOT SOLID reads as air, solid powder/liquid as terrain.
	MatClass query_class(MatId id) const {
		const CompiledMaterial& m = get(id);
		const MatterRule& r = rule(id);
		if (r.not_solid) return MatClass::Empty;
		if (r.solid && (m.cls == MatClass::Powder || m.cls == MatClass::Liquid)) return MatClass::Solid;
		return m.cls;
	}

private:
	MatId lookup(std::string_view name) const;

	std::vector<CompiledMaterial> mats;  // index = MatId, 0 = air
	std::vector<MatterRule> rules;       // parallel to mats
	std::vector<Reaction> rxs;           // both orientations of every pair
	std::vector<int32_t> rxn_index;      // size n*n, index into rxs, -1 = none
};

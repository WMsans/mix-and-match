#include "sim_rules.h"

#include <algorithm>
#include <cstdlib>
#include <utility>

#include "rng.h"
#include "rules_common.h"

namespace {

// Hash salts: one per random decision, so two decisions at the same position differ.
constexpr uint32_t SALT_DIAGONAL = 1;
constexpr uint32_t SALT_SIDEWAYS = 2;
constexpr uint32_t SALT_GAS_JITTER = 3;

constexpr int MAX_SPEED = 15;       // velocity ceiling, so one fall never exceeds 15 cells
constexpr int MAX_DISPERSION = 16;  // the per-axis per-tick move limit from the brief

// Displacement rule: Empty is always passable. A Liquid or Gas is passable to a powder or a
// liquid when it is lighter than the mover, and to a gas when it is heavier (gases rise
// through denser fluids). Solids are never passable.
bool passable(const Mover& m, const Cell& target) {
	if (target.flags & FLAG_BODY) return false;  // a stamped body pixel is a wall
	const CompiledMaterial& t = m.mt.get(target.mat);
	if (t.cls == MatClass::Empty) return true;
	if (m.mt.rule(target.mat).solid) return false;  // solid matter never gives way
	if (t.cls != MatClass::Liquid && t.cls != MatClass::Gas) return false;
	return m.mat.cls == MatClass::Gas ? t.density > m.mat.density : t.density < m.mat.density;
}

// Moves the cell at (lx,ly) one cell by (dx,dy) when the target is passable, swapping the
// two cells. Both get stamped: the displaced cell moved too, which is what keeps a tick
// independent of the order chunks are processed in.
bool step(Mover& m, int& lx, int& ly, int dx, int dy) {
	const int tx = lx + dx, ty = ly + dy;
	Cell* self = m.nb.cell(lx, ly);
	Cell* target = m.nb.cell(tx, ty);
	if (!self || !target) return false;  // a missing chunk acts solid
	if (!passable(m, *target)) return false;

	std::swap(*self, *target);
	const uint8_t stamp = (uint8_t)m.tick;
	target->stamp = stamp;  // the mover is at the target now
	self->stamp = stamp;    // the displaced cell
	m.nb.mark(lx, ly);
	m.nb.mark(tx, ty);
	lx = tx;
	ly = ty;
	return true;
}

// Steps up to `count` cells in one direction; returns how many steps happened.
int run(Mover& m, int& lx, int& ly, int dx, int dy, int count) {
	int moved = 0;
	while (moved < count && step(m, lx, ly, dx, dy)) ++moved;
	return moved;
}

int dir_for(const Mover& m, uint32_t salt) {
	return (hash5(m.seed, m.tick, m.wx, m.wy, salt) & 1) ? 1 : -1;
}

// v = clamp(velocity + 1, 1, 15)
int next_speed(const Cell& c) { return std::min(cell_velocity(c) + 1, MAX_SPEED); }

int spread_of(const Mover& m) { return std::min<int>(m.mat.dispersion, MAX_DISPERSION); }

// The mover's cell after one or more steps. Never null: we either stayed put (the pointer
// we started with) or stepped into a target that `step` proved exists.
Cell* here(Mover& m, int lx, int ly) { return m.nb.cell(lx, ly); }

// One mover for powder, liquid and gas: it flows along the rule's direction (dx,dy), each
// axis in {-1,0,1}. Cardinal d: a straight run of v cells, else the two slips d +- perpendicular
// (hash-ordered); liquids then spread along the perpendicular, gases jitter along it first.
// Diagonal d: a straight run, else the slips (dx,0) and (0,dy), and no further spread - the
// slips walk the cell along floors and walls. (0,0) is still: no fall, spread or jitter.
void move_flow(Mover& m, int& lx, int& ly, int dx, int dy) {
	if (dx == 0 && dy == 0) return;
	const MatClass cls = m.mat.cls;
	const bool cardinal = dx == 0 || dy == 0;
	const int px = std::abs(dy), py = std::abs(dx);  // perpendicular (cardinal only)
	const int v = next_speed(*here(m, lx, ly));

	// Gas jitter: on half the ticks the gas drifts sideways before it moves along d.
	if (cls == MatClass::Gas && cardinal &&
	    hash_unit(hash5(m.seed, m.tick, m.wx, m.wy, SALT_GAS_JITTER)) < 0.5f) {
		const int side = dir_for(m, SALT_SIDEWAYS);
		if (run(m, lx, ly, side * px, side * py, spread_of(m)) > 0) return;
	}

	const int diag = dir_for(m, SALT_DIAGONAL);
	const bool moved = run(m, lx, ly, dx, dy, v) > 0 ||
		(cardinal ? step(m, lx, ly, dx + diag * px, dy + diag * py) ||
		                step(m, lx, ly, dx - diag * px, dy - diag * py)
		          : step(m, lx, ly, diag > 0 ? dx : 0, diag > 0 ? 0 : dy) ||
		                step(m, lx, ly, diag > 0 ? 0 : dx, diag > 0 ? dy : 0));
	if (moved) {
		set_cell_velocity(*here(m, lx, ly), v);
		return;
	}
	if (cls == MatClass::Powder) {
		set_cell_velocity(*here(m, lx, ly), 0);  // settled
	} else if (cardinal) {
		// Blocked along d: spread sideways, keeping the speed for the next ledge.
		const int side = dir_for(m, SALT_SIDEWAYS);
		const int spread = spread_of(m);
		if (run(m, lx, ly, side * px, side * py, spread) == 0) run(m, lx, ly, -side * px, -side * py, spread);
	}
}

}  // namespace

uint8_t update_cell(Neighborhood& nb, int lx, int ly, uint32_t tick, uint32_t seed,
                    const MaterialTable& mt, Sweep sweep, bool first_sweep) {
	Cell* self = nb.cell(lx, ly);
	if (!self) return 0;
	if (self->mat == MAT_AIR) return 0;
	if (self->flags & FLAG_BODY) return 0;  // stamped body pixels are inert
	if (self->stamp == (uint8_t)tick) return 0;  // already moved/updated this tick

	const ChunkCoord centre = nb.c[1][1]->coord;
	const MatId mat = self->mat;
	const CompiledMaterial& def = mt.get(mat);
	const MatterRule& rule = mt.rule(mat);
	// X IS SOLID matter never moves, nor does a still rule or a solid material; their
	// chemistry runs once, in the first sweep.
	const bool moves = !rule.solid && (rule.dx != 0 || rule.dy != 0) &&
		(def.cls == MatClass::Powder || def.cls == MatClass::Liquid || def.cls == MatClass::Gas);
	if (moves) {
		const Sweep own = sweep_of(rule.dx, rule.dy);
		if (own != sweep) return (uint8_t)(1u << (unsigned)own);  // its own sweep runs it
		// The cell is only ever handed to us from nb's centre chunk, so its world position
		// (the hash key) comes from that chunk's coord.
		Mover m{nb, mt, def, tick, seed, centre.x * CHUNK + lx, centre.y * CHUNK + ly};
		move_flow(m, lx, ly, rule.dx, rule.dy);
	} else if (!first_sweep) {
		return 0;
	}

	// Chemistry, on the cell's final position for this tick: the move helpers update lx/ly
	// in place, and a swap leaves `self` pointing at whatever took its place, so the cell is
	// re-fetched.
	self = nb.cell(lx, ly);
	if (!self) return 0;
	Chem c{nb, mt, *self, tick, seed, lx, ly, centre.x * CHUNK + lx, centre.y * CHUNK + ly};
	run_chemistry(c);
	// A cell chemistry turned into another material is done for this tick: a later sweep
	// must not move it or run its chemistry again (ice that melts into rising water).
	if (self->mat != mat) self->stamp = (uint8_t)tick;
	return 0;
}

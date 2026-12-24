#pragma once
#include <cstdint>

#include "material.h"
#include "world_grid.h"

// The scan that moves a direction's cells: each direction runs in its own sweep, scanned from
// downstream up, so a cell finds the space the cell ahead of it vacated this tick.
enum class Sweep : uint8_t { Down, Up, Left, Right };

// A diagonal sweeps with its vertical part. (0,0) has no sweep: still cells never move.
inline Sweep sweep_of(int dx, int dy) {
	if (dy > 0) return Sweep::Down;
	if (dy < 0) return Sweep::Up;
	return dx < 0 ? Sweep::Left : Sweep::Right;
}

// Runs one cell's rules in one sweep of the tick: the cell moves only if its material moves
// and sweep_of(its rule) == sweep; a cell that doesn't move (solid class, still, SOLID-held)
// gets its chemistry only when first_sweep. Returns the bit (1 << Sweep) of the later sweep a
// cell skipped here still needs, else 0.
// Invariant: every write in a tick that changes a cell's material - its own chemistry, or a
// product spawned into a neighbour - stamps that cell (stamp = tick); later sweeps are chosen
// per chunk from what the first sweep saw, so an unstamped converted cell could be moved or
// re-run depending on unrelated neighbours.
// lx and ly are local to nb's centre chunk (so they start in [0, CHUNK) and may leave that
// range during the call, because a mover can travel up to 16 cells).
uint8_t update_cell(Neighborhood& nb, int lx, int ly, uint32_t tick, uint32_t seed,
                    const MaterialTable& mt, Sweep sweep, bool first_sweep);

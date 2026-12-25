#include "simulator.h"

#include <algorithm>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdlib>
#include <functional>
#include <mutex>
#include <queue>
#include <vector>

#include "job_pool.h"
#include "sim_rules.h"

namespace {
using Clock = std::chrono::steady_clock;

// Simulation order. Every direction cells move in runs as its own sweep, one after another
// (Down, Up, Left, Right), and a sweep scans from downstream up: chunk rows bottom-up for
// Down, so a chunk runs after the three chunks of the row below it and a falling cell finds
// the space its neighbour vacated this tick, exactly as the bottom-up line scan inside a chunk
// does (a stream no longer jams and fans out on a border). Up mirrors it top-down; Left and
// Right turn it on its side, with chunk columns and cell columns as the lines.
// Inside a line of chunks, chunks run as pairs across the sweep (horizontal pairs for
// Down/Up, vertical for Left/Right) whose lines are scanned interleaved, as one strip 128
// cells wide: a chunk that ran all its lines before its neighbour would refill the column a
// border cell just left from upstream before the neighbour's cells could flow into it
// sideways, and a liquid front would stand as a wall on every border along the sweep. The
// pairing shifts by one chunk every two ticks, so each border is inside a pair half the time,
// for both scan directions along a line. A cell moves at most 16 cells, well under a chunk,
// so it never reaches past its 3x3 neighbours, and pairs of one parity in a line are two
// chunks apart: they can run together.
int pairing_offset(uint32_t tick) { return (int)((tick >> 1) & 1); }

int pair_of(int across, int offset) { return floor_div(across - offset, 2); }

// A sweep's view of chunk and cell coordinates: `along` is the axis its cells move on,
// `across` the axis its pairs and lines run on. `reverse`: downstream is the higher
// coordinate (Down, Right), so the higher chunks and lines run first.
struct Frame {
	bool vertical, reverse;
	explicit Frame(Sweep s) : vertical(s == Sweep::Down || s == Sweep::Up),
	                          reverse(s == Sweep::Down || s == Sweep::Right) {}
	int across(ChunkCoord c) const { return vertical ? c.x : c.y; }
	int rank(ChunkCoord c) const {  // run order of chunk lines, downstream first
		const int a = vertical ? c.y : c.x;
		return reverse ? -a : a;
	}
};

struct ChunkPair {
	int rank, index;  // Frame::rank of its chunk line, pair_of() of its chunks
	Chunk* half[2] = {};  // lower, higher across; null when that chunk is not awake
};

bool runs_before(const ChunkPair& a, const ChunkPair& b) {
	if (a.rank != b.rank) return a.rank < b.rank;
	return (a.index & 1) < (b.index & 1);
}

// Two pairs touch a common cell only if some chunk of one is within one chunk of some chunk
// of the other: a pair reaches at most 17 cells (a move, then chemistry) past its own chunks,
// so pairs with a chunk between them never meet.
bool near(const ChunkPair& a, const ChunkPair& b) {
	for (const Chunk* p : a.half)
		for (const Chunk* q : b.half)
			if (p && q && std::abs(p->coord.x - q->coord.x) <= 1 && std::abs(p->coord.y - q->coord.y) <= 1)
				return true;
	return false;
}

// Runs the pairs on the pool in an order the sorted list allows: a pair waits only for the
// earlier pairs it can touch (near()). Pairs that touch no common cell cannot change each
// other's result in either order, so the tick matches the single-threaded walk of the list
// cell for cell, whatever the sweep, while lines overlap where the awake chunks are uneven
// instead of meeting at a barrier.
template <class F>
void run_pairs(JobPool& pool, const std::vector<ChunkPair>& pairs, const F& simulate) {
	const int n = (int)pairs.size();
	std::vector<std::vector<int>> dependents((size_t)n);
	std::vector<int> pending((size_t)n);  // guarded by `lock` once the workers run
	std::vector<int> ready;
	// ponytail: O(n²) dependency scan over awake pairs; index by chunk coord if pair counts grow past a few hundred
	for (int k = 0; k < n; ++k) {
		int deps = 0;
		for (int d = 0; d < k; ++d)
			if (near(pairs[(size_t)d], pairs[(size_t)k])) {
				dependents[(size_t)d].push_back(k);
				++deps;
			}
		pending[(size_t)k] = deps;
		if (deps == 0) ready.push_back(k);
	}

	// Lowest list position first: the downstream lines carry the longest chains of waiting pairs.
	std::mutex lock;
	std::condition_variable wake;  // a pair became ready, or the last one finished
	std::priority_queue<int, std::vector<int>, std::greater<int>> queue(std::greater<int>(), ready);
	int remaining = n;  // guarded by `lock`
	pool.parallel_for(pool.workers(), [&](int) {
		std::unique_lock<std::mutex> guard(lock);
		for (;;) {
			wake.wait(guard, [&] { return !queue.empty() || remaining == 0; });
			if (queue.empty()) return;
			const int k = queue.top();
			queue.pop();
			guard.unlock();
			simulate(pairs[(size_t)k]);
			int woke = 0;
			guard.lock();
			for (int d : dependents[(size_t)k])
				if (--pending[(size_t)d] == 0) {
					queue.push(d);
					++woke;
				}
			if (--remaining == 0) wake.notify_all();
			else if (woke > 1) wake.notify_all();
			else if (woke == 1) wake.notify_one();
		}
	});
}
}  // namespace

void Simulator::tick() {
	const Clock::time_point start = Clock::now();
	// 1-based: a freshly spawned cell has stamp 0, which must not look "already updated".
	const uint32_t tick = ++tick_;

	// 1. Publish what last tick marked, then start collecting this tick's marks. This has to
	// be a full pass first: a mark written while simulating must not run in the same tick.
	// A sleeping chunk (outside the active rect) instead drops `cur` and keeps `next`, so its
	// accumulated marks survive until it wakes; an empty `cur` also skips it below. A chunk
	// only partly inside the active cells runs the inside part of `next` and keeps all of it.
	int chunks_active = 0;
	grid.for_each_chunk([&](Chunk& c) {
		if (active_rect && !active_rect->contains(c.coord)) {
			c.cur.reset();
			return;
		}
		++chunks_active;
		c.cur = c.next;
		if (active_cells) {
			const int ox = c.coord.x * CHUNK, oy = c.coord.y * CHUNK;
			const int x0 = std::max(0, active_cells->x0 - ox), y0 = std::max(0, active_cells->y0 - oy);
			const int x1 = std::min(CHUNK - 1, active_cells->x1 - ox), y1 = std::min(CHUNK - 1, active_cells->y1 - oy);
			if (x0 > 0 || y0 > 0 || x1 < CHUNK - 1 || y1 < CHUNK - 1) {
				// ponytail: border chunks rescan their inside part every tick; split DirtyRect if it shows in sim_ms
				DirtyRect& r = c.cur;
				r.x0 = std::max(r.x0, x0);
				r.y0 = std::max(r.y0, y0);
				r.x1 = std::min(r.x1, x1);
				r.y1 = std::min(r.y1, y1);
				if (r.x1 < r.x0 || r.y1 < r.y0) r.reset();
				return;  // `next` stays: its marks outside the cells wait for them to be active
			}
		}
		c.next.reset();
	});

	stats_ = SimStats{};
	stats_.chunks_active = chunks_active;

	// 2. Simulate every chunk that last tick woke, one sweep per direction, in the order above.
	// SimStats is filled from these relaxed counters once every worker is done.
	std::atomic<int> chunks{0}, cells{0};
	const uint32_t seed = grid.seed();
	const MaterialTable& mt = grid.materials();
	const bool forward = (tick & 1) == 0;  // lines run towards the higher across coordinate
	const int offset = pairing_offset(tick);

	std::vector<Chunk*> awake;
	grid.for_each_chunk([&](Chunk& c) {
		if (!c.cur.empty()) awake.push_back(&c);
	});

	// The first sweep (Down) visits every awake cell: it runs the chemistry of cells that never
	// move and notes, per chunk, which later sweeps its cells need. A later sweep only visits
	// those chunks, so with one direction in play the tick is the single sweep it always was.
	for (int s = 0; s < 4; ++s) {
		const Sweep sweep = (Sweep)s;
		const bool first = s == 0;
		const Frame f(sweep);

		// One line of one chunk, across it in the tick's direction; `l` is the local along
		// coordinate. Returns the cells visited and ORs the later sweeps they need into `later`.
		auto scan_line = [&](Chunk& c, Neighborhood& nb, int l, uint8_t& later) {
			const DirtyRect& r = c.cur;
			const int lo = f.vertical ? r.x0 : r.y0, hi = f.vertical ? r.x1 : r.y1;
			if (l < (f.vertical ? r.y0 : r.x0) || l > (f.vertical ? r.y1 : r.x1)) return 0;
			for (int i = 0; i <= hi - lo; ++i) {
				const int a = forward ? lo + i : hi - i;
				later |= f.vertical ? update_cell(nb, a, l, tick, seed, mt, sweep, first)
				                    : update_cell(nb, l, a, tick, seed, mt, sweep, first);
			}
			return hi - lo + 1;
		};

		auto simulate = [&](const ChunkPair& p) {
			// Scan order: the line runs across both chunks towards the higher coordinate, or back.
			Chunk* order[2] = {p.half[0], p.half[1]};
			if (!forward) std::swap(order[0], order[1]);
			Neighborhood nb[2];
			uint8_t later[2] = {};
			int lo = CHUNK, hi = -1;  // the lines either chunk has dirty
			for (int h = 0; h < 2; ++h) {
				if (!order[h]) continue;
				chunks.fetch_add(1, std::memory_order_relaxed);
				nb[h].build(grid, order[h]->coord);
				const DirtyRect& r = order[h]->cur;
				lo = std::min(lo, f.vertical ? r.y0 : r.x0);
				hi = std::max(hi, f.vertical ? r.y1 : r.x1);
			}
			int visited = 0;
			for (int i = 0; i <= hi - lo; ++i) {
				const int l = f.reverse ? hi - i : lo + i;  // downstream line first
				for (int h = 0; h < 2; ++h)
					if (order[h]) visited += scan_line(*order[h], nb[h], l, later[h]);
			}
			// Only this job touches its chunks' scratch, and the next sweep reads it after the
			// pool has finished this one.
			if (first)
				for (int h = 0; h < 2; ++h)
					if (order[h]) order[h]->later_sweeps = later[h];
			cells.fetch_add(visited, std::memory_order_relaxed);
		};

		// Collect and sort this sweep's pairs here, before any worker starts: the list is shared,
		// so it must not be built while the workers run. The single-threaded tick walks the list
		// in order; run_pairs keeps every order that can matter, so both agree cell for cell.
		std::vector<Chunk*> in_sweep;
		for (Chunk* c : awake)
			if (first || (c->later_sweeps >> s) & 1) in_sweep.push_back(c);
		if (in_sweep.empty()) continue;
		std::sort(in_sweep.begin(), in_sweep.end(), [&](const Chunk* a, const Chunk* b) {
			if (f.rank(a->coord) != f.rank(b->coord)) return f.rank(a->coord) < f.rank(b->coord);
			return f.across(a->coord) < f.across(b->coord);
		});
		std::vector<ChunkPair> pairs;
		for (Chunk* c : in_sweep) {
			const int rank = f.rank(c->coord), index = pair_of(f.across(c->coord), offset);
			if (pairs.empty() || pairs.back().rank != rank || pairs.back().index != index)
				pairs.push_back(ChunkPair{rank, index});
			pairs.back().half[f.across(c->coord) - offset - 2 * index] = c;
		}
		std::stable_sort(pairs.begin(), pairs.end(), runs_before);
		if (pool == nullptr) {
			for (const ChunkPair& p : pairs) simulate(p);
		} else {
			run_pairs(*pool, pairs, simulate);
		}
	}

	stats_.chunks_simulated = chunks.load(std::memory_order_relaxed);
	stats_.cells_updated = cells.load(std::memory_order_relaxed);
	stats_.sim_ms = std::chrono::duration<double, std::milli>(Clock::now() - start).count();
}

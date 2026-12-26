#pragma once
#include <cstdint>
#include <memory>
#include <unordered_map>
#include <utility>
#include <vector>

#include "chunk.h"
#include "coords.h"
#include "material.h"

// A cell carrying a material's defaults plus its own per-pixel shade. Shared by the
// generators and by WorldGrid::set so both spawn identical cells.
Cell spawn_cell(MatId mat, const MaterialTable& table, uint32_t seed, int wx, int wy);
Cell spawn_cell(MatId mat, const MaterialTable& table, uint32_t seed, int wx, int wy, int tx, int ty);

// Texel index into a 16x16 texture (row-major y*16+x); coordinates wrap mod 16.
inline uint8_t texel_index(int tx, int ty) { return (uint8_t)((tx & 15) + (ty & 15) * 16); }

class ChunkGenerator {
public:
	virtual ~ChunkGenerator() = default;
	virtual void generate(ChunkCoord coord, Chunk& out, uint32_t seed) const = 0;
};

// Fresh heap chunk: coord set, cells generated, dirty rects untouched (the grid decides
// what to wake).
std::unique_ptr<Chunk> make_chunk(ChunkCoord coord, const ChunkGenerator& gen, uint32_t seed);

// Air inside the half-open world-pixel rect [x0,x1) x [y0,y1), `solid_mat` outside.
class BoxGenerator : public ChunkGenerator {
public:
	BoxGenerator(int x0, int y0, int x1, int y1, MatId solid_mat, const MaterialTable& table)
	    : x0(x0), y0(y0), x1(x1), y1(y1), solid_mat(solid_mat), table(table) {}

	void generate(ChunkCoord coord, Chunk& out, uint32_t seed) const override;

private:
	int x0, y0, x1, y1;
	MatId solid_mat;
	const MaterialTable& table;
};

// A world-sized picture: `rgba` is row-major 0xRRGGBBAA, its top-left at world (0, 0). Inside
// it alpha 0 is air, a colour in `colours` is that material and any other colour is air;
// outside it every cell is `border`. Edges get the EdgeCrustPass crust.
class ImageGenerator : public ChunkGenerator {
public:
	ImageGenerator(std::vector<uint32_t> rgba, int width, int height, std::unordered_map<uint32_t, MatId> colours,
	               MatId border, const MaterialTable& table)
	    : rgba(std::move(rgba)), width(width), height(height), colours(std::move(colours)), border(border),
	      table(table) {}

	void generate(ChunkCoord coord, Chunk& out, uint32_t seed) const override;

private:
	MatId material_at(int wx, int wy) const;

	std::vector<uint32_t> rgba;
	int width, height;
	std::unordered_map<uint32_t, MatId> colours;
	MatId border;
	const MaterialTable& table;
};

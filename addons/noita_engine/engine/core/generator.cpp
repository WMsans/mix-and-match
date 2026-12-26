#include "generator.h"

#include "edge_crust_pass.h"

#include "rng.h"

std::unique_ptr<Chunk> make_chunk(ChunkCoord coord, const ChunkGenerator& gen, uint32_t seed) {
	std::unique_ptr<Chunk> chunk = std::make_unique<Chunk>();
	chunk->coord = coord;
	gen.generate(coord, *chunk, seed);
	return chunk;
}

Cell spawn_cell(MatId mat, const MaterialTable& table, uint32_t seed, int wx, int wy) {
	return spawn_cell(mat, table, seed, wx, wy, wx, wy);
}

Cell spawn_cell(MatId mat, const MaterialTable& table, uint32_t seed, int wx, int wy, int tx, int ty) {
	const CompiledMaterial& def = table.get(mat);
	Cell c{};
	c.mat = mat;
	c.temp = def.base_temp;
	c.life = def.lifetime;
	c.shade = def.texture_rgba.empty() || def.scatter_texture ? (uint8_t)(hash5(seed, 0, wx, wy, 0) & 0xFF) : texel_index(tx, ty);
	return c;
}

void BoxGenerator::generate(ChunkCoord coord, Chunk& out, uint32_t seed) const {
	const int base_x = coord.x * CHUNK;
	const int base_y = coord.y * CHUNK;
	for (int ly = 0; ly < CHUNK; ++ly) {
		const int wy = base_y + ly;
		for (int lx = 0; lx < CHUNK; ++lx) {
			const int wx = base_x + lx;
			const bool inside = wx >= x0 && wx < x1 && wy >= y0 && wy < y1;
			out.at(lx, ly) = spawn_cell(inside ? MAT_AIR : solid_mat, table, seed, wx, wy);
		}
	}
}

MatId ImageGenerator::material_at(int wx, int wy) const {
	if (wx < 0 || wy < 0 || wx >= width || wy >= height) return border;
	const uint32_t px = rgba[(size_t)wy * width + wx];
	if ((px & 0xFFu) == 0) return MAT_AIR;
	const auto it = colours.find(px);
	return it == colours.end() ? MAT_AIR : it->second;
}

void ImageGenerator::generate(ChunkCoord coord, Chunk& out, uint32_t seed) const {
	const EdgeCrustPass crust(table, seed);
	const int m = crust.margin();
	GenRegion region;
	region.x0 = coord.x * CHUNK - m;
	region.y0 = coord.y * CHUNK - m;
	region.size = CHUNK + 2 * m;
	region.mat.resize((size_t)region.size * region.size);
	region.flags.assign(region.mat.size(), 0);
	size_t i = 0;
	for (int y = 0; y < region.size; ++y)
		for (int x = 0; x < region.size; ++x) region.mat[i++] = material_at(region.x0 + x, region.y0 + y);
	crust.apply(region);
	for (int ly = 0; ly < CHUNK; ++ly)
		for (int lx = 0; lx < CHUNK; ++lx) {
			const int wx = coord.x * CHUNK + lx, wy = coord.y * CHUNK + ly;
			Cell& cell = out.at(lx, ly) = spawn_cell(region.mat_at(wx, wy), table, seed, wx, wy);
			cell.flags |= region.flags_at(wx, wy);
		}
}

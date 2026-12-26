#include "edge_crust_pass.h"

#include <algorithm>

#include "rng.h"

namespace {

constexpr uint32_t SALT_EDGE_CRUST = 0x71u;  // 0x70 is CrustPass's
constexpr float NOISE_FREQUENCY = 0.09f;
// Chamfer distance: a straight step costs 3, a diagonal 4, so 3 units = 1 cell.
constexpr int STRAIGHT = 3, DIAGONAL = 4;
constexpr int FAR = 1 << 20;

}  // namespace

EdgeCrustPass::EdgeCrustPass(const MaterialTable& table, uint32_t seed) : table_(table), seed_(seed) {
	noise_.SetNoiseType(FastNoiseLite::NoiseType_OpenSimplex2);
	noise_.SetFrequency(NOISE_FREQUENCY);
	noise_.SetSeed((int)hash5(seed, 0, 0, 0, SALT_EDGE_CRUST));
}

void EdgeCrustPass::apply(GenRegion& region) const {
	const int n = region.size;
	std::vector<int> dist((size_t)n * n, FAR);
	bool any_open = false, any_crusted = false;
	std::vector<uint8_t> crusted((size_t)n * n, 0);
	for (size_t i = 0; i < dist.size(); ++i) {
		const CompiledMaterial& def = table_.get(region.mat[i]);
		if (def.cls == MatClass::Empty || def.cls == MatClass::Liquid || def.cls == MatClass::Gas) {
			dist[i] = 0;
			any_open = true;
		} else if (def.cls == MatClass::Solid && !def.crust_rgba.empty()) {
			crusted[i] = 1;
			any_crusted = true;
		}
	}
	if (!any_open || !any_crusted) return;  // most of a world is solid through and through

	auto relax = [&](int x, int y, int dx, int dy, int cost) {
		const int ox = x + dx, oy = y + dy;
		if (ox < 0 || oy < 0 || ox >= n || oy >= n) return;
		int& d = dist[(size_t)y * n + x];
		d = std::min(d, dist[(size_t)oy * n + ox] + cost);
	};
	for (int y = 0; y < n; ++y)
		for (int x = 0; x < n; ++x) {
			relax(x, y, -1, 0, STRAIGHT);
			relax(x, y, 0, -1, STRAIGHT);
			relax(x, y, -1, -1, DIAGONAL);
			relax(x, y, 1, -1, DIAGONAL);
		}
	for (int y = n - 1; y >= 0; --y)
		for (int x = n - 1; x >= 0; --x) {
			relax(x, y, 1, 0, STRAIGHT);
			relax(x, y, 0, 1, STRAIGHT);
			relax(x, y, 1, 1, DIAGONAL);
			relax(x, y, -1, 1, DIAGONAL);
		}

	for (int y = 0; y < n; ++y)
		for (int x = 0; x < n; ++x) {
			const size_t i = (size_t)y * n + x;
			if (!crusted[i] || dist[i] > MAX_DEPTH * STRAIGHT) continue;
			const int wx = region.x0 + x, wy = region.y0 + y;
			const float depth = 2.0f + 2.8f * std::clamp(noise_.GetNoise((float)wx, (float)wy) + 0.35f, 0.0f, 1.1f) +
			                    0.9f * hash_unit(hash5(seed_, 0, wx, wy, SALT_EDGE_CRUST));
			if (dist[i] <= depth * STRAIGHT) region.flags[i] |= FLAG_CRUST;
		}
}

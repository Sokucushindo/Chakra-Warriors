#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <vector>

namespace godot {
// Arazi yüksekliği (Game.terrain_height ile birebir; çift duyarlık). Veri bir kez verilir, sorgu her iş parçacığından okunabilir.
class CwTerrain : public RefCounted {
	GDCLASS(CwTerrain, RefCounted)
	struct Patch {
		double x0, z0, size, res, fade;
		int n;
		std::vector<float> data;
	};
	std::vector<float> heights;
	std::vector<uint8_t> biome, shape;
	int hw = 0, hh = 0;
	double x0 = 0.0, y1 = 0.0, res = 4.0, detail_max = 26.0;
	std::vector<Patch> patches;
	inline double bb(const std::vector<uint8_t> &b, int i, int ch, double tx, double tz) const;
protected:
	static void _bind_methods();
public:
	void setup(const PackedFloat32Array &h, int p_hw, int p_hh, double p_x0, double p_y1, double p_res, const PackedByteArray &bio,
			const PackedByteArray &shp, double dmax);
	void set_patches(const Array &pts);
	double height(double x, double z) const;
	int patch_count() const { return (int)patches.size(); }
};

// Efekt geometrisi + kalabalık itmesi (durumsuz)
class CwFx : public RefCounted {
	GDCLASS(CwFx, RefCounted)
protected:
	static void _bind_methods();
public:
	// Şerit: polys [{"p": [Vector3], "w", "a", "k" | "t"}]; style 0 = RaitonLib.draw (u = uzunluk), 1 = LightningFX._draw_polys (u = sıra)
	// Dönüş: [vertex, color, uv, index] ya da boş dizi
	static Array ribbon(const Array &polys, double amul, const Vector3 &cam, bool flat, int style);
	// LightningFX._tube: halkalı tüp, dönüş [vertex, normal, uv] (indekssiz üçgen listesi)
	static Array tube(const Array &pts, const Array &rads, int sides, double k);
	// Fighter._crowd_push: pos/alive tüm dövüşçüler, me = kendi indeksi
	static Vector3 crowd_push(const PackedVector3Array &pos, const PackedByteArray &alive, int me, double ang);
};
}

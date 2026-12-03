#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/skeleton3d.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <vector>

namespace godot {
// Saç / kumaş sallanması (Dangle.step) tamamen C++: zincir verisi + durum burada; betik yalnız rüzgâr toplamı ve çarpışma
// kürelerini verir. Davranış dangle.gd step() ile birebir (eşdeğerlik: tests/dbg_dangle_cmp.gd).
class CwDangle : public RefCounted {
	GDCLASS(CwDangle, RefCounted)
	struct Chain {
		std::vector<Vector3> rest, p, o;
		std::vector<float> len, stv;
		std::vector<int> nbr, near;
		int b0 = 0, col_from = 2;
		float stiff = 0.3f, stiff_tip = 0.12f, damp = 0.82f, grav = 0.2f, drag = 1.0f, air = 0.6f, follow = 0.65f, inertia = 0.8f, cr = 0.015f, couple = 0.5f;
		Quaternion lq; bool has_lq = false;
		Vector3 rv; bool has_rv = false;
		Vector3 ra;
		Vector3 bc; float br = 0.0f; bool has_bc = false;
		float sth = -1.0f;
	};
	std::vector<Chain> ch;
	bool live = false;
	float t = 0.0f;
protected:
	static void _bind_methods();
public:
	void add_chain(const PackedVector3Array &rest, const PackedFloat32Array &len, int b0, const Dictionary &prm);
	void set_nbr(int ci, const PackedInt32Array &nb);
	void reset();
	void kick(const Vector3 &v);
	void step(Object *skel, const Transform3D &xf, const Transform3D &inv, float dt, const Vector3 &ext,
			const PackedVector3Array &col_c, const PackedFloat32Array &col_r, const PackedByteArray &col_soft);
};
}

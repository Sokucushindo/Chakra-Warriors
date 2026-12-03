#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/classes/skeleton3d.hpp>

namespace godot {
// Sıcak döngüler için durumsuz yardımcılar (statik). Betik tarafı: LazyFx.g("Native") -> CwNative varsa onu çağırır.
class CwNative : public RefCounted {
	GDCLASS(CwNative, RefCounted)
protected:
	static void _bind_methods();
public:
	static int ping();
	// konumlar içinde center'a r yarıçaplı (xz + y) küreye girenlerin indeksleri (radii: her birinin gövde yarıçapı)
	static PackedInt32Array within(const PackedVector3Array &pos, const PackedFloat32Array &radii, const Vector3 &center, float r);
	// her nokta için en yakın 'k' komşu (aynı dizide) indeksleri — kalabalık itme / sıra kademesi için
	static PackedInt32Array nearest_order(const PackedVector3Array &pos, const Vector3 &from);
	// Dangle.step iç döngüsü (bir zincir): p/o güncellenir, dönüş = yeni p (n) + yeni o (n)
	static PackedVector3Array dangle_chain(const PackedVector3Array &p, const PackedVector3Array &o, const PackedVector3Array &rest,
			const PackedFloat32Array &lens, const PackedFloat32Array &stv, const Transform3D &xf, const PackedFloat32Array &prm,
			const PackedVector3Array &vecs, const PackedVector3Array &col_c, const PackedFloat32Array &col_r, const PackedByteArray &col_soft);
	// Dangle kemik çıkışı: dünya noktalarından kemik konum + dönüşü
	static void dangle_pose(Object *skel, int b0, const PackedVector3Array &rest, const PackedVector3Array &p, const Transform3D &inv);
	// PoseOverlay temel işlemleri: kemiği model uzayında bir yöne çevir (w ağırlıkla) / yerel euler dönüşü ekle
	static void rot_model(Object *skel, int bi, const Vector3 &dir_model, float w);
	static void add_local(Object *skel, int bi, const Vector3 &euler, float w);
};
}

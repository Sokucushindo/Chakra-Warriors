#include "cw_native.h"
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <vector>

using namespace godot;

void CwNative::_bind_methods() {
	ClassDB::bind_static_method("CwNative", D_METHOD("ping"), &CwNative::ping);
	ClassDB::bind_static_method("CwNative", D_METHOD("within", "pos", "radii", "center", "r"), &CwNative::within);
	ClassDB::bind_static_method("CwNative", D_METHOD("nearest_order", "pos", "from"), &CwNative::nearest_order);
	ClassDB::bind_static_method("CwNative", D_METHOD("dangle_chain", "p", "o", "rest", "lens", "stv", "xf", "prm", "vecs", "col_c", "col_r", "col_soft"), &CwNative::dangle_chain);
	ClassDB::bind_static_method("CwNative", D_METHOD("dangle_pose", "skel", "b0", "rest", "p", "inv"), &CwNative::dangle_pose);
	ClassDB::bind_static_method("CwNative", D_METHOD("rot_model", "skel", "bi", "dir_model", "w"), &CwNative::rot_model);
	ClassDB::bind_static_method("CwNative", D_METHOD("add_local", "skel", "bi", "euler", "w"), &CwNative::add_local);
}

int CwNative::ping() { return 4720; }

PackedInt32Array CwNative::within(const PackedVector3Array &pos, const PackedFloat32Array &radii, const Vector3 &center, float r) {
	PackedInt32Array out;
	const int n = pos.size();
	const Vector3 *p = pos.ptr();
	const float *rr = radii.ptr();
	const bool hr = radii.size() == n;
	for (int i = 0; i < n; i++) {
		const float lim = r + (hr ? rr[i] : 0.0f);
		if ((p[i] - center).length_squared() <= lim * lim) out.push_back(i);
	}
	return out;
}

PackedInt32Array CwNative::nearest_order(const PackedVector3Array &pos, const Vector3 &from) {
	const int n = pos.size();
	std::vector<std::pair<float, int>> v(n);
	const Vector3 *p = pos.ptr();
	for (int i = 0; i < n; i++) v[i] = { (p[i] - from).length_squared(), i };
	std::sort(v.begin(), v.end());
	PackedInt32Array out;
	out.resize(n);
	for (int i = 0; i < n; i++) out.set(i, v[i].second);
	return out;
}

// prm: [h, damp, drag, air, inertia, sc, cr, col_from, soft]   vecs: [grav, ext*flut, rvel, racc]
PackedVector3Array CwNative::dangle_chain(const PackedVector3Array &p_in, const PackedVector3Array &o_in, const PackedVector3Array &rest,
		const PackedFloat32Array &lens, const PackedFloat32Array &stv, const Transform3D &xf, const PackedFloat32Array &prm,
		const PackedVector3Array &vecs, const PackedVector3Array &col_c, const PackedFloat32Array &col_r, const PackedByteArray &col_soft) {
	const int n = rest.size();
	PackedVector3Array out;
	out.resize(n * 2);
	if (n < 2 || p_in.size() < n || o_in.size() < n || prm.size() < 9 || vecs.size() < 4) {
		for (int i = 0; i < n; i++) { out.set(i, i < p_in.size() ? p_in[i] : Vector3()); out.set(n + i, i < o_in.size() ? o_in[i] : Vector3()); }
		return out;
	}
	std::vector<Vector3> p(n), o(n);
	for (int i = 0; i < n; i++) { p[i] = p_in[i]; o[i] = o_in[i]; }
	const float h = prm[0], damp = prm[1], drag = prm[2], air = prm[3], inertia = prm[4], sc = prm[5], cr = prm[6];
	const int col_from = (int)prm[7];
	const bool soft = prm[8] > 0.5f;
	const Vector3 grav = vecs[0], extf = vecs[1], rvel = vecs[2], racc = vecs[3];
	const Basis &xb = xf.basis;
	const int nc = col_c.size();
	const Vector3 *rs = rest.ptr();
	const float *ln = lens.ptr();
	const float *st = stv.ptr();
	const bool has_st = stv.size() == n;
	Vector3 prev_rp;
	for (int k = 1; k < n; k++) {
		const float stiff = has_st ? st[k] : 0.3f;
		Vector3 cur = p[k];
		const Vector3 vel = (cur - o[k]) / h;
		o[k] = cur;
		const Vector3 acc = grav + extf - vel * drag - rvel * air - racc * inertia;
		cur += vel * h * damp + acc * h * h;
		const Vector3 seg = xb.xform(rs[k] - rs[k - 1]);
		Vector3 tgt = p[k - 1] + seg;
		if (k >= 2) {
			const Vector3 cp = (p[k - 1] - p[k - 2]).normalized();
			tgt += (cp - prev_rp) * (seg.length() * 0.6f);
		}
		prev_rp = seg.normalized();
		cur = cur.lerp(tgt, stiff);
		const Vector3 dv = cur - p[k - 1];
		const float L = dv.length();
		if (L > 0.00001f && k - 1 < lens.size()) cur = p[k - 1] + dv * (ln[k - 1] * sc / L);
		if (k >= col_from) {
			const Vector3 rw = soft ? xf.xform(rs[k]) : Vector3();
			for (int c = 0; c < nc; c++) {
				const Vector3 cc = col_c[c];
				float rr = col_r[c] + cr;
				const bool cs = c < col_soft.size() && col_soft[c] != 0;
				if (cs) rr = std::min(rr, rw.distance_to(cc));
				const Vector3 dc = cur - cc;
				const float dl = dc.length();
				if (dl < rr && dl > 0.00001f) cur = cc + dc * (rr / dl);
			}
		}
		p[k] = cur;
	}
	for (int i = 0; i < n; i++) { out.set(i, p[i]); out.set(n + i, o[i]); }
	return out;
}

void CwNative::dangle_pose(Object *skel_obj, int b0, const PackedVector3Array &rest, const PackedVector3Array &p, const Transform3D &inv) {
	Skeleton3D *sk = Object::cast_to<Skeleton3D>(skel_obj);
	const int n = rest.size();
	if (sk == nullptr || n < 2 || p.size() < n) return;
	std::vector<Vector3> lp(n);
	for (int k = 0; k < n; k++) lp[k] = inv.xform(p[k]);
	for (int k = 0; k < n; k++) {
		const int a = std::min(k, n - 2);
		const Vector3 rd = (rest[a + 1] - rest[a]).normalized();
		const Vector3 cd = (lp[a + 1] - lp[a]).normalized();
		Quaternion q;
		if (rd != Vector3() && cd != Vector3() && rd.dot(cd) < 0.99999f) {
			q = rd.dot(cd) > -0.999f ? Quaternion(rd, cd) : Quaternion(Vector3(0, 1, 0), 3.14159265358979f);
		}
		sk->set_bone_pose_position(b0 + k, lp[k]);
		sk->set_bone_pose_rotation(b0 + k, q);
	}
}

void CwNative::rot_model(Object *skel_obj, int bi, const Vector3 &dir_model, float w) {
	Skeleton3D *sk = Object::cast_to<Skeleton3D>(skel_obj);
	if (sk == nullptr || bi < 0) return;
	const Transform3D gp = sk->get_bone_global_pose(bi);
	const Vector3 cur_dir = gp.basis.get_column(1).normalized();
	const Vector3 want = dir_model.normalized();
	const Quaternion q(cur_dir, want);
	const int parent = sk->get_bone_parent(bi);
	const Basis parent_basis = parent >= 0 ? sk->get_bone_global_pose(parent).basis : Basis();
	const Basis new_global = Basis(q) * gp.basis;
	const Quaternion local = (parent_basis.inverse() * new_global).get_rotation_quaternion();
	const Quaternion cur = sk->get_bone_pose_rotation(bi);
	sk->set_bone_pose_rotation(bi, cur.slerp(local, CLAMP(w, 0.0f, 1.0f)));
}

void CwNative::add_local(Object *skel_obj, int bi, const Vector3 &euler, float w) {
	Skeleton3D *sk = Object::cast_to<Skeleton3D>(skel_obj);
	if (sk == nullptr || bi < 0) return;
	const Quaternion cur = sk->get_bone_pose_rotation(bi);
	sk->set_bone_pose_rotation(bi, cur * Quaternion::from_euler(euler * w));
}

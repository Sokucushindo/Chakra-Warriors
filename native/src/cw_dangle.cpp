#include "cw_dangle.h"
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;

void CwDangle::_bind_methods() {
	ClassDB::bind_method(D_METHOD("add_chain", "rest", "len", "b0", "prm"), &CwDangle::add_chain);
	ClassDB::bind_method(D_METHOD("set_nbr", "ci", "nb"), &CwDangle::set_nbr);
	ClassDB::bind_method(D_METHOD("reset"), &CwDangle::reset);
	ClassDB::bind_method(D_METHOD("kick", "v"), &CwDangle::kick);
	ClassDB::bind_method(D_METHOD("step", "skel", "xf", "inv", "dt", "ext", "col_c", "col_r", "col_soft"), &CwDangle::step);
}

static float gf(const Dictionary &d, const char *k, float def) {
	Variant v = d.get(k, def);
	return (float)(double)v;
}

void CwDangle::add_chain(const PackedVector3Array &rest, const PackedFloat32Array &len, int b0, const Dictionary &prm) {
	Chain c;
	for (int i = 0; i < rest.size(); i++) c.rest.push_back(rest[i]);
	for (int i = 0; i < len.size(); i++) c.len.push_back(len[i]);
	c.b0 = b0;
	c.stiff = gf(prm, "stiff", 0.3f);
	c.stiff_tip = prm.has("stiff_tip") ? gf(prm, "stiff_tip", 0.12f) : c.stiff * 0.4f;
	c.damp = gf(prm, "damp", 0.82f);
	c.grav = gf(prm, "grav", 0.2f);
	c.drag = gf(prm, "drag", 1.0f);
	c.air = gf(prm, "air", 0.6f);
	c.follow = gf(prm, "follow", 0.65f);
	c.inertia = gf(prm, "inertia", 0.8f);
	c.cr = gf(prm, "col_r", 0.015f);
	c.couple = gf(prm, "couple", 0.5f);
	c.col_from = (int)gf(prm, "col_from", 2.0f);
	ch.push_back(c);
}

void CwDangle::set_nbr(int ci, const PackedInt32Array &nb) {
	if (ci < 0 || ci >= (int)ch.size()) return;
	ch[ci].nbr.clear();
	for (int i = 0; i < nb.size(); i++) ch[ci].nbr.push_back(nb[i]);
}

void CwDangle::reset() { live = false; }

void CwDangle::kick(const Vector3 &v) {
	if (!live) return;
	for (Chain &c : ch) {
		const int n = (int)c.o.size();
		for (int k = 1; k < n; k++) c.o[k] -= v * (0.016f * (0.4f + 0.6f * float(k) / (n - 1)));
	}
}

void CwDangle::step(Object *skel_obj, const Transform3D &xf, const Transform3D &inv, float dt, const Vector3 &ext,
		const PackedVector3Array &col_c, const PackedFloat32Array &col_r, const PackedByteArray &col_soft) {
	Skeleton3D *sk = Object::cast_to<Skeleton3D>(skel_obj);
	if (sk == nullptr || ch.empty()) return;
	const float h = CLAMP(dt, 0.001f, 0.033f);
	t += h;
	if (!live || (!ch[0].p.empty() && ch[0].p[0].distance_to(xf.xform(ch[0].rest[0])) > 1.5f)) {
		for (Chain &c : ch) {
			c.has_lq = false; c.has_rv = false; c.ra = Vector3();
			c.p.resize(c.rest.size()); c.o.resize(c.rest.size());
			for (size_t k = 0; k < c.rest.size(); k++) { c.p[k] = xf.xform(c.rest[k]); c.o[k] = c.p[k]; }
		}
		live = true;
	}
	const float sc = xf.basis.get_scale().x;
	const int ncol = col_c.size();
	const Quaternion rq = xf.basis.get_rotation_quaternion();
	for (size_t ci = 0; ci < ch.size(); ci++) {
		Chain &c = ch[ci];
		const int n = (int)c.rest.size();
		if (n < 2) continue;
		std::vector<Vector3> &p = c.p;
		std::vector<Vector3> &o = c.o;
		const float damp = std::pow(c.damp, h * 60.0f);
		const Vector3 grav = Vector3(0, -1, 0) * 9.8f * c.grav;
		const float flut = 0.75f + 0.25f * std::sin(t * 4.3f + float(ci) * 1.7f);
		const Vector3 prev_root = p[0];
		p[0] = xf.xform(c.rest[0]);
		o[0] = p[0];
		const Quaternion lq = c.has_lq ? c.lq : rq;
		c.lq = rq; c.has_lq = true;
		const Quaternion part = Quaternion().slerp((rq * lq.inverse()).normalized(), c.follow);
		if (std::abs(rq.dot(lq)) > 0.999995f) {
			const Vector3 dl = p[0] - prev_root;
			for (int k = 1; k < n; k++) { p[k] += dl; o[k] += dl; }
		} else {
			for (int k = 1; k < n; k++) {
				p[k] = p[0] + part.xform(p[k] - prev_root);
				o[k] = p[0] + part.xform(o[k] - prev_root);
			}
		}
		const float hr = std::max(dt, 0.001f);
		Vector3 rvel = (p[0] - prev_root) / hr;
		if (rvel.length() > 14.0f) rvel = rvel.normalized() * 14.0f;
		const Vector3 lv = c.has_rv ? c.rv : rvel;
		c.rv = rvel; c.has_rv = true;
		c.ra = c.ra.lerp((rvel - lv) / std::max(hr, 0.016f), 0.3f);
		Vector3 racc(c.ra.x, c.ra.y * 0.35f, c.ra.z);
		if (racc.length() > 40.0f) racc = racc.normalized() * 40.0f;
		if (!c.has_bc) {
			Vector3 bc;
			for (const Vector3 &q : c.rest) bc += q;
			bc /= float(n);
			float br = 0.0f;
			for (const Vector3 &q : c.rest) br = std::max(br, q.distance_to(bc));
			c.bc = bc; c.br = br; c.has_bc = true;
		}
		const Vector3 bcw = xf.xform(c.bc);
		const float brw = c.br * sc * 1.6f + c.cr + 0.04f;
		c.near.clear();
		bool soft = false;
		for (int q = 0; q < ncol; q++) {
			if (bcw.distance_to(col_c[q]) < brw + col_r[q]) {
				c.near.push_back(q);
				if (q < col_soft.size() && col_soft[q] != 0) soft = true;
			}
		}
		if ((int)c.stv.size() != n || std::abs(c.sth - h) > 0.002f) {
			c.stv.assign(n, 0.0f);
			for (int k = 1; k < n; k++) c.stv[k] = 1.0f - std::pow(1.0f - Math::lerp(c.stiff, c.stiff_tip, float(k - 1) / std::max(float(n - 2), 1.0f)), h * 60.0f);
			c.sth = h;
		}
		const Vector3 extf = ext * flut;
		Vector3 prev_rp;
		for (int k = 1; k < n; k++) {
			const float stiff = c.stv[k];
			Vector3 cur = p[k];
			const Vector3 vel = (cur - o[k]) / h;
			o[k] = cur;
			const Vector3 acc = grav + extf - vel * c.drag - rvel * c.air - racc * c.inertia;
			cur += vel * h * damp + acc * h * h;
			const Vector3 seg = xf.basis.xform(c.rest[k] - c.rest[k - 1]);
			Vector3 tgt = p[k - 1] + seg;
			if (k >= 2) {
				const Vector3 cp = (p[k - 1] - p[k - 2]).normalized();
				tgt += (cp - prev_rp) * (seg.length() * 0.6f);
			}
			prev_rp = seg.normalized();
			cur = cur.lerp(tgt, stiff);
			const Vector3 dv = cur - p[k - 1];
			const float L = dv.length();
			if (L > 0.00001f && k - 1 < (int)c.len.size()) cur = p[k - 1] + dv * (c.len[k - 1] * sc / L);
			if (k >= c.col_from) {
				const Vector3 rw = soft ? xf.xform(c.rest[k]) : Vector3();
				for (int q : c.near) {
					const Vector3 cc = col_c[q];
					float rr = col_r[q] + c.cr;
					const bool cs = q < col_soft.size() && col_soft[q] != 0;
					if (cs) rr = std::min(rr, rw.distance_to(cc));
					const Vector3 dc = cur - cc;
					const float dl2 = dc.length();
					if (dl2 < rr && dl2 > 0.00001f) cur = cc + dc * (rr / dl2);
				}
			}
			p[k] = cur;
		}
	}
	// komşu dilim bağı (etek, uzun saç)
	bool any_nb = false;
	for (const Chain &c : ch) if (!c.nbr.empty()) { any_nb = true; break; }
	if (any_nb) {
		std::vector<std::vector<Vector3>> offs(ch.size());
		for (size_t ci = 0; ci < ch.size(); ci++) {
			const Chain &c = ch[ci];
			offs[ci].resize(c.rest.size());
			for (size_t k = 0; k < c.rest.size(); k++) offs[ci][k] = c.p[k] - xf.xform(c.rest[k]);
		}
		for (size_t ci = 0; ci < ch.size(); ci++) {
			Chain &c = ch[ci];
			if (c.nbr.empty()) continue;
			for (size_t k = 1; k < c.rest.size(); k++) {
				Vector3 avg; int cnt = 0;
				for (int j : c.nbr) {
					if (j >= 0 && j < (int)offs.size() && k < offs[j].size()) { avg += offs[j][k]; cnt++; }
				}
				if (cnt == 0) continue;
				Vector3 cur = xf.xform(c.rest[k]) + offs[ci][k].lerp(avg / float(cnt), c.couple);
				for (int q : c.near) {
					if (q < col_soft.size() && col_soft[q] != 0) continue;
					const Vector3 cc = col_c[q];
					const float rr = col_r[q] + c.cr;
					const Vector3 dc = cur - cc;
					const float dl2 = dc.length();
					if (dl2 < rr && dl2 > 0.00001f) cur = cc + dc * (rr / dl2);
				}
				c.p[k] = cur;
			}
		}
	}
	// kemik çıkışı
	for (const Chain &c : ch) {
		const int n = (int)c.rest.size();
		if (n < 2) continue;
		std::vector<Vector3> lp(n);
		for (int k = 0; k < n; k++) lp[k] = inv.xform(c.p[k]);
		for (int k = 0; k < n; k++) {
			const int a = std::min(k, n - 2);
			const Vector3 rd = (c.rest[a + 1] - c.rest[a]).normalized();
			const Vector3 cd = (lp[a + 1] - lp[a]).normalized();
			Quaternion q;
			if (rd != Vector3() && cd != Vector3() && rd.dot(cd) < 0.99999f) {
				q = rd.dot(cd) > -0.999f ? Quaternion(rd, cd) : Quaternion(Vector3(0, 1, 0), 3.14159265358979f);
			}
			sk->set_bone_pose_position(c.b0 + k, lp[k]);
			sk->set_bone_pose_rotation(c.b0 + k, q);
		}
	}
}

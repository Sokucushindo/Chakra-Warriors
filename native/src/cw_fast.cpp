#include "cw_fast.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <cmath>

using namespace godot;

static inline double lerpd(double a, double b, double t) { return a + (b - a) * t; }
static inline double clampd(double v, double a, double b) { return v < a ? a : (v > b ? b : v); }
static inline int64_t flo(double v) { return (int64_t)std::floor(v); }

static inline int64_t wh_hash(int64_t px, int64_t pz, int64_t seed) {
	uint64_t h = ((uint64_t)(px & 0xFFFFFFFFLL) * 374761393ULL + (uint64_t)(pz & 0xFFFFFFFFLL) * 668265263ULL + (uint64_t)seed * 2246822519ULL) & 0xFFFFFFFFULL;
	h = ((h ^ (h >> 13)) * 1274126177ULL) & 0xFFFFFFFFULL;
	return (int64_t)(h ^ (h >> 16));
}
static inline double wh_lat(int64_t px, int64_t pz, int64_t seed) { return (double)(wh_hash(px, pz, seed) & 16777215) / 16777215.0; }
static inline double wh_vn(double x, double z, int64_t seed) {
	int64_t ix = flo(x), iz = flo(z);
	double fx = x - ix, fz = z - iz;
	double ux = fx * fx * (3.0 - 2.0 * fx), uz = fz * fz * (3.0 - 2.0 * fz);
	double a = lerpd(wh_lat(ix, iz, seed), wh_lat(ix + 1, iz, seed), ux);
	double b = lerpd(wh_lat(ix, iz + 1, seed), wh_lat(ix + 1, iz + 1, seed), ux);
	return lerpd(a, b, uz);
}
static inline double terrace(double h, double step_h, double edge) {
	double k = h / step_h;
	double f = clampd((k - std::floor(k) - edge) / (1.0 - edge), 0.0, 1.0);
	f = f * f * (3.0 - 2.0 * f);
	return (std::floor(k) + f) * step_h;
}

void CwTerrain::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "h", "hw", "hh", "x0", "y1", "res", "bio", "shp", "dmax"), &CwTerrain::setup);
	ClassDB::bind_method(D_METHOD("set_patches", "pts"), &CwTerrain::set_patches);
	ClassDB::bind_method(D_METHOD("height", "x", "z"), &CwTerrain::height);
	ClassDB::bind_method(D_METHOD("patch_count"), &CwTerrain::patch_count);
}

void CwTerrain::setup(const PackedFloat32Array &h, int p_hw, int p_hh, double p_x0, double p_y1, double p_res, const PackedByteArray &bio,
		const PackedByteArray &shp, double dmax) {
	heights.assign(h.ptr(), h.ptr() + h.size());
	biome.assign(bio.ptr(), bio.ptr() + bio.size());
	shape.assign(shp.ptr(), shp.ptr() + shp.size());
	hw = p_hw; hh = p_hh; x0 = p_x0; y1 = p_y1; res = p_res; detail_max = dmax;
}

void CwTerrain::set_patches(const Array &pts) {
	std::vector<Patch> np;
	for (int i = 0; i < pts.size(); i++) {
		Dictionary d = pts[i];
		Patch p;
		p.x0 = d["x0"]; p.z0 = d["z0"]; p.size = d["size"]; p.res = d["res"]; p.fade = d["fade"]; p.n = d["n"];
		PackedFloat32Array dat = d["data"];
		p.data.assign(dat.ptr(), dat.ptr() + dat.size());
		np.push_back(std::move(p));
	}
	patches.swap(np);
}

inline double CwTerrain::bb(const std::vector<uint8_t> &b, int i, int ch, double tx, double tz) const {
	double a = lerpd(b[i * 4 + ch], b[(i + 1) * 4 + ch], tx);
	double c = lerpd(b[(i + hw) * 4 + ch], b[(i + hw + 1) * 4 + ch], tx);
	return lerpd(a, c, tz) / 255.0;
}

double CwTerrain::height(double x, double z) const {
	if (hw < 2 || hh < 2 || heights.empty()) return 0.0;
	double fx = (x - x0) / res - 0.5, fz = (z + y1) / res - 0.5;
	int64_t fix = flo(fx), fiz = flo(fz);
	int ix = (int)std::min<int64_t>(std::max<int64_t>(fix, 0), hw - 2);
	int iz = (int)std::min<int64_t>(std::max<int64_t>(fiz, 0), hh - 2);
	int i = iz * hw + ix;
	double tx = clampd(fx - fix, 0.0, 1.0), tz = clampd(fz - fiz, 0.0, 1.0);
	double h = lerpd(lerpd(heights[i], heights[i + 1], tx), lerpd(heights[i + hw], heights[i + hw + 1], tx), tz);
	double amp = bb(biome, i, 3, tx, tz);
	if (amp > 0.002) {
		double sr = bb(shape, i, 0, tx, tz);
		double f = wh_vn(x / 300.0, z / 300.0, 1) * 0.5 + wh_vn(x / 150.0, z / 150.0, 2) * 0.3 + wh_vn(x / 70.0, z / 70.0, 3) * 0.2;
		double r1 = 1.0 - std::fabs(wh_vn(x / 520.0, z / 520.0, 4) * 2.0 - 1.0);
		double r2 = 1.0 - std::fabs(wh_vn(x / 230.0, z / 230.0, 5) * 2.0 - 1.0);
		double fine = wh_vn(x / 24.0, z / 24.0, 6);
		double d = (f - 0.5) + sr * ((r1 * r1 * 0.7 + r2 * r2 * 0.3) - 0.45) * 1.6 + (fine - 0.5) * 0.08;
		h += d * amp * detail_max;
		double gate = clampd(amp * 5.0, 0.0, 1.0);
		double mesa = bb(shape, i, 1, tx, tz) * gate;
		if (mesa > 0.004) h = lerpd(h, terrace(h + 6.0, 22.0, 0.8), mesa);
		double outc = bb(shape, i, 3, tx, tz) * gate;
		if (outc > 0.004) h = lerpd(h, terrace(h, 14.0, 0.75) + 10.0, outc);
		double dune = bb(shape, i, 2, tx, tz) * gate;
		if (dune > 0.004) h += dune * std::pow(std::fabs(std::sin((x * 0.9 - z * 0.4) / 38.0 + wh_vn(x / 300.0, z / 300.0, 7) * 6.0)), 1.5) * 12.0;
	}
	for (const Patch &pt : patches) {
		double lx = x - pt.x0, lz = z - pt.z0, sz = pt.size;
		if (lx < 0.0 || lz < 0.0 || lx > sz || lz > sz) continue;
		int n = pt.n;
		double pfx = lx / pt.res - 0.5, pfz = lz / pt.res - 0.5;
		int pix = (int)std::min<int64_t>(std::max<int64_t>(flo(pfx), 0), n - 2);
		int piz = (int)std::min<int64_t>(std::max<int64_t>(flo(pfz), 0), n - 2);
		double ptx = clampd(pfx - flo(pfx), 0.0, 1.0), ptz = clampd(pfz - flo(pfz), 0.0, 1.0);
		int j = piz * n + pix;
		if (j + n + 1 >= (int)pt.data.size()) continue;
		double v = lerpd(lerpd(pt.data[j], pt.data[j + 1], ptx), lerpd(pt.data[j + n], pt.data[j + n + 1], ptx), ptz);
		double e = std::min(std::min(lx, lz), std::min(sz - lx, sz - lz));
		double wgt = clampd(e / pt.fade, 0.0, 1.0);
		wgt = wgt * wgt * (3.0 - 2.0 * wgt);
		h = lerpd(h, v, wgt);
	}
	return h;
}

void CwFx::_bind_methods() {
	ClassDB::bind_static_method("CwFx", D_METHOD("ribbon", "polys", "amul", "cam", "flat", "style"), &CwFx::ribbon);
	ClassDB::bind_static_method("CwFx", D_METHOD("tube", "pts", "rads", "sides", "k"), &CwFx::tube);
	ClassDB::bind_static_method("CwFx", D_METHOD("crowd_push", "pos", "alive", "me", "ang"), &CwFx::crowd_push);
}

Array CwFx::ribbon(const Array &polys, double amul, const Vector3 &cam, bool flat, int style) {
	static const StringName sp("p"), sw("w"), sa("a"), sk("k"), st("t");
	PackedVector3Array vs;
	PackedColorArray cs;
	PackedVector2Array uvs;
	PackedInt32Array ix;
	std::vector<Vector3> pts;
	for (int q = 0; q < polys.size(); q++) {
		Dictionary pl = polys[q];
		Array pa = pl[sp];
		int n = pa.size();
		if (n < 2) continue;
		double al = (double)pl[sa] * amul;
		if (style == 0 && al <= 0.002) continue;
		double w0 = pl[sw];
		int kind = style == 0 ? (int)pl.get(sk, 0) : 0;
		double tap = style == 1 ? (double)pl.get(st, 1.0) : 0.0;
		pts.resize(n);
		for (int i = 0; i < n; i++) pts[i] = pa[i];
		Color col(1, 1, 1, (float)al);
		int base = vs.size();
		double acc = 0.0;
		for (int i = 0; i < n; i++) {
			const Vector3 &p = pts[i];
			if (i > 0) acc += p.distance_to(pts[i - 1]);
			Vector3 tn = pts[std::min(i + 1, n - 1)] - pts[std::max(i - 1, 0)];
			Vector3 sd = flat ? tn.cross(Vector3(0, 1, 0)) : tn.cross(cam - p);
			if (sd.length_squared() < 0.000000001) sd = Vector3(1, 0, 0);
			double f = (double)i / (double)(n - 1);
			double w = w0;
			if (style == 0) {
				if (kind == 0) w = w0 * (0.3 + 0.7 * std::sin(3.14159265358979323846 * (0.05 + 0.9 * f)));
				else if (kind == 1) w = w0 * (0.15 + 0.85 * f);
				else if (kind == 3) w = w0 * (0.08 + 0.92 * std::sin(3.14159265358979323846 * f));
			} else {
				w = w0 * lerpd(1.0, 0.3 + 0.7 * std::sin(3.14159265358979323846 * (0.06 + 0.88 * f)), tap);
			}
			sd = sd.normalized() * (float)w;
			vs.push_back(p + sd);
			vs.push_back(p - sd);
			float u = style == 0 ? (float)acc : (float)f;
			uvs.push_back(Vector2(u, 0.0f));
			uvs.push_back(Vector2(u, 1.0f));
			cs.push_back(col);
			cs.push_back(col);
		}
		for (int i = 0; i < n - 1; i++) {
			int l0 = base + i * 2;
			ix.push_back(l0); ix.push_back(l0 + 1); ix.push_back(l0 + 2);
			ix.push_back(l0 + 2); ix.push_back(l0 + 1); ix.push_back(l0 + 3);
		}
	}
	Array out;
	if (vs.is_empty()) return out;
	out.push_back(vs); out.push_back(cs); out.push_back(uvs); out.push_back(ix);
	return out;
}

Array CwFx::tube(const Array &pa, const Array &ra, int sides, double k) {
	int n = pa.size();
	Array out;
	if (n < 2 || sides < 1 || ra.size() < n) return out;
	std::vector<Vector3> pts(n), fn(n), fb(n);
	for (int i = 0; i < n; i++) pts[i] = pa[i];
	Vector3 prev_n(0, 1, 0);
	for (int i = 0; i < n; i++) {   // LightningFX._frames
		Vector3 tv = pts[std::min(i + 1, n - 1)] - pts[std::max(i - 1, 0)];
		tv = tv.length() > 0.00001f ? tv.normalized() : Vector3(0, 0, -1);
		Vector3 nv = prev_n - tv * tv.dot(prev_n);
		if (nv.length() < 0.01f) nv = Vector3(1, 0, 0) - tv * tv.dot(Vector3(1, 0, 0));
		nv = nv.normalized();
		prev_n = nv;
		fn[i] = nv;
		fb[i] = tv.cross(nv);
	}
	std::vector<Vector3> ring((size_t)n * (sides + 1)), nrm((size_t)n * (sides + 1));
	for (int i = 0; i < n; i++) {
		double r = (double)ra[i] * k;
		for (int s = 0; s <= sides; s++) {
			double a = 6.28318530717958647692 * s / sides;
			Vector3 dv = fb[i] * (float)std::cos(a) + fn[i] * (float)std::sin(a);
			ring[i * (sides + 1) + s] = pts[i] + dv * (float)r;
			nrm[i * (sides + 1) + s] = dv;
		}
	}
	PackedVector3Array vs, ns;
	PackedVector2Array uv;
	int tri = (n - 1) * sides * 6;
	vs.resize(tri); ns.resize(tri); uv.resize(tri);
	Vector3 *vw = vs.ptrw(); Vector3 *nw = ns.ptrw(); Vector2 *uw = uv.ptrw();
	int c = 0;
	for (int i = 0; i < n - 1; i++) {
		float u0 = (float)i / (n - 1), u1 = (float)(i + 1) / (n - 1);
		for (int s = 0; s < sides; s++) {
			const int qi[6] = { i, i + 1, i + 1, i, i, i + 1 };
			const int qs[6] = { s, s + 1, s, s, s + 1, s + 1 };
			const float qu[6] = { u0, u1, u1, u0, u0, u1 };
			for (int z = 0; z < 6; z++) {
				int id = qi[z] * (sides + 1) + qs[z];
				nw[c] = nrm[id];
				uw[c] = Vector2(qu[z], (float)qs[z] / sides);
				vw[c] = ring[id];
				c++;
			}
		}
	}
	out.push_back(vs); out.push_back(ns); out.push_back(uv);
	return out;
}

Vector3 CwFx::crowd_push(const PackedVector3Array &pos, const PackedByteArray &alive, int me, double ang) {
	const int n = pos.size();
	if (me < 0 || me >= n) return Vector3();
	const Vector3 *p = pos.ptr();
	const uint8_t *al = alive.ptr();
	const bool ha = alive.size() == n;
	const Vector3 m = p[me];
	double px = 0.0, pz = 0.0;
	for (int i = 0; i < n; i++) {
		if (i == me || (ha && !al[i])) continue;
		double dx = (double)m.x - p[i].x, dz = (double)m.z - p[i].z;
		if (std::fabs(dx) > 0.8 || std::fabs(dz) > 0.8 || std::fabs((double)m.y - p[i].y) > 1.6) continue;
		double d2 = dx * dx + dz * dz;
		if (d2 > 0.64) continue;
		double d = std::sqrt(d2);
		if (d < 0.02) { dx = std::cos(ang); dz = std::sin(ang); d = 1.0; }
		double k = (0.8 - std::min(d, 0.8)) / 0.8 * 3.2;
		px += dx / d * k; pz += dz / d * k;
	}
	Vector3 v((float)px, 0.0f, (float)pz);
	return v.limit_length(3.2f);
}

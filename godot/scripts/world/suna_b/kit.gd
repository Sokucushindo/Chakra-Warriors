extends RefCounted
## Suna elle 3B yapı yardımcıları (2026-12-04): Konoha konoha_b/hokage_tower.gd ile aynı "c" sözlüğü (b, T, yaw);
## dönel gövde (lathe) + profil bandı başına dışbükey çarpışma, kapsül pencere kuşağı (anime Suna: gövdeyi saran yuvarlak uçlu
## taşkın şerit, içinde koyu yarık pencereler), kemerli kapı, basık topuz, kumaş tente, ahşap kiriş, toprak küp.
## Yerel eksen: u sağ, y yukarı, f ön (dn = -1'de güney). Açı a: 0 = ön (f-), saat yönünde.

const DARK := Color(0.12, 0.09, 0.07)
const WOOD := Color(0.46, 0.31, 0.19)
const WOOD_D := Color(0.3, 0.2, 0.12)
const CLAY := Color(0.7, 0.4, 0.24)
const CLAY_D := Color(0.55, 0.3, 0.18)
const CRACK := Color(0.5, 0.4, 0.28)
const CLOTH := [Color(0.18, 0.46, 0.4), Color(0.7, 0.22, 0.17), Color(0.24, 0.38, 0.6), Color(0.85, 0.64, 0.28), Color(0.9, 0.86, 0.76), Color(0.5, 0.3, 0.5)]


static func ctx(b, x: float, n: float, dn: float, gy := 0.0) -> Dictionary:
	var bas := Basis.IDENTITY if dn < 0.0 else Basis(Vector3.UP, PI)
	return {"b": b, "T": Transform3D(bas, b.w(Vector3(x, gy, n))), "yaw": 0.0 if dn < 0.0 else 180.0}


## yerel (u, y, f): f+ ARKA, f- ÖN (dünya: f -> -z yönünde değil; T zaten b.w ile kuruldu, b.w n'yi -z yapar)
static func wp(c: Dictionary, p: Vector3) -> Vector3:
	return (c.T as Transform3D) * Vector3(p.x, p.y, -p.z)


static func m(c: Dictionary, p: Vector3, sz: float) -> MB:
	return (c.b as Builder)._mb(wp(c, p), sz)


static func dir(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, -cos(a))   # yerel: a = 0 ön (f-)


static func xb(c: Dictionary, bas: Basis) -> Basis:
	var flip := Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))
	return (c.T as Transform3D).basis * flip * bas * flip


## yumuşak kutu (kalın kütle) / düz kutu (ince şerit)
static func box(c: Dictionary, p: Vector3, size: Vector3, col: Color, ry := 0.0, collide := false, rx := 0.0, flat := false) -> void:
	var mn := minf(size.x, minf(size.y, size.z))
	var mx := maxf(size.x, maxf(size.y, size.z))
	var bas := Basis.from_euler(Vector3(deg_to_rad(rx), deg_to_rad(ry), 0.0))
	var mb := m(c, p, mx)
	var B := xb(c, bas)
	if flat or mn < 0.15 or mx < 0.5:
		mb.add_xf("box", Transform3D(B * Basis.from_scale(size), wp(c, p)), col)
	else:
		mb.add_soft(wp(c, p), size, clampf(mn * 0.15, 0.03, 0.45), col, B, 2 if mn >= 1.0 else 1)
	if collide:
		var pts := PackedVector3Array()
		var h := size * 0.5
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				for sz in [-1, 1]:
					pts.append(B * Vector3(h.x * sx, h.y * sy, h.z * sz))
		(c.b as Builder)._collide_convex(wp(c, p), pts, 4.0)


## ilkel (cyl / sphere / hemi / halfcyl / cone) yerel dönmeli
static func prim(c: Dictionary, kind: String, p: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO, seg := 12) -> void:
	var bas := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	m(c, p, maxf(size.x, maxf(size.y, size.z))).add_xf(kind, Transform3D(xb(c, bas) * Basis.from_scale(size), wp(c, p)), col, seg)


static func rod(c: Dictionary, a: Vector3, e: Vector3, r: float, col: Color, seg := 6) -> void:
	var A := wp(c, a)
	var E := wp(c, e)
	var d := E - A
	var L := d.length()
	if L < 0.01:
		return
	var y := d / L
	var rf := Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT
	var x := rf.cross(y).normalized()
	var z := x.cross(y)
	(c.b as Builder)._mb((A + E) * 0.5, maxf(L, r * 2.0)).add_xf("cyl", Transform3D(Basis(x * r * 2.0, y * L, z * r * 2.0), (A + E) * 0.5), col, seg)


## Dönel gövde: prof = [Vector2(r, y)...] alttan üste; seg dilim; sx/sz elips; collide: her profil bandı dışbükey kesik koni
static func lathe(c: Dictionary, cen: Vector3, prof: Array, col: Color, seg := 24, collide := true, sx := 1.0, sz := 1.0) -> void:
	var top := 0.0
	var rmax := 0.0
	for p in prof:
		top = maxf(top, p.y)
		rmax = maxf(rmax, p.x)
	var mb := m(c, cen + Vector3(0, top * 0.5, 0), maxf(top, rmax * 2.0))
	var st := mb.verts.size()
	var n := prof.size()
	var T: Transform3D = c.T
	for i in n:
		var p: Vector2 = prof[i]
		var pa: Vector2 = prof[maxi(i - 1, 0)]
		var pb: Vector2 = prof[mini(i + 1, n - 1)]
		var tg := (pb - pa).normalized()
		var nr := Vector2(tg.y, -tg.x)
		for k in seg + 1:
			var a := TAU * k / seg
			mb.verts.append(wp(c, cen + Vector3(sin(a) * p.x * sx, p.y, -cos(a) * p.x * sz)))
			mb.normals.append((T.basis * Vector3(sin(a) * nr.x / sx, nr.y, cos(a) * nr.x / sz)).normalized())
			mb.colors.append(col)
			mb.uvs.append(Vector2(float(k) / seg, p.y * 0.1))
	for i in n - 1:
		for k in seg:
			var a0 := st + i * (seg + 1) + k
			var b0 := a0 + seg + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	if collide:
		var cs := mini(seg, 16)
		for i in n - 1:
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[i + 1]
			if p0.x < 0.05 and p1.x < 0.05:
				continue
			var pts := PackedVector3Array()
			var cw := wp(c, cen + Vector3(0, (p0.y + p1.y) * 0.5, 0))
			for q in [p0, p1]:
				for k in cs:
					var a := TAU * k / cs
					pts.append(wp(c, cen + Vector3(sin(a) * q.x * sx, q.y, -cos(a) * q.x * sz)) - cw)
			(c.b as Builder)._collide_convex(cw, pts, 4.0)


static func _tri(mb: MB, i0: int, i1: int, i2: int) -> void:
	var p0: Vector3 = mb.verts[i0]
	var cr := (mb.verts[i1] - p0).cross(mb.verts[i2] - p0)
	if cr.length_squared() < 1e-12:
		return
	if cr.dot(mb.normals[i0] + mb.normals[i1] + mb.normals[i2]) > 0.0:
		mb.idx.append_array([i0, i2, i1])
	else:
		mb.idx.append_array([i0, i1, i2])


static func r_at(prof: Array, y: float) -> float:
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		if (y >= a.y and y <= b.y) or (y <= a.y and y >= b.y):
			return lerpf(a.x, b.x, 0.0 if absf(b.y - a.y) < 0.001 else (y - a.y) / (b.y - a.y))
	return prof[0].x


## Kapsül pencere şeridi (anime): gövde yüzeyinde a merkezli, yay boyu L, yükseklik h; yuvarlak uçlu taşkın sıva + yarıklar
static func pill(c: Dictionary, cen: Vector3, y: float, r: float, a: float, L: float, h: float, col: Color, slots := -1) -> void:
	var d := dir(a)
	var ry := rad_to_deg(-a)
	var out := h * 0.32
	var p := cen + d * (r + out * 0.4) + Vector3(0, y, 0)
	var side := Vector3(cos(a), 0, sin(a))
	box(c, p, Vector3(L - h, h, out * 1.6), col, ry)
	for s in [-1.0, 1.0]:
		var e: Vector3 = p + side * s * (L - h) * 0.5
		prim(c, "cyl", e, Vector3(h, out * 1.6, h), col, Vector3(90, ry, 0), 14)
	var cnt := slots if slots >= 0 else maxi(2, int((L - h * 0.6) / (h * 0.95)))
	for k in cnt:
		var t := (k + 0.5) / cnt - 0.5
		var q := p + side * t * (L - h * 0.9) + d * (out * 0.82)
		box(c, q, Vector3(h * 0.42, h * 0.5, 0.12), DARK, ry)


## Tam kuşak (gövdeyi saran taşkın halka) + yarık pencereler
static func band(c: Dictionary, cen: Vector3, y: float, r: float, h: float, col: Color, wins := -1, skip_front := false) -> void:
	prim(c, "cyl", cen + Vector3(0, y, 0), Vector3((r + h * 0.3) * 2.0, h, (r + h * 0.3) * 2.0), col, Vector3.ZERO, 28)
	if wins == 0:
		return
	var cnt := wins if wins > 0 else maxi(8, int(TAU * r / (h * 1.6)))
	for k in cnt:
		var a := TAU * (k + 0.5) / cnt
		if skip_front and absf(wrapf(a, -PI, PI)) < 0.3:
			continue
		box(c, cen + dir(a) * (r + h * 0.3 + 0.02) + Vector3(0, y, 0), Vector3(h * 0.55, h * 0.5, 0.14), DARK, rad_to_deg(-a))


static func knob(c: Dictionary, p: Vector3, s: float, col: Color) -> void:
	prim(c, "cyl", p + Vector3(0, s * 0.35, 0), Vector3(s * 2.2, s * 0.7, s * 2.2), col.darkened(0.08), Vector3.ZERO, 16)
	prim(c, "sphere", p + Vector3(0, s * 0.7 + s * 0.35, 0), Vector3(s * 1.7, s * 1.1, s * 1.7), col, Vector3.ZERO, 14)


## Kemerli kapı: p yüzeydeki taban noktası, a dışa yön
static func door(c: Dictionary, p: Vector3, a: float, w: float, h: float, frame: Color, cloth: Color) -> void:
	var d := dir(a)
	var ry := rad_to_deg(-a)
	var q := p + d * 0.05
	box(c, q + Vector3(0, (h - w * 0.5) * 0.5, 0), Vector3(w, h - w * 0.5, 0.3), DARK, ry)
	prim(c, "cyl", q + Vector3(0, h - w * 0.5, 0), Vector3(w, 0.3, w), DARK, Vector3(90, ry, 0), 16)
	prim(c, "cyl", q + Vector3(0, h - w * 0.5, 0) - d * 0.12, Vector3(w + 0.9, 0.3, w + 0.9), frame, Vector3(90, ry, 0), 16)
	for s in [-1.0, 1.0]:
		box(c, q + Vector3(cos(a), 0, sin(a)) * s * (w * 0.5 + 0.22) + Vector3(0, (h - w * 0.5) * 0.5, 0) - d * 0.04, Vector3(0.45, h - w * 0.5, 0.4), frame, ry)
	box(c, q + Vector3(0, h - w * 0.5 - 0.6, 0) + d * 0.1, Vector3(w - 0.2, 1.6, 0.06), cloth, ry)


static func awning(c: Dictionary, p: Vector3, a: float, w: float, dep: float, y: float, cloth: Color) -> void:
	var d := dir(a)
	var side := Vector3(cos(a), 0, sin(a))
	box(c, p + d * (dep * 0.5) + Vector3(0, y - dep * 0.1, 0), Vector3(w, 0.07, dep + 0.1), cloth, rad_to_deg(-a), false, 12.0)
	for s in [-1.0, 1.0]:
		var pp: Vector3 = p + d * dep + side * s * (w * 0.5 - 0.15)
		rod(c, pp, pp + Vector3(0, y - dep * 0.2, 0), 0.08, WOOD)


static func jar(c: Dictionary, p: Vector3, s := 1.0) -> void:
	prim(c, "sphere", p + Vector3(0, 0.42 * s, 0), Vector3(0.8, 0.85, 0.8) * s, CLAY, Vector3.ZERO, 10)
	prim(c, "cyl", p + Vector3(0, 0.88 * s, 0), Vector3(0.42, 0.16, 0.42) * s, CLAY_D, Vector3.ZERO, 10)


static func crate(c: Dictionary, p: Vector3, s: float, ry := 0.0) -> void:
	box(c, p + Vector3(0, s * 0.5, 0), Vector3(s, s, s), WOOD, ry, true)
	box(c, p + Vector3(0, s * 0.5, 0), Vector3(s * 1.02, s * 0.12, s * 1.02), WOOD_D, ry)


## Hurma palmiyesi (AnimeTree palmiye ağı, köyde sık kullanılır)
static func palm(c: Dictionary, p: Vector3, s: float, seed: int, yaw := 0.0) -> void:
	var b: Builder = c.b
	b.pack_mesh(AnimeTree.mesh("palm", "palm", seed % 4), loc(c, p), yaw, s, 1.0)
	b._collide(wp(c, p) + Vector3(0, 3.0 * s, 0), Vector3(0.5 * s, 6.0 * s, 0.5 * s), 0.0)


## yerel (u, y, f) -> Builder yereli (x, y, n) (pack_mesh / kanji / interact gibi Builder yereli isteyenler için)
static func loc(c: Dictionary, p: Vector3) -> Vector3:
	var b: Builder = c.b
	var w := wp(c, p)
	return Vector3(w.x - b.origin.x, w.y - b.origin.y - b.yoff, -(w.z - b.origin.z))


## Çatlak sıva izleri (anime): ince koyu çizgiler
static func cracks(c: Dictionary, cen: Vector3, prof: Array, y0: float, y1: float, n: int, rng: RandomNumberGenerator) -> void:
	for k in n:
		var a := rng.randf() * TAU
		var y := rng.randf_range(y0, y1)
		var r := r_at(prof, y)
		box(c, cen + dir(a) * (r + 0.03) + Vector3(0, y, 0), Vector3(0.08, rng.randf_range(1.0, 3.2), 0.05), CRACK, rad_to_deg(-a))

extends RefCounted
## Kiri elle 3B yapı yardımcıları (Builder üstünde, yerel çerçeve): yumuşak kutu, dönel yüzey (lathe), silindir, çubuk, yay dilimi.
## Her katı parça görünen şeklinden çarpışma alır (kutu = aynı kutu, lathe = kendi köşelerinin dışbükey kabuğu, yay = dilim başına
## dışbükey). Çerçeve: c = {"b": Builder, "T": Transform3D (dünya), "yaw": derece}. Yerel eksen: x sağ, y yukarı, z ön (-z arka)
## — Builder ile aynı: yerel (x, y, n) için p = Vector3(x, y, -n) DEĞİL; burada c.T yerel Vector3(u, y, f) alır, f = -n yönü.

static func ctx(b, x: float, n: float, yaw_deg := 0.0, y := 0.0) -> Dictionary:
	var bas := Basis(Vector3.UP, deg_to_rad(-yaw_deg))
	return {"b": b, "T": Transform3D(bas, b.w(Vector3(x, y, n))), "yaw": yaw_deg}


static func wp(c: Dictionary, p: Vector3) -> Vector3:
	return (c.T as Transform3D) * p


## Yerel (u, y, f) -> Builder yerel (x, y, n) (b.box / b.kanji gibi Builder çağrıları için)
static func bl(c: Dictionary, p: Vector3) -> Vector3:
	var w: Vector3 = wp(c, p)
	var o: Vector3 = (c.b).origin
	return Vector3(w.x - o.x, w.y - o.y - (c.b).yoff, -(w.z - o.z))


static func _mx(v: Vector3) -> float:
	return maxf(absf(v.x), maxf(absf(v.y), absf(v.z)))


## Yumuşak kenarlı kutu; ry yerel yaw (derece), rx eğim; collide: aynı kutu çarpışma
static func box(c: Dictionary, p: Vector3, size: Vector3, col: Color, ry := 0.0, collide := true, rx := 0.0, soft := -1.0) -> void:
	var b = c.b
	var w := wp(c, p)
	var bas: Basis = (c.T as Transform3D).basis * Basis.from_euler(Vector3(deg_to_rad(rx), deg_to_rad(ry), 0.0))
	var mb: MB = b._mb(w, _mx(size))
	var mn := minf(size.x, minf(size.y, size.z))
	if mn < 0.12 or _mx(size) < 0.6 or soft == 0.0:
		mb.add_xf("box", Transform3D(bas * Basis.from_scale(size), w), col)
	else:
		var r := clampf(soft if soft > 0.0 else mn * 0.12, 0.02, 0.4)
		mb.add_soft(w, size, r, col, bas, 2 if mn >= 1.0 else 1)
	if collide:
		var cs = CollisionShape3D.new()
		var sh = BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.transform = Transform3D(bas, w)
		b.add_shape(cs)
		b.add_solid(w, absf(size.x) * 0.5, absf(size.z) * 0.5, -deg_to_rad(float(c.yaw) + ry))


## Silindir (dikey): p merkez, d çap, h boy
static func cyl(c: Dictionary, p: Vector3, d: float, h: float, col: Color, seg := 16, collide := true) -> void:
	var b = c.b
	var w := wp(c, p)
	b._mb(w, maxf(d, h)).add_xf("cyl", Transform3D((c.T as Transform3D).basis * Basis.from_scale(Vector3(d, h, d)), w), col, seg)
	if collide:
		b._collide_cyl(w, d * 0.5, h)


## Herhangi primitif (çarpışmasız süs): kind, merkez, ölçek, euler derece
static func prim(c: Dictionary, kind: String, p: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO, seg := 8) -> void:
	var w := wp(c, p)
	var bas: Basis = (c.T as Transform3D).basis * Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	(c.b)._mb(w, _mx(size)).add_xf(kind, Transform3D(bas * Basis.from_scale(size), w), col, seg)


## Çubuk (a -> e), r yarıçap
static func rod(c: Dictionary, a: Vector3, e: Vector3, r: float, col: Color, seg := 6, collide := false) -> void:
	var d := e - a
	var L := d.length()
	if L < 0.01:
		return
	var y := d / L
	var rf := Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT
	var x := rf.cross(y).normalized()
	var z := x.cross(y)
	var p := (a + e) * 0.5
	var w := wp(c, p)
	var bas: Basis = (c.T as Transform3D).basis * Basis(x * r * 2.0, y * L, z * r * 2.0)
	(c.b)._mb(w, maxf(L, r * 2.0)).add_xf("cyl", Transform3D(bas, w), col, seg)
	if collide:
		var cs = CollisionShape3D.new()
		var cap = CapsuleShape3D.new()
		cap.radius = r
		cap.height = maxf(L, r * 2.0 + 0.01)
		cs.shape = cap
		cs.transform = Transform3D((c.T as Transform3D).basis * Basis(x, y, z), w)
		(c.b).add_shape(cs)


## Dönel yüzey: prof [(r, y)], merkez p (yerel); cols satır renkleri (aynı y'de iki satır = keskin geçiş); collide: dışbükey kabuk
## (yalnız dolu / kapaklı şekiller için; halka / kabuk için arc() kullan). sx / sz elips.
static func lathe(c: Dictionary, p: Vector3, prof: Array, col: Color, seg := 24, collide := true, cols := [], sx := 1.0, sz := 1.0) -> void:
	var b = c.b
	var w := wp(c, p)
	var rmax := 0.0
	var ymin := 1e9
	var ymax := -1e9
	for q in prof:
		rmax = maxf(rmax, (q as Vector2).x)
		ymin = minf(ymin, (q as Vector2).y)
		ymax = maxf(ymax, (q as Vector2).y)
	var mb: MB = b._mb(w, maxf(rmax * 2.0, ymax - ymin))
	var bas: Basis = (c.T as Transform3D).basis
	var st := mb.verts.size()
	var n := prof.size()
	var hullp := PackedVector3Array()
	for i in n:
		var q: Vector2 = prof[i]
		var pa: Vector2 = prof[maxi(i - 1, 0)]
		var pb: Vector2 = prof[mini(i + 1, n - 1)]
		var tg := pb - pa
		if tg.length() < 0.0001:
			tg = Vector2(0, 1)
		tg = tg.normalized()
		var nr := Vector2(tg.y, -tg.x)
		var rc: Color = cols[i] if i < cols.size() else col
		for k in seg + 1:
			var a := TAU * k / seg
			var lv := Vector3(sin(a) * q.x * sx, q.y, cos(a) * q.x * sz)
			mb.verts.append(w + bas * lv)
			mb.normals.append((bas * Vector3(sin(a) * nr.x / sx, nr.y, cos(a) * nr.x / sz)).normalized())
			mb.colors.append(rc)
			mb.uvs.append(Vector2.ZERO)
			if collide and k < seg and (k % 2 == 0 or seg <= 16):
				hullp.append(bas * lv)
	for i in n - 1:
		if (prof[i] as Vector2).distance_to(prof[i + 1]) < 0.0001:
			continue
		for k in seg:
			var a0 := st + i * (seg + 1) + k
			var b0 := a0 + seg + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	if collide:
		b._collide_convex(w, hullp, rmax)


static func _tri(mb: MB, i0: int, i1: int, i2: int) -> void:
	var p0: Vector3 = mb.verts[i0]
	var p1: Vector3 = mb.verts[i1]
	var p2: Vector3 = mb.verts[i2]
	var nn: Vector3 = mb.normals[i0] + mb.normals[i1] + mb.normals[i2]
	var cr := (p1 - p0).cross(p2 - p0)
	if cr.length_squared() < 1e-12:
		return
	if cr.dot(nn) > 0.0:
		mb.idx.append_array([i0, i2, i1])
	else:
		mb.idx.append_array([i0, i1, i2])


## Tuğla gövde profili: r (alt) -> r1 (üst), y0..y1, her step m'de koyu derz (keskin renk) — lathe() için [prof, cols]
static func brick_prof(r0: float, r1: float, y0: float, y1: float, step: float, col: Color, dark: Color, lid := true) -> Array:
	var prof: Array = [Vector2(r0, y0)]
	var cols: Array = [col]
	var y := y0 + step
	while y < y1 - 0.5:
		var r := lerpf(r0, r1, (y - y0) / (y1 - y0))
		prof.append_array([Vector2(r, y - 0.08), Vector2(r, y - 0.08), Vector2(r + 0.04, y + 0.08), Vector2(r + 0.04, y + 0.08)])
		cols.append_array([col, dark, dark, col])
		y += step
	prof.append(Vector2(r1, y1)); cols.append(col)
	if lid:
		prof.append(Vector2(r1, y1)); cols.append(col.darkened(0.12))
		prof.append(Vector2(0.0, y1)); cols.append(col.darkened(0.12))
	return [prof, cols]


## Kutupsal yerel nokta: a derece, a=0 -> (0, y, -r) (-f; yaw 0'da kuzey), a=180 -> (0, y, +r) (+f; yaw 0'da güney).
## Yukarıdan bakınca saat yönünde artar.
static func P(a: float, r: float, y: float) -> Vector3:
	var ar := deg_to_rad(a)
	return Vector3(sin(ar) * r, y, -cos(ar) * r)


## Yay dilimi duvar / basamak: a0..a1 (derece), r0..r1, y0..y1; dilim başına dışbükey çarpışma (görünen şekil).
static func arc(c: Dictionary, a0: float, a1: float, r0: float, r1: float, y0: float, y1: float, col: Color, step := 6.0, collide := true, top_col = null, in_col = null, cen := Vector3.ZERO) -> void:
	var b = c.b
	var k := maxi(1, int(ceil((a1 - a0) / step - 0.001)))
	var da := (a1 - a0) / k
	var tc: Color = col if top_col == null else top_col
	var ic: Color = col if in_col == null else in_col
	for i in k:
		var a := a0 + i * da
		var e := a + da
		var mid := cen + P(a + da * 0.5, (r0 + r1) * 0.5, (y0 + y1) * 0.5)
		var mw := wp(c, mid)
		var mb: MB = b._mb(mw, maxf(deg_to_rad(da) * r1, y1 - y0))
		var q := [P(a, r0, y0), P(a, r1, y0), P(e, r1, y0), P(e, r0, y0), P(a, r0, y1), P(a, r1, y1), P(e, r1, y1), P(e, r0, y1)]
		var W: Array = []
		for v in q:
			W.append(wp(c, cen + v))
		face(mb, [W[4], W[5], W[6], W[7]], mw, tc)       # üst
		face(mb, [W[1], W[2], W[6], W[5]], mw, col)       # dış
		face(mb, [W[0], W[3], W[7], W[4]], mw, ic)        # iç
		if y0 > 0.3:
			face(mb, [W[0], W[1], W[2], W[3]], mw, col.darkened(0.2))
		if i == 0:
			face(mb, [W[0], W[1], W[5], W[4]], mw, col)
		if i == k - 1:
			face(mb, [W[3], W[2], W[6], W[7]], mw, col)
		if collide:
			var pts := PackedVector3Array()
			for v in W:
				pts.append(v - mw)
			b._collide_convex(mw, pts, maxf(deg_to_rad(da) * r1, r1 - r0) * 0.5)


## Dünya uzayında dışbükey çokgen yüz; body noktasından dışa çevrilir
static func face(mb: MB, pts: Array, body: Vector3, col: Color) -> void:
	var fc := Vector3.ZERO
	for q in pts:
		fc += q
	fc /= float(pts.size())
	var nv := Vector3.ZERO
	for i in range(1, pts.size() - 1):
		nv += (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
	if nv.length() < 1e-6:
		return
	nv = nv.normalized()
	var pp: Array = pts.duplicate()
	if nv.dot(fc - body) < 0.0:
		pp.reverse()
		nv = -nv
	var base := mb.verts.size()
	for q in pp:
		mb.verts.append(q)
		mb.normals.append(nv)
		mb.colors.append(col)
		mb.uvs.append(Vector2.ZERO)
	for t in range(1, pp.size() - 1):
		mb.idx.append(base)
		mb.idx.append(base + t + 1)
		mb.idx.append(base + t)


## Çatı bahçesi çalıları (çarpışmasız)
static func shrubs(c: Dictionary, p: Vector3, r: float, cnt: int, rng: RandomNumberGenerator) -> void:
	var leaf := [Color(0.24, 0.42, 0.26), Color(0.3, 0.48, 0.28), Color(0.2, 0.36, 0.24), Color(0.34, 0.5, 0.32)]
	for k in cnt:
		var a := TAU * k / cnt + rng.randf_range(-0.3, 0.3)
		var rr := r * rng.randf_range(0.0, 0.75)
		var s := r * rng.randf_range(0.35, 0.6)
		prim(c, "sphere", p + Vector3(sin(a) * rr, s * 0.3, cos(a) * rr), Vector3(s, s * 0.8, s), leaf[rng.randi() % 4], Vector3(0, rng.randf() * 90.0, 0), 8)

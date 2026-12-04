extends RefCounted
## Kumo elle 3B yardımcıları (Builder yerel uzayı: x doğu, y yukarı, n kuzey; b.w ile dünyaya). Görsel Builder hücrelerine (MB),
## çarpışma görünen şeklin kendisinden (yumuşak kutu = kutu, dönel gövde = kendi profil noktalarının dışbükey zarfı).

## Yumuşak kenarlı kutu; yaw (derece, Builder yönü), rot ek eğim (x, z derece)
static func sbox(b, p: Vector3, size: Vector3, col: Color, yaw := 0.0, collide := true, rot := Vector3.ZERO, r := -1.0) -> void:
	var wp: Vector3 = b.w(p)
	var bas := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(-yaw + rot.y), deg_to_rad(rot.z)))
	var mn := minf(size.x, minf(size.y, size.z))
	var rr := r if r >= 0.0 else clampf(mn * 0.15, 0.03, 0.4)
	var mb: MB = b._mb(wp, maxf(size.x, maxf(size.y, size.z)))
	if mn < 0.12 or maxf(size.x, maxf(size.y, size.z)) < 0.6:
		mb.add_xf("box", Transform3D(bas * Basis.from_scale(size), wp), col)
	else:
		mb.add_soft(wp, size, rr, col, bas, 2 if mn >= 1.2 else 1)
	if collide:
		b._collide(wp, size, -yaw, rot)


## Dönel yüzey: c taban merkezi (yerel), prof [Vector2(r, y)] (y c'ye göre). collide: profil noktalarının dışbükey zarfı
## (yalnız dışbükey / genişleyen profillerde ver). sx / sz elips
static func lathe(b, c: Vector3, prof: Array, col: Color, seg := 24, collide := true, sx := 1.0, sz := 1.0, cols := []) -> void:
	var wc: Vector3 = b.w(c)
	var mx := 0.0
	var hy := 0.0
	for p in prof:
		mx = maxf(mx, (p as Vector2).x)
		hy = maxf(hy, absf((p as Vector2).y))
	var mb: MB = b._mb(wc + Vector3(0, hy * 0.5, 0), maxf(mx * 2.0, hy))
	var st := mb.verts.size()
	var n := prof.size()
	for i in n:
		var p: Vector2 = prof[i]
		var pa: Vector2 = prof[maxi(i - 1, 0)]
		var pb: Vector2 = prof[mini(i + 1, n - 1)]
		var tg := (pb - pa).normalized()
		var nr := Vector2(tg.y, -tg.x)
		var ccol: Color = cols[i] if i < cols.size() else col
		for k in seg + 1:
			var a := TAU * k / seg
			mb.verts.append(wc + Vector3(sin(a) * p.x * sx, p.y, cos(a) * p.x * sz))
			mb.normals.append(Vector3(sin(a) * nr.x / sx, nr.y, cos(a) * nr.x / sz).normalized())
			mb.colors.append(ccol)
			mb.uvs.append(Vector2.ZERO)
	for i in n - 1:
		for k in seg:
			var a0 := st + i * (seg + 1) + k
			var b0 := a0 + seg + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	if collide:
		var pts := PackedVector3Array()
		var cs := mini(seg, 24)
		for p in prof:
			for k in cs:
				var a := TAU * k / cs
				pts.append(Vector3(sin(a) * (p as Vector2).x * sx, (p as Vector2).y, cos(a) * (p as Vector2).x * sz))
		b._collide_convex(wc, pts, mx)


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


static func r_at(prof: Array, y: float) -> float:
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var e: Vector2 = prof[i + 1]
		if (y >= a.y and y <= e.y) or (y <= a.y and y >= e.y):
			var t := 0.0 if absf(e.y - a.y) < 0.001 else (y - a.y) / (e.y - a.y)
			return lerpf(a.x, e.x, t)
	return (prof[0] as Vector2).x


## İki nokta arası çubuk (silindir)
static func rod(b, a: Vector3, e: Vector3, dia: float, col: Color, seg := 6, collide := false) -> void:
	var wa: Vector3 = b.w(a)
	var we: Vector3 = b.w(e)
	var y := we - wa
	var L := y.length()
	if L < 0.01:
		return
	y /= L
	var ref := Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT
	var xx := ref.cross(y).normalized()
	var zz := xx.cross(y).normalized()
	var mid := (wa + we) * 0.5
	b._mb(mid, maxf(L, dia)).add_xf("cyl", Transform3D(Basis(xx * dia, y * L, zz * dia), mid), col, seg)
	if collide:
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = dia * 0.5
		cap.height = L + dia
		cs.shape = cap
		cs.transform = Transform3D(Basis(xx, y, zz), mid)
		b.add_shape(cs)


## Yatay halka boru (korkuluk üstü, kuşak)
static func ring(b, c: Vector3, R: float, rt: float, col: Color, seg := 32, rs := 4) -> void:
	var wc: Vector3 = b.w(c)
	var mb: MB = b._mb(wc, R * 2.0)
	var base := mb.verts.size()
	for i in seg + 1:
		var a := TAU * i / seg
		var dv := Vector3(sin(a), 0, cos(a))
		for j in rs + 1:
			var b2 := TAU * j / rs
			var nrm := dv * cos(b2) + Vector3.UP * sin(b2)
			mb.verts.append(wc + dv * R + nrm * rt)
			mb.normals.append(nrm)
			mb.colors.append(col)
			mb.uvs.append(Vector2.ZERO)
	for i in seg:
		for j in rs:
			var v0 := base + i * (rs + 1) + j
			var v1 := v0 + rs + 1
			mb.idx.append_array([v0, v0 + 1, v1, v0 + 1, v1 + 1, v1])


## Dairesel korkuluk: dikmeler + üst boru (çarpışmasız, alçak); gap_a / gap_w: açıklık (derece)
static func rail_ring(b, c: Vector3, R: float, h := 1.1, step := 2.2, col := Color(0.42, 0.44, 0.47), gap_a := 0.0, gap_w := 0.0) -> void:
	var cnt := maxi(8, int(TAU * R / step))
	for k in cnt:
		var a := 360.0 * k / cnt
		if gap_w > 0.0 and absf(wrapf(a - gap_a, -180.0, 180.0)) < gap_w:
			continue
		var o := Builder.rot(0, R, a)
		b._mb(b.w(c), 1.0).add_xf("box", Transform3D(Basis.from_scale(Vector3(0.12, h, 0.12)), b.w(c + Vector3(o.x, h * 0.5, o.y))), col)
	if gap_w <= 0.0:
		ring(b, c + Vector3(0, h, 0), R, 0.07, col, maxi(24, cnt), 3)
	else:
		var segs := maxi(8, cnt)
		for k in segs:
			var a0 := 360.0 * k / segs
			var a1 := 360.0 * (k + 1) / segs
			if absf(wrapf(a0 - gap_a, -180.0, 180.0)) < gap_w or absf(wrapf(a1 - gap_a, -180.0, 180.0)) < gap_w:
				continue
			var o0 := Builder.rot(0, R, a0)
			var o1 := Builder.rot(0, R, a1)
			rod(b, c + Vector3(o0.x, h, o0.y), c + Vector3(o1.x, h, o1.y), 0.12, col, 4)


## Düz korkuluk
static func rail_line(b, a: Vector3, e: Vector3, h := 1.1, col := Color(0.42, 0.44, 0.47)) -> void:
	var L := a.distance_to(e)
	var cnt := maxi(2, int(L / 2.0) + 1)
	for k in cnt:
		var p := a.lerp(e, float(k) / (cnt - 1))
		b._mb(b.w(p), 1.0).add_xf("box", Transform3D(Basis.from_scale(Vector3(0.12, h, 0.12)), b.w(p + Vector3(0, h * 0.5, 0))), col)
	rod(b, a + Vector3(0, h, 0), e + Vector3(0, h, 0), 0.13, col, 4)


## Görsel silindir (Builder.cyl'in döşemesiz, istenirse çarpışmalı hali; seg yüksek)
static func cyl(b, p: Vector3, d: float, h: float, col: Color, collide := true, seg := 24) -> void:
	b.cyl(p, d, h, col, collide, seg)


## Basık kubbe (görsel + dışbükey çarpışma): p taban merkezi
static func dome(b, p: Vector3, d: float, h: float, col: Color, seg := 24) -> void:
	b.dome(p, d, h, col, seg)


## Yeşil çalı öbeği (yaprak kümeleri)
static func bush(b, p: Vector3, s: float, rng: RandomNumberGenerator, col := Color(0.3, 0.5, 0.27)) -> void:
	for k in 3:
		var o := Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.0, 0.3), rng.randf_range(-0.4, 0.4)) * s
		var c := col.darkened(rng.randf() * 0.2).lightened(0.04 * k)
		b.sphere(p + o + Vector3(0, s * 0.45, 0), Vector3(s, s * 0.8, s) * rng.randf_range(0.7, 1.0), c, 7)


## Yerel açı (derece) -> birim yön (x, n)
static func dirv(a: float) -> Vector2:
	return Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a)))

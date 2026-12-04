extends RefCounted
## Iwagakure yapı aracı (village.gd + stadium.gd): aşınmış kaya kütlesi (çarpışma kendi üçgenlerinden), düz dönel yüzey,
## renkli başlık çatı, yürünebilir ahşap köprü, tel, ray, pencere oyma. Tüm konumlar Builder yereli (x doğu, y, n kuzey);
## açı a: kuzeyden saat yönüne (yerel yön (sin a, cos a)).

const STONE := Color(0.58, 0.55, 0.51)
const STONE_D := Color(0.46, 0.43, 0.4)
const STONE_L := Color(0.68, 0.65, 0.6)
const DARK := Color(0.12, 0.1, 0.09)
const WOOD := Color(0.45, 0.32, 0.21)
const WOOD_D := Color(0.3, 0.21, 0.14)
const ROPE := Color(0.5, 0.42, 0.3)
const IRON := Color(0.26, 0.25, 0.24)
const MOSS := Color(0.36, 0.46, 0.24)
const CAP_PURPLE := Color(0.44, 0.32, 0.54)
const CAP_ORANGE := Color(0.76, 0.4, 0.2)


static func rn(a: float, y: float, sd: int) -> float:
	var p1 := float(sd % 13) * 0.71
	var p2 := float(sd % 7) * 1.37
	var p3 := float(sd % 5) * 2.11
	return 0.5 * sin(3.0 * a + p1 + y * 0.11) + 0.32 * sin(5.0 * a + p2 - y * 0.17) + 0.18 * sin(9.0 * a + p3 + y * 0.31)


static func jit(k: int, i: int, sd: int) -> float:
	return float(absi(hash(Vector3i(k, i, sd))) % 1000) / 1000.0 - 0.5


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


## Aşınmış kaya kütlesi: taban (x, y0, n), taban yarıçapı R, yükseklik Ht, tepe / taban oranı top_k (küt, düz tepe).
## Katman çıkıntıları, harmonik yüzey gürültüsü, gürültülü renk. Çarpışma: görünen üçgenler (ConcavePolygon).
## Döner: bilgi sözlüğü (rock_r / surf ile yüzey noktası bulunur).
static func rock(b, x: float, y0: float, n: float, R: float, Ht: float, sd: int, col: Color, top_k := 0.55, collide := true, sx := 1.0, sz := 1.0, shelves := true) -> Dictionary:
	var rings := clampi(int(Ht / 5.0) + 5, 6, 24)
	var seg := 24 if R > 30.0 else (20 if R > 12.0 else 14)
	var prof: Array = []
	for i in rings + 1:
		var t := float(i) / rings
		var rr := R * lerpf(1.0, top_k, pow(t, 1.1))
		if shelves and i % 3 == 1 and i < rings:
			rr *= 1.05   # katman çıkıntısı
		prof.append(Vector2(rr, t * Ht))
	var lip := minf(1.4, Ht * 0.03)
	prof.append(Vector2(R * top_k * 0.86, Ht + lip))   # yuvarlanmış tepe kenarı
	var amp := minf(R * 0.075, 4.0)
	var info := {"x": x, "y0": y0, "n": n, "prof": prof, "amp": amp, "sd": sd, "sx": sx, "sz": sz, "top": y0 + Ht + lip, "R": R, "Ht": Ht,
		"top_r": R * top_k * 0.86}
	var wc: Vector3 = b.w(Vector3(x, y0, n))
	var mb: MB = b._cell(wc, 2)
	var st := mb.verts.size()
	var it0 := mb.idx.size()
	var np := prof.size()
	var P := []
	for i in np:
		var p: Vector2 = prof[i]
		var am := amp * (1.0 - 0.3 * p.y / maxf(Ht, 0.1))
		var row := []
		for k in seg:
			var a := TAU * k / seg
			var r := maxf(0.3, p.x + am * rn(a, p.y, sd) + am * 0.2 * jit(k, i, sd))
			row.append(Vector3(sin(a) * r * sx, p.y, -cos(a) * r * sz))
		P.append(row)
	for i in np:
		for k in seg + 1:
			var kk := k % seg
			var ta: Vector3 = P[i][(kk + 1) % seg] - P[i][(kk - 1 + seg) % seg]
			var ty: Vector3 = P[mini(i + 1, np - 1)][kk] - P[maxi(i - 1, 0)][kk]
			var a := TAU * kk / seg
			var radial := Vector3(sin(a), 0, -cos(a))
			var nr := ty.cross(ta).normalized()
			if nr.dot(radial + Vector3.UP * 0.05) < 0.0:
				nr = -nr
			if nr.length_squared() < 0.5:
				nr = radial
			var py: float = (prof[i] as Vector2).y
			var shade := 0.86 + 0.14 * rn(a * 2.0 + 1.0, py * 3.0, sd + 3)
			if i % 3 == 1:
				shade *= 1.05
			if py < 1.5:
				shade *= 0.88
			mb.verts.append(wc + P[i][kk])
			mb.normals.append(nr)
			mb.colors.append(Color(col.r * shade, col.g * shade, col.b * shade))
			mb.uvs.append(Vector2.ZERO)
	for i in np - 1:
		for k in seg:
			var a0 := st + i * (seg + 1) + k
			var b0 := a0 + seg + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	# düz tepe kapağı
	var ci := mb.verts.size()
	mb.verts.append(wc + Vector3(0, (prof[np - 1] as Vector2).y + 0.05, 0))
	mb.normals.append(Vector3.UP)
	mb.colors.append(col * 0.96)
	mb.uvs.append(Vector2.ZERO)
	var ring := st + (np - 1) * (seg + 1)
	for k in seg:
		var p0: Vector3 = mb.verts[ring + k]
		var p1: Vector3 = mb.verts[ring + k + 1]
		var cc: Vector3 = mb.verts[ci]
		if (p1 - cc).cross(p0 - cc).y > 0.0:
			mb.idx.append_array([ci, ring + k + 1, ring + k])
		else:
			mb.idx.append_array([ci, ring + k, ring + k + 1])
	if collide and b.has_method("add_shape"):
		var faces := PackedVector3Array()
		for q in range(it0, mb.idx.size()):
			faces.append(mb.verts[mb.idx[q]] - wc)
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.position = wc
		b.add_shape(cs)
		b.add_solid(wc, R * sx, R * sz, 0.0)
	return info


## Kayanın a açısında, y (tabandan) yüksekliğindeki yüzey yarıçapı (gürültü dahil, pürüz hariç)
static func rock_r(info: Dictionary, a: float, y: float) -> float:
	var prof: Array = info["prof"]
	var r := (prof[0] as Vector2).x
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		if y >= p.y and y <= q.y:
			r = lerpf(p.x, q.x, 0.0 if q.y - p.y < 0.001 else (y - p.y) / (q.y - p.y))
			break
		if y > q.y:
			r = q.x
	var am := float(info["amp"]) * (1.0 - 0.3 * y / maxf(float(info["Ht"]), 0.1))
	return r + am * rn(a, y, int(info["sd"]))


## Yüzey noktası (yerel): out = yüzeyden dışa uzaklık
static func surf(info: Dictionary, a: float, y: float, out := 0.0) -> Vector3:
	var r := rock_r(info, a, y) + out
	return Vector3(float(info["x"]) + sin(a) * r * float(info["sx"]), float(info["y0"]) + y, float(info["n"]) + cos(a) * r * float(info["sz"]))


## Kaya yüzüne oyma konut ayrıntıları: pencere sıraları (koyu boşluk + taş lento), ara ara taş balkon + ahşap korkuluk,
## dipte kapılar (ahşap kanat, eşik basamağı). skip: [[açı, yarı genişlik]] boş bırakılacak yönler
static func carve(b, info: Dictionary, rng: RandomNumberGenerator, dens := 1.0, doors := 2, skip: Array = []) -> void:
	var Ht: float = info["Ht"]
	var y := 6.0
	var row := 0
	while y < Ht - 5.0:
		var r := rock_r(info, 0.0, y)
		var cnt := maxi(3, int(TAU * r / 9.0 * dens))
		for k in cnt:
			var a := TAU * (k + rng.randf_range(-0.25, 0.25) + 0.5 * (row % 2)) / cnt
			if rng.randf() < 0.3 or _skipped(a, skip):
				continue
			var p := surf(info, a, y, -0.55)
			var deg := rad_to_deg(a)
			b.box(p, Vector3(1.2, 1.7, 1.5), DARK, deg, false)
			b.box(surf(info, a, y + 1.05, -0.2), Vector3(1.7, 0.3, 0.9), STONE_D, deg, false)
			if rng.randf() < 0.16:   # taş balkon + ahşap korkuluk
				var bp := surf(info, a, y - 1.0, 0.7)
				b.box(bp, Vector3(2.6, 0.3, 1.8), STONE_D, deg, true)
				var side := Vector3(cos(a), 0, -sin(a))
				var ep := surf(info, a, y - 0.85, 1.5)
				b.box(ep + Vector3(0, 0.55, 0), Vector3(2.6, 0.08, 0.08), WOOD, deg, false)
				for s in [-1.0, 1.0]:
					b.box(ep + side * s * 1.2 + Vector3(0, 0.3, 0), Vector3(0.1, 0.6, 0.1), WOOD_D, deg, false)
		y += rng.randf_range(7.0, 10.0)
		row += 1
	for k in doors:
		var a := rng.randf() * TAU
		for t in 6:
			if not _skipped(a, skip):
				break
			a += 1.1
		door(b, info, a)


static func _skipped(a: float, skip: Array) -> bool:
	for s in skip:
		if absf(wrapf(a - float(s[0]), -PI, PI)) < float(s[1]):
			return true
	return false


## Kaya dibine oyulmuş kapı (dışa bakar)
static func door(b, info: Dictionary, a: float, w := 2.0, h := 2.8) -> void:
	var deg := rad_to_deg(a)
	var side := Vector3(cos(a), 0, -sin(a))
	var p := surf(info, a, 0.0, -0.4)
	b.box(p + Vector3(0, h * 0.5, 0), Vector3(w, h, 1.6), DARK, deg, false)
	var q := surf(info, a, 0.0, 0.25)
	b.box(q + Vector3(0, h * 0.5 - 0.05, 0), Vector3(w - 0.25, h - 0.2, 0.12), WOOD, deg, false)
	for s in [-1.0, 1.0]:
		b.box(q + side * s * (w * 0.5 + 0.25) + Vector3(0, h * 0.5, 0), Vector3(0.5, h + 0.2, 0.7), STONE_D, deg, false)
	b.box(q + Vector3(0, h + 0.3, 0), Vector3(w + 1.4, 0.55, 0.8), STONE_D, deg, false)
	b.box(surf(info, a, 0.0, 1.1) + Vector3(0, 0.12, 0), Vector3(w + 1.2, 0.24, 1.2), STONE_D, deg, true)


## Düz dönel yüzey (profil (r, y) alttan üste, y yerel tabandan); collide: dışbükey kabuk
static func lathe(b, x: float, y0: float, n: float, prof: Array, col: Color, seg := 20, collide := true) -> void:
	var wc: Vector3 = b.w(Vector3(x, y0, n))
	var rmax := 0.0
	var hmax := 0.0
	for p in prof:
		rmax = maxf(rmax, (p as Vector2).x)
		hmax = maxf(hmax, (p as Vector2).y)
	var mb: MB = b._mb(wc, maxf(rmax * 2.0, hmax))
	var st := mb.verts.size()
	var n2 := prof.size()
	var pts := PackedVector3Array()
	for i in n2:
		var p: Vector2 = prof[i]
		var pa: Vector2 = prof[maxi(i - 1, 0)]
		var pb: Vector2 = prof[mini(i + 1, n2 - 1)]
		var tg := (pb - pa).normalized()
		var nr := Vector2(tg.y, -tg.x)
		for k in seg + 1:
			var a := TAU * k / seg
			var v := Vector3(sin(a) * p.x, p.y, -cos(a) * p.x)
			mb.verts.append(wc + v)
			mb.normals.append(Vector3(sin(a) * nr.x, nr.y, -cos(a) * nr.x).normalized())
			mb.colors.append(col)
			mb.uvs.append(Vector2.ZERO)
			if k < seg and (k % 2 == 0 or seg <= 12):
				pts.append(v)
	for i in n2 - 1:
		for k in seg:
			var a0 := st + i * (seg + 1) + k
			var b0 := a0 + seg + 1
			_tri(mb, a0, b0, a0 + 1)
			_tri(mb, a0 + 1, b0, b0 + 1)
	if collide:
		b._collide_convex(wc, pts, rmax)


## Renkli başlık çatı (ref: kulelerin mor / turuncu küt koni çatısı): taş halka + küt koni + taş topuz. Döner: tepe y
static func cap(b, x: float, y: float, n: float, r: float, col: Color, h := -1.0) -> float:
	if h < 0.0:
		h = r * 0.95
	b.cyl(Vector3(x, y + 0.3, n), r * 2.0 + 1.0, 0.6, STONE_D, true, 24)
	lathe(b, x, y + 0.6, n, [Vector2(r + 0.4, 0.0), Vector2(r + 0.2, 0.3), Vector2(r * 0.62, h * 0.5), Vector2(r * 0.3, h * 0.84),
		Vector2(r * 0.12, h * 0.97), Vector2(0.0, h)], col, 24, true)
	b.sphere(Vector3(x, y + 0.6 + h + 0.2, n), Vector3(0.9, 0.7, 0.9), STONE_D, 8)
	return y + 0.6 + h + 0.6


## Yürünebilir ahşap köprü: p0 -> p1 (yerel, y dahil), hafif sarkma; tahtalar katı (eğik kutu), halat korkuluk + dikmeler
static func bridge(b, p0: Vector3, p1: Vector3, w := 3.0, sag := 1.2) -> void:
	var L := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	if L < 2.0:
		return
	var cnt := maxi(2, int(L / 2.2))
	var dir2 := Vector2(p1.x - p0.x, p1.z - p0.z) / L
	var side := Vector3(dir2.y, 0, -dir2.x)   # yerel (x, n): sağ
	var a_deg := rad_to_deg(atan2(dir2.x, dir2.y))
	var pts: Array = []
	for k in cnt + 1:
		var t := float(k) / cnt
		var q := p0.lerp(p1, t)
		q.y -= sag * 4.0 * t * (1.0 - t)
		pts.append(q)
	for k in cnt:
		var a: Vector3 = pts[k]
		var e: Vector3 = pts[k + 1]
		var m := (a + e) * 0.5
		var hz := Vector2(e.x - a.x, e.z - a.z).length()
		var pitch := -rad_to_deg(atan2(e.y - a.y, hz))
		b.box(m - Vector3(0, 0.12, 0), Vector3(w, 0.24, hz + 0.08), WOOD if k % 2 == 0 else WOOD.darkened(0.12), a_deg - 180.0, true, Vector3(pitch, 0, 0))
		for s in [-1.0, 1.0]:
			var o: Vector3 = side * s * (w * 0.5 - 0.1)
			b.box(m + o + Vector3(0, 1.0, 0), Vector3(0.07, 0.07, hz + 0.1), ROPE, a_deg - 180.0, false, Vector3(pitch, 0, 0))
			b.box(m + o + Vector3(0, 0.5, 0), Vector3(0.05, 0.05, hz + 0.1), ROPE, a_deg - 180.0, false, Vector3(pitch, 0, 0))
			if k % 2 == 0:
				b.box(a + o + Vector3(0, 0.55, 0), Vector3(0.12, 1.1, 0.12), WOOD_D, a_deg, false)
	for s in [-1.0, 1.0]:
		b.box(p1 + side * s * (w * 0.5 - 0.1) + Vector3(0, 0.6, 0), Vector3(0.16, 1.3, 0.16), WOOD_D, a_deg, false)


## Tel (çatıdan çatıya, sarkık, çarpışmasız)
static func wire(b, p0: Vector3, p1: Vector3, sag := 1.0) -> void:
	var L := p0.distance_to(p1)
	var cnt := 4 if L > 12.0 else 2
	var prev := p0
	for k in range(1, cnt + 1):
		var t := float(k) / cnt
		var q := p0.lerp(p1, t)
		q.y -= sag * 4.0 * t * (1.0 - t)
		var m := (prev + q) * 0.5
		var hz := Vector2(q.x - prev.x, q.z - prev.z).length()
		var a := rad_to_deg(atan2(q.x - prev.x, q.z - prev.z))
		b.box(m, Vector3(0.06, 0.06, prev.distance_to(q) + 0.05), DARK, a - 180.0, false, Vector3(-rad_to_deg(atan2(q.y - prev.y, hz)), 0, 0))
		prev = q


## Maden rayı: yerel (x, n) noktalar boyunca traversler + iki ray (zemin y = g)
static func rail(b, pts: Array, g := 0.0) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var e: Vector2 = pts[i + 1]
		var L := a.distance_to(e)
		var d := (e - a) / maxf(L, 0.01)
		var deg := rad_to_deg(atan2(d.x, d.y))
		var sd := Vector2(d.y, -d.x)
		var t := 0.6
		while t < L:
			var q := a + d * t
			b.box(Vector3(q.x, g + 0.07, q.y), Vector3(2.0, 0.14, 0.32), WOOD_D, deg, false)
			t += 1.3
		var m := (a + e) * 0.5
		for s in [-0.6, 0.6]:
			b.box(Vector3(m.x + sd.x * s, g + 0.2, m.y + sd.y * s), Vector3(0.12, 0.12, L + 0.02), IRON, deg, false)


## Maden arabası (ray üstünde): kasa + tekerlek + cevher yükü
static func cart(b, x: float, n: float, yaw: float, g := 0.0, ore := Color(0.36, 0.3, 0.26)) -> void:
	b.box(Vector3(x, g + 0.95, n), Vector3(1.5, 0.9, 2.2), WOOD_D, yaw, true)
	for s in [-1.0, 1.0]:
		var o := Builder.rot(s * 0.78, 0, yaw)
		b.box(Vector3(x + o.x, g + 0.95, n + o.y), Vector3(0.08, 1.0, 2.3), IRON, yaw, false)
		for f in [-0.7, 0.7]:
			var w := Builder.rot(s * 0.6, f, yaw)
			b.cyl(Vector3(x + w.x, g + 0.36, n + w.y), 0.6, 0.12, IRON, false, 8)
	b.boulder(Vector3(x, g + 1.45, n), Vector3(1.3, 0.6, 1.9), ore, int(absf(x + n)) % 16, false, yaw)


## Taş fener (Iwa: kaba taş kaide + kafes + şapka), çarpışmalı kaide
static func lantern(b, x: float, n: float, g := 0.0) -> void:
	b.box(Vector3(x, g + 0.4, n), Vector3(0.9, 0.8, 0.9), STONE_D, 0.0, true)
	b.cyl(Vector3(x, g + 1.3, n), 0.45, 1.0, STONE, false, 8)
	b.box(Vector3(x, g + 2.1, n), Vector3(0.75, 0.7, 0.75), Color(1.0, 0.85, 0.5), 0.0, false)
	b.cone(Vector3(x, g + 2.75, n), 1.3, 0.6, STONE_D, 8)

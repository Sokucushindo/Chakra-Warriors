extends RefCounted
## Kiri gölü + balıkçı limanı — elle 3B (2026-12-05). Anime Kiri: sisli göl kıyısında kurulu köy; burada köyün kuzeyindeki göl:
##  - elips göl (gerçek su yüzeyi: Game.add_water, suiton / yüzme çalışır), koyu göl tabanı, taş rıhtım kenarı
##  - göl üstünden geçen sokaklar kazıklı TAHTA GEÇİT olur (iki uçta rampa)
##  - güney kıyısında LİMAN: kazıklı iskeleler, babalar, bağlı balıkçı tekneleri, balık kurutma sehpaları, ağ askıları, fıçılar
##  - kıyıdan suya taşan kazıklı göl evleri (village.gd yerleştirir; burada iskele yürüyüşü), iskele ucunda fener kulesi
##  - doğu açıkta yüzen balık kafesleri (çiftlik), batıda sazlık
## Hepsi yerel (Builder) koordinat; göl merkezi LC, yarı eksenler LRX / LRZ.

const K = preload("res://scripts/world/kiri_b/kit.gd")

const LC := Vector2(-40.0, 585.0)
const LRX := 470.0
const LRZ := 132.0
const WY := 0.32          # su yüzü (zeminden)
const QH := 0.45          # rıhtım / iskele üstü
const STONE := Color(0.62, 0.62, 0.62)
const STONE_L := Color(0.72, 0.72, 0.73)
const BED := Color(0.18, 0.25, 0.28)
const WOOD := Color(0.46, 0.34, 0.24)
const WOOD_D := Color(0.3, 0.22, 0.16)
const WOOD_W := Color(0.56, 0.5, 0.42)     # yıpranmış tahta
const ROPE := Color(0.7, 0.62, 0.46)
const NET := Color(0.34, 0.36, 0.3)
const FISH := Color(0.66, 0.68, 0.7)
const CLOTH := [Color(0.22, 0.4, 0.6), Color(0.86, 0.86, 0.82), Color(0.56, 0.3, 0.4), Color(0.3, 0.5, 0.48)]
const REED := Color(0.5, 0.56, 0.34)


## Göl içinde mi (pad > 0: kıyıdan o kadar dışarısı da "içeride" sayılır)
static func in_lake(x: float, n: float, pad := 0.0) -> bool:
	var dx := (x - LC.x) / (LRX + pad)
	var dz := (n - LC.y) / (LRZ + pad)
	return dx * dx + dz * dz < 1.0


## Göl kenarı noktası (açı t radyan) ve dışa normal
static func shore(t: float, off := 0.0) -> Vector2:
	var p := Vector2(LC.x + cos(t) * LRX, LC.y + sin(t) * LRZ)
	var nr := Vector2(cos(t) / LRX, sin(t) / LRZ).normalized()
	return p + nr * off


static func build(b, rng: RandomNumberGenerator) -> void:
	var c := K.ctx(b, 0.0, 0.0, 0.0)
	_water(b)
	await BuildSites._yield()
	_quay(c)
	await BuildSites._yield()
	_causeways(b, c)
	await BuildSites._yield()
	_docks(b, c, rng)
	await BuildSites._yield()
	_pens(c, rng)
	_reeds(c, rng)


static func _L(x: float, n: float, y: float) -> Vector3:
	return Vector3(x, y, -n)   # köy yerel (x, n) -> kit yerel (u, y, f) (ctx yaw 0)


# ------------------------------------------------------------------ su yüzeyi + taban
static func _water(b) -> void:
	var seg := 72
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var I := PackedInt32Array()
	V.append(Vector3.ZERO)
	N.append(Vector3.UP)
	for k in seg:
		var t := TAU * k / seg
		V.append(Vector3(cos(t) * LRX, 0.0, -sin(t) * LRZ))
		N.append(Vector3.UP)
	for k in seg:
		I.append_array([0, 1 + (k + 1) % seg, 1 + k])   # yukarıdan saat yönü = ön yüz (cull_back)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_INDEX] = I
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# yüzün yönü: yukarı bakmalı (Godot ön yüz saat yönü; 2026-12-05 ters sarım düzeltildi: su yukarıdan görünmüyordu)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = WaterWaves.flat_water_mat(Color(0.24, 0.46, 0.56, 0.84))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 3000.0
	b.root.add_child(mi)
	mi.global_position = b.w(Vector3(LC.x, WY, LC.y))
	Game.add_water_mesh(mi, Vector2(LRX * 2.0, LRZ * 2.0), true)
	# koyu göl tabanı (otu örter, derin su hissi) — Builder MB, çarpışmasız
	var c := K.ctx(b, LC.x, LC.y, 0.0)
	K.lathe(c, Vector3(0, 0.04, 0), [Vector2(1.0, 0.04), Vector2(0.0, 0.04)], BED, 64, false, [], LRX, LRZ)
	b._grass_clear(b.w(Vector3(LC.x, 0, LC.y)), Vector3(LRX * 1.9, 0.1, LRZ * 1.9), 0.0)


# ------------------------------------------------------------------ taş rıhtım kenarı (göl çevresi)
static func _quay(c: Dictionary) -> void:
	var seg := 120
	for k in seg:
		var t0 := TAU * k / seg
		var t1 := TAU * (k + 1) / seg
		var a := shore(t0, 0.6)
		var e := shore(t1, 0.6)
		var m := (a + e) * 0.5
		var L := a.distance_to(e) + 0.3
		var yaw := rad_to_deg(atan2(e.x - a.x, e.y - a.y))
		K.box(c, _L(m.x, m.y, QH * 0.5 - 0.15), Vector3(1.6, QH + 0.3, L), STONE, -yaw, true, 0.0, 0.0)
		K.prim(c, "box", _L(m.x, m.y, QH + 0.02), Vector3(1.8, 0.06, L), STONE_L, Vector3(0, -yaw, 0))
		if k % 6 == 0:   # kıyı babası
			var q := shore(t0, -0.2)
			K.cyl(c, _L(q.x, q.y, QH + 0.35), 0.5, 0.7, STONE.darkened(0.2), 8, true)


# ------------------------------------------------------------------ sokak geçitleri (göl üstü kazıklı tahta yol)
static func _causeways(b, c: Dictionary) -> void:
	var vc := Vector2(float(b.origin.x), -float(b.origin.z))
	for rd in Game.roads:
		var pts: PackedVector2Array = rd["pts"]
		for i in pts.size() - 1:
			var a: Vector2 = pts[i] - vc
			var e: Vector2 = pts[i + 1] - vc
			var ina := in_lake(a.x, a.y, 4.0)
			var ine := in_lake(e.x, e.y, 4.0)
			if not ina and not ine:
				continue
			# parçayı 4 m adımlarla göl içinde kalan kısma kırp
			var L := a.distance_to(e)
			var steps := maxi(1, int(L / 4.0))
			var run: Array = []
			for k in steps + 1:
				var p := a.lerp(e, float(k) / steps)
				if in_lake(p.x, p.y, 6.0):
					run.append(p)
			if run.size() < 2:
				continue
			_deck(c, run[0], run[run.size() - 1], 8.0, not in_lake(a.x, a.y, 6.0), not in_lake(e.x, e.y, 6.0))


## Tahta geçit: p0 -> p1 düz döşeme (QH + 0.1), kazık sıraları, korkuluk; uç rampaları (kara tarafında)
static func _deck(c: Dictionary, p0: Vector2, p1: Vector2, w: float, ramp0: bool, ramp1: bool) -> void:
	var d := p1 - p0
	var L := d.length()
	if L < 0.5:
		return
	var yaw := rad_to_deg(atan2(d.x, d.y))
	var m := (p0 + p1) * 0.5
	var top := QH + 0.15
	K.box(c, _L(m.x, m.y, top - 0.15), Vector3(w, 0.3, L + 0.4), WOOD, -yaw, true, 0.0, 0.0)
	var dn := d / L
	var sd := Vector2(dn.y, -dn.x)
	var k := 0.0
	while k <= L:
		var q := p0 + dn * k
		for s in [-1.0, 1.0]:
			var pq: Vector2 = q + sd * s * (w * 0.5 - 0.3)
			K.cyl(c, _L(pq.x, pq.y, top * 0.5 - 0.2), 0.36, top + 0.4, WOOD_D, 6, false)
			K.prim(c, "box", _L(pq.x, pq.y, top + 0.55), Vector3(0.16, 0.8, 0.16), WOOD_D)
		k += 4.0
	for s in [-1.0, 1.0]:   # korkuluk kirişi
		var pr: Vector2 = m + sd * s * (w * 0.5 - 0.3)
		K.box(c, _L(pr.x, pr.y, top + 0.9), Vector3(0.14, 0.14, L), WOOD_W, -yaw, true)
	var nb := int(L / 0.9)
	for j in nb:   # tahta derzleri
		var q2 := p0 + dn * (j + 0.5) * L / nb
		K.prim(c, "box", _L(q2.x, q2.y, top + 0.005), Vector3(w - 0.2, 0.02, 0.05), WOOD_D, Vector3(0, -yaw, 0))
	for e in [[ramp0, p0, -1.0], [ramp1, p1, 1.0]]:
		if not e[0]:
			continue
		var pe: Vector2 = e[1]
		var rc: Vector2 = pe + dn * float(e[2]) * 1.6
		var ang := rad_to_deg(atan2(top, 3.2)) * -float(e[2])
		K.box(c, _L(rc.x, rc.y, top * 0.5 - 0.1), Vector3(w, 0.25, 3.4), WOOD, -yaw, true, ang)


# ------------------------------------------------------------------ liman iskeleleri (güney kıyısı) + tekneler + kurutma sehpaları
static var piers_dbg: Array = []   # test: [kara ucu, iskele ucu] (köy yerel)


static func _docks(b, c: Dictionary, rng: RandomNumberGenerator) -> void:
	var piers := 0
	piers_dbg = []
	var t := PI * 1.22
	while t < PI * 1.8:
		var s0 := shore(t, 0.0)
		var nr := (shore(t, 1.0) - s0).normalized()   # dışa (karaya) normal
		var into := -nr
		# yol / geçit üstüne iskele kurma (2026-12-05: eski denetim 30 m ızgara hücresindeki her yolu sayıyordu, hiç iskele kalmamıştı)
		var L := rng.randf_range(26.0, 44.0)
		var on_road := false
		for k in 5:
			var q := s0 + into * (L * k / 4.0) + nr * 2.0
			if BuildSites._on_road(b, q.x, q.y, 9.0):
				on_road = true
		if not on_road:
			var p1 := s0 + into * L
			_pier(c, s0 + nr * 2.0, p1, 4.2, rng, piers % 3 == 1)   # kara ucu rıhtımın üstünden başlar, rampayla zemine iner
			piers_dbg.append([s0 + nr * 6.0, p1])
			# bağlı tekneler (iskelenin iki yanında)
			for j in rng.randi_range(1, 3):
				var side := 1.0 if j % 2 == 0 else -1.0
				var bp := s0 + into * rng.randf_range(10.0, L - 4.0) + Vector2(into.y, -into.x) * side * 4.6
				_boat(c, bp, rad_to_deg(atan2(into.x, into.y)) + rng.randf_range(-8.0, 8.0), rng)
			# kıyıda kurutma sehpası + fıçılar
			var rp := s0 + nr * rng.randf_range(6.0, 9.0) + Vector2(nr.y, -nr.x) * rng.randf_range(6.0, 10.0)
			if not in_lake(rp.x, rp.y, 2.0):
				_rack(c, rp, rad_to_deg(atan2(nr.y, -nr.x)), rng)
			piers += 1
			if piers == 4:   # en uzun iskelenin ucunda fener kulesi tabanı (kule village.gd'de ev şablonu olarak)
				b.set_meta("kiri_light", p1 + into * 4.0)
		t += rng.randf_range(0.045, 0.07)
	print("KIRI iskele ", piers_dbg.size())


static func _pier(c: Dictionary, p0: Vector2, p1: Vector2, w: float, rng: RandomNumberGenerator, tee: bool) -> void:
	_deck(c, p0, p1, w, true, false)
	var d := (p1 - p0).normalized()
	var sd := Vector2(d.y, -d.x)
	var top := QH + 0.15
	for s in [-1.0, 1.0]:   # baş babaları
		var bq: Vector2 = p1 + sd * s * (w * 0.5 - 0.5) - d * 0.6
		K.cyl(c, _L(bq.x, bq.y, top + 0.35), 0.45, 0.7, WOOD_D, 8, true)
		K.prim(c, "cyl", _L(bq.x, bq.y, top + 0.72), Vector3(0.62, 0.08, 0.62), WOOD_D.darkened(0.2), Vector3.ZERO, 8)
	if tee:   # T başı
		_deck(c, p1 - sd * 9.0, p1 + sd * 9.0, 4.0, false, false)
	# iskelede halat kangalı + kasa
	var q := p0.lerp(p1, rng.randf_range(0.3, 0.7))
	K.prim(c, "cyl", _L(q.x + sd.x * 1.2, q.y + sd.y * 1.2, top + 0.15), Vector3(0.9, 0.3, 0.9), ROPE, Vector3.ZERO, 10)
	K.box(c, _L(q.x - sd.x * 1.1, q.y - sd.y * 1.1, top + 0.4), Vector3(0.9, 0.8, 0.9), WOOD_W, rng.randf() * 90.0, true)


## Balıkçı teknesi: uzun ince gövde (iki ucu kalkık), oturak kirişleri, kürek, bazılarında hasır tente
static func _boat(c: Dictionary, p: Vector2, yaw: float, rng: RandomNumberGenerator) -> void:
	var b = c.b
	var L := rng.randf_range(6.0, 8.5)
	var W := rng.randf_range(1.5, 1.9)
	var w := K.wp(c, _L(p.x, p.y, WY))
	var mb: MB = b._mb(w, L)
	var bas := Basis(Vector3.UP, deg_to_rad(-yaw))
	var col := WOOD.lerp(Color(0.32, 0.36, 0.42), rng.randf() * 0.6)
	# gövde: kesitler boyunca U biçimli halka (iki uç yükselir ve daralır)
	var S := 9
	var R := 6
	var st := mb.verts.size()
	for i in S + 1:
		var tt := float(i) / S
		var z := (tt - 0.5) * L
		var taper := sin(tt * PI)
		var lift := pow(absf(tt - 0.5) * 2.0, 3.0) * 0.7
		for j in R + 1:
			var a := PI * float(j) / R
			var lv := Vector3(-cos(a) * W * 0.5 * maxf(taper, 0.08), 0.45 + lift - sin(a) * 0.6 * maxf(taper, 0.3), z)
			mb.verts.append(w + bas * lv)
			mb.normals.append((bas * Vector3(-cos(a), -sin(a), 0.0)).normalized())
			mb.colors.append(col if j > 0 and j < R else col.darkened(0.3))
			mb.uvs.append(Vector2.ZERO)
	for i in S:
		for j in R:
			var a0 := st + i * (R + 1) + j
			var b0 := a0 + R + 1
			mb.idx.append_array([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1, a0, a0 + 1, b0, a0 + 1, b0 + 1, b0])
	for k in 2:   # oturak kirişleri
		var z2 := (-0.2 + k * 0.4) * L
		mb.add_xf("box", Transform3D(bas * Basis.from_scale(Vector3(W * 0.85, 0.08, 0.3)), w + bas * Vector3(0, 0.35, z2)), WOOD_W)
	mb.add_xf("box", Transform3D(bas * Basis.from_euler(Vector3(0, 0.3, 0.12)) * Basis.from_scale(Vector3(0.08, 0.06, L * 0.55)), w + bas * Vector3(0.3, 0.55, 0.2)), WOOD_D)   # kürek
	if rng.randf() < 0.45:   # hasır tente
		mb.add_xf("halfcyl", Transform3D(bas * Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(L * 0.3, 1.4, W * 0.95)), w + bas * Vector3(0, 0.55, -L * 0.12)), Color(0.66, 0.58, 0.4), 8)


## Balık kurutma sehpası: iki A ayak, üç yatay sırık, sırıklarda asılı balıklar; yanında fıçılar
static func _rack(c: Dictionary, p: Vector2, yaw: float, rng: RandomNumberGenerator) -> void:
	var L := rng.randf_range(5.0, 7.0)
	var bas := Basis(Vector3.UP, deg_to_rad(-yaw))
	var cw := _L(p.x, p.y, 0.0)
	for s in [-1.0, 1.0]:
		for f in [-1.0, 1.0]:
			var a := cw + bas * Vector3(s * L * 0.5, 0.0, f * 0.7)
			var e := cw + bas * Vector3(s * L * 0.5, 2.4, 0.0)
			K.rod(c, a, e, 0.07, WOOD_D, 5, true)
	for k in 3:
		var y := 1.2 + k * 0.5
		var z := (k - 1) * 0.28
		K.rod(c, cw + bas * Vector3(-L * 0.5, y, z), cw + bas * Vector3(L * 0.5, y, z), 0.045, WOOD_D, 4)
		var nf := int(L / 0.45)
		for j in nf:
			var fp := cw + bas * Vector3(-L * 0.5 + 0.3 + j * 0.45, y - 0.3, z)
			K.prim(c, "box", fp, Vector3(0.16, 0.5, 0.05), FISH.darkened(rng.randf() * 0.25), Vector3(0, -yaw, rng.randf_range(-8.0, 8.0)))
	for j in rng.randi_range(1, 3):
		var bp := cw + bas * Vector3(L * 0.5 + 1.0 + j * 0.9, 0.0, rng.randf_range(-0.6, 0.6))
		K.cyl(c, bp + Vector3(0, 0.5, 0), 0.8, 1.0, WOOD, 8, true)
		K.prim(c, "cyl", bp + Vector3(0, 0.75, 0), Vector3(0.84, 0.08, 0.84), WOOD_D, Vector3.ZERO, 8)
	# ağ askısı (iki direk + sarkan ağ)
	var np := cw + bas * Vector3(-L * 0.5 - 2.0, 0.0, 0.0)
	for s in [-1.0, 1.0]:
		K.rod(c, np + bas * Vector3(0, 0, s * 1.2), np + bas * Vector3(0, 2.6, s * 1.2), 0.08, WOOD_D, 5, true)
	K.prim(c, "box", np + Vector3(0, 1.7, 0), Vector3(0.04, 1.8, 2.4), NET, Vector3(0, -yaw, 0))


# ------------------------------------------------------------------ yüzen balık kafesleri (doğu açığı) — balık çiftliği
static func _pens(c: Dictionary, rng: RandomNumberGenerator) -> void:
	for k in 7:
		var p := Vector2(LC.x + LRX * rng.randf_range(0.45, 0.78), LC.y + LRZ * rng.randf_range(-0.45, 0.45))
		if not in_lake(p.x, p.y, -16.0):
			continue
		var r := rng.randf_range(5.5, 8.0)
		var w := _L(p.x, p.y, WY + 0.12)
		K.prim(c, "torus", w, Vector3(r * 2.0, 0.6, r * 2.0), Color(0.4, 0.42, 0.44), Vector3.ZERO, 24)
		K.lathe(c, w + Vector3(0, -0.02, 0), [Vector2(r * 0.96, 0.0), Vector2(r * 0.96, 0.9)], NET, 24, false)
		for j in 8:
			var a := TAU * j / 8.0
			var q := w + Vector3(sin(a) * r, 0.0, cos(a) * r)
			K.cyl(c, q + Vector3(0, 0.5, 0), 0.3, 1.6, WOOD_D, 6, false)
		# kafes arasında yürüme kalası
		if k % 2 == 0:
			K.box(c, w + Vector3(r + 2.0, 0.08, 0), Vector3(4.2, 0.2, 1.0), WOOD_W, 0.0, true)


# ------------------------------------------------------------------ batı ucunda sazlık
static func _reeds(c: Dictionary, rng: RandomNumberGenerator) -> void:
	for k in 140:
		var t := rng.randf_range(PI * 0.72, PI * 1.28)
		var s := shore(t, rng.randf_range(-26.0, -2.0))
		var w := _L(s.x, s.y, 0.0)
		var h := rng.randf_range(1.4, 2.6)
		for j in 3:
			K.prim(c, "box", w + Vector3(rng.randf_range(-0.6, 0.6), h * 0.5, rng.randf_range(-0.6, 0.6)), Vector3(0.06, h, 0.06), REED.darkened(rng.randf() * 0.25), Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-12, 12)))
		if k % 4 == 0:
			K.prim(c, "box", w + Vector3(0, h + 0.15, 0), Vector3(0.14, 0.4, 0.14), Color(0.46, 0.32, 0.2))

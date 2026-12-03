extends RefCounted
## Konoha 3. Antrenman Alanı: elle modellenmiş kanon parçalar. Kaynak (_tmp/bld/training3/ref/):
##  - Third_Training_Ground.PNG: ormanla çevrili geniş çayır, ortada sıra halinde üç kütük, açıkta Anıt Taşı (yuvarlak taban)
##  - Bell_Test_new.png / Kakashi's_Bells.png: kütüklerin önü çiğnenmiş toprak
##  - CO2Y9irh94k_02/04/07.jpg (anime kesitleri) + Konoha's_Memorial_Stone.png: Anıt Taşı = toprağa ucundan saplanmış dev, koyu,
##    cilalı kunai (yüzeyli bıçak omzu, ince sap, tepede halka), kırmızı-kahve taş tabanlı yuvarlak platform (ışınsal derzler),
##    iki yanında alçak koyu eğik taş bloklar; önünde çiçek / adaklar
## Diğer alan parçaları (hedefler, parkur, ağaçlar, giriş, çit, bahçe) ve tüm oyun noktaları TrainingGround'dan aynen gelir.
##
## KULLANIM (build_konoha "# ---- Antrenman Alanı 3"): TG.build(b, decor, tgx, tgn, rng, gy, _act, _site) yerine
##   preload("res://scripts/world/konoha_b/training3.gd").place(b, decor, tgx, tgn, rng, gy, _act, _site)   (aynı argümanlar)

const TG := preload("res://scripts/world/training_ground.gd")
const River := preload("res://scripts/world/konoha_b/river.gd")
const BARK := Color(0.42, 0.3, 0.19)
const BARK_D := Color(0.33, 0.23, 0.14)
const RING_A := Color(0.78, 0.63, 0.43)
const RING_B := Color(0.66, 0.5, 0.32)
const ROPE := Color(0.84, 0.78, 0.6)
const DIRT := Color(0.52, 0.42, 0.3)
const BLACK := Color(0.13, 0.14, 0.17)
const BLACK_F := Color(0.2, 0.22, 0.27)
const WRAP := Color(0.24, 0.22, 0.2)
const PLAT := Color(0.55, 0.35, 0.29)
const PLAT_D := Color(0.42, 0.26, 0.22)
const STONE := Color(0.56, 0.55, 0.51)

static var _b: Builder
static var _G: Callable
static var _flat := false


static func place(b: Builder, decor: Node3D, cx: float, cn: float, rng: RandomNumberGenerator, gy: Callable, act: Callable, site: Callable) -> void:
	_b = b
	_G = func(x: float, n: float) -> float: return float(gy.call(x, n))
	var G := _G
	_bell_posts(cx, cn + 18.0)
	_memorial(cx - 35.0, cn + 30.0)
	_pond(decor, cx + 42.0, cn + 28.0, rng)
	_stream(cx, cn, rng)
	TG._targets(b, cx + 8.0, cn - 44.0, G)
	TG._pillars(b, cx - 30.0, cn - 34.0, G, rng)
	TG._climb_trees(b, cx, cn, G, rng)
	TG._entrance(b, cx - 70.0, cn, G)
	TG._fence(b, cx, cn, 70.0, 55.0, G)
	TG._garden(b, cx, cn, G, rng)
	# eylemler / NPC yerleri (TrainingGround.build ile aynı)
	act.call(b, cx - 35.0, cn + 27.0, 4.0, "memorial", "[F] Anıt Taşı")
	act.call(b, cx, cn + 12.0, 6.0, "training", "[F] Antrenman yap (chakra kontrolü)")
	act.call(b, cx + 14.0, cn + 12.0, 3.5, "trainer", "[F] Jonin eğitmen: jutsu öğren", {"village": "konoha"})
	site.call(b, "trainer", cx + 14.0, cn + 14.0, {"face": PI})
	site.call(b, "spar", cx - 12.0, cn - 2.0)
	site.call(b, "spar", cx + 22.0, cn - 4.0)
	for i in 4:
		var p := Vector3(cx - 20.0 + i * 13.0, 0, cn - 15.0)
		p.y = float(G.call(p.x, p.z))
		Spawner.dummy(b.w(p))


# ------------------------------------------------------------------ önizleme: düz zeminde yalnız bu dosyanın parçaları
static func build(b: Builder, x: float, n: float, _dn: float) -> void:
	_b = b
	_flat = true
	_G = func(_x: float, _n: float) -> float: return 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# alan merkezi (x, n - 20): kütükler önizleme merkezine yakın
	var cx := x
	var cn := n - 20.0
	_bell_posts(cx, cn + 18.0)
	_memorial(cx - 35.0, cn + 30.0)
	_pond(b.root, cx + 42.0, cn + 28.0, rng)
	_stream(cx, cn, rng)
	_flat = false


# ------------------------------------------------------------------ yardımcılar
static func _gy(x: float, n: float) -> float:
	return float(_G.call(x, n))


static func _W(x: float, y: float, n: float) -> Vector3:
	return _b.w(Vector3(x, y, n))


static func _quad(mb: MB, a: Vector3, bq: Vector3, c: Vector3, d: Vector3, col: Color, hint: Vector3) -> void:
	var base := mb.verts.size()
	var nn := hint.normalized()
	for p in [a, bq, c, d]:
		mb.verts.append(p)
		mb.normals.append(nn)
		mb.colors.append(col)
		mb.uvs.append(Vector2.ZERO)
	if (bq - a).cross(c - a).dot(nn) < 0.0:
		mb.idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	else:
		mb.idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])


## halka dizisinden gövde (dünya noktaları, her halkada aynı sayıda nokta); renk cols(k, j); normal eksenden dışa
static func _rings(rings: Array, cols: Callable, sz: float) -> void:
	var mb := _b._mb((rings[0] as PackedVector3Array)[0], sz)
	for k in rings.size() - 1:
		var r0: PackedVector3Array = rings[k]
		var r1: PackedVector3Array = rings[k + 1]
		var c0 := Vector3.ZERO
		var c1 := Vector3.ZERO
		for p in r0:
			c0 += p
		for p in r1:
			c1 += p
		c0 /= r0.size()
		c1 /= r1.size()
		var m := r0.size()
		for j in m:
			var j2 := (j + 1) % m
			var a := r0[j]
			var bq := r0[j2]
			var c := r1[j2]
			var d := r1[j]
			var fn := (bq - a).cross(d - a).normalized()
			if fn.dot((a + bq + c + d) * 0.25 - (c0 + c1) * 0.5) < 0.0:
				fn = -fn
			_quad(mb, a, bq, c, d, cols.call(k, j), fn)


## düz kapak (halkayı merkeze bağlayan dörtgenler)
static func _cap(ring: PackedVector3Array, up: Vector3, col_fn: Callable, rings_in := 1) -> void:
	var c := Vector3.ZERO
	for p in ring:
		c += p
	c /= ring.size()
	var mb := _b._mb(c, 2.0)
	var m := ring.size()
	for r in rings_in:
		var f0 := 1.0 - float(r) / rings_in
		var f1 := 1.0 - float(r + 1) / rings_in
		for j in m:
			var j2 := (j + 1) % m
			var a := c.lerp(ring[j], f0)
			var bq := c.lerp(ring[j2], f0)
			var cc := c.lerp(ring[j2], maxf(f1, 0.02))
			var d := c.lerp(ring[j], maxf(f1, 0.02))
			_quad(mb, a, bq, cc, d, col_fn.call(r), up)


# ------------------------------------------------------------------ çan testi kütükleri: üç kalın, kabuklu kütük
static func _bell_posts(x0: float, n0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for i in 3:
		var x := x0 - 6.0 + i * 6.0
		var g := _gy(x, n0)
		var R := 0.48
		var H := 2.3
		var S := 14
		var rings: Array = []
		var noise: Array = []
		for j in S:
			noise.append(rng.randf_range(-0.035, 0.035))
		for k in 7:
			var y := -0.3 + (H + 0.3) * k / 6.0
			var flare := 0.1 * maxf(0.0, 1.0 - (y + 0.3) / 0.7)   # dipte kök şişkinliği
			var ring := PackedVector3Array()
			for j in S:
				var a := TAU * j / S + i
				var rr := R + flare + float(noise[j]) + 0.012 * sin(a * 3.0 + k)
				ring.append(_W(x + cos(a) * rr, g + y, n0 + sin(a) * rr))
			rings.append(ring)
		_rings(rings, func(k: int, j: int) -> Color: return BARK if (j + k) % 3 else BARK_D, 3.0)
		# kesik tepe: açık renkli yıllık halkalar (iç içe)
		var top: PackedVector3Array = rings[rings.size() - 1]
		_cap(top, Vector3.UP, func(r: int) -> Color: return RING_A if r % 2 == 0 else RING_B, 4)
		# ip bantları + düğüm
		for hb in [0.55, 1.45]:
			var rb := ([] as Array)
			var r0 := PackedVector3Array()
			var r1 := PackedVector3Array()
			for j in 16:
				var a := TAU * j / 16.0
				r0.append(_W(x + cos(a) * (R + 0.05), g + hb - 0.06, n0 + sin(a) * (R + 0.05)))
				r1.append(_W(x + cos(a) * (R + 0.05), g + hb + 0.06, n0 + sin(a) * (R + 0.05)))
			rb.append(r0)
			rb.append(r1)
			_rings(rb, func(_k: int, j: int) -> Color: return ROPE if j % 2 == 0 else ROPE.darkened(0.12), 1.2)
			var kp := _W(x + R + 0.08, g + hb, n0 - 0.1)
			_b._mb(kp, 1.0).add_soft(kp, Vector3(0.16, 0.16, 0.2), 0.06, ROPE.darkened(0.06), Basis.IDENTITY, 1)
		# tekme / yumruk izleri (sığ çentikler)
		for k in 4:
			var a := TAU * k / 4.0 + i
			var cp := _W(x + cos(a) * (R - 0.0), g + 0.9 + k * 0.18, n0 + sin(a) * R)
			_b._mb(cp, 1.0).add_xf("box", Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.04, 0.22, 0.14)), cp), BARK_D.darkened(0.25))
		TG._kunai(_b, Vector3(x + R - 0.02, g + 1.7, n0), 90.0)
		_b._collide_cyl(_W(x, g + H * 0.5 - 0.15, n0), R + 0.02, H + 0.3)
	# kütüklerin önünde çiğnenmiş toprak
	var dc := _W(x0, _gy(x0, n0 - 5.0) + 0.012, n0 - 5.0)
	_b._mb(dc, 20.0).add_xf("box", Transform3D(Basis.from_scale(Vector3(17.0, 0.02, 9.0)), dc), DIRT)


# ------------------------------------------------------------------ Anıt Taşı: toprağa saplanmış dev kunai, yuvarlak platform
static func _memorial(x: float, n: float) -> void:
	var g := _gy(x, n)
	var pt := 0.32   # platform üstü
	# platform: kırmızı-kahve taş daire + koyu kenar halkası + ışınsal derzler
	var pc := _W(x, g + pt * 0.5 - 0.1, n)
	_b._mb(pc, 10.0).add_xf("cyl", Transform3D(Basis.from_scale(Vector3(9.0, pt + 0.2, 9.0)), pc), PLAT, 32)
	var ec := _W(x, g + 0.05, n)
	_b._mb(ec, 10.0).add_xf("cyl", Transform3D(Basis.from_scale(Vector3(9.6, 0.3, 9.6)), ec), PLAT_D, 32)
	for k in 16:
		var a := TAU * k / 16.0 + 0.1
		var mid := Vector2(x, n) + Vector2(cos(a), sin(a)) * 2.6
		var jc := _W(mid.x, g + pt + 0.005, mid.y)
		_b._mb(jc, 1.4).add_xf("box", Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(3.3, 0.02, 0.05)), jc), PLAT_D.darkened(0.2))
	for rr: float in [2.0, 3.3]:
		for k in 24:
			var a0 := TAU * k / 24.0
			var a1 := TAU * (k + 1) / 24.0
			var p0: Vector2 = Vector2(x, n) + Vector2(cos(a0), sin(a0)) * rr
			var p1: Vector2 = Vector2(x, n) + Vector2(cos(a1), sin(a1)) * rr
			var mc := (p0 + p1) * 0.5
			var jc2 := _W(mc.x, g + pt + 0.005, mc.y)
			var ang := atan2(p1.y - p0.y, p1.x - p0.x)
			_b._mb(jc2, 1.4).add_xf("box", Transform3D(Basis(Vector3.UP, ang) * Basis.from_scale(Vector3(p0.distance_to(p1), 0.02, 0.05)), jc2), PLAT_D.darkened(0.2))
	_b._collide_cyl(_W(x, g + (pt - 0.4) * 0.5 + 0.0, n), 4.75, pt + 0.4)
	# iki yanda alçak koyu eğik taş bloklar (kaynak: bıçağın iki yanında)
	for sx: float in [-1.0, 1.0]:
		# kama: bıçağın dibinden dışa doğru alçalan (içte 0.95, dışta 0.3 yükseklik, 2.0 uzunluk), 1.3 derinlik; iki kesitten katı gövde
		var ol := [Vector2(0.0, 0.0), Vector2(0.0, 0.95), Vector2(2.0, 0.3), Vector2(2.0, 0.0)]   # (dışa uzaklık, yükseklik)
		var wr: Array = []
		var hp := PackedVector3Array()
		for dn in [-0.65, 0.65]:
			var ring := PackedVector3Array()
			for q in ol:
				ring.append(_W(x + sx * (0.55 + q.x), g + pt + q.y, n + dn))
			wr.append(ring)
			hp.append_array(ring)
		_rings(wr, func(_k: int, j: int) -> Color: return BLACK_F if j == 1 else BLACK, 3.0)
		_cap(wr[0], _b.w(Vector3(0, 0, -1)) - _b.w(Vector3.ZERO), func(_r: int) -> Color: return BLACK, 1)
		_cap(wr[1], _b.w(Vector3(0, 0, 1)) - _b.w(Vector3.ZERO), func(_r: int) -> Color: return BLACK, 1)
		var wcen := Vector3.ZERO
		for q in hp:
			wcen += q
		wcen /= hp.size()
		for qi in hp.size():
			hp[qi] -= wcen
		_b._collide_convex(wcen, hp, 2.5)
	# kunai: bıçak (altıgen kesit, toprağa saplı), omuz, sap (sargılı), halka
	var rings: Array = []
	var prof := [[-0.2, 1.3, 0.42], [1.4, 1.95, 0.6], [2.7, 2.45, 0.72], [3.15, 1.2, 0.56], [3.45, 0.46, 0.4]]
	for q in prof:
		rings.append(_hex(x, g + pt + float(q[0]), n, float(q[1]), float(q[2])))
	_rings(rings, func(k: int, j: int) -> Color: return BLACK_F if (j == 1 or j == 4) and k < 2 else BLACK, 6.0)
	var hr: Array = []
	var hn := 10
	for k in hn + 1:
		hr.append(_hex(x, g + pt + 3.45 + 3.8 * k / hn, n, 0.4, 0.4))
	_rings(hr, func(k: int, _j: int) -> Color: return WRAP if k % 2 == 0 else WRAP.lightened(0.12), 3.0)
	_cap(hr[hr.size() - 1], Vector3.UP, func(_r: int) -> Color: return BLACK, 1)
	var tc := _W(x, g + pt + 7.25, n)   # sap ucu: yuvarlak kubbe (sivri / düz uç yok)
	_b._mb(tc, 2.0).add_xf("sphere", Transform3D(Basis.from_scale(Vector3(0.6, 0.34, 0.6)), tc), BLACK, 12)
	var tr := _W(x, g + pt + 7.25 + 0.55, n)
	_b._mb(tr, 2.0).add_xf("torus", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5) * Basis.from_scale(Vector3(1.2, 1.2, 1.2)), tr), BLACK, 16)
	# bıçağın ön yüzünde isimler (eski oyundaki yazılar aynen)
	_b.kanji(Vector3(x, g + pt + 2.45, n - 0.39), "慰霊碑", 0.32, Color(0.75, 0.78, 0.82), 0.0)
	var names := ["木ノ葉", "英雄", "忍", "火影", "仲間", "勇者", "志"]
	for c in 3:
		for r in 2:
			_b.kanji(Vector3(x - 0.5 + c * 0.5, g + pt + 1.85 - r * 0.55, n - 0.33 - r * 0.02), names[(c * 2 + r) % names.size()], 0.15, Color(0.62, 0.65, 0.7), 0.0)
	# çarpışma: bıçak dışbükey gövde + sap
	var hull := PackedVector3Array()
	var cen := _W(x, g + pt + 1.6, n)
	for rg in rings:
		for p in (rg as PackedVector3Array):
			hull.append(p - cen)
	_b._collide_convex(cen, hull, 3.0)
	_b._collide(_W(x, g + pt + 3.45 + 1.9, n), Vector3(0.38, 3.8, 0.34), 0.0)
	# adaklar: yere bırakılmış çiçek demeti, tütsü kabı
	for k in 7:
		var a := TAU * k / 7.0
		var fp := _W(x - 0.5 + cos(a) * 0.16, g + pt + 0.12, n - 1.1 + sin(a) * 0.12)
		_b._mb(fp, 1.0).add_xf("sphere", Transform3D(Basis.from_scale(Vector3(0.2, 0.16, 0.2)), fp), [Color(0.95, 0.95, 0.9), Color(0.98, 0.85, 0.3), Color(0.9, 0.4, 0.5)][k % 3], 6)
	var st := _W(x - 0.15, g + pt + 0.05, n - 1.15)
	_b._mb(st, 1.0).add_soft(st, Vector3(0.7, 0.06, 0.12), 0.02, Color(0.36, 0.5, 0.26), Basis(Vector3.UP, 0.3), 1)
	var ip := _W(x + 0.7, g + pt + 0.12, n - 1.0)
	_b._mb(ip, 1.0).add_xf("cyl", Transform3D(Basis.from_scale(Vector3(0.36, 0.24, 0.36)), ip), Color(0.4, 0.3, 0.18), 10)
	for k in 3:
		var sp := _W(x + 0.62 + k * 0.08, g + pt + 0.4, n - 1.0)
		_b._mb(sp, 1.0).add_xf("box", Transform3D(Basis.from_scale(Vector3(0.015, 0.4, 0.015)), sp), Color(0.5, 0.15, 0.12))


## altıgen kesit halkası: genişlik w (x boyunca), kalınlık t (n boyunca), keskin kenarlar yanlarda
static func _hex(x: float, y: float, n: float, w: float, t: float) -> PackedVector3Array:
	var e := minf(0.35, w * 0.28)
	var pts := [Vector2(-w * 0.5, 0.0), Vector2(-w * 0.5 + e, -t * 0.5), Vector2(w * 0.5 - e, -t * 0.5), Vector2(w * 0.5, 0.0),
		Vector2(w * 0.5 - e, t * 0.5), Vector2(-w * 0.5 + e, t * 0.5)]
	var out := PackedVector3Array()
	for p in pts:
		out.append(_W(x + p.x, y, n + p.y))
	return out


# ------------------------------------------------------------------ gölet + kıyı taşları + şelale
static func _pond(decor: Node3D, x: float, n: float, rng: RandomNumberGenerator) -> void:
	var g := _gy(x, n)
	var r := 9.0
	# oval koyu taban + oval su yüzeyi (taş halkasıyla aynı elips; dikdörtgen suyun köşeleri taşların dışına taşıyordu)
	var bc := _W(x, g + 0.01, n)
	_b._mb(bc, 20.0).add_xf("cyl", Transform3D(Basis.from_scale(Vector3(r * 2.04, 0.02, r * 1.64)), bc), Color(0.22, 0.3, 0.32), 32)
	if OS.get_environment("RV_NOWATER") == "":   # yalnız çarpışma denetiminde su yüzeyi yok (bilerek geçilir)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 0.5
		cm.height = 0.01
		cm.radial_segments = 40
		cm.rings = 1
		mi.mesh = cm
		mi.material_override = Canal._water()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		decor.add_child(mi)
		mi.global_position = _b.w(Vector3(x, g + 0.06, n))
		mi.scale = Vector3(r * 2.04, 1.0, r * 1.64)
		Game.add_water_mesh(mi, Vector2(1.0, 1.0), true)
	if not _flat:
		_b._grass_clear(_b.w(Vector3(x, 0, n)), Vector3(r * 2.2, 0.1, r * 1.8), 0.0)
	# kıyı taşları: elle yerleşmiş yuvarlak taşlar (iki boy dönüşümlü, bazıları yassı basamak taşı), katı
	var ns := 26
	for i in ns:
		var a := TAU * i / ns + rng.randf_range(-0.05, 0.05)
		var big := i % 3 != 2
		var rx := r * (1.02 if big else 0.97)
		var px := x + cos(a) * rx
		var pn := n + sin(a) * rx * 0.82
		var sz := Vector3(rng.randf_range(1.3, 1.8), rng.randf_range(0.55, 0.85), rng.randf_range(1.0, 1.3)) if big else Vector3(1.0, 0.28, 0.9)
		var yaw := -a + rng.randf_range(-0.3, 0.3)
		var tilt := Basis(Vector3(1, 0, 0), rng.randf_range(-0.08, 0.08))
		var bas := Basis(Vector3.UP, yaw) * tilt
		var gp := _gy(px, pn)
		var c := _W(px, gp + sz.y * 0.5 - 0.12, pn)
		_b._mb(c, 3.0).add_soft(c, sz, minf(sz.y * 0.45, 0.3), STONE.darkened(rng.randf_range(0.0, 0.22)) if big else STONE.lightened(0.05), bas, 2)
		_b._collide(c, sz - Vector3(0.25, 0.12, 0.25), rad_to_deg(yaw))
	for i in 7:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(0.2, 0.7) * r
		_b.pack_mesh(CityLandscape.mesh("lily"), Vector3(x + cos(a) * rr, g + 0.08, n + sin(a) * rr * 0.8), rng.randf() * 360.0, rng.randf_range(0.8, 1.3))
	# şelale kaya yığını + düşen su + köpük (TrainingGround ile aynı)
	var fx := x + 2.0
	var fn := n + r * 0.8 + 3.0
	var fg := _gy(fx, fn)
	_b.crag(Vector3(fx, fg, fn + 2.5), 9.0, 7.5, Color(0.45, 0.44, 0.42), 3, true)
	_b.crag(Vector3(fx - 6.0, fg, fn + 1.0), 6.0, 5.0, Color(0.5, 0.48, 0.45), 7, true)
	_b.crag(Vector3(fx + 6.5, fg, fn + 1.5), 6.5, 5.6, Color(0.48, 0.46, 0.44), 11, true)
	for k in (0 if OS.get_environment("RV_NOWATER") != "" else 8):   # şelale perdesi su: bilerek geçilir (denetimde yok)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(3.2 + k * 0.08, 7.0 / 8.0 + 0.3)
		mi.mesh = q
		mi.material_override = Canal._water()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		decor.add_child(mi)
		mi.global_position = _b.w(Vector3(fx, fg + 7.0 * (1.0 - (k + 0.5) / 8.0), fn - 3.2 - k * 0.1))
	for k in (0 if OS.get_environment("RV_NOWATER") != "" else 6):   # köpük
		var a := rng.randf() * PI
		_b.sphere(Vector3(fx + cos(a) * 1.6, fg + 0.15, fn - 4.0 + sin(a) * 0.5), Vector3(1.0, 0.25, 0.8), Color(0.92, 0.96, 1.0), 8)
	for i in 10:
		var a := rng.randf_range(-0.6, 3.5)
		_b.pack_mesh(CityLandscape.veg(16), Vector3(x + cos(a) * (r + 1.6), _gy(x, n), n + sin(a) * (r * 0.8 + 1.6)), rng.randf() * 360.0, 0.9)
	_b.pack_mesh(CityLandscape.mesh("bench"), Vector3(x - r - 3.0, _gy(x - r - 3.0, n), n), 270.0, 1.0)


# ------------------------------------------------------------------ dere: nehir sistemi + kırmızı kemerli yaya köprüsü + basamak taşları
static func _stream(cx: float, cn: float, rng: RandomNumberGenerator) -> void:
	var pts := [Vector2(cx + 50.0, cn + 22.0), Vector2(cx + 56.0, cn + 8.0), Vector2(cx + 52.0, cn - 8.0), Vector2(cx + 58.0, cn - 26.0), Vector2(cx + 66.0, cn - 44.0), Vector2(cx + 74.0, cn - 60.0)]
	River._flat = _flat
	River.river(_b, pts, 4.4, func(x: float, n: float) -> bool: return TG.road_check.is_valid() and not _flat and bool(TG.road_check.call(x, n)), rng)
	var p2: Vector2 = pts[2]
	var p3: Vector2 = pts[3]
	var bp := (p2 + p3) * 0.5
	River.footbridge(_b, bp, (p3 - p2).normalized(), 2.2, _gy(bp.x, bp.y))
	River._flat = false
	# yukarıda basamak taşları ile geçit
	var p0: Vector2 = pts[0]
	var p1: Vector2 = pts[1]
	var sp := (p0 + p1) * 0.5
	for k in 4:
		var q := sp + Vector2(-2.2 + k * 1.45, rng.randf_range(-0.3, 0.3))
		_b.pack_mesh(CityLandscape.mesh("step"), Vector3(q.x, _gy(q.x, q.y) + 0.12, q.y), rng.randf() * 360.0, 1.3)

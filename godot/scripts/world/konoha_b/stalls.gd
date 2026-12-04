extends RefCounted
## ÇARŞI TEZGÂHLARI + SOKAK FENER İPLERİ — elle 3B (2026-12-03). Kaynak (_tmp/bld/stalls/ref/, refsheet.jpg — Narutopedia):
##   Quarrel_Festival.png (Konoha çarşı caddesi, festival): dükkân önlerinde renkli kumaş saçaklar / tenteler, dikey nobori bayrakları,
##     ipe asılı yuvarlak kâğıt fener (chōchin: kâğıt gövde, üstte / altta siyah halka), taş döşeli cadde;
##   The_School_Festival.png: kapı üstünde ipe dizilmiş küçük renkli süsler / fenerler (sık aralık, gövdeye göre küçük);
##   Japon yatai düzeni: ahşap tezgâh + önde kumaş önlük, dört dikme üstünde beşik bez tente, ön kenarda noren şeritleri.
## Eski kod (build_konoha _market_stall + CityDecor.lantern_string) ölçüleri korunur; yalnız geometri.
##
## ÇAĞRILAR (build_konoha "çarşı: ana doğu-batı caddesi")
##   stall(b, decor, sx, cn, side, aw, i % 4, srng)       — _market_stall(...) yerine, aynı argümanlar
##   lantern_string(b, decor, lx, -14.5, lx, 14.5, cols)  — CityDecor.lantern_string(decor, _gp(..), _gp(..), 7, cols) yerine
##     (köy YEREL x, n verilir; fener sayısı açıklıktan: ~1.45 m aralık). cols: [kırmızı, krem] gibi.
##   build(b, x, n, dn) yalnız önizleme / denetim içindir (4 tür tezgâh iki yanda + 2 fener ipi).
##
## BAĞLANTI NOKTALARI (tezgâh merkezi (x, n), side = +1 caddenin kuzeyi / -1 güneyi; ön = caddeye, n - side)
##   tezgâh tablası      : 5.0 x 1.5, üst y 1.0; gövde (çarpışma) 4.8 x 0.86 x 1.3 [eski ile aynı]
##   dikmeler            : x ±2.6, n + side * (-0.95) ön / (2.3) arka; DÖRDÜ de çarpışmalı (eskiden ön ikisi geçilirdi)
##   tente               : beşik, mahya y ~3.55, ön saçak n - side * 1.4 (y 2.6), arka n + side * 2.7
##   satıcı / müşteri    : _site "stall" back (x, n + side * 1.7), front (x, n - side * 1.9) — boş bırakıldı
##   sandık / çuval      : (x - 1.9, n + side * 1.8) / (x + 1.9, n + side * 1.8) (sandık çarpışmalı)
##   köşe feneri         : (x + 2.75, 2.25, n - side * 1.1) + Lights.add (eskisi gibi)
##   fener ipi direkleri : (lx, ±14.5), yükseklik 5.4 (eski 6.6), ip y 5.0, sarkma 0.55; direk çarpışmalı (eskiden geçilirdi)
##   fener               : çap 0.32, boy 0.44 (eski 0.42 x 0.55 küre + kaba kapaklar), ~20 adet / ip; gece parlar (CityDecor glow)

const STALLS = preload("res://scripts/world/street_stalls.gd")
const C_WOOD := Color(0.5, 0.35, 0.22)
const C_WOOD_D := Color(0.34, 0.23, 0.15)
const C_POST := Color(0.3, 0.2, 0.13)
const C_CREAM := Color(0.97, 0.94, 0.86)
const C_BLACK := Color(0.1, 0.09, 0.08)
const C_STONE := Color(0.6, 0.6, 0.58)


## Önizleme / denetim: caddenin iki yanında dört tür tezgâh + iki fener ipi
static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var cols := [Color(0.85, 0.3, 0.25), Color(0.25, 0.5, 0.75), Color(0.95, 0.75, 0.3), Color(0.35, 0.6, 0.35)]
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + i
		if OS.get_environment("OLDS") != "":
			_old_stall(b, b.root, x - 18.0 + i * 12.0, n + side * 12.0, side, cols[i], i, rng)
		else:
			stall(b, b.root, x - 18.0 + i * 12.0, n + side * 12.0, side, cols[i], i, rng)
	for lx in [x - 24.0, x + 24.0]:
		if OS.get_environment("OLDS") != "":
			_old_string(b, b.root, lx, n - 14.5, lx, n + 14.5, [Color(0.95, 0.3, 0.25), Color(1.0, 0.95, 0.85)])
		else:
			lantern_string(b, b.root, lx, n - 14.5, lx, n + 14.5, [Color(0.95, 0.3, 0.25), Color(1.0, 0.95, 0.85)])


# ---------------------------------------------------------------- yardımcılar

static func _gy(b: Builder, x: float, n: float) -> float:
	var wp := b.w(Vector3(x, 0, n))
	var g: float = Game.terrain_height(wp.x, wp.z) - b.origin.y
	return 0.0 if absf(g) > 60.0 else g   # önizleme (yüksekte kurulum): arazi yok


static func _yaw(F: Transform3D) -> float:
	return rad_to_deg(atan2(F.basis.z.x, F.basis.z.z))


static func _bx(b: Builder, F: Transform3D, c: Vector3, s: Vector3, col: Color, rb := Basis()) -> void:
	var p := F * c
	var mn := minf(s.x, minf(s.y, s.z))
	var r := clampf(mn * 0.18, 0.02, 0.2)
	if mn < 0.06:
		r = 0.0
	b._mb(p, maxf(s.x, maxf(s.y, s.z))).add_soft(p, s, r, col, F.basis * rb, 1)


static func _pr(b: Builder, F: Transform3D, kind: String, c: Vector3, s: Vector3, col: Color, seg := 8, rot := Vector3.ZERO) -> void:
	var p := F * c
	b._mb(p, maxf(s.x, maxf(s.y, s.z))).add(kind, p, s, col, rot + Vector3(0, _yaw(F), 0), seg)


## _bx ile aynı yuvarlak kenarlı dışbükey kabuk (görünmez keskin köşe yok)
static func _cl(b: Builder, F: Transform3D, c: Vector3, s: Vector3) -> void:
	var mn := minf(s.x, minf(s.y, s.z))
	if mn < 0.06:
		b._collide(F * c, s, _yaw(F))
		return
	var h := s * 0.5
	var r := minf(clampf(mn * 0.18, 0.02, 0.2), mn * 0.5 * 0.95)
	var inner := h - Vector3(r, r, r)
	var seen := {}
	var pts := PackedVector3Array()
	for ax in 3:
		for sgn in [-1.0, 1.0]:
			var a1 := (ax + 1) % 3
			var a2 := (ax + 2) % 3
			for k1 in 4:
				for k2 in 4:
					var q := Vector3.ZERO
					q[ax] = sgn * h[ax]
					q[a1] = (-h[a1] + r * k1) if k1 <= 1 else (h[a1] - r * (3 - k1))
					q[a2] = (-h[a2] + r * k2) if k2 <= 1 else (h[a2] - r * (3 - k2))
					var inn := q.clamp(-inner, inner)
					var pos := inn + (q - inn).normalized() * r
					var key := Vector3i((pos * 1000.0).round())
					if seen.has(key):
						continue
					seen[key] = true
					pts.append(F.basis * pos)
	b._collide_convex(F * c, pts, maxf(h.x, maxf(h.y, h.z)))


static func _bc(b: Builder, F: Transform3D, c: Vector3, s: Vector3, col: Color) -> void:
	_bx(b, F, c, s, col)
	_cl(b, F, c, s)


## Elipsoit + görünen küre ağının kendi köşelerinden kabuk
static func _sph_c(b: Builder, F: Transform3D, c: Vector3, s: Vector3, col: Color, seg := 8) -> void:
	_pr(b, F, "sphere", c, s, col, seg)
	var av: PackedVector3Array = MB._prim_arrays("sphere", seg)[Mesh.ARRAY_VERTEX]
	var bs := Basis.from_euler(Vector3(0, deg_to_rad(_yaw(F)), 0)) * Basis.from_scale(s)
	var seen := {}
	var pts := PackedVector3Array()
	for v in av:
		var key := Vector3i((v * 1000.0).round())
		if seen.has(key):
			continue
		seen[key] = true
		pts.append(bs * v)
	b._collide_convex(F * c, pts, maxf(s.x, maxf(s.y, s.z)))


## Dikey silindir + kendi köşelerinden kabuk (cyl seg aynı)
static func _cyl_c(b: Builder, F: Transform3D, c: Vector3, d: float, h: float, col: Color, seg := 8) -> void:
	_pr(b, F, "cyl", c, Vector3(d, h, d), col, seg)
	var av: PackedVector3Array = MB._prim_arrays("cyl", seg)[Mesh.ARRAY_VERTEX]
	var bs := Basis.from_euler(Vector3(0, deg_to_rad(_yaw(F)), 0)) * Basis.from_scale(Vector3(d, h, d))
	var seen := {}
	var pts := PackedVector3Array()
	for v in av:
		var key := Vector3i((v * 1000.0).round())
		if seen.has(key):
			continue
		seen[key] = true
		pts.append(bs * v)
	b._collide_convex(F * c, pts, maxf(d, h))


# ---------------------------------------------------------------- tezgâh

## Yatai tezgâhı. Yerel çerçeve: +z = caddeye (müşteri), x = tezgâh boyu; zemin y 0.
static func stall(b: Builder, decor: Node3D, x: float, n: float, side: float, cloth: Color, kind: int, rng: RandomNumberGenerator) -> void:
	var gy := _gy(b, x, n)
	var S := Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), b.w(Vector3(x, gy, n)) - Vector3(0, b.yoff, 0))
	# --- tezgâh gövdesi: koyu ahşap kasa (dikey tahtalar), taşkın tabla, önde kumaş önlük + beyaz şerit
	_bc(b, S, Vector3(0, 0.47, 0), Vector3(4.8, 0.86, 1.3), C_WOOD_D)
	for k in 9:
		_bx(b, S, Vector3(-2.2 + k * 0.55, 0.47, 0.655), Vector3(0.05, 0.8, 0.03), C_WOOD_D.darkened(0.2))
	_bc(b, S, Vector3(0, 0.97, 0), Vector3(5.0, 0.1, 1.5), C_WOOD)   # üst 1.02 (gövde ışını 1.0'a teğet düşmesin)
	_bx(b, S, Vector3(0, 0.58, 0.74), Vector3(4.6, 0.62, 0.03), cloth)
	_bx(b, S, Vector3(0, 0.3, 0.76), Vector3(4.6, 0.07, 0.03), C_CREAM)
	_bx(b, S, Vector3(0, 0.84, 0.76), Vector3(4.6, 0.05, 0.03), C_CREAM)
	# --- dört dikme (hepsi çarpışmalı) + üst kirişler
	for px in [-2.6, 2.6]:
		_bc(b, S, Vector3(px, 1.32, 0.95), Vector3(0.13, 2.64, 0.13), C_POST)
		_bc(b, S, Vector3(px, 1.45, -2.3), Vector3(0.13, 2.9, 0.13), C_POST)   # tepe 2.9: tentenin altında (2.98) kalsın
		_bx(b, S, Vector3(px, 2.6, -0.67), Vector3(0.1, 0.1, 3.5), C_POST)   # yan kiriş
	for pz in [0.95, -2.3]:
		_bx(b, S, Vector3(0, 2.62 if pz > 0.0 else 2.85, pz), Vector3(5.4, 0.1, 0.1), C_POST)
	_bx(b, S, Vector3(0, 3.5, -0.67), Vector3(5.6, 0.1, 0.1), C_POST)   # mahya sırığı
	# --- beşik bez tente (eskisi gibi tek renk kumaş): iki eğik pano, dikişli enler (hafif ton farkı), mahya bandı
	var rz := -0.67
	var hz := 2.05
	var ry := 3.55
	var ey := 2.68
	for s in [-1.0, 1.0]:
		var e_y: float = ey if s > 0.0 else ey + 0.15
		var th: float = atan2(ry - e_y, hz) * s
		var sl := sqrt(hz * hz + (ry - e_y) * (ry - e_y))
		var nstrip := 6
		for k in nstrip:
			var sx := -2.95 + (k + 0.5) * 5.9 / nstrip
			var c := Vector3(sx, (ry + e_y) * 0.5 + 0.02, rz + float(s) * hz * 0.5)
			_bx(b, S, c, Vector3(5.9 / nstrip + 0.01, 0.04, sl + 0.08), cloth if k % 2 == 0 else cloth.darkened(0.06), Basis(Vector3.RIGHT, th))
		# saçak kenarı: dalgalı kumaş şeridi
		_bx(b, S, Vector3(0, e_y - 0.07, rz + s * (hz + 0.04)), Vector3(5.98, 0.18, 0.03), cloth.darkened(0.15))
	_bx(b, S, Vector3(0, ry + 0.05, rz), Vector3(6.0, 0.07, 0.24), cloth.darkened(0.3))
	# tente kabuğu (üstten bakan / çatıya çıkan): iki eğik düzlem
	var tp := PackedVector3Array()
	var tc := S * Vector3(0, (ry + ey) * 0.5, rz)
	for sx in [-2.95, 2.95]:
		tp.append(S * Vector3(sx, ry + 0.09, rz) - tc)
		tp.append(S * Vector3(sx, ey - 0.16, rz + hz + 0.03) - tc)
		tp.append(S * Vector3(sx, ey + 0.15 - 0.16, rz - hz - 0.03) - tc)
		tp.append(S * Vector3(sx, ey - 0.02, rz + hz + 0.03) - tc)
		tp.append(S * Vector3(sx, ey + 0.15 - 0.02, rz - hz - 0.03) - tc)
	b._collide_convex(tc, tp, 4.0)
	# --- ön saçak: sarkan noren şeritleri (beyaz uçlu)
	for k in 5:
		var nx := -2.4 + k * 1.2
		_bx(b, S, Vector3(nx, 2.33, 1.35), Vector3(1.1, 0.5, 0.025), cloth.lightened(0.08))
		_bx(b, S, Vector3(nx, 2.1, 1.355), Vector3(1.1, 0.05, 0.03), C_CREAM)
	# --- köşe chōchin feneri (kâğıt gövde, siyah halkalar) + gerçek ışık (eskisi gibi)
	var lp := Vector3(2.75 * side, 1.92, 1.48)   # ön saçak şeridinin önünde, dikme köşesinde asılı
	_chochin(b, S, lp, 0.34, cloth.lerp(Color(0.95, 0.3, 0.22), 0.6) if kind % 2 == 0 else MB.SHOJI_LIT)
	_bx(b, S, lp + Vector3(0, 0.3, 0), Vector3(0.02, 0.26, 0.02), C_BLACK)
	_bx(b, S, Vector3(2.68 * side, 2.44, 1.22), Vector3(0.04, 0.04, 0.6), C_POST)   # askı kolu
	Lights.add(S * lp)
	# --- satıcının yanında sandık (çarpışmalı) + çuval
	_bc(b, S, Vector3(-1.9 * side, 0.3, -1.8), Vector3(0.8, 0.6, 0.6), C_WOOD)
	_bx(b, S, Vector3(-1.9 * side, 0.61, -1.8), Vector3(0.84, 0.04, 0.64), C_WOOD_D)
	_sph_c(b, S, Vector3(1.9 * side, 0.35, -1.8), Vector3(0.7, 0.7, 0.6), Color(0.78, 0.7, 0.52), 8)
	_pr(b, S, "cyl", Vector3(1.9 * side, 0.74, -1.8), Vector3(0.16, 0.14, 0.16), Color(0.7, 0.62, 0.45), 6)
	# --- satış (2026-12-05): meyveci Ringo-ame, balıkçı Yaki-zakana, dangocu Hanami Dango satar; [F] ile alınıp ayakta yenir
	if kind < 3:
		var food: String = ["ringo_ame", "yakizakana", "hanami_dango"][kind]
		if kind == 0:   # meyvecinin köşesinde saman demetine dikili şekerli elmalar
			STALLS._jar_upright(b, S, Vector3(2.05 * side, 1.02, 0.35), food, rng)
		var inf: Array = STALLS.SF.info(food)
		var wp := S * Vector3(0, 0, 2.1)
		b.interact(Vector3(wp.x - b.origin.x, wp.y - b.origin.y - b.yoff, -(wp.z - b.origin.z)), 2.4, "street_food", "[F] %s (%d Ryō)" % [inf[0], int(inf[2])], {"food": food, "vid": "konoha", "c": S.origin})
	# --- mallar (tabla üstü y 1.0)
	match kind:
		0:
			_goods_fruit(b, S, rng)
		1:
			_goods_fish(b, S, rng)
		2:
			_goods_dango(b, S)
		3:
			_goods_pottery(b, S, rng)


## Kâğıt fener (chōchin): yumurta gövde, ince kaburga bantları, üst / alt siyah halka
static func _chochin(b: Builder, F: Transform3D, c: Vector3, h: float, col: Color) -> void:
	var d := h * 0.74
	_pr(b, F, "sphere", c, Vector3(d, h, d), col, 10)
	_pr(b, F, "cyl", c + Vector3(0, h * 0.5, 0), Vector3(d * 0.52, h * 0.1, d * 0.52), C_BLACK, 8)
	_pr(b, F, "cyl", c - Vector3(0, h * 0.5, 0), Vector3(d * 0.52, h * 0.1, d * 0.52), C_BLACK, 8)


static func _goods_fruit(b: Builder, S: Transform3D, rng: RandomNumberGenerator) -> void:
	# sığ hasır sepetler (kenar halkası) içinde meyve / sebze yığınları; arkada eğik tahtada küçük kutular
	var fcs := [Color(0.92, 0.45, 0.15), Color(0.85, 0.15, 0.15), Color(0.55, 0.75, 0.25), Color(0.95, 0.82, 0.3)]
	for k in 4:
		var gx := -1.8 + k * 1.2
		_pr(b, S, "cyl", Vector3(gx, 1.06, 0.15), Vector3(0.95, 0.12, 0.95), Color(0.72, 0.58, 0.36), 12)
		_pr(b, S, "torus", Vector3(gx, 1.12, 0.15), Vector3(0.98, 0.1, 0.98), Color(0.6, 0.46, 0.28), 12)
		var fc: Color = fcs[k]
		for q in 7:
			var a := q * 0.9 + rng.randf() * 0.4
			var rr := 0.0 if q == 0 else 0.26
			var fy := 1.21 + (0.13 if q == 0 else 0.0)
			if k == 2:   # salatalık / pırasa: uzun
				_pr(b, S, "sphere", Vector3(gx + cos(a) * rr, fy, 0.15 + sin(a) * rr), Vector3(0.09, 0.09, 0.4), fc.darkened(rng.randf() * 0.15), 6, Vector3(0, q * 40.0, 0))
			else:
				_pr(b, S, "sphere", Vector3(gx + cos(a) * rr, fy, 0.15 + sin(a) * rr), Vector3(0.2, 0.18, 0.2), fc.darkened(rng.randf() * 0.15), 6)
	# arkada basamaklı tahta + küçük tahta kutular
	_bx(b, S, Vector3(0, 1.18, -0.55), Vector3(4.6, 0.36, 0.3), C_WOOD.darkened(0.1))
	for k in 5:
		_bx(b, S, Vector3(-1.9 + k * 0.95, 1.45, -0.55), Vector3(0.5, 0.18, 0.26), C_WOOD.lightened(0.1))
		_pr(b, S, "sphere", Vector3(-1.9 + k * 0.95, 1.58, -0.55), Vector3(0.36, 0.12, 0.2), fcs[(k + 1) % 4], 6)


static func _goods_fish(b: Builder, S: Transform3D, rng: RandomNumberGenerator) -> void:
	# buz tablası (açık mavi) + sıra sıra balık (gövde + kuyruk yüzgeci + göz) ; arkada asılı kurutulmuş balık
	_bx(b, S, Vector3(0, 1.04, 0.05), Vector3(4.2, 0.08, 1.15), Color(0.82, 0.9, 0.95))
	_bx(b, S, Vector3(0, 1.06, 0.05), Vector3(4.3, 0.1, 0.05), C_WOOD)
	for k in 7:
		var gx := -1.8 + k * 0.6
		var fcol := Color(0.55, 0.6, 0.68).lerp(Color(0.8, 0.45, 0.35), float(k % 3) * 0.3)
		for q in 2:
			var fp := Vector3(gx, 1.13, -0.22 + q * 0.5)
			_pr(b, S, "sphere", fp, Vector3(0.18, 0.1, 0.44), fcol, 6)
			for sk in [-1.0, 1.0]:   # yuvarlak kuyruk yüzgeci (iki lob)
				_pr(b, S, "sphere", fp + Vector3(sk * 0.05, 0, 0.27), Vector3(0.1, 0.035, 0.13), fcol.darkened(0.2), 6, Vector3(0, sk * 25.0, 0))
			_pr(b, S, "sphere", fp + Vector3(0.0, 0.03, -0.15), Vector3(0.05, 0.05, 0.05), C_BLACK, 4)
	# kurutulmuş balık ipi (arka kirişte)
	_bx(b, S, Vector3(0, 2.45, -1.9), Vector3(4.4, 0.02, 0.02), C_BLACK)
	for k in 6:
		var hx := -1.9 + k * 0.76
		_bx(b, S, Vector3(hx, 2.36, -1.9), Vector3(0.01, 0.16, 0.01), C_BLACK)
		_pr(b, S, "sphere", Vector3(hx, 2.08, -1.9), Vector3(0.12, 0.42, 0.05), Color(0.66, 0.5, 0.32), 6)


static func _goods_dango(b: Builder, S: Transform3D) -> void:
	# lake tepsiler üstünde üç renkli (pembe-beyaz-yeşil) dango şişleri; yanında sıcak demlik ve kâğıt kutular
	var dc := [Color(1.0, 0.7, 0.75), Color(0.97, 0.95, 0.9), Color(0.55, 0.8, 0.45)]
	for k in 3:
		var gx := -1.6 + k * 1.3
		_bx(b, S, Vector3(gx, 1.03, 0.1), Vector3(1.1, 0.05, 0.85), Color(0.35, 0.12, 0.1))
		_bx(b, S, Vector3(gx, 1.05, 0.1), Vector3(1.14, 0.04, 0.89), C_BLACK)
		for q in 4:
			var dz := 0.1 - 0.27 + q * 0.18
			_bx(b, S, Vector3(gx, 1.1, dz), Vector3(0.78, 0.018, 0.018), Color(0.85, 0.75, 0.5))   # şiş
			for t in 3:
				_pr(b, S, "sphere", Vector3(gx - 0.2 + t * 0.17, 1.12, dz), Vector3(0.14, 0.13, 0.14), dc[t], 6)
	# demlik (göbek + kapak + emzik) ve iki kâğıt kutu
	_pr(b, S, "sphere", Vector3(1.85, 1.15, -0.3), Vector3(0.34, 0.28, 0.34), Color(0.25, 0.27, 0.24), 10)
	_pr(b, S, "sphere", Vector3(1.85, 1.31, -0.3), Vector3(0.08, 0.06, 0.08), Color(0.2, 0.2, 0.2), 6)
	_pr(b, S, "cyl", Vector3(2.03, 1.18, -0.3), Vector3(0.06, 0.16, 0.06), Color(0.25, 0.27, 0.24), 6, Vector3(0, 0, -60))
	for q in 2:
		_bx(b, S, Vector3(1.85 + q * 0.1, 1.08 + q * 0.16, 0.25), Vector3(0.5, 0.16, 0.36), Color(0.96, 0.93, 0.85) if q == 0 else Color(0.85, 0.3, 0.3))


## Çömlekçi (eski tezgâhın karakteri: sırlı vazo, ağızlı küp, üst üste kâseler, demlik, sake şişeleri; ön çubukta tilki maskeleri)
## + arka rafta daruma bebekleri ve yuvarlak kanatlı fırıldaklar. x eskisi gibi dünya doğusuna göre (side ile aynalanır).
static func _goods_pottery(b: Builder, S: Transform3D, rng: RandomNumberGenerator) -> void:
	var sd := 1.0 if S.basis.z.z > 0.0 else -1.0
	var glaze := [Color(0.25, 0.36, 0.48), Color(0.58, 0.33, 0.22), Color(0.82, 0.78, 0.66), Color(0.3, 0.42, 0.3)]
	var clay := Color(0.55, 0.4, 0.28)
	var t0 := 1.02   # tabla üstü
	# 1 vazo: ayak halkası + göbek + omuz bandı + boyun + ağız halkası
	var vx := -1.8 * sd
	_pr(b, S, "cyl", Vector3(vx, t0 + 0.02, 0), Vector3(0.2, 0.04, 0.2), clay, 10)
	_pr(b, S, "sphere", Vector3(vx, 1.22, 0), Vector3(0.36, 0.42, 0.36), glaze[0], 12)
	_pr(b, S, "torus", Vector3(vx, 1.34, 0), Vector3(0.3, 0.3, 0.3), glaze[0].lightened(0.35), 12)
	_pr(b, S, "cyl", Vector3(vx, 1.5, 0), Vector3(0.13, 0.18, 0.13), glaze[0].darkened(0.1), 10)
	_pr(b, S, "torus", Vector3(vx, 1.6, 0), Vector3(0.2, 0.5, 0.2), glaze[0].lightened(0.15), 10)
	# 2 küp: geniş göbek, kısa boyun, ip bağı, kapak + düğme
	var kx := -0.85 * sd
	_pr(b, S, "sphere", Vector3(kx, 1.2, 0.05), Vector3(0.5, 0.38, 0.5), glaze[1], 12)
	_pr(b, S, "cyl", Vector3(kx, 1.4, 0.05), Vector3(0.26, 0.08, 0.26), glaze[1].darkened(0.15), 12)
	_pr(b, S, "torus", Vector3(kx, 1.4, 0.05), Vector3(0.29, 0.6, 0.29), Color(0.85, 0.78, 0.6), 12)
	_pr(b, S, "sphere", Vector3(kx, 1.45, 0.05), Vector3(0.3, 0.08, 0.3), Color(0.4, 0.28, 0.18), 10)
	_pr(b, S, "sphere", Vector3(kx, 1.5, 0.05), Vector3(0.07, 0.06, 0.07), Color(0.3, 0.2, 0.12), 6)
	# 3 üst üste kâseler: ters yarım küre gövde + açık renk ağız halkası
	var bx3 := 0.1 * sd
	for q in 4:
		var bw := 0.44 - q * 0.02
		var by := t0 + 0.1 + q * 0.07
		_pr(b, S, "hemi", Vector3(bx3, by, 0), Vector3(bw, 0.2, bw), glaze[2] if q % 2 == 0 else glaze[3], 12, Vector3(180, 0, 0))
		_pr(b, S, "torus", Vector3(bx3, by, 0), Vector3(bw + 0.01, 0.25, bw + 0.01), glaze[2].lightened(0.3), 12)
	# 4 demlik: göbek + kapak + düğme + yuvarlak uçlu emzik + üstten bambu kulp (dobin)
	var tx := 1.0 * sd
	_pr(b, S, "sphere", Vector3(tx, 1.16, 0), Vector3(0.32, 0.26, 0.32), glaze[3], 12)
	_pr(b, S, "sphere", Vector3(tx, 1.28, 0), Vector3(0.16, 0.05, 0.16), glaze[3].darkened(0.12), 8)
	_pr(b, S, "sphere", Vector3(tx, 1.31, 0), Vector3(0.06, 0.05, 0.06), glaze[3].darkened(0.25), 6)
	_pr(b, S, "cyl", Vector3(tx + 0.2 * sd, 1.19, 0), Vector3(0.06, 0.17, 0.06), glaze[3], 6, Vector3(0, 0, -55.0 * sd))
	_pr(b, S, "sphere", Vector3(tx + 0.27 * sd, 1.24, 0), Vector3(0.065, 0.05, 0.065), glaze[3], 6)
	_pr(b, S, "torus", Vector3(tx, 1.3, 0), Vector3(0.28, 0.5, 0.28), Color(0.62, 0.5, 0.3), 12, Vector3(90, 0, 0))
	# 5 sake şişeleri (tokkuri): göbek + ince boyun + ağız
	for q in 3:
		var sp := Vector3((1.65 + q * 0.18) * sd, 0, -0.2 + q * 0.2)
		_pr(b, S, "sphere", sp + Vector3(0, 1.11, 0), Vector3(0.15, 0.19, 0.15), Color(0.92, 0.9, 0.84), 10)
		_pr(b, S, "cyl", sp + Vector3(0, 1.25, 0), Vector3(0.05, 0.1, 0.05), Color(0.92, 0.9, 0.84), 8)
		_pr(b, S, "torus", sp + Vector3(0, 1.3, 0), Vector3(0.07, 0.4, 0.07), Color(0.2, 0.3, 0.5), 8)
	# --- ön çubukta tilki maskeleri (müşteriye bakar); kulaklar yuvarlak uçlu
	var my := 1.85
	var mz := 1.0
	_bx(b, S, Vector3(0, my + 0.22, mz), Vector3(4.6, 0.05, 0.05), C_WOOD_D)
	var fcs := [Color(0.96, 0.95, 0.9), Color(0.96, 0.95, 0.9), Color(0.9, 0.3, 0.22), Color(0.95, 0.82, 0.35)]
	for k in 4:
		var mx := (-1.65 + k * 1.1) * sd
		var fc: Color = fcs[k]
		var accent := Color(0.82, 0.12, 0.1) if k != 2 else Color(0.98, 0.95, 0.88)
		_bx(b, S, Vector3(mx, my + 0.12, mz), Vector3(0.015, 0.2, 0.015), C_POST)   # ip
		_pr(b, S, "sphere", Vector3(mx, my - 0.12, mz), Vector3(0.26, 0.32, 0.12), fc, 10)   # yüz
		_pr(b, S, "sphere", Vector3(mx, my - 0.21, mz + 0.06), Vector3(0.1, 0.11, 0.13), fc, 6)   # burun
		for sx in [-1.0, 1.0]:
			_pr(b, S, "sphere", Vector3(mx + sx * 0.085, my + 0.06, mz), Vector3(0.08, 0.15, 0.05), fc, 6, Vector3(0, 0, -sx * 18.0))   # kulak
			_pr(b, S, "sphere", Vector3(mx + sx * 0.085, my + 0.06, mz + 0.022), Vector3(0.04, 0.09, 0.01), accent, 6, Vector3(0, 0, -sx * 18.0))   # kulak içi
			_bx(b, S, Vector3(mx + sx * 0.06, my - 0.08, mz + 0.065), Vector3(0.07, 0.016, 0.01), C_BLACK, Basis(Vector3.BACK, sx * 0.3))   # göz
			_bx(b, S, Vector3(mx + sx * 0.085, my - 0.17, mz + 0.06), Vector3(0.012, 0.08, 0.01), accent)   # yanak çizgisi
		_bx(b, S, Vector3(mx, my - 0.01, mz + 0.065), Vector3(0.03, 0.06, 0.01), accent)
	# --- arka raf (pottery'nin arkasında, basamak) : daruma bebekleri + fırıldak çömleği
	_bx(b, S, Vector3(0, 1.18, -0.55), Vector3(4.6, 0.32, 0.3), C_WOOD.darkened(0.1))
	var shelf := 1.34
	for k in 3:
		var dx := (-1.4 + k * 0.6) * sd
		var ds := 0.36 - k * 0.05
		var dc := Vector3(dx, shelf + ds * 0.5, -0.55)
		_pr(b, S, "sphere", dc, Vector3(ds, ds * 1.05, ds), Color(0.82, 0.14, 0.12), 10)   # kırmızı gövde
		var fz := ds * 0.4   # beyaz yüz gövdeden dışarı taşar (önden seçilsin)
		_pr(b, S, "sphere", dc + Vector3(0, ds * 0.1, fz), Vector3(ds * 0.62, ds * 0.5, ds * 0.3), C_CREAM, 10)
		for ex in [-1.0, 1.0]:
			_pr(b, S, "sphere", dc + Vector3(ex * ds * 0.14, ds * 0.12, fz + ds * 0.14), Vector3(ds * 0.11, ds * 0.11, ds * 0.04), C_BLACK, 6)   # göz
			_bx(b, S, dc + Vector3(ex * ds * 0.15, ds * 0.27, fz + ds * 0.12), Vector3(ds * 0.2, 0.02, 0.012), C_BLACK, Basis(Vector3.BACK, ex * 0.25))   # kaş
		_bx(b, S, dc + Vector3(0, -ds * 0.06, fz + ds * 0.14), Vector3(ds * 0.16, 0.018, 0.012), C_BLACK)   # ağız / bıyık
		_pr(b, S, "torus", dc + Vector3(0, -ds * 0.2, 0), Vector3(ds * 1.0, 0.4, ds * 1.0), Color(0.95, 0.78, 0.3), 10)   # altın kuşak
	# fırıldaklar (kazaguruma): sırlı çömlekte bambu çubuklar, her birinde 4 yuvarlak yaprak + göbek düğmesi
	var px := 1.7 * sd
	_pr(b, S, "sphere", Vector3(px, shelf + 0.12, -0.55), Vector3(0.3, 0.26, 0.3), glaze[0], 10)
	_pr(b, S, "torus", Vector3(px, shelf + 0.24, -0.55), Vector3(0.2, 0.5, 0.2), glaze[0].lightened(0.2), 10)
	var bl := [Color(0.9, 0.25, 0.3), Color(0.25, 0.55, 0.85), Color(0.95, 0.8, 0.25), Color(0.4, 0.75, 0.4)]
	for k in 5:
		var a := k * 1.26 + rng.randf() * 0.3
		var pp := Vector3(px + cos(a) * 0.08, shelf + 0.62 + (k % 2) * 0.14, -0.55 + sin(a) * 0.06)
		_bx(b, S, Vector3(pp.x, (shelf + 0.2 + pp.y) * 0.5, pp.z), Vector3(0.018, pp.y - shelf - 0.2, 0.018), Color(0.75, 0.68, 0.45))
		var r0 := rng.randf() * 90.0
		for q in 4:
			var ang := deg_to_rad(r0 + q * 90.0)
			var off := Vector3(cos(ang), sin(ang), 0) * 0.065
			_pr(b, S, "sphere", pp + off + Vector3(0, 0, 0.03), Vector3(0.13, 0.08, 0.012), bl[(k + q) % 4], 8, Vector3(0, 0, r0 + q * 90.0 + 20.0))
		_pr(b, S, "sphere", pp + Vector3(0, 0, 0.04), Vector3(0.035, 0.035, 0.03), Color(0.95, 0.92, 0.8), 6)


# ---------------------------------------------------------------- fener ipi

## Cadde üstüne gerili fener ipi: iki ahşap direk (taş ayaklı, çarpışmalı), sarkık ip, sık aralıklı küçük chōchin'ler.
## (ax, an) -> (bx, bn) köy YEREL. Fener gövdeleri tek MeshInstance (CityDecor parlak malzemesi: gece yanar, hafif sallanır).
static func lantern_string(b: Builder, decor: Node3D, ax: float, an: float, bx: float, bn: float, cols: Array) -> void:
	var hp := 5.4
	var hy := 5.0
	var sag := 0.55
	var ga := _gy(b, ax, an)
	var gb := _gy(b, bx, bn)
	var tops := []
	for e in [[ax, an, ga], [bx, bn, gb]]:
		var P := Transform3D(Basis(), b.w(Vector3(e[0], e[2], e[1])) - Vector3(0, b.yoff, 0))
		_bc(b, P, Vector3(0, 0.2, 0), Vector3(0.42, 0.4, 0.42), C_STONE)   # taş ayak
		_cyl_c(b, P, Vector3(0, 0.4 + (hp - 0.4) * 0.5, 0), 0.17, hp - 0.4, C_POST, 8)
		_pr(b, P, "sphere", Vector3(0, hp + 0.02, 0), Vector3(0.21, 0.14, 0.21), C_POST.darkened(0.2), 8)   # tepe başlığı (yuvarlak)
		_bx(b, P, Vector3(0, hy + 0.05, 0), Vector3(0.22, 0.06, 0.22), C_BLACK)   # ip bileziği
		tops.append(P * Vector3(0, hy, 0))
	var pa: Vector3 = tops[0]
	var pb: Vector3 = tops[1]
	# ip: sarkık eğri (ince tüp)
	var rp := []
	var rr := []
	for i in 13:
		var t := i / 12.0
		rp.append(pa.lerp(pb, t) + Vector3.DOWN * sin(t * PI) * sag)
		rr.append(0.018)
	LazyFx.g("Loft").tube(b._mb(pa, 1.0), rp, rr, Color(0.22, 0.17, 0.12), 4, 1, false, false)
	# fenerler: gövde parlak (alfa 1), kapak / askı parlamaz (alfa 0)
	var span := pa.distance_to(pb)
	var count := maxi(3, int(span / 1.45))
	var l := MB.new()
	for i in count:
		var t := (float(i) + 0.5) / count
		var q := pa.lerp(pb, t) + Vector3.DOWN * sin(t * PI) * sag - pa
		var col: Color = cols[i % cols.size()]
		l.add("box", q + Vector3(0, -0.05, 0), Vector3(0.012, 0.1, 0.012), Color(0.15, 0.12, 0.1, 0.0))
		l.add("cyl", q + Vector3(0, -0.12, 0), Vector3(0.17, 0.045, 0.17), Color(0.08, 0.07, 0.06, 0.0), Vector3.ZERO, 8)
		l.add("sphere", q + Vector3(0, -0.34, 0), Vector3(0.32, 0.44, 0.32), Color(col.r, col.g, col.b, 1.0), Vector3.ZERO, 10)
		l.add("cyl", q + Vector3(0, -0.565, 0), Vector3(0.17, 0.045, 0.17), Color(0.08, 0.07, 0.06, 0.0), Vector3.ZERO, 8)
		l.add("box", q + Vector3(0, -0.64, 0), Vector3(0.01, 0.1, 0.01), Color(0.85, 0.2, 0.15, 0.0))   # alt püskül
	var mat: ShaderMaterial = CityDecor._mat(0.06, 1.0, true)
	CityDecor.glow_mats.append(mat)
	var lm := MeshInstance3D.new()
	lm.mesh = l.build(null)
	lm.material_override = mat
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lm.visibility_range_end = 500.0
	decor.add_child(lm)
	lm.global_position = pa


# ---------------------------------------------------------------- ESKİ (yalnız karşılaştırma)

static func _old_stall(b: Builder, decor: Node3D, x: float, n: float, side: float, cloth: Color, kind: int, rng: RandomNumberGenerator) -> void:
	b.yoff = 0.0   # (önizleme kopyası: eski köy kodu, karşılaştırma için)
	var wood = Color(0.5, 0.35, 0.22)
	var wood_d = Color(0.34, 0.23, 0.15)
	var cream = Color(0.97, 0.94, 0.86)
	var fn = n - side * 0.7   # tezgâhın müşteri kenarı
	# tezgâh: tabla + ön önlük (kumaş, beyaz şerit) + bacaklar
	b.box(Vector3(x, 0.95, n), Vector3(5.0, 0.1, 1.5), wood, 0)
	b.box(Vector3(x, 0.47, n), Vector3(4.8, 0.86, 1.3), wood_d, 0)   # gövde (çarpışma)
	b.box(Vector3(x, 0.55, fn - side * 0.04), Vector3(4.9, 0.7, 0.04), cloth, 0, false)
	b.box(Vector3(x, 0.84, fn - side * 0.06), Vector3(4.9, 0.08, 0.04), cream, 0, false)
	# dört direk + üst çerçeve
	for px in [-2.6, 2.6]:
		for pn in [-0.95, 2.3]:
			b.box(Vector3(x + px, 1.35, n + side * pn), Vector3(0.14, 2.7, 0.14), wood_d, 0, pn > 0.0)
	for pn in [-0.95, 2.3]:
		b.box(Vector3(x, 2.68, n + side * pn), Vector3(5.4, 0.12, 0.12), wood_d, 0, false)
	# beşik bez çatı (sırt x boyunca) + mahya
	var rc = n + side * 0.67
	b.roof(Vector3(x, 2.74, rc), Vector3(4.0, 0.9, 6.2), cloth, 90.0)
	b.box(Vector3(x, 3.66, rc), Vector3(6.3, 0.1, 0.16), cloth.darkened(0.3), 0, false)
	# ön saçak: sarkan noren şeritleri (beyaz uçlu)
	for k in 5:
		var nx = x - 2.4 + k * 1.2
		b.box(Vector3(nx, 2.38, n - side * 1.32), Vector3(1.1, 0.55, 0.03), cloth.lightened(0.08), 0, false)
		b.box(Vector3(nx, 2.12, n - side * 1.32), Vector3(1.1, 0.06, 0.035), cream, 0, false)
	# köşe feneri
	var lp = Vector3(x + 2.75, 2.25, n - side * 1.1)
	b.cyl(lp + Vector3(0, 0.33, 0), 0.04, 0.18, wood_d, false, 6)
	b.sphere(lp, Vector3(0.45, 0.6, 0.45), Color(0.95, 0.3, 0.22) if kind % 2 == 0 else cream, 10)
	Lights.add(b.w(lp))
	# mallar (tabla üstü, y 1.0)
	match kind:
		0:   # sığ hasır sepetlerde meyve / sebze yığınları
			for k in 4:
				var gx = x - 1.8 + k * 1.2
				b.cyl(Vector3(gx, 1.06, n), 0.95, 0.12, Color(0.72, 0.58, 0.36), false, 12)
				var fc = [Color(0.92, 0.45, 0.15), Color(0.85, 0.15, 0.15), Color(0.55, 0.75, 0.25), Color(0.95, 0.82, 0.3)][k]
				for q in 7:
					var a = q * 0.9 + rng.randf() * 0.4
					var rr = 0.0 if q == 0 else 0.26
					b.sphere(Vector3(gx + cos(a) * rr, 1.2 + (0.12 if q == 0 else 0.0), n + sin(a) * rr), Vector3(0.2, 0.18, 0.2), fc.darkened(rng.randf() * 0.15), 6)
		1:   # balık: buz tablası üstünde sıra sıra balık
			b.box(Vector3(x, 1.04, n), Vector3(4.2, 0.08, 1.1), Color(0.82, 0.9, 0.95), 0, false)
			for k in 7:
				var gx = x - 1.8 + k * 0.6
				for q in 2:
					var fp = Vector3(gx, 1.13, n - 0.25 + q * 0.5)
					b.sphere(fp, Vector3(0.18, 0.1, 0.42), Color(0.55, 0.6, 0.68).lerp(Color(0.8, 0.45, 0.35), float(k % 3) * 0.3), 6)
					b.box(fp + Vector3(0, 0, 0.24), Vector3(0.14, 0.06, 0.1), Color(0.45, 0.5, 0.58), 0, false)
		2:   # dango şişleri ve tatlı tepsileri
			for k in 3:
				var gx = x - 1.6 + k * 1.6
				b.box(Vector3(gx, 1.03, n), Vector3(1.3, 0.05, 0.9), Color(0.25, 0.15, 0.1), 0, false)
				for q in 5:
					var dz = n - 0.32 + q * 0.16
					for t in 3:
						b.sphere(Vector3(gx - 0.2 + t * 0.2, 1.1, dz), Vector3(0.15, 0.15, 0.15), [Color(1.0, 0.7, 0.75), Color(0.97, 0.95, 0.9), Color(0.55, 0.8, 0.45)][t], 6)
		3:   # çömlekçi: göbekli vazo, ağızlı küp, üst üste kâseler, demlik (sırlı) + ön çubukta asılı tilki maskeleri
			# (2026-11-25, kullanıcı: "sattıkları şeyler hala silindir ve şekilsiz")
			var glaze = [Color(0.25, 0.36, 0.48), Color(0.58, 0.33, 0.22), Color(0.82, 0.78, 0.66), Color(0.3, 0.42, 0.3)]
			# 1 vazo: göbek + boyun + ağız halkası
			var vx = x - 1.8
			b.sphere(Vector3(vx, 1.22, n), Vector3(0.36, 0.42, 0.36), glaze[0], 12)
			b.cyl(Vector3(vx, 1.5, n), 0.13, 0.18, glaze[0].darkened(0.1), false, 10)
			b.cyl(Vector3(vx, 1.6, n), 0.19, 0.04, glaze[0].lightened(0.15), false, 10)
			# 2 küp: geniş göbek, kısa boyun, kapak
			var kx = x - 0.85
			b.sphere(Vector3(kx, 1.2, n + 0.05), Vector3(0.5, 0.38, 0.5), glaze[1], 12)
			b.cyl(Vector3(kx, 1.4, n + 0.05), 0.26, 0.08, glaze[1].darkened(0.15), false, 12)
			b.sphere(Vector3(kx, 1.45, n + 0.05), Vector3(0.28, 0.08, 0.28), Color(0.4, 0.28, 0.18), 10)
			# 3 üst üste kâseler (yassı, kenarı açık renk)
			var bx3 = x + 0.1
			for q in 4:
				b.sphere(Vector3(bx3, 1.05 + q * 0.07, n), Vector3(0.44 - q * 0.02, 0.1, 0.44 - q * 0.02), glaze[2] if q % 2 == 0 else glaze[3], 12)
			# 4 demlik: göbek + kapak düğmesi + emzik + kulp
			var tx = x + 1.0
			b.sphere(Vector3(tx, 1.16, n), Vector3(0.32, 0.26, 0.32), glaze[3], 12)
			b.sphere(Vector3(tx, 1.31, n), Vector3(0.06, 0.05, 0.06), glaze[3].darkened(0.2), 8)
			b.cone(Vector3(tx + 0.2, 1.18, n), 0.07, 0.18, glaze[3], 8)
			b.cyl(Vector3(tx - 0.16, 1.2, n), 0.03, 0.18, Color(0.3, 0.22, 0.14), false, 6)
			# 5 küçük sake şişeleri
			for q in 3:
				var sbx = x + 1.65 + q * 0.18
				b.sphere(Vector3(sbx, 1.1, n - 0.2 + q * 0.2), Vector3(0.14, 0.18, 0.14), Color(0.92, 0.9, 0.84), 8)
				b.cyl(Vector3(sbx, 1.24, n - 0.2 + q * 0.2), 0.05, 0.1, Color(0.92, 0.9, 0.84), false, 8)
			# tilki maskeleri: tezgâhın müşteri kenarı üstünde yatay çubuk, maskeler müşteriye bakar
			var my = 1.85
			var mn = n - side * 1.0
			b.box(Vector3(x, my + 0.22, mn), Vector3(4.6, 0.05, 0.05), wood_d, 0, false)
			var fyaw = 0.0 if side > 0.0 else 180.0
			for k in 4:
				var mx = x - 1.65 + k * 1.1
				var fc = [Color(0.96, 0.95, 0.9), Color(0.96, 0.95, 0.9), Color(0.9, 0.3, 0.22), Color(0.95, 0.82, 0.35)][k]
				var accent = Color(0.82, 0.12, 0.1) if k != 2 else Color(0.98, 0.95, 0.88)
				var fz = -side * 0.05
				b.box(Vector3(mx, my + 0.12, mn), Vector3(0.015, 0.2, 0.015), Color(0.3, 0.22, 0.14), 0, false)   # ip
				b.sphere(Vector3(mx, my - 0.12, mn), Vector3(0.24, 0.3, 0.1), fc, 10)                           # yüz
				b.sphere(Vector3(mx, my - 0.2, mn + fz * 1.4), Vector3(0.1, 0.12, 0.12), fc, 8)                   # burun çıkıntısı
				for sx in [-1.0, 1.0]:
					b.cone(Vector3(mx + sx * 0.09, my + 0.06, mn), 0.08, 0.14, fc, 6)                             # kulak
					b.box(Vector3(mx + sx * 0.06, my - 0.08, mn + fz * 1.2), Vector3(0.07, 0.016, 0.02), Color(0.1, 0.08, 0.08), fyaw + sx * 15.0, false)   # göz yarığı
					b.box(Vector3(mx + sx * 0.08, my - 0.16, mn + fz * 1.2), Vector3(0.012, 0.08, 0.02), accent, fyaw, false)   # yanak çizgisi
				b.box(Vector3(mx, my - 0.01, mn + fz * 1.2), Vector3(0.03, 0.06, 0.02), accent, fyaw, false)   # alın işareti
	# satıcının yanında sandık + çuval
	b.box(Vector3(x - 1.9, 0.3, n + side * 1.8), Vector3(0.8, 0.6, 0.6), wood, 0)
	b.sphere(Vector3(x + 1.9, 0.35, n + side * 1.8), Vector3(0.7, 0.7, 0.6), Color(0.78, 0.7, 0.52), 8)
	b.yoff = 0.0

## ESKİ fener ipi (CityDecor.lantern_string kopyası, zemin = kurulum yüksekliği) — yalnız OLDS=1 karşılaştırması
static func _old_string(b: Builder, decor: Node3D, ax: float, an: float, bx: float, bn: float, cols: Array) -> void:
	var g := b.origin.y
	var a := b.w(Vector3(ax, 0, an))
	var c := b.w(Vector3(bx, 0, bn))
	var pa := Vector3(a.x, g + 6.2, a.z)
	var pb := Vector3(c.x, g + 6.2, c.z)
	var posts := MB.new()
	for p in [pa, pb]:
		posts.add("cyl", Vector3(p.x, p.y - 3.2, p.z), Vector3(0.18, 6.6, 0.18), Color(0.3, 0.2, 0.13), Vector3.ZERO, 6)
	var prev := pa
	for i in 10:
		var t := float(i + 1) / 10.0
		var q := pa.lerp(pb, t) + Vector3.DOWN * sin(t * PI) * 0.9
		var mid := (prev + q) * 0.5
		var d := q - prev
		posts.add("box", mid, Vector3(0.03, 0.03, d.length()), Color(0.2, 0.15, 0.1), Vector3(rad_to_deg(atan2(-d.y, Vector2(d.x, d.z).length())), rad_to_deg(atan2(d.x, d.z)), 0))
		prev = q
	var pm := MeshInstance3D.new()
	pm.mesh = posts.build(Props.toon())
	decor.add_child(pm)
	var l := MB.new()
	for i in 7:
		var t := (float(i) + 0.5) / 7.0
		var q := pa.lerp(pb, t) + Vector3.DOWN * (sin(t * PI) * 0.9 + 0.05) - pa
		var col: Color = cols[i % cols.size()]
		l.add("cyl", q + Vector3(0, -0.15, 0), Vector3(0.36, 0.06, 0.36), Color(0.15, 0.12, 0.1, 0.0), Vector3.ZERO, 10)
		l.add("sphere", q + Vector3(0, -0.45, 0), Vector3(0.42, 0.55, 0.42), Color(col.r, col.g, col.b, 1.0), Vector3.ZERO, 10)
		l.add("cyl", q + Vector3(0, -0.75, 0), Vector3(0.3, 0.06, 0.3), Color(0.15, 0.12, 0.1, 0.0), Vector3.ZERO, 10)
	var lm := MeshInstance3D.new()
	lm.mesh = l.build(null)
	lm.material_override = CityDecor._mat(0.08, 2.2, true)
	decor.add_child(lm)
	lm.global_position = pa



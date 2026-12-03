extends RefCounted
## Naka Tapınağı (Uchiha Bölgesi) — elle 3B model (2026-12-03).
## Kaynak: refs/konoha/Naka_Shrine.png (Narutopedia'daki tek dış görünüş; önden). Ref'ten: taş kaide ve önde iri taş bloklar,
## kırmızı-kahve çatkılı (dikme + yatay kiriş) krem panolu ana salon, gri-yeşil geniş saçaklı irimoya çatı (alt kırma + üst beşik),
## mahyada yuvarlak çivili mahya kutusu + 5 katsuogi kütüğü + uzun ince mahya direği, ön yüzde üçgen chidori-hafu (tepede gegyo
## süsü, içinde Uchiha yelpazeli levha), girişte kıvrık kara-hafu saçağı (ortada dikme), kafesli çift kapı, kapı üstünde zincir +
## çan, önde Uchiha armalı bağış sandığı, iki yanda alçak kanatlar (üstte dikey kafes bandı, altta krem pano, ince kırma çatı),
## taş fenerler, gri taş kılıflı kırmızı torii (çift üst kiriş, uzayan alt kiriş, ortada Uchiha yelpazeli levha).
## Arka / yan cepheler ref'te yok: önle aynı çatkı + kafes + pano diliyle tamamlandı (arka kapı, yan kafes pencereler, alınlık).
## Yerel eksen: u sağ (dn=-1'de doğu), f ön (dn=-1'de güney), y yukarı (zemin 0, kaide üstü 1.0).
##
## BAĞLANTI NOKTALARI (yerel u, f; eski build_konoha.gd Uchiha bölümündeki Naka bloğuyla aynı yerler, dn = -1):
##  - giriş tetikleyicisi "[F] Gir": (0, 13) — basamakların üstü (eski _act(ux, un-13))
##  - dua noktası "[F] Tapınakta dua et": (8, 13) (eski _act(ux+8, un-13))
##  - ana salon u ±9, f ±6; ön kapı (0, 6); arka kapı (0, -6) (eski FacadeKit.back_door(ux, un+6))
##  - kaide u ±29, f -10..12, üstü y 1.0; arka kenarı f=-10 (bahçe basamakları build_konoha._gardens'ta, f -10.3..-11.2)
##  - torii f=19 (dikmeler u ±6.4); taş fenerler (±6.4, 10.6)
##  - bu dosya arka / yan cepheleri de kurar: _naka_back ve _gardens içindeki Naka back_door gereksiz (bahçe basamakları kalabilir)

const WOOD := Color(0.48, 0.25, 0.24)
const WOOD_D := Color(0.36, 0.19, 0.18)
const CREAM := Color(0.86, 0.82, 0.69)
const LAT := Color(0.36, 0.22, 0.2)
const ROOF := Color(0.52, 0.53, 0.45)
const ROOF_U := Color(0.34, 0.33, 0.29)
const ROOF_E := Color(0.42, 0.43, 0.37)
const RIDGE := Color(0.46, 0.43, 0.39)
const STONE := Color(0.66, 0.67, 0.64)
const STONE_D := Color(0.5, 0.51, 0.49)
const SLEEVE := Color(0.8, 0.8, 0.79)
const UCH_RED := Color(0.78, 0.16, 0.14)
const UCH_WHITE := Color(0.95, 0.93, 0.88)
const FLOOR := 1.0


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var s := 1.0 if dn < 0.0 else -1.0
	var bas := Basis.IDENTITY if dn < 0.0 else Basis(Vector3.UP, PI)
	var c := {"b": b, "T": Transform3D(bas, b.w(Vector3(x, 0, n))), "yaw": 0.0 if dn < 0.0 else 180.0, "x": x, "n": n, "s": s}
	_base(c)
	_hall(c)
	_hall_roof(c)
	_porch(c)
	for sx in [-1.0, 1.0]:
		_wing(c, sx)
	_torii(c)
	_lanterns(c)


# ------------------------------------------------------------------ temel yardımcılar (yerel u, y, f)
static func _wp(c: Dictionary, p: Vector3) -> Vector3:
	return (c.T as Transform3D) * p


static func _m(c: Dictionary, p: Vector3, sz: float) -> MB:
	return (c.b as Builder)._mb(_wp(c, p), sz)


static func _mx(v: Vector3) -> float:
	return maxf(v.x, maxf(v.y, v.z))


static func _bev(c: Dictionary, p: Vector3, size: Vector3, bv: float, col: Color, bas := Basis.IDENTITY) -> void:
	_soft(c, p, size, col, bas, bv)


static func _box(c: Dictionary, p: Vector3, size: Vector3, col: Color, bas := Basis.IDENTITY) -> void:
	_soft(c, p, size, col, bas, 0.0)


## Yumuşak kenarlı kutu (BRIEF "yumuşak kenar"): r ≈ en ince kenarın %15'i (en az rmin), 0.02..0.35; kalın kütlede seg 2;
## 25 cm'den ince şeritler (derz, çıta, kafes çubuğu, mertek, yatay kiriş) ve 0.8 m'den küçük süsler düz kutu (50 bin üçgen bütçesi)
static func _soft(c: Dictionary, p: Vector3, size: Vector3, col: Color, bas: Basis, rmin: float) -> void:
	var mn := minf(size.x, minf(size.y, size.z))
	var mb := _m(c, p, _mx(size))
	var xb := (c.T as Transform3D).basis * bas
	if mn < 0.25 or _mx(size) < 0.8:   # ince çıta / küçük süs: düz kutu (üçgen bütçesi)
		mb.add_xf("box", Transform3D(xb * Basis.from_scale(size), _wp(c, p)), col)
		return
	var r := clampf(maxf(rmin, mn * 0.15), 0.02, 0.35)
	mb.add_soft(_wp(c, p), size, r, col, xb, 2 if mn >= 1.5 else 1)


static func _frame(sv: Vector3, up: Vector3) -> Basis:
	var z := sv.normalized()
	var y := (up - z * up.dot(z)).normalized()
	return Basis(y.cross(z), y, z)


static func _beam(c: Dictionary, a: Vector3, e: Vector3, up: Vector3, w: float, h: float, col: Color, bv := 0.0) -> void:
	var L := a.distance_to(e)
	if L < 0.01:
		return
	var bas := _frame(e - a, up)
	if bv > 0.0:
		_bev(c, (a + e) * 0.5, Vector3(w, h, L), bv, col, bas)
	else:
		_box(c, (a + e) * 0.5, Vector3(w, h, L), col, bas)


## Kiriş / saçak tahtası çarpışması (_beam ile aynı kutu, dışbükey)
static func _beam_col(c: Dictionary, a: Vector3, e: Vector3, up: Vector3, w: float, h: float) -> void:
	var L := a.distance_to(e)
	if L < 0.01:
		return
	var bas := _frame(e - a, up)
	var cen := (a + e) * 0.5
	var cp := PackedVector3Array()
	for sx in [-0.5, 0.5]:
		for sy in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				cp.append((c.T as Transform3D).basis * (bas * Vector3(sx * w, sy * h, sz * L)))
	(c.b as Builder)._collide_convex(_wp(c, cen), cp, L * 0.5)


static func _rod(c: Dictionary, a: Vector3, e: Vector3, r: float, col: Color, seg := 8) -> void:
	var d := e - a
	var L := d.length()
	if L < 0.01:
		return
	var y := d / L
	var rf := Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT
	var x := rf.cross(y).normalized()
	var z := x.cross(y)
	var p := (a + e) * 0.5
	_m(c, p, maxf(L, r * 2.0)).add_xf("cyl", Transform3D((c.T as Transform3D).basis * Basis(x * r * 2.0, y * L, z * r * 2.0), _wp(c, p)), col, seg)


static func _rev(c: Dictionary, ctr: Vector3, prof: Array, col: Color, seg := 16, hard := true) -> void:
	var pr: Array = prof
	if hard:
		pr = []
		for i in prof.size():
			pr.append(prof[i])
			if i > 0 and i < prof.size() - 1:
				pr.append(prof[i])
	var mx := 0.0
	for p in prof:
		mx = maxf(mx, maxf(p.x * 2.0, p.y))
	LazyFx.g("Furni").revolve(_m(c, ctr, mx), Transform3D((c.T as Transform3D).basis, _wp(c, ctr)), pr, col, seg)


static func _col(c: Dictionary, p: Vector3, size: Vector3) -> void:
	(c.b as Builder)._collide(_wp(c, p), size, c.yaw)


## Dünya uzayında dışbükey çokgen yüz; body noktasına göre dışa çevrilir
static func _face(mb: MB, pts: Array, body: Vector3, col: Color) -> void:
	var fc := Vector3.ZERO
	for q in pts:
		fc += q
	fc /= float(pts.size())
	var nv := Vector3.ZERO
	for i in range(1, pts.size() - 1):
		nv += (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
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


## Yerel uzayda tek yüzlü çokgen; nrm (yerel) yönüne bakar
static func _poly(c: Dictionary, pts: Array, nrm: Vector3, col: Color, sz := 6.0) -> void:
	var W: Array = []
	var cen := Vector3.ZERO
	for p in pts:
		W.append(_wp(c, p))
		cen += p
	cen /= float(pts.size())
	_face(_m(c, cen, sz), W, _wp(c, cen - nrm), col)


## Çatı levhası: yerel dışbükey düzlemsel çokgen (üst yüz), th kalınlık (aşağı), alt yüz koyu, kenarlar; dikiş sırtları
## (down_hint yönünde, step aralıkla); çarpışma dışbükey.
static func _plane(c: Dictionary, pts: Array, col: Color, down_hint: Vector3, step := 1.0, th := 0.3, solid := true) -> void:
	var nv: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	if nv.y < 0.0:
		nv = -nv
	var cen := Vector3.ZERO
	for p in pts:
		cen += p
	cen /= float(pts.size())
	var mb := _m(c, cen, INF)
	var top: Array = []
	var bot: Array = []
	for p in pts:
		top.append(_wp(c, p))
		bot.append(_wp(c, p - nv * th))
	var wc := _wp(c, cen - nv * th * 0.5)
	_face(mb, top, wc, col)
	_face(mb, bot, wc, ROOF_U)
	for i in pts.size():
		var j := (i + 1) % pts.size()
		_face(mb, [top[i], top[j], bot[j], bot[i]], wc, ROOF_E)
	if solid:
		var cp := PackedVector3Array()
		for p in pts:
			cp.append(_wp(c, p) - wc)
			cp.append(_wp(c, p - nv * 0.6) - wc)
		(c.b as Builder)._collide_convex(wc, cp, 4.0)
	if step <= 0.0:
		return
	var dn := (down_hint - nv * down_hint.dot(nv)).normalized()
	var ac := dn.cross(nv).normalized()
	var amin := INF; var amax := -INF
	for p in pts:
		var a: float = (p - cen).dot(ac)
		amin = minf(amin, a); amax = maxf(amax, a)
	var k := int((amax - amin) / step)
	for i in range(1, k + 1):
		var a := amin + (amax - amin) * i / (k + 1)
		var dmin := INF; var dmax := -INF
		for e in pts.size():
			var p0: Vector3 = pts[e]
			var p1: Vector3 = pts[(e + 1) % pts.size()]
			var a0 := (p0 - cen).dot(ac); var a1 := (p1 - cen).dot(ac)
			if (a0 - a) * (a1 - a) <= 0.0 and absf(a1 - a0) > 0.0001:
				var t := (a - a0) / (a1 - a0)
				var d := (p0.lerp(p1, t) - cen).dot(dn)
				dmin = minf(dmin, d); dmax = maxf(dmax, d)
		if dmax - dmin > 0.3:
			var q0 := cen + ac * a + dn * (dmin + 0.08) + nv * 0.05
			var q1 := cen + ac * a + dn * (dmax - 0.04) + nv * 0.05
			_beam(c, q0, q1, nv, 0.14, 0.1, col.lightened(0.07))


## Saçak dudağı (kıvrık saçak hissi): eave kenarı a-b'den dışa oa/ob kadar daha yatık uzanan şerit + kalın saçak tahtası
## + altında mertek uçları
static func _lip(c: Dictionary, a: Vector3, e: Vector3, oa: Vector3, ob: Vector3, rafters := true) -> void:
	_plane(c, [a, e, e + ob, a + oa], ROOF, (oa + ob) * 0.5, 1.0, 0.28, true)
	_beam(c, a + oa + Vector3.UP * -0.12, e + ob + Vector3.UP * -0.12, Vector3.UP, 0.3, 0.42, ROOF_E, 0.05)
	var cp := PackedVector3Array()   # saçak tahtası katı
	var wc := _wp(c, (a + oa + e + ob) * 0.5)
	for q in [a + oa, e + ob]:
		for o in [Vector3(0.2, 0.1, 0.2), Vector3(-0.2, 0.1, -0.2), Vector3(0.2, -0.36, -0.2), Vector3(-0.2, -0.36, 0.2), Vector3(0.2, 0.1, -0.2), Vector3(-0.2, -0.36, -0.2), Vector3(0.2, -0.36, 0.2), Vector3(-0.2, 0.1, 0.2)]:
			cp.append(_wp(c, q + o) - wc)
	(c.b as Builder)._collide_convex(wc, cp, 4.0)
	if rafters:
		var L := a.distance_to(e)
		var k := int(L / 0.6)
		for i in range(1, k):
			var t := float(i) / k
			var p := a.lerp(e, t)
			var o := oa.lerp(ob, t)
			_beam(c, p - Vector3.UP * 0.32 - o * 0.6, p + o * 0.85 - Vector3.UP * 0.4, Vector3.UP, 0.16, 0.2, WOOD_D)


## Uchiha yelpazesi: üst yarım kırmızı, alt yarım beyaz disk + kısa sap; p merkez, nrm yüz yönü (yerel), r yarıçap
static func _uchiwa(c: Dictionary, p: Vector3, nrm: Vector3, r: float) -> void:
	var x := Vector3.UP.cross(nrm).normalized()
	var top: Array = []
	var low: Array = []
	for k in 13:
		var a := PI * k / 12.0
		top.append(p + nrm * 0.03 + x * cos(a) * r + Vector3.UP * sin(a) * r)
		low.append(p + nrm * 0.03 - x * cos(a) * r - Vector3.UP * sin(a) * r * 0.82)
	_poly(c, top, nrm, UCH_RED, 1.0)
	_poly(c, low, nrm, UCH_WHITE, 1.0)
	_box(c, p + nrm * 0.03 - Vector3.UP * (r * 1.05), Vector3(r * 0.22, r * 0.5, 0.04), UCH_WHITE, Basis(x, Vector3.UP, nrm))


## Kafes (dikey çıtalar) bandı: p0 sol alt, dx cephe boyunca, L, h; arkasında koyu zemin
static func _lattice(c: Dictionary, p0: Vector3, dx: Vector3, nrm: Vector3, L: float, h: float, step := 0.22) -> void:
	var bas := Basis(dx, Vector3.UP, nrm)
	_box(c, p0 + dx * L * 0.5 + Vector3.UP * h * 0.5 + nrm * 0.02, Vector3(L, h, 0.04), Color(0.18, 0.13, 0.12), bas)
	var k := int(L / step)
	for i in range(1, k):
		_box(c, p0 + dx * (L * i / k) + Vector3.UP * h * 0.5 + nrm * 0.08, Vector3(0.07, h, 0.07), LAT, bas)


## Çatkı cephesi: dikmeler (posts: cephe boyunca mesafeler), yatay kirişler (beams: y), arada krem pano yüzeyi
static func _timber(c: Dictionary, p0: Vector3, dx: Vector3, nrm: Vector3, L: float, posts: Array, beams: Array, y0: float, y1: float) -> void:
	var bas := Basis(dx, Vector3.UP, nrm)
	for t in posts:
		_bev(c, p0 + dx * float(t) + Vector3.UP * ((y0 + y1) * 0.5) + nrm * 0.12, Vector3(0.42, y1 - y0, 0.3), 0.05, WOOD, bas)
	for y in beams:
		_bev(c, p0 + dx * L * 0.5 + Vector3.UP * float(y) + nrm * 0.1, Vector3(L + 0.1, 0.26, 0.24), 0.04, WOOD, bas)


# ------------------------------------------------------------------ taş kaide, basamaklar, önde iri taş bloklar
static func _base(c: Dictionary) -> void:
	_bev(c, Vector3(0, 0.5, 1.0), Vector3(58.0, 1.0, 22.0), 0.12, STONE)
	_col(c, Vector3(0, 0.5, 1.0), Vector3(58.0, 1.0, 22.0))
	_bev(c, Vector3(0, 0.08, 1.0), Vector3(58.6, 0.16, 22.6), 0.05, STONE_D)
	# kesme taş derzleri (ön + yanlar + arka)
	for i in 30:
		var u := -29.0 + i * 2.0
		_box(c, Vector3(u, 0.55, 12.01), Vector3(0.05, 0.86, 0.03), STONE.darkened(0.14))
		_box(c, Vector3(u, 0.55, -10.01), Vector3(0.05, 0.86, 0.03), STONE.darkened(0.14))
	for i in 12:
		var f := -10.0 + i * 2.0
		for sx in [-1.0, 1.0]:
			_box(c, Vector3(sx * 29.01, 0.55, f), Vector3(0.03, 0.86, 0.05), STONE.darkened(0.14))
	for sf in [12.02, -10.02]:
		_box(c, Vector3(0, 0.5, sf), Vector3(58.0, 0.05, 0.04), STONE_D)
	# önde iri taş bloklar (ref ön plan: kaide kenarında alçak taş korkuluk), girişte açıklık
	for sx in [-1.0, 1.0]:
		var u := 6.0
		var k := 0
		while u < 28.6:
			var w := 2.2 + float((k * 7) % 3) * 0.35
			w = minf(w, 28.8 - u)
			var h := 0.75 + float((k * 5) % 3) * 0.1
			_bev(c, Vector3(sx * (u + w * 0.5), FLOOR + h * 0.5, 11.45), Vector3(w - 0.06, h, 0.9), 0.1, STONE.darkened(0.03 * (k % 3)))
			_col(c, Vector3(sx * (u + w * 0.5), FLOOR + h * 0.5, 11.45), Vector3(w, h, 0.9))
			u += w
			k += 1
	# basamaklar (giriş tetikleyicisi f=13 üstünde)
	for k in 3:
		var top := FLOOR - (k + 1) * 0.25
		var fz := 12.0 + k * 0.6
		_bev(c, Vector3(0, top * 0.5, fz + 0.3), Vector3(11.0 - k * 0.6, top, 0.62), 0.04, STONE.darkened(0.02 * k))
		_col(c, Vector3(0, top * 0.5, fz + 0.3), Vector3(11.0 - k * 0.6, top, 0.62))
	_bev(c, Vector3(0, FLOOR - 0.12, 12.0), Vector3(11.0, 0.25, 0.1), 0.02, STONE_D)


# ------------------------------------------------------------------ ana salon gövdesi
static func _hall(c: Dictionary) -> void:
	_bev(c, Vector3(0, FLOOR + 3.8, 0), Vector3(18.0, 7.6, 12.0), 0.05, CREAM)
	_col(c, Vector3(0, FLOOR + 3.8, 0), Vector3(18.0, 7.6, 12.0))
	_bev(c, Vector3(0, FLOOR + 0.18, 0), Vector3(18.4, 0.36, 12.4), 0.05, WOOD_D)   # taban kirişi
	var top := FLOOR + 7.6
	# ön cephe (f=6): dikmeler, kirişler; yanlarda kafes üst + pano alt
	var fp := [0.0, 3.4, 6.6, 11.4, 14.6, 18.0]
	_timber(c, Vector3(-9, 0, 6.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 18.0, fp, [FLOOR + 0.5, FLOOR + 3.4, FLOOR + 5.9, top - 0.15], FLOOR, top)
	for sx in [-1.0, 1.0]:
		var u0 := -9.0 if sx < 0.0 else 5.6
		_lattice(c, Vector3(u0 + 0.21, FLOOR + 3.55, 6.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 3.4 - 0.42, 2.22)
	# kafesli çift kapı (kōshi-do) + çerçeve
	var dp := Vector3(0, FLOOR, 6.0)
	_bev(c, dp + Vector3(0, 4.55, 0.16), Vector3(4.6, 0.3, 0.3), 0.04, WOOD)
	for sx in [-1.0, 1.0]:
		_bev(c, dp + Vector3(sx * 2.2, 2.25, 0.16), Vector3(0.3, 4.5, 0.3), 0.04, WOOD)
		_box(c, dp + Vector3(sx * 1.0, 2.2, 0.05), Vector3(2.0, 4.3, 0.06), Color(0.16, 0.11, 0.1))
		_bev(c, dp + Vector3(sx * 1.0, 0.3, 0.12), Vector3(2.0, 0.3, 0.16), 0.03, WOOD_D)
		_bev(c, dp + Vector3(sx * 1.0, 4.25, 0.12), Vector3(2.0, 0.22, 0.16), 0.03, WOOD_D)
		_bev(c, dp + Vector3(sx * 1.95, 2.2, 0.12), Vector3(0.16, 4.1, 0.16), 0.03, WOOD_D)
		for k in 6:
			_box(c, dp + Vector3(sx * (0.18 + k * 0.3), 2.25, 0.14), Vector3(0.06, 3.9, 0.06), LAT)
		for k in 9:
			_box(c, dp + Vector3(sx * 1.0, 0.6 + k * 0.42, 0.15), Vector3(1.9, 0.05, 0.05), LAT)
	_bev(c, dp + Vector3(0, 2.25, 0.14), Vector3(0.2, 4.2, 0.2), 0.03, WOOD_D)
	# kapı üstünde sarkan zincir (yatay salkım) + çan + dikey zincir
	var prev := Vector3(-2.0, FLOOR + 4.25, 6.42)
	for k in range(1, 9):
		var t := k / 8.0
		var p := Vector3(-2.0 + 4.0 * t, FLOOR + 4.25 - sin(t * PI) * 0.35, 6.42)
		_rod(c, prev, p, 0.05, Color(0.35, 0.36, 0.38), 5)
		prev = p
	LazyFx.g("Loft").blob(_m(c, Vector3(0, FLOOR + 3.85, 6.45), 0.6), _wp(c, Vector3(0, FLOOR + 3.85, 6.45)), Vector3.UP, 0.55, [0.05, 0.27, 0.3, 0.2, 0.06], Color(0.76, 0.64, 0.3), 10)
	for k in 7:
		var y := FLOOR + 3.55 - k * 0.42
		_rod(c, Vector3(0, y, 6.45), Vector3(0, y - 0.36, 6.45), 0.045 + 0.02 * (k % 2), Color(0.35, 0.36, 0.38), 5)
	# arka cephe (f=-6): aynı çatkı, kafesli pencereler, orta arka kapı
	_timber(c, Vector3(9, 0, -6.0), Vector3(-1, 0, 0), Vector3(0, 0, -1), 18.0, fp, [FLOOR + 0.5, FLOOR + 3.4, FLOOR + 5.9, top - 0.15], FLOOR, top)
	for u0 in [-9.0, -5.6, 2.4, 5.6]:
		var w := 3.4 if absf(u0) > 8.0 or u0 == 5.6 else 3.2
		_lattice(c, Vector3(-(u0 + 0.21), FLOOR + 3.55, -6.0), Vector3(-1, 0, 0), Vector3(0, 0, -1), w - 0.42, 2.22)
	var bp := Vector3(0, FLOOR, -6.0)
	_bev(c, bp + Vector3(0, 3.15, -0.16), Vector3(2.9, 0.28, 0.3), 0.04, WOOD)
	for sx in [-1.0, 1.0]:
		_bev(c, bp + Vector3(sx * 1.3, 1.55, -0.16), Vector3(0.28, 3.1, 0.3), 0.04, WOOD)
		_bev(c, bp + Vector3(sx * 0.58, 1.5, -0.1), Vector3(1.1, 2.95, 0.1), 0.02, WOOD_D.lightened(0.1))
		for k in 3:
			_box(c, bp + Vector3(sx * 0.58, 0.6 + k * 0.95, -0.17), Vector3(1.0, 0.05, 0.05), LAT)
	_bev(c, bp + Vector3(0, 0.08, -0.85), Vector3(2.8, 0.16, 1.2), 0.03, STONE.lightened(0.05))   # kapı önü basamak taşı
	# arka kapı saçağı: küçük beşik (salonun dilinde), iki dirsek
	for su in [-1.0, 1.0]:
		_plane(c, [Vector3(0, FLOOR + 4.55, -6.0), Vector3(0, FLOOR + 4.55, -7.6), Vector3(su * 2.2, FLOOR + 3.85, -7.6), Vector3(su * 2.2, FLOOR + 3.85, -6.0)],
			ROOF, Vector3(su, -1, 0), 0.6, 0.2)
		_beam(c, bp + Vector3(su * 1.3, 3.0, -0.2), bp + Vector3(su * 1.3, 3.55, -1.3), Vector3.UP, 0.18, 0.22, WOOD, 0.03)
	_rod(c, Vector3(0, FLOOR + 4.62, -6.0), Vector3(0, FLOOR + 4.62, -7.7), 0.12, RIDGE, 6)
	# yan cepheler (u=±9): kanat çatısının üstünde kalan üst bölüm kafes, altı kanatla örtülü
	for sx in [-1.0, 1.0]:
		var nrm := Vector3(sx, 0, 0)
		var dx := Vector3.UP.cross(nrm)
		var p0 := Vector3(sx * 9.0, 0, 6.0 if sx > 0.0 else -6.0)
		_timber(c, p0, dx, nrm, 12.0, [0.0, 4.0, 8.0, 12.0], [FLOOR + 5.9, top - 0.15], FLOOR + 5.0, top)
		for k in 3:
			_lattice(c, p0 + dx * (k * 4.0 + 0.21) + Vector3.UP * (FLOOR + 6.05), dx, nrm, 3.58, 1.25, 0.24)


# ------------------------------------------------------------------ irimoya çatı (alt kırma + üst beşik), mahya, chidori-hafu
static func _hall_roof(c: Dictionary) -> void:
	var ye := FLOOR + 7.8        # saçak hattı
	var yr := 15.2               # mahya
	var eu := 13.5; var ef := 9.5
	var gu := 7.4; var gf := 4.5
	var yi := yr - (yr - ye) * gf / ef   # iç köşe yüksekliği (beşiğin alınlık tabanı)
	for sf in [-1.0, 1.0]:
		# altıgen eğim içbükey (alınlık köşesinde) -> iki dışbükey yamuk (tek parça dışbükey çarpışma köşeyi dolduruyordu)
		_plane(c, [Vector3(-gu - 0.3, yr, 0), Vector3(gu + 0.3, yr, 0), Vector3(gu, yi, sf * gf), Vector3(-gu, yi, sf * gf)], ROOF, Vector3(0, -1, sf), 1.0)
		_plane(c, [Vector3(-gu, yi, sf * gf), Vector3(gu, yi, sf * gf), Vector3(eu, ye, sf * ef), Vector3(-eu, ye, sf * ef)], ROOF, Vector3(0, -1, sf), 1.0)
		_lip(c, Vector3(-eu, ye, sf * ef), Vector3(eu, ye, sf * ef), Vector3(-1.4, -0.3, sf * 1.4), Vector3(1.4, -0.3, sf * 1.4))
	for su in [-1.0, 1.0]:
		_plane(c, [Vector3(su * gu, yi, gf), Vector3(su * gu, yi, -gf), Vector3(su * eu, ye, -ef), Vector3(su * eu, ye, ef)], ROOF, Vector3(su, -1, 0), 1.0)
		_lip(c, Vector3(su * eu, ye, ef), Vector3(su * eu, ye, -ef), Vector3(su * 1.4, -0.3, 1.4), Vector3(su * 1.4, -0.3, -1.4))
		# beşik alınlığı (tsuma): krem üçgen, kafes bandı, kenar tahtaları
		var tri := [Vector3(su * gu, yi, gf), Vector3(su * gu, yr - 0.1, 0), Vector3(su * gu, yi, -gf)]
		_poly(c, tri, Vector3(su, 0, 0), CREAM, 10.0)
		for sf in [-1.0, 1.0]:
			_beam(c, Vector3(su * (gu + 0.35), yr + 0.15, 0), Vector3(su * (gu + 0.35), yi - 0.2, sf * (gf + 0.6)), Vector3(su, 0, 0), 0.5, 0.3, WOOD, 0.05)
		_beam(c, Vector3(su * (gu + 0.05), yi + 0.25, -gf), Vector3(su * (gu + 0.05), yi + 0.25, gf), Vector3.UP, 0.3, 0.26, WOOD, 0.04)
		for k in 7:
			var f := -2.4 + k * 0.8
			var h := (yr - yi) * (1.0 - absf(f) / gf) - 0.6
			if h > 0.3:
				_box(c, Vector3(su * (gu + 0.08), yi + 0.4 + h * 0.5, f), Vector3(0.1, h, 0.1), LAT)
	# mahya kutusu (çivili), katsuogi kütükleri, uzun ince mahya direği
	_bev(c, Vector3(0, yr + 0.45, 0), Vector3(16.4, 1.0, 1.2), 0.08, RIDGE)
	_col(c, Vector3(0, yr + 0.55, 0), Vector3(16.8, 1.3, 1.4))
	_bev(c, Vector3(0, yr + 1.0, 0), Vector3(16.8, 0.18, 1.4), 0.04, RIDGE.darkened(0.15))
	for k in 8:
		for sf in [-1.0, 1.0]:
			var u := -7.0 + k * 2.0
			_rod(c, Vector3(u, yr + 0.45, sf * 0.6), Vector3(u, yr + 0.45, sf * 0.68), 0.12, Color(0.62, 0.6, 0.55), 8)
	for k in 5:
		var u := -6.0 + k * 3.0
		_rod(c, Vector3(u, yr + 1.45, -1.3), Vector3(u, yr + 1.45, 1.3), 0.36, Color(0.68, 0.6, 0.48), 10)
		_rod(c, Vector3(u, yr + 1.45, 1.3), Vector3(u, yr + 1.45, 1.36), 0.3, Color(0.78, 0.72, 0.6), 10)
		_bev(c, Vector3(u, yr + 1.15, 0), Vector3(0.5, 0.3, 0.6), 0.03, RIDGE.darkened(0.15))
	_rod(c, Vector3(-10.6, yr + 1.12, 0), Vector3(10.6, yr + 1.12, 0), 0.11, RIDGE.darkened(0.2), 6)
	# chidori-hafu: ön eğim üstünde üçgen çatı + krem alınlık, kırmızı kenar tahtaları, gegyo süsü, Uchiha levhası
	var fa := 6.9
	var hb := yr - (yr - ye) * fa / ef   # ana eğimin bu f'deki yüksekliği
	var hap := 13.9
	var hw := 4.6
	for su in [-1.0, 1.0]:
		_plane(c, [Vector3(0, hap, 1.6), Vector3(0, hap, fa + 0.7), Vector3(su * (hw + 0.4), hb - 0.25, fa + 0.7), Vector3(su * (hw + 0.4), hb - 0.25, 2.6)],
			ROOF, Vector3(su, -1, 0), 0.9, 0.25)
		_beam(c, Vector3(0, hap + 0.3, fa + 0.78), Vector3(su * (hw + 0.6), hb - 0.45, fa + 0.78), Vector3(0, 0, 1), 0.62, 0.32, WOOD, 0.05)
	_poly(c, [Vector3(-hw, hb, fa), Vector3(0, hap - 0.15, fa), Vector3(hw, hb, fa)], Vector3(0, 0, 1), CREAM, 10.0)
	_beam(c, Vector3(-hw + 0.4, hb + 0.25, fa + 0.1), Vector3(hw - 0.4, hb + 0.25, fa + 0.1), Vector3.UP, 0.28, 0.3, WOOD, 0.04)
	_bev(c, Vector3(0, hb + 1.45, fa + 0.1), Vector3(2.6, 1.7, 0.16), 0.04, WOOD)
	_bev(c, Vector3(0, hb + 1.45, fa + 0.16), Vector3(2.2, 1.35, 0.1), 0.02, CREAM.darkened(0.08))
	_uchiwa(c, Vector3(0, hb + 1.55, fa + 0.22), Vector3(0, 0, 1), 0.48)
	var gp := Vector3(0, hap + 0.45, fa + 0.9)
	var gcol := Color(0.6, 0.62, 0.62)
	_rod(c, gp + Vector3(0, 0.25, -0.1), gp + Vector3(0, 0.25, 0.12), 0.5, gcol, 12)
	_rod(c, gp + Vector3(0, 0.25, 0.1), gp + Vector3(0, 0.25, 0.16), 0.3, gcol.darkened(0.2), 10)
	for su in [-1.0, 1.0]:
		_rod(c, gp + Vector3(su * 0.7, -0.15, -0.1), gp + Vector3(su * 0.7, -0.15, 0.1), 0.36, gcol, 10)
		_rod(c, gp + Vector3(su * 1.2, -0.45, -0.1), gp + Vector3(su * 1.2, -0.45, 0.08), 0.26, gcol, 8)
	_rod(c, gp + Vector3(0, 0.85, -0.1), gp + Vector3(0, 0.85, 0.1), 0.18, gcol.lightened(0.08), 8)


# ------------------------------------------------------------------ giriş: kara-hafu saçağı, dikmeler, bağış sandığı
static func _porch(c: Dictionary) -> void:
	var f0 := 6.0; var f1 := 11.0
	# kara-hafu kesiti (u, y): ortada tümsek, uçlarda yukarı kıvrılan kenar
	var prof := [Vector2(0.0, 9.15), Vector2(0.8, 9.1), Vector2(1.6, 8.92), Vector2(2.4, 8.6), Vector2(3.1, 8.22), Vector2(3.7, 7.95), Vector2(4.2, 7.86), Vector2(4.7, 7.95)]
	for su in [-1.0, 1.0]:
		for i in prof.size() - 1:
			var p0: Vector2 = prof[i]; var p1: Vector2 = prof[i + 1]
			var a := Vector3(su * p0.x, p0.y, f0); var e := Vector3(su * p1.x, p1.y, f0)
			var a2 := Vector3(su * p0.x, p0.y, f1); var e2 := Vector3(su * p1.x, p1.y, f1)
			_plane(c, [a, e, e2, a2], ROOF, Vector3(su, -1, 0), 0.8, 0.25, true)
			# ön kıvrık kenar tahtası (iki kat) + alınlık panosu
			_beam(c, Vector3(su * p0.x, p0.y - 0.05, f1 + 0.12), Vector3(su * p1.x, p1.y - 0.05, f1 + 0.12), Vector3(0, 0, 1), 0.62, 0.3, WOOD, 0.04)
			_beam_col(c, Vector3(su * p0.x, p0.y - 0.05, f1 + 0.12), Vector3(su * p1.x, p1.y - 0.05, f1 + 0.12), Vector3(0, 0, 1), 0.62, 0.3)
			_beam(c, Vector3(su * p0.x, p0.y - 0.55, f1 - 0.05), Vector3(su * p1.x, p1.y - 0.55, f1 - 0.05), Vector3(0, 0, 1), 0.3, 0.22, WOOD_D, 0.03)
			if p0.x < 3.4:
				var x1: float = minf(p1.x, 3.4)
				var y1: float = lerpf(p0.y, p1.y, (x1 - p0.x) / (p1.x - p0.x))
				_poly(c, [Vector3(su * p0.x, 7.0, f1 - 0.2), Vector3(su * x1, 7.0, f1 - 0.2), Vector3(su * x1, y1 - 0.6, f1 - 0.2), Vector3(su * p0.x, p0.y - 0.6, f1 - 0.2)],
					Vector3(0, 0, 1), CREAM, 3.0)
	# dikmeler (taş ayaklı), üst kiriş, ortada kısa dikme
	for su in [-1.0, 1.0]:
		_bev(c, Vector3(su * 3.4, FLOOR + 3.3, f1 - 0.5), Vector3(0.5, 6.6, 0.5), 0.06, WOOD)
		_rev(c, Vector3(su * 3.4, FLOOR, f1 - 0.5), [Vector2(0.5, 0.0), Vector2(0.5, 0.25), Vector2(0.38, 0.4), Vector2(0.01, 0.42)], STONE, 8)
		_col(c, Vector3(su * 3.4, FLOOR + 3.3, f1 - 0.5), Vector3(0.5, 6.6, 0.5))
		_beam(c, Vector3(su * 3.4, FLOOR + 5.6, f1 - 0.5), Vector3(su * 3.4, FLOOR + 5.6, f0), Vector3.UP, 0.3, 0.36, WOOD, 0.04)
	_bev(c, Vector3(0, 7.0, f1 - 0.3), Vector3(7.6, 0.4, 0.4), 0.05, WOOD)
	_bev(c, Vector3(0, FLOOR + 5.6, f1 - 0.5), Vector3(7.2, 0.32, 0.3), 0.04, WOOD)
	_bev(c, Vector3(0, 8.0, f1 - 0.12), Vector3(0.36, 1.7, 0.3), 0.04, WOOD)
	# giriş döşemesi
	_bev(c, Vector3(0, FLOOR + 0.1, (f0 + f1) * 0.5), Vector3(7.6, 0.2, f1 - f0), 0.04, WOOD_D.lightened(0.15))
	# bağış sandığı (saisen-bako): ahşap sandık, eğik çıtalı üst, önde Uchiha armalı taş levha
	var sp := Vector3(0, FLOOR + 0.2, 8.4)
	_bev(c, sp + Vector3(0, 0.55, 0), Vector3(2.8, 1.1, 1.1), 0.05, WOOD_D)
	_col(c, sp + Vector3(0, 0.55, 0), Vector3(2.8, 1.1, 1.1))
	for k in 6:
		_box(c, sp + Vector3(-1.15 + k * 0.46, 1.15, 0), Vector3(0.12, 0.12, 1.0), WOOD, Basis(Vector3(0, 0, 1), deg_to_rad(45.0)))
	_bev(c, sp + Vector3(0, 0.55, 0.58), Vector3(2.4, 0.8, 0.08), 0.02, STONE)
	_uchiwa(c, sp + Vector3(0, 0.6, 0.62), Vector3(0, 0, 1), 0.3)


# ------------------------------------------------------------------ yan kanatlar: üstte dikey kafes bandı, altta krem pano, ince kırma çatı
static func _wing(c: Dictionary, sx: float) -> void:
	var ui := 9.0; var uo := 29.0
	var ff := 3.5; var fb := -5.5
	var wt := FLOOR + 4.2
	var um := sx * (ui + uo) * 0.5
	_bev(c, Vector3(um, FLOOR + 2.1, (ff + fb) * 0.5), Vector3(uo - ui, 4.2, ff - fb), 0.04, CREAM)
	_col(c, Vector3(um, FLOOR + 2.1, (ff + fb) * 0.5), Vector3(uo - ui + 0.4, 4.2, ff - fb + 0.4))   # köşe dikmeleri dahil
	_bev(c, Vector3(um, FLOOR + 0.15, (ff + fb) * 0.5), Vector3(uo - ui + 0.3, 0.3, ff - fb + 0.3), 0.04, WOOD_D)
	var posts := [0.0, 5.0, 10.0, 15.0, 20.0]
	var beams := [FLOOR + 0.5, FLOOR + 1.85, wt - 0.15]
	# ön (f=ff) ve arka (f=fb): kafes üst bant
	for side in [[Vector3(sx * ui if sx > 0.0 else sx * uo, 0, ff), Vector3(1, 0, 0), Vector3(0, 0, 1)],
			[Vector3(sx * uo if sx > 0.0 else sx * ui, 0, fb), Vector3(-1, 0, 0), Vector3(0, 0, -1)]]:
		var p0: Vector3 = side[0]; var dx: Vector3 = side[1]; var nr: Vector3 = side[2]
		_timber(c, p0, dx, nr, 20.0, posts, beams, FLOOR, wt)
		for k in 4:
			_lattice(c, p0 + dx * (k * 5.0 + 0.21) + Vector3.UP * (FLOOR + 2.0), dx, nr, 4.58, 1.9)
	# dış uç (u=±29)
	var nrm := Vector3(sx, 0, 0)
	var dx2 := Vector3.UP.cross(nrm)
	var pe := Vector3(sx * uo, 0, ff if sx > 0.0 else fb)
	_timber(c, pe, dx2, nrm, 9.0, [0.0, 4.5, 9.0], beams, FLOOR, wt)
	for k in 2:
		_lattice(c, pe + dx2 * (k * 4.5 + 0.21) + Vector3.UP * (FLOOR + 2.0), dx2, nrm, 4.08, 1.9)
	# çatı: ön + arka eğim, dış uçta kırma; iç uç salon duvarına dayanır (salon saçağının altından geçer)
	var ye := wt + 0.25
	var yr := FLOOR + 6.4
	var fr := -1.0
	var ru := uo - 4.4
	var eo := uo + 1.4
	var fef := ff + 1.4; var feb := fb - 1.4
	_plane(c, [Vector3(sx * ui, yr, fr), Vector3(sx * ru, yr, fr), Vector3(sx * eo, ye, fef), Vector3(sx * ui, ye, fef)], ROOF, Vector3(0, -1, 1), 1.0)
	_plane(c, [Vector3(sx * ui, yr, fr), Vector3(sx * ru, yr, fr), Vector3(sx * eo, ye, feb), Vector3(sx * ui, ye, feb)], ROOF, Vector3(0, -1, -1), 1.0)
	_plane(c, [Vector3(sx * ru, yr, fr), Vector3(sx * eo, ye, fef), Vector3(sx * eo, ye, feb)], ROOF, Vector3(sx, -1, 0), 1.0)
	_rod(c, Vector3(sx * ui, yr + 0.2, fr), Vector3(sx * ru, yr + 0.2, fr), 0.25, RIDGE, 8)
	for sf in [-1.0, 1.0]:
		var fe := fef if sf > 0.0 else feb
		_rod(c, Vector3(sx * ru, yr + 0.2, fr), Vector3(sx * eo, ye + 0.15, fe), 0.2, RIDGE, 6)
	# saçak tahtaları + mertek uçları (ön, arka, dış uç)
	for pr in [[Vector3(sx * ui, ye, fef), Vector3(sx * eo, ye, fef)], [Vector3(sx * ui, ye, feb), Vector3(sx * eo, ye, feb)], [Vector3(sx * eo, ye, fef), Vector3(sx * eo, ye, feb)]]:
		_beam(c, pr[0] - Vector3.UP * 0.2, pr[1] - Vector3.UP * 0.2, Vector3.UP, 0.26, 0.36, ROOF_E, 0.04)
		_beam_col(c, pr[0] - Vector3.UP * 0.2, pr[1] - Vector3.UP * 0.2, Vector3.UP, 0.26, 0.36)
	var k2 := int((uo - ui) / 0.7)
	for i in range(1, k2 + 1):
		var u := sx * (ui + i * 0.7)
		for sf in [ff, fb]:
			var o := 1.0 if sf > 0.0 else -1.0
			_beam(c, Vector3(u, wt - 0.05, sf), Vector3(u, ye - 0.25, sf + o * 1.25), Vector3.UP, 0.14, 0.18, WOOD_D)


# ------------------------------------------------------------------ torii (f=19): taş kılıflı dikmeler, çift üst kiriş, alt kiriş, levha
static func _torii(c: Dictionary) -> void:
	var tf := 19.0
	var pu := 6.4
	var tw := WOOD.lightened(0.04)
	for su in [-1.0, 1.0]:
		var bp := Vector3(su * pu, 0, tf)
		_rev(c, bp, [Vector2(0.95, 0.0), Vector2(0.95, 0.3), Vector2(0.78, 0.4), Vector2(0.78, 3.4), Vector2(0.84, 3.5), Vector2(0.84, 3.75), Vector2(0.6, 3.8)], SLEEVE, 16)
		# taş kılıf çarpışması: aynı 16'gen köşelerle üç dilim (dip taşması / gövde / üst bilezik)
		for sl in [[0.95, 0.0, 0.3], [0.78, 0.3, 3.4], [0.84, 3.4, 3.8]]:
			var sc := PackedVector3Array()
			var wb := _wp(c, bp + Vector3(0, (sl[1] + sl[2]) * 0.5, 0))
			var hh: float = (sl[2] - sl[1]) * 0.5
			for q in 16:
				var t := TAU * q / 16.0
				for yy in [-hh, hh]:
					sc.append(Vector3(cos(t) * sl[0], yy, sin(t) * sl[0]))
			(c.b as Builder)._collide_convex(wb, sc, 1.0)
		_rev(c, bp + Vector3(0, 3.5, 0), [Vector2(0.86, 0.0), Vector2(0.86, 0.3)], Color(0.55, 0.56, 0.58), 16)
		_rev(c, bp + Vector3(0, 3.7, 0), [Vector2(0.62, 0.0), Vector2(0.56, 9.8)], tw, 16, false)
		(c.b as Builder)._collide_cyl(_wp(c, bp + Vector3(0, 8.6, 0)), 0.58, 9.8)
	# kasagi (uçları hafif kalkık) + shimaki
	var yk := 13.9
	var segs := [[-11.2, 0.45], [-7.0, 0.1], [0.0, 0.0], [7.0, 0.1], [11.2, 0.45]]
	for i in segs.size() - 1:
		var a := Vector3(segs[i][0], yk + segs[i][1], tf)
		var e := Vector3(segs[i + 1][0], yk + segs[i + 1][1], tf)
		_beam(c, a, e, Vector3.UP, 1.5, 0.6, tw, 0.08)
		_beam(c, a - Vector3(0, 0.72, 0), e - Vector3(0, 0.72, 0), Vector3.UP, 1.2, 0.7, tw.darkened(0.08), 0.06)
	_col(c, Vector3(0, yk - 0.2, tf), Vector3(22.0, 1.3, 1.5))
	# nuki (dikmelerden taşan alt kiriş) + gakuzuka + levha
	_bev(c, Vector3(0, 10.6, tf), Vector3(17.0, 0.8, 0.8), 0.06, tw)
	_bev(c, Vector3(0, 12.0, tf), Vector3(0.5, 2.0, 0.6), 0.04, tw)
	_bev(c, Vector3(0, 12.05, tf + 0.1), Vector3(2.7, 2.1, 0.4), 0.06, tw)
	_bev(c, Vector3(0, 12.05, tf + 0.25), Vector3(2.2, 1.65, 0.2), 0.03, Color(0.78, 0.7, 0.52))
	_uchiwa(c, Vector3(0, 12.15, tf + 0.36), Vector3(0, 0, 1), 0.6)
	_uchiwa(c, Vector3(0, 12.15, tf - 0.36), Vector3(0, 0, -1), 0.6)
	_bev(c, Vector3(0, 12.05, tf - 0.25), Vector3(2.2, 1.65, 0.2), 0.03, Color(0.78, 0.7, 0.52))


# ------------------------------------------------------------------ taş fenerler (salon ile torii arası, girişin iki yanı)
static func _lanterns(c: Dictionary) -> void:
	var Fu = LazyFx.g("Furni")
	for su in [-1.0, 1.0]:
		var p := Vector3(su * 6.4, FLOOR, 10.6)
		var mb := _m(c, p, 1.0)
		var n0 := mb.verts.size()
		Fu.toro(mb, mb, Transform3D((c.T as Transform3D).basis, _wp(c, p)), 2.0, STONE.darkened(0.05))
		_box(c, p + Vector3(0, 1.03 * 2.0, 0), Vector3(0.54, 0.62, 0.54), MB.SHOJI_LIT)   # ışık odası: gece hep yanar
		# çarpışma fenerin kendi köşelerinden: yükseklik dilimleri (kaide / gövde / ışık odası / şapka)
		var wp0 := _wp(c, p)
		var cuts := [0.0, 0.5, 1.2, 1.9, 2.6, 9.0]
		for k in cuts.size() - 1:
			var cp := PackedVector3Array()
			var cen := wp0 + Vector3.UP * ((float(cuts[k]) + minf(float(cuts[k + 1]), 3.2)) * 0.5)
			for vi in range(n0, mb.verts.size()):
				var dy: float = mb.verts[vi].y - wp0.y
				if dy >= float(cuts[k]) - 0.01 and dy <= float(cuts[k + 1]) + 0.01:
					cp.append(mb.verts[vi] - cen)
			if cp.size() >= 4:
				(c.b as Builder)._collide_convex(cen, cp, 1.0)

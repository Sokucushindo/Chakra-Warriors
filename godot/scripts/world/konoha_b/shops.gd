extends RefCounted
## Konoha çarşı dükkânları — elle 3B dükkân seti (2026-12-03). SpecialBuildings.shop_building'in yerine geçer (aynı imza / ölçü /
## cephe düzlemi); cephe süsü (sundurma, kanji tabela, kapı, noren, fener, vitrin) SpecialBuildings.shop_front'ta kalır.
## Kaynaklar (_tmp/bld/shops/ref): Dango_Shop.png (yeşil oluklu sac tek eğimli çatı, bej ahşap tahta cephe, üst katta büyük yuvarlak
## levhalar, yan pencerede küçük yeşil saçak, iniş borusu), Yamanaka's_flower_shop.PNG (tek katlı sarı sıva, kırmızı oluklu sac sundurma
## çatı, yeşil çerçeveli küçük pencereler, önde saksı rafları), Yakiniku_Q.png / Q2 (iki katlı bej-turuncu sıva, kayrak koyu çatı,
## çatı üstünde ampul çerçeveli büyük tabela + köşede dikey ampullü tabela, kayıtlı büyük pencereler, korkuluk, çatıda su depoları),
## Ramen_Ichiraku.png (sundurma çatı, arkada depolar / tüpler), Naruto_and_Tenten.png (silahçı içi koyu ahşap). Ortak dil: sade sıva /
## ahşap kutu gövde, oluklu sac ya da kiremit çatı, çatıda depo / baca, kat bandı, iniş boruları; her tür ayrı çatı silüeti.
## Yerel eksen: u sağ, f ön (caddeye), y yukarı. Builder yereli: (x + s*u, y, nc - s*f), s = 1 (dn<0) / -1.
##
## BAĞLANTI NOKTALARI (yerel u, f; SpecialBuildings.shop_building ile aynı):
##  - bina merkezi (0, 0) = (x, nc); taban w x d; taş kaide y 0..0.5 (zemin kat tabanı 0.5)
##  - cephe düzlemi f = d/2 (= nc + dn*d/2, shop_front'un nf'si); cephede kapı / tabela / sundurma bölgesi BOŞ: |u| < 1.9, y 0.5..3.7
##    kapı; y 3.5..5.4 sundurma + kanji tabela (bina bunların önüne çıkmaz); dönüş: duvar üstü yüksekliği (eskisi gibi)
##  - türler: teahouse, inn, weapon_shop, scrolls, tailor, bbq, pharmacy, (diğer her şey) genel dükkân
##  - önizleme: build(b, x, n, dn) 8 türü 24 m arayla yan yana dizer (w 18, d 14)

const KINDS := ["teahouse", "inn", "weapon_shop", "scrolls", "tailor", "bbq", "pharmacy", "general"]
const STONE := Color(0.55, 0.53, 0.5)
const WOOD := Color(0.36, 0.23, 0.14)
const WOOD_L := Color(0.55, 0.38, 0.24)
const PLASTER := Color(0.93, 0.9, 0.82)
const PIPE := Color(0.52, 0.53, 0.55)
const TANK := Color(0.8, 0.82, 0.84)
const FH := 3.8


## Önizleme sarmalayıcısı: 8 tür yan yana
static func build(b: Builder, x: float, n: float, dn: float) -> void:
	for i in KINDS.size():
		var s := 1.0 if dn < 0.0 else -1.0
		_shop(b, x + s * (-84.0 + i * 24.0), n, 18.0, 14.0, dn, KINDS[i])


## Köydeki çağrı: SpecialBuildings.shop_building ile aynı imza; zemine oturtur, duvar üstü yüksekliğini döndürür
static func build_shop(b: Builder, x: float, nc: float, w: float, d: float, dn: float, kind: String) -> float:
	var yo := b.yoff
	b.yoff = SpecialBuildings._g(b, x, nc)
	var H := _shop(b, x, nc, w, d, dn, kind)
	b.yoff = yo
	return H


static func _shop(b: Builder, x: float, nc: float, w: float, d: float, dn: float, kind: String) -> float:
	var s := 1.0 if dn < 0.0 else -1.0
	var bas := Basis.IDENTITY if dn < 0.0 else Basis(Vector3.UP, PI)
	var c := {"b": b, "T": Transform3D(bas, b.w(Vector3(x, 0, nc))), "yaw": 0.0 if dn < 0.0 else 180.0, "x": x, "n": nc, "s": s, "w": w, "d": d}
	_box(c, Vector3(0, 0.25, 0), Vector3(w + 0.5, 0.5, d + 0.5), STONE)   # taş kaide
	_col(c, Vector3(0, 0.25, 0), Vector3(w + 0.5, 0.5, d + 0.5))
	match kind:
		"teahouse":
			return _teahouse(c)
		"inn":
			return _inn(c)
		"weapon_shop":
			return _weapon(c)
		"scrolls":
			return _scrolls(c)
		"tailor":
			return _tailor(c)
		"bbq":
			return _bbq(c)
		"pharmacy":
			return _pharmacy(c)
		"gamble":   # 2026-12-07 kumarhane: Edo kumar hanı (gamble_house.gd, köylerdekiyle aynı ateş cephesi)
			return load("res://scripts/world/gamble_house.gd")._ext_fire(c, "chohan", true)
	return _general(c)


# ------------------------------------------------------------------ temel yardımcılar (yerel u, y, f)
static func _wp(c: Dictionary, p: Vector3) -> Vector3:
	return (c.T as Transform3D) * p


static func _bl(c: Dictionary, p: Vector3) -> Vector3:
	return Vector3(float(c.x) + float(c.s) * p.x, p.y, float(c.n) - float(c.s) * p.z)


static func _m(c: Dictionary, p: Vector3, sz: float) -> MB:
	return (c.b as Builder)._mb(_wp(c, p), sz)


static func _mx(v: Vector3) -> float:
	return maxf(v.x, maxf(v.y, v.z))


## Yumuşak kenarlı kutu (seg 1: çok tekrar eden bina); 15 cm'den ince ya da 0.8 m'den küçük parça düz kutu
static func _box(c: Dictionary, p: Vector3, size: Vector3, col: Color, bas := Basis.IDENTITY) -> void:
	var mn := minf(size.x, minf(size.y, size.z))
	var mb := _m(c, p, _mx(size))
	var xb := (c.T as Transform3D).basis * bas
	if mn < 0.15 or _mx(size) < 0.8:
		mb.add_xf("box", Transform3D(xb * Basis.from_scale(size), _wp(c, p)), col)
		return
	mb.add_soft(_wp(c, p), size, clampf(mn * 0.15, 0.03, 0.25), col, xb, 1)


static func _frame(sv: Vector3, up: Vector3) -> Basis:
	var z := sv.normalized()
	var y := (up - z * up.dot(z)).normalized()
	return Basis(y.cross(z), y, z)


static func _beam(c: Dictionary, a: Vector3, e: Vector3, up: Vector3, w: float, h: float, col: Color) -> void:
	var L := a.distance_to(e)
	if L > 0.01:
		_box(c, (a + e) * 0.5, Vector3(w, h, L), col, _frame(e - a, up))


static func _rod(c: Dictionary, a: Vector3, e: Vector3, r: float, col: Color, seg := 6) -> void:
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


static func _col(c: Dictionary, p: Vector3, size: Vector3) -> void:
	(c.b as Builder)._collide(_wp(c, p), size, c.yaw)


static func _col_pts(c: Dictionary, pts: Array) -> void:
	var cen := Vector3.ZERO
	for p in pts:
		cen += _wp(c, p)
	cen /= float(pts.size())
	var cp := PackedVector3Array()
	for p in pts:
		cp.append(_wp(c, p) - cen)
	(c.b as Builder)._collide_convex(cen, cp, 4.0)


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


## Dışbükey levha (çatı yüzü): üst col, alt / kenar koyulaşmış; kalınlık th aşağı; dışbükey çarpışma
static func _plane(c: Dictionary, pts: Array, col: Color, th := 0.3, solid := true) -> void:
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
	_face(mb, bot, wc, col.darkened(0.45))
	for i in pts.size():
		var j := (i + 1) % pts.size()
		_face(mb, [top[i], top[j], bot[j], bot[i]], wc, col.darkened(0.25))
	if solid:
		var cp: Array = []
		for p in pts:
			cp.append(p)
			cp.append(p - nv * maxf(th, 0.4))
		_col_pts(c, cp)


## Oluklu sac / kiremit sırası: a0-a1 üst kenar, e0-e1 alt kenar (eğim yönünde şeritler)
static func _ribs(c: Dictionary, top0: Vector3, top1: Vector3, bot0: Vector3, bot1: Vector3, col: Color, step := 0.55) -> void:
	var n := maxi(2, int(top0.distance_to(top1) / step))
	var nv: Vector3 = (top1 - top0).cross(bot0 - top0).normalized()
	if nv.y < 0.0:
		nv = -nv
	for i in n:
		var t := (i + 0.5) / n
		_beam(c, top0.lerp(top1, t) + nv * 0.06, bot0.lerp(bot1, t) + nv * 0.06, nv, 0.12, 0.08, col)


## Üçgen alınlık duvarı (gable): üç köşe, kalınlık 0.3, çarpışmalı
static func _tri_wall(c: Dictionary, a: Vector3, e: Vector3, t: Vector3, col: Color) -> void:
	_poly_wall(c, [a, e, t], col)


## Düz dışbükey duvar parçası (alınlık / sundurma yan üçgeni): kalınlık 0.3, iki yüz, çarpışmalı
static func _poly_wall(c: Dictionary, pts: Array, col: Color) -> void:
	if absf(pts[0].y - pts[pts.size() - 1].y) < 0.05 and absf(pts[1].y - pts[2].y) < 0.05:
		return
	var nv: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	var cen := Vector3.ZERO
	for p in pts:
		cen += p
	cen /= float(pts.size())
	var mb := _m(c, cen, INF)
	var body := _wp(c, cen)
	var off := nv * 0.15
	var fa: Array = []
	var fb: Array = []
	var cp: Array = []
	for p in pts:
		fa.append(_wp(c, p + off))
		fb.append(_wp(c, p - off))
		cp.append(p + off)
		cp.append(p - off)
	_face(mb, fa, body, col)
	_face(mb, fb, body, col)
	for i in fa.size():   # kenar kapakları (üstten bakınca iki yüz arası boş kalmasın)
		var j := (i + 1) % fa.size()
		if (fa[i] as Vector3).distance_to(fa[j]) > 0.01:
			_face(mb, [fa[i], fa[j], fb[j], fb[i]], body, col.darkened(0.15))
	_col_pts(c, cp)


## Beşik çatı: along_u = mahya caddeye paralel; y0 duvar üstü, rise, over saçak taşması
static func _gable(c: Dictionary, w: float, d: float, y0: float, rise: float, over: float, col: Color, wall: Color, along_u := true, rib := Color(0, 0, 0, 0)) -> void:
	var hw := w * 0.5; var hd := d * 0.5
	if along_u:
		var F := hd + over
		var ye := y0 - over * rise / hd
		var yr := y0 + rise
		var W := hw + over * 0.6
		for sf in [1.0, -1.0]:
			var p := [Vector3(-W, ye, sf * F), Vector3(W, ye, sf * F), Vector3(W, yr, 0), Vector3(-W, yr, 0)]
			_plane(c, p, col)
			if rib.a > 0.0:
				_ribs(c, p[3], p[2], p[0], p[1], rib)
		for su in [-1.0, 1.0]:
			_tri_wall(c, Vector3(su * hw, y0, -hd), Vector3(su * hw, y0, hd), Vector3(su * hw, yr, 0), wall)
		_box(c, Vector3(0, yr + 0.1, 0), Vector3(2.0 * W + 0.2, 0.35, 0.5), col.darkened(0.25))
		_col(c, Vector3(0, yr + 0.1, 0), Vector3(2.0 * W + 0.2, 0.35, 0.5))
	else:
		var Wd := hw + over
		var ye2 := y0 - over * rise / hw
		var yr2 := y0 + rise
		var D := hd + over * 0.6
		for su in [1.0, -1.0]:
			var p2 := [Vector3(su * Wd, ye2, -D), Vector3(su * Wd, ye2, D), Vector3(0, yr2, D), Vector3(0, yr2, -D)]
			_plane(c, p2, col)
			if rib.a > 0.0:
				_ribs(c, p2[3], p2[2], p2[0], p2[1], rib)
		for sf in [-1.0, 1.0]:
			_tri_wall(c, Vector3(-hw, y0, sf * hd), Vector3(hw, y0, sf * hd), Vector3(0, yr2, sf * hd), wall)
		_box(c, Vector3(0, yr2 + 0.1, 0), Vector3(0.5, 0.35, 2.0 * D + 0.2), col.darkened(0.25))
		_col(c, Vector3(0, yr2 + 0.1, 0), Vector3(0.5, 0.35, 2.0 * D + 0.2))


## Kırma (dört yöne eğimli) çatı
static func _hip(c: Dictionary, w: float, d: float, y0: float, rise: float, over: float, col: Color, rib := Color(0, 0, 0, 0)) -> void:
	var W := w * 0.5 + over; var F := d * 0.5 + over
	var drop := over * rise / (minf(w, d) * 0.5)
	var ye := y0 - drop
	var yr := y0 + rise
	var r := maxf(W - F, 0.4)
	var fr := maxf(F - W, 0.0)
	var pf := [Vector3(-W, ye, F), Vector3(W, ye, F), Vector3(r, yr, fr), Vector3(-r, yr, fr)]
	var pb := [Vector3(-W, ye, -F), Vector3(W, ye, -F), Vector3(r, yr, -fr), Vector3(-r, yr, -fr)]
	_plane(c, pf, col)
	_plane(c, pb, col)
	_plane(c, [Vector3(-W, ye, -F), Vector3(-W, ye, F), Vector3(-r, yr, fr), Vector3(-r, yr, -fr)] if fr > 0.0 else [Vector3(-W, ye, -F), Vector3(-W, ye, F), Vector3(-r, yr, 0)], col)
	_plane(c, [Vector3(W, ye, -F), Vector3(W, ye, F), Vector3(r, yr, fr), Vector3(r, yr, -fr)] if fr > 0.0 else [Vector3(W, ye, -F), Vector3(W, ye, F), Vector3(r, yr, 0)], col)
	if rib.a > 0.0:
		_ribs(c, pf[3], pf[2], Vector3(-r, ye, F), Vector3(r, ye, F), rib)
		_ribs(c, pb[3], pb[2], Vector3(-r, ye, -F), Vector3(r, ye, -F), rib)
	_box(c, Vector3(0, yr + 0.08, 0), Vector3(2.0 * r + 0.3, 0.3, 2.0 * fr + 0.4), col.darkened(0.25))


## Tek eğimli (sundurma) çatı: arka yb, ön yf
static func _shed(c: Dictionary, w: float, d: float, y0: float, yb: float, yf: float, over: float, col: Color, rib: Color, wall: Color) -> void:
	var W := w * 0.5 + 0.5; var F := d * 0.5 + over; var B := d * 0.5 + 0.5
	var sl := (yb - yf) / d
	var p := [Vector3(-W, yb + sl * 0.5, -B), Vector3(W, yb + sl * 0.5, -B), Vector3(W, yf - sl * over, F), Vector3(-W, yf - sl * over, F)]
	_plane(c, p, col, 0.25)
	_ribs(c, p[0], p[1], p[3], p[2], rib, 0.5)
	# yan duvarların eğik üst üçgeni (çatı altı boşluk kalmasın)
	var hw := w * 0.5; var hd := d * 0.5
	for su in [-1.0, 1.0]:
		_poly_wall(c, [Vector3(su * hw, y0, hd), Vector3(su * hw, y0, -hd), Vector3(su * hw, yb, -hd), Vector3(su * hw, yf, hd)], wall)
	_poly_wall(c, [Vector3(-hw, y0, -hd), Vector3(hw, y0, -hd), Vector3(hw, yb, -hd), Vector3(-hw, yb, -hd)], wall)
	_poly_wall(c, [Vector3(-hw, y0, hd), Vector3(hw, y0, hd), Vector3(hw, yf, hd), Vector3(-hw, yf, hd)], wall)


## Gövde kütlesi + çarpışma
static func _body(c: Dictionary, y0: float, y1: float, col: Color, inset := 0.0) -> void:
	var w: float = c.w; var d: float = c.d
	_box(c, Vector3(0, (y0 + y1) * 0.5, 0), Vector3(w - inset, y1 - y0, d - inset), col)
	_col(c, Vector3(0, (y0 + y1) * 0.5, 0), Vector3(w - inset, y1 - y0, d - inset))


## Kat bandı (gövdeyi saran kiriş)
static func _band(c: Dictionary, y: float, col: Color, h := 0.26, out := 0.12) -> void:
	_box(c, Vector3(0, y, 0), Vector3(float(c.w) + out * 2.0, h, float(c.d) + out * 2.0), col)


## Pencere: yüz (f ön / b arka / l sol / r sağ), yüz boyunca konum t, y, boyut; glass WIN_KEY / SHOJI_KEY (gece yanar)
static func _win(c: Dictionary, face: String, t: float, y: float, ww: float, wh: float, glass: Color, frame := WOOD, bars := 1) -> void:
	var w: float = c.w; var d: float = c.d
	var p := Vector3.ZERO; var bs := Basis.IDENTITY
	match face:
		"f":
			p = Vector3(t, y, d * 0.5); bs = Basis.IDENTITY
		"b":
			p = Vector3(t, y, -d * 0.5); bs = Basis(Vector3.UP, PI)
		"l":
			p = Vector3(-w * 0.5, y, t); bs = Basis(Vector3.UP, -PI * 0.5)
		"r":
			p = Vector3(w * 0.5, y, t); bs = Basis(Vector3.UP, PI * 0.5)
	var nz: Vector3 = bs * Vector3(0, 0, 1)
	var xx: Vector3 = bs * Vector3(1, 0, 0)
	_box(c, p + nz * 0.05, Vector3(ww + 0.3, wh + 0.3, 0.1), frame, bs)
	_box(c, p + nz * 0.09, Vector3(ww, wh, 0.05), glass, bs)
	for k in bars:
		_box(c, p + nz * 0.12 + xx * (ww * ((k + 1.0) / (bars + 1.0) - 0.5)), Vector3(0.06, wh, 0.04), frame, bs)
	_box(c, p + nz * 0.14 - Vector3.UP * (wh * 0.5 + 0.12), Vector3(ww + 0.45, 0.1, 0.24), frame.darkened(0.1), bs)


## Arka ve yan cephe pencere sıraları (her katta)
static func _back_sides(c: Dictionary, ys: Array, glass: Color, frame := WOOD) -> void:
	var w: float = c.w; var d: float = c.d
	for y in ys:
		var nb := maxi(1, int(w / 4.2))
		for k in nb:
			_win(c, "b", -w * 0.5 + (k + 0.5) * w / nb, y, 1.3, 1.2, glass, frame)
		var ns := maxi(1, int(d / 4.6))
		for k in ns:
			for fc in ["l", "r"]:
				_win(c, fc, -d * 0.5 + (k + 0.5) * d / ns, y, 1.2, 1.2, glass, frame)


## İniş borusu (köşede)
static func _downpipe(c: Dictionary, u: float, f: float, y1: float) -> void:
	_rod(c, Vector3(u, 0.5, f), Vector3(u, y1, f), 0.09, PIPE)
	_box(c, Vector3(u, y1, f), Vector3(0.3, 0.14, 0.3), PIPE.darkened(0.15))


## Çatı su deposu (ref: Konoha çatılarında yuvarlak depolar)
static func _tank(c: Dictionary, p: Vector3, r := 1.1, h := 1.8) -> void:
	for lx in [-0.6, 0.6]:
		for lz in [-0.6, 0.6]:
			_box(c, p + Vector3(lx * r, 0.3, lz * r), Vector3(0.12, 0.6, 0.12), WOOD)
	var mb := _m(c, p, h)
	mb.add_xf("cyl", Transform3D((c.T as Transform3D).basis * Basis.from_scale(Vector3(r * 2.0, h, r * 2.0)), _wp(c, p + Vector3(0, 0.6 + h * 0.5, 0))), TANK, 12)
	mb.add_xf("cyl", Transform3D((c.T as Transform3D).basis * Basis.from_scale(Vector3(r * 2.1, 0.12, r * 2.1)), _wp(c, p + Vector3(0, 0.66 + h, 0))), TANK.darkened(0.25), 12)
	_col(c, p + Vector3(0, 0.6 + h * 0.5, 0), Vector3(r * 1.8, h, r * 1.8))


# ------------------------------------------------------------------ türler
## Çay / dango evi (ref Dango_Shop): bej ahşap tahta gövde, yeşil oluklu sac tek eğimli çatı (öne iner), üst katta büyük yuvarlak levhalar
static func _teahouse(c: Dictionary) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 0.5 + FH * 2.0
	var body := Color(0.8, 0.66, 0.46)
	_body(c, 0.5, H, body)
	_band(c, 0.5 + FH, WOOD)
	for k in int(w / 0.9):   # tahta derzleri (üst kat cephe + yanlar)
		var u := -w * 0.5 + (k + 0.5) * w / int(w / 0.9)
		_box(c, Vector3(u, 0.5 + FH * 1.5, d * 0.5 + 0.02), Vector3(0.05, FH - 0.3, 0.04), body.darkened(0.2))
	for k in int(d / 0.9):
		var f := -d * 0.5 + (k + 0.5) * d / int(d / 0.9)
		for su in [-1.0, 1.0]:
			_box(c, Vector3(su * (w * 0.5 + 0.02), H * 0.5 + 0.25, f), Vector3(0.04, H - 0.6, 0.05), body.darkened(0.2))
	var green := Color(0.3, 0.55, 0.38)
	_shed(c, w, d, H, H + 2.2, H + 0.2, 0.9, green, green.lightened(0.15), body)
	# üst kat: levha bandı + üç büyük yuvarlak levha (yazısız)
	_box(c, Vector3(0, 0.5 + FH * 1.55, d * 0.5 + 0.12), Vector3(w * 0.72, 2.3, 0.14), Color(0.88, 0.8, 0.62))
	for k in 3:
		var u := (k - 1) * w * 0.22
		var mb := _m(c, Vector3(u, 6.4, d * 0.5 + 0.3), 2.0)
		var xb := (c.T as Transform3D).basis * Basis(Vector3.RIGHT, PI * 0.5)
		mb.add_xf("cyl", Transform3D(xb * Basis.from_scale(Vector3(2.1, 0.16, 2.1)), _wp(c, Vector3(u, 6.4, d * 0.5 + 0.28))), Color(0.3, 0.42, 0.5), 16)
		mb.add_xf("cyl", Transform3D(xb * Basis.from_scale(Vector3(1.85, 0.16, 1.85)), _wp(c, Vector3(u, 6.4, d * 0.5 + 0.36))), Color(0.82, 0.9, 0.93), 16)
	# yan pencere + küçük yeşil saçak (ref sağ alt)
	_win(c, "r", 2.0, 2.2, 2.4, 1.3, MB.SHOJI_KEY, WOOD, 3)
	_plane(c, [Vector3(w * 0.5, 3.4, 0.4), Vector3(w * 0.5, 3.4, 3.6), Vector3(w * 0.5 + 1.0, 3.0, 3.6), Vector3(w * 0.5 + 1.0, 3.0, 0.4)], green, 0.12, false)
	_back_sides(c, [2.4, 6.2], MB.SHOJI_KEY)
	_downpipe(c, w * 0.5 - 0.2, d * 0.5 + 0.25, H)
	return H


## Han (ryokan): üç kat, koyu ahşap zemin kat, krem sıva + ahşap dikmeli üst katlar, 2. katta sundurma saçak, 3. katta balkon, kırma çatı
static func _inn(c: Dictionary) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 0.5 + FH * 3.0
	var roofc := Color(0.25, 0.32, 0.42)
	_body(c, 0.5, 0.5 + FH, WOOD_L.darkened(0.2))
	_body(c, 0.5 + FH, H, Color(0.92, 0.87, 0.76), 0.3)
	for f in 3:
		_band(c, 0.5 + (f + 1) * FH, WOOD, 0.3)
	for k in 7:   # üst kat dikmeleri
		var u := -w * 0.5 + k * w / 6.0
		_box(c, Vector3(u, 0.5 + FH * 2.0, d * 0.5 - 0.1), Vector3(0.3, FH * 2.0, 0.3), WOOD)
	# 2. kat sundurma saçağı (tabelanın üstünden başlar)
	var pf := [Vector3(-w * 0.5 - 0.3, 6.1, d * 0.5 - 0.1), Vector3(w * 0.5 + 0.3, 6.1, d * 0.5 - 0.1), Vector3(w * 0.5 + 0.3, 5.5, d * 0.5 + 1.5), Vector3(-w * 0.5 - 0.3, 5.5, d * 0.5 + 1.5)]
	_plane(c, pf, roofc, 0.2)
	_ribs(c, pf[0], pf[1], pf[3], pf[2], roofc.lightened(0.12), 0.45)
	for k in 4:   # 2. kat şoji pencereleri (saçağın üstünde)
		_win(c, "f", -w * 0.375 + k * w * 0.25, 7.1, 3.0, 1.4, MB.SHOJI_KEY, WOOD, 3)
	# 3. kat balkon + korkuluk
	var yb := 0.5 + FH * 2.0
	_box(c, Vector3(0, yb + 0.1, d * 0.5 + 0.8), Vector3(w - 0.6, 0.22, 1.6), WOOD_L)
	_col(c, Vector3(0, yb + 0.1, d * 0.5 + 0.8), Vector3(w - 0.6, 0.22, 1.6))
	_box(c, Vector3(0, yb + 1.05, d * 0.5 + 1.55), Vector3(w - 0.6, 0.12, 0.12), WOOD)
	_col(c, Vector3(0, yb + 0.6, d * 0.5 + 1.55), Vector3(w - 0.6, 1.0, 0.15))
	for k in 13:
		_box(c, Vector3(-(w - 0.6) * 0.5 + k * (w - 0.6) / 12.0, yb + 0.6, d * 0.5 + 1.55), Vector3(0.1, 0.9, 0.1), WOOD)
	for k in 6:   # 3. kat sürgülü şoji duvarı
		_win(c, "f", -w * 0.5 + (k + 0.5) * w / 6.0, yb + 1.9, w / 6.0 - 0.6, 2.6, MB.SHOJI_KEY, WOOD, 2)
	_hip(c, w, d, H, 4.4, 1.3, roofc)
	_back_sides(c, [2.4, 6.6, 10.2], MB.SHOJI_KEY)
	_downpipe(c, -w * 0.5 + 0.2, d * 0.5 + 0.3, H)
	return H


## Silahçı: taş zemin kat (iri blok derz), koyu ahşap üst kat, mahyası caddeye dik beşik çatı (alınlık caddeye bakar), alınlıkta dev kunai arması
static func _weapon(c: Dictionary) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 0.5 + FH * 2.0
	var stone := Color(0.58, 0.56, 0.52)
	var dark := Color(0.3, 0.21, 0.15)
	_body(c, 0.5, 0.5 + FH, stone)
	_body(c, 0.5 + FH, H, dark, 0.2)
	for k in 4:   # taş blok derzleri
		_box(c, Vector3(0, 0.5 + 0.95 * (k + 1), d * 0.5 + 0.02), Vector3(w + 0.02, 0.06, 0.05), stone.darkened(0.25))
		for su in [-1.0, 1.0]:
			_box(c, Vector3(su * (w * 0.5 + 0.02), 0.5 + 0.95 * (k + 1), 0), Vector3(0.05, 0.06, d + 0.02), stone.darkened(0.25))
	_band(c, 0.5 + FH, WOOD.darkened(0.3), 0.35, 0.18)
	for k in 6:   # üst kat dar mazgal pencereler (tabelanın üstünde)
		var u := -w * 0.4 + k * w * 0.16
		if absf(u) < 1.5:
			continue
		_win(c, "f", u, 6.5, 0.7, 1.8, MB.WIN_KEY, Color(0.14, 0.11, 0.1), 0)
	var roofc := Color(0.24, 0.25, 0.28)
	_gable(c, w, d, H, 5.2, 0.8, roofc, dark, false, roofc.lightened(0.12))
	# alınlıkta arma: çapraz iki dev kunai + halka (ref: Tenten'in dükkânında duvara asılı silahlar)
	var gy := H + 1.9
	for a in [-38.0, 38.0]:
		var bs := Basis(Vector3(0, 0, 1), deg_to_rad(a))
		_box(c, Vector3(0, gy, d * 0.5 + 0.25), Vector3(0.55, 3.4, 0.12), Color(0.7, 0.73, 0.78), bs)
		_box(c, Vector3(0, gy, d * 0.5 + 0.25) + bs * Vector3(0, -1.9, 0), Vector3(0.22, 0.9, 0.14), Color(0.2, 0.16, 0.14), bs)
	var mb := _m(c, Vector3(0, gy, d * 0.5 + 0.3), 1.0)
	mb.add_xf("cyl", Transform3D((c.T as Transform3D).basis * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.16, 1.0)), _wp(c, Vector3(0, gy, d * 0.5 + 0.33))), Color(0.6, 0.62, 0.66), 12)
	_back_sides(c, [2.4, 6.4], MB.WIN_KEY, Color(0.14, 0.11, 0.1))
	_downpipe(c, w * 0.5 - 0.2, d * 0.5 + 0.25, H)
	return H


## Parşömenci (kura ambarı): beyaz sıva, kara kaidede namako ızgarası, kalın saçak bandı, ağır kiremit beşik çatı + uç kiremitleri, kepenkli küçük pencereler
static func _scrolls(c: Dictionary) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 0.5 + FH * 2.0
	var white := Color(0.95, 0.94, 0.9)
	var black := Color(0.16, 0.16, 0.18)
	_body(c, 0.5, H, white)
	_box(c, Vector3(0, 1.55, 0), Vector3(w + 0.16, 2.1, d + 0.16), black)   # kara kaide
	_col(c, Vector3(0, 1.55, 0), Vector3(w + 0.16, 2.1, d + 0.16))
	for k in int(w / 0.9) + 1:   # namako derzi
		var u := -w * 0.5 + k * w / int(w / 0.9)
		if absf(u) < 2.0:
			continue
		_box(c, Vector3(u, 1.55, d * 0.5 + 0.1), Vector3(0.07, 2.0, 0.04), Color(0.82, 0.82, 0.8))
	for k in 3:
		_box(c, Vector3(0, 0.9 + k * 0.65, d * 0.5 + 0.1), Vector3(w + 0.1, 0.07, 0.04), Color(0.82, 0.82, 0.8))
	# saçak altı kalın bant (hachimaki) + köşe pilastırları
	_band(c, H - 0.35, white.darkened(0.04), 0.7, 0.3)
	_band(c, H - 0.9, white.darkened(0.08), 0.25, 0.22)
	for su in [-1.0, 1.0]:
		for sf in [-1.0, 1.0]:
			_box(c, Vector3(su * w * 0.5, H * 0.5 + 0.25, sf * d * 0.5), Vector3(0.6, H - 0.5, 0.6), white.darkened(0.03))
			_col(c, Vector3(su * w * 0.5, H * 0.5 + 0.25, sf * d * 0.5), Vector3(0.6, H - 0.5, 0.6))
	for u in [-w * 0.3, w * 0.3]:   # kepenkli pencereler (tabelanın yanlarında üst kat)
		_win(c, "f", u, 6.3, 1.1, 1.1, Color(0.2, 0.18, 0.16), black, 0)
		for sx in [-1.0, 1.0]:
			_box(c, Vector3(u + sx * 1.05, 6.3, d * 0.5 + 0.18), Vector3(0.8, 1.4, 0.16), white.darkened(0.06))
	var roofc := Color(0.2, 0.2, 0.22)
	_gable(c, w, d, H + 0.05, 3.6, 1.0, roofc, white, true, roofc.lightened(0.14))
	for su in [-1.0, 1.0]:   # mahya uçlarında ağır uç kiremidi (onigawara)
		_box(c, Vector3(su * (w * 0.5 + 0.7), H + 3.9, 0), Vector3(0.6, 1.0, 0.9), roofc.darkened(0.2))
	_back_sides(c, [6.3], Color(0.2, 0.18, 0.16), black)
	return H


## Terzi: üç kat pembe sıva, geniş camlı üst katlar, düz çatı + korkuluk + çamaşır sırıkları ve asılı kumaşlar, çatıda depo, 3. kattan sarkan kumaş topları
static func _tailor(c: Dictionary) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 0.5 + FH * 3.0
	var pink := Color(0.9, 0.82, 0.84)
	_body(c, 0.5, H, pink)
	for f in 2:
		_band(c, 0.5 + (f + 1) * FH, Color(0.55, 0.4, 0.5), 0.3)
	_box(c, Vector3(0, H + 0.2, 0), Vector3(w + 0.4, 0.4, d + 0.4), pink.darkened(0.15))   # düz çatı kornişi
	_col(c, Vector3(0, H + 0.2, 0), Vector3(w + 0.4, 0.4, d + 0.4))
	for sd in [[Vector3(0, H + 0.9, d * 0.5), Vector3(w + 0.4, 1.0, 0.25)], [Vector3(0, H + 0.9, -d * 0.5), Vector3(w + 0.4, 1.0, 0.25)],
			[Vector3(w * 0.5, H + 0.9, 0), Vector3(0.25, 1.0, d + 0.4)], [Vector3(-w * 0.5, H + 0.9, 0), Vector3(0.25, 1.0, d + 0.4)]]:
		_box(c, sd[0], sd[1], pink.darkened(0.08))
		_col(c, sd[0], sd[1])
	for k in 4:   # 2. ve 3. kat geniş camlar
		var u := -w * 0.375 + k * w * 0.25
		_win(c, "f", u, 6.6, 3.0, 1.8, MB.WIN_KEY, Color(0.4, 0.3, 0.38), 1)
		_win(c, "f", u, 10.4, 3.0, 1.8, MB.WIN_KEY, Color(0.4, 0.3, 0.38), 1)
	var cl := [Color(0.85, 0.3, 0.3), Color(0.25, 0.4, 0.75), Color(0.95, 0.8, 0.35), Color(0.4, 0.65, 0.4), Color(0.6, 0.35, 0.65)]
	for k in 5:   # 3. kat pencere aralarından sarkan kumaş topları
		var u := -w * 0.5 + (k + 0.5) * w / 5.0
		_box(c, Vector3(u, H - 0.3, d * 0.5 + 0.3), Vector3(1.5, 0.12, 0.12), WOOD)
		var ln := 2.6 + (k % 3) * 0.5
		_box(c, Vector3(u, H - 0.35 - ln * 0.5, d * 0.5 + 0.26), Vector3(1.2, ln, 0.04), cl[k])
	# çatı: çamaşır sırıkları + asılı kumaşlar + depo
	for su in [-0.3, 0.3]:
		for sf in [-1.0, 1.0]:
			_rod(c, Vector3(su * w, H + 0.4, sf * d * 0.3), Vector3(su * w, H + 2.6, sf * d * 0.3), 0.06, WOOD)
		_rod(c, Vector3(su * w, H + 2.5, -d * 0.3), Vector3(su * w, H + 2.5, d * 0.3), 0.04, WOOD)
		for k in 3:
			_box(c, Vector3(su * w, H + 1.75, -d * 0.2 + k * d * 0.2), Vector3(0.03, 1.5, 1.4), cl[(k + int(su * 10.0)) % 5])
	_tank(c, Vector3(-w * 0.05, H + 0.4, -d * 0.25))
	_back_sides(c, [2.4, 6.4, 10.2], MB.WIN_KEY, Color(0.4, 0.3, 0.38))
	_downpipe(c, -w * 0.5 + 0.2, d * 0.5 + 0.25, H)
	return H


## Yakiniku (ref Yakiniku Q): bej-turuncu sıva, kayıtlı büyük pencereler, koyu kayrak alçak beşik çatı, çatıda ampul çerçeveli büyük tabela,
## köşede dikey ampullü tabela, çatıda depolar, arkada havalandırma kanalı
static func _bbq(c: Dictionary) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 0.5 + FH * 2.0
	var body := Color(0.88, 0.7, 0.5)
	_body(c, 0.5, H, body)
	_band(c, 0.5 + FH, Color(0.45, 0.3, 0.2), 0.3)
	for u in [-w * 0.33, w * 0.33]:   # üst kat büyük kayıtlı pencereler
		_win(c, "f", u, 6.5, 4.0, 1.9, MB.WIN_KEY, Color(0.35, 0.2, 0.14), 3)
	var slate := Color(0.22, 0.22, 0.25)
	_gable(c, w, d, H, 2.4, 0.8, slate, body, true, slate.lightened(0.1))
	# çatı tabelası: iki dikme + ampul çerçeveli sarı levha (ref: 焼肉Q tabelası; yazısı shop_front'un kanjisinde)
	var sy := H + 3.6
	for su in [-1.0, 1.0]:
		_box(c, Vector3(su * 4.2, H + 1.6, 1.5), Vector3(0.22, 3.2, 0.22), Color(0.3, 0.3, 0.32))
	_box(c, Vector3(0, sy, 1.6), Vector3(9.4, 2.4, 0.25), Color(0.78, 0.62, 0.22))
	_box(c, Vector3(0, sy, 1.74), Vector3(8.6, 1.8, 0.05), Color(0.95, 0.85, 0.45))
	_col(c, Vector3(0, sy, 1.6), Vector3(9.4, 2.4, 0.25))
	(c.b as Builder).kanji(_bl(c, Vector3(0, sy, 1.8)), "焼肉", 1.5, Color(0.55, 0.12, 0.08), c.yaw)
	for k in 14:   # ampuller (gece yanar)
		var u := -4.5 + k * 9.0 / 13.0
		for yy in [sy - 1.1, sy + 1.1]:
			_box(c, Vector3(u, yy, 1.78), Vector3(0.18, 0.18, 0.1), MB.WIN_LIT)
	# köşede dikey ampullü tabela
	_box(c, Vector3(w * 0.5 + 0.6, 5.6, d * 0.5 - 0.6), Vector3(0.3, 3.6, 1.1), Color(0.95, 0.92, 0.85))
	for k in 6:
		_box(c, Vector3(w * 0.5 + 0.78, 4.1 + k * 0.6, d * 0.5 - 0.6), Vector3(0.06, 0.16, 0.16), MB.WIN_LIT)
	# yan balkon korkuluğu (ref: yan cephede metal korkuluk)
	_box(c, Vector3(-w * 0.5 - 0.6, 0.5 + FH + 0.1, 0), Vector3(1.2, 0.2, d * 0.6), Color(0.6, 0.6, 0.62))
	_col(c, Vector3(-w * 0.5 - 0.6, 0.5 + FH + 0.1, 0), Vector3(1.2, 0.2, d * 0.6))
	_rod(c, Vector3(-w * 0.5 - 1.15, 0.5 + FH + 1.1, -d * 0.3), Vector3(-w * 0.5 - 1.15, 0.5 + FH + 1.1, d * 0.3), 0.05, PIPE)
	for k in 7:
		_rod(c, Vector3(-w * 0.5 - 1.15, 0.5 + FH + 0.2, -d * 0.3 + k * d * 0.1), Vector3(-w * 0.5 - 1.15, 0.5 + FH + 1.1, -d * 0.3 + k * d * 0.1), 0.035, PIPE)
	# arkada havalandırma kanalı + çatıda depolar
	_box(c, Vector3(w * 0.25, H * 0.5 + 1.5, -d * 0.5 - 0.5), Vector3(0.9, H + 2.0, 0.9), Color(0.55, 0.55, 0.57))
	_col(c, Vector3(w * 0.25, H * 0.5 + 1.5, -d * 0.5 - 0.5), Vector3(0.9, H + 2.0, 0.9))
	_tank(c, Vector3(-w * 0.3, H + 0.9, -d * 0.25), 1.0, 1.6)
	_back_sides(c, [2.4, 6.4], MB.WIN_KEY, Color(0.35, 0.2, 0.14))
	return H


## Eczane: açık yeşil sıva, yeşil kanatlı pencereler, yeşil kiremit kırma çatı + çatıda küçük havalandırma köşkü, saçak altında ot kurutma çıtası
static func _pharmacy(c: Dictionary) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 0.5 + FH * 2.0
	var body := Color(0.82, 0.89, 0.8)
	var green := Color(0.28, 0.48, 0.34)
	_body(c, 0.5, H, body)
	_band(c, 0.5 + FH, Color(0.4, 0.34, 0.24), 0.28)
	for u in [-w * 0.36, -w * 0.18, w * 0.18, w * 0.36]:
		_win(c, "f", u, 6.5, 1.5, 1.6, MB.WIN_KEY, Color(0.3, 0.26, 0.2), 1)
		for sx in [-1.0, 1.0]:   # yeşil kepenk kanatları
			_box(c, Vector3(u + sx * 1.15, 6.5, d * 0.5 + 0.12), Vector3(0.7, 1.9, 0.08), green)
	_hip(c, w, d, H, 3.4, 1.0, Color(0.32, 0.52, 0.38))
	# çatıda havalandırma köşkü (kurutma odası): küçük gövde + küçük kırma çatı
	var cy := H + 2.6
	_box(c, Vector3(0, cy + 0.6, 0), Vector3(2.6, 1.6, 2.6), body.darkened(0.05))
	_col(c, Vector3(0, cy + 0.6, 0), Vector3(2.6, 1.6, 2.6))
	for k in 4:
		_box(c, Vector3(-0.9 + k * 0.6, cy + 0.6, 1.32), Vector3(0.08, 1.2, 0.05), WOOD)
	_box(c, Vector3(0, cy + 1.55, 0), Vector3(3.4, 0.3, 3.4), green)
	_box(c, Vector3(0, cy + 1.95, 0), Vector3(2.0, 0.5, 2.0), green.darkened(0.1))
	_col(c, Vector3(0, cy + 1.55, 0), Vector3(3.4, 0.3, 3.4))
	_col(c, Vector3(0, cy + 1.95, 0), Vector3(2.0, 0.5, 2.0))
	# yan saçak altında ot demetleri çıtası
	for su in [-1.0, 1.0]:
		_rod(c, Vector3(su * (w * 0.5 + 0.5), H - 0.3, -d * 0.35), Vector3(su * (w * 0.5 + 0.5), H - 0.3, d * 0.35), 0.05, WOOD)
		for k in 7:
			_box(c, Vector3(su * (w * 0.5 + 0.5), H - 0.75, -d * 0.3 + k * d * 0.1), Vector3(0.3, 0.8, 0.3), [Color(0.45, 0.62, 0.3), Color(0.62, 0.55, 0.3), Color(0.35, 0.5, 0.3)][k % 3])
	_back_sides(c, [2.4, 6.4], MB.WIN_KEY, Color(0.3, 0.26, 0.2))
	_downpipe(c, w * 0.5 - 0.2, d * 0.5 + 0.25, H)
	return H


## Genel dükkân (ref Yamanaka çiçekçisi): tek katlı + çatı arası, sarı sıva, kırmızı oluklu sac sundurma çatı (öne iner),
## yeşil çerçeveli küçük pencereler, önde saksı rafları
static func _general(c: Dictionary) -> float:
	var w: float = c.w; var d: float = c.d
	var H := 6.0
	var body := Color(0.95, 0.85, 0.58)
	_body(c, 0.5, H, body)
	_box(c, Vector3(0, 0.9, 0), Vector3(w + 0.12, 0.8, d + 0.12), Color(0.72, 0.6, 0.42))   # süpürgelik
	var red := Color(0.78, 0.3, 0.24)
	_shed(c, w, d, H, H + 2.0, H + 0.05, 1.1, red, red.lightened(0.15), body)
	for u in [-w * 0.33, w * 0.33]:   # yeşil çerçeveli pencereler (kapı yanlarında, sundurmanın altında)
		_win(c, "f", u, 2.5, 2.2, 1.3, MB.WIN_KEY, Color(0.2, 0.45, 0.4), 2)
	for su in [-1.0, 1.0]:   # saksı rafları
		var u: float = su * (w * 0.5 - 1.6)
		_box(c, Vector3(u, 0.75, d * 0.5 + 0.7), Vector3(2.8, 0.5, 0.9), Color(0.6, 0.3, 0.2))
		_col(c, Vector3(u, 0.75, d * 0.5 + 0.7), Vector3(2.8, 0.5, 0.9))
		for k in 3:
			_box(c, Vector3(u - 0.9 + k * 0.9, 1.25, d * 0.5 + 0.7), Vector3(0.7, 0.5, 0.6), Color(0.3, 0.55, 0.28))
	_back_sides(c, [2.6], MB.WIN_KEY, Color(0.2, 0.45, 0.4))
	_downpipe(c, -w * 0.5 + 0.2, d * 0.5 + 0.3, H)
	return H

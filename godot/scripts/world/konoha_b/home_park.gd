extends RefCounted
## Oyuncunun evi + inşaat alanı + park — elle 3B (2026-12-03). build_konoha.gd "# ---- oyuncunun evi" bölümünün parçaları.
##
## KÖYE BAĞLAMA (yerleşim, _door, _site, occupied, park ağaçları aynen kalır; yalnız görünen yapılar buradan):
##   var phd = HP.home(b, -150, 110)                       # b.house(-150, 110, 10, 9, 2, 0, "konoha", rng) yerine; d (= 9) döner
##   HP.construction(b, cx0, cn0, cg)                      # cg = _gy(b, cx0, cn0); eski b.box direk / kalas / duvar satırları yerine
##   HP.park(b, pkx, pkn, func(px, pn): return _gy(b, px, pn))   # eski bank b.box döngüsü yerine (_site "bench" satırları kalır)
## (HP = load("res://scripts/world/konoha_b/home_park.gd"). Paylaşılan rng hiç kullanılmaz: ağaç döngüsünün zarları değişmez.)
##
## Bağlantı noktaları (yerel; u = doğu, f = güney / ön cephe yönü; köyde x = u, n = merkez - f):
##   Ev: merkez (-150, 110), taban 10 x 9 (u -5..5, f -4.5..4.5), kapı ön cephede u = 0, f = 3.2 (sundurma altında);
##       [F] noktası eskisi gibi f = d/2 + 1 = 5.5. Dış merdiven doğuda (zemin -> 2. kat koridoru), batıda (koridor -> çatı).
##   İnşaat: merkez (cx0, cn0), alan u -10..10, f -5..5; "work" noktası (u 0, f 5) çevresi boş.
##   Park: merkez (pkx, pkn); top oyunu (0, 0) ve güvercin (10, 8) çevresi boş; bank yerleri (-20 + 13k, f 30) eskisiyle aynı.

const STONE := Color(0.56, 0.54, 0.5)
const CONC := Color(0.7, 0.69, 0.66)
const PLASTER := Color(0.88, 0.84, 0.75)
const PLASTER_D := Color(0.74, 0.69, 0.6)
const WOOD := Color(0.42, 0.28, 0.18)
const WOOD_L := Color(0.66, 0.5, 0.32)
const DARK := Color(0.2, 0.16, 0.13)
const METAL := Color(0.62, 0.65, 0.68)
const RIM := Color(0.93, 0.56, 0.2)      # Konoha turuncu çatı kenarı
const TANK := Color(0.8, 0.82, 0.85)
const SAND := Color(0.86, 0.78, 0.58)
const FH := 3.2


## Önizleme: ev, inşaat alanı ve park yan yana (zemin 0)
static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var flat := func(_px: float, _pn: float) -> float: return 0.0
	var d = home(b, x - 46.0, n, Vector2(0, 0))
	print("BP home d=%.1f" % d)
	construction(b, x - 14.0, n, 0.0)
	park(b, x + 30.0, n - 12.0, flat)


# ------------------------------------------------------------------ çerçeve yardımcıları (yerel u, y, f; f+ = güney)
static func _frame_c(b: Builder, x: float, n: float, gy: float) -> Dictionary:
	return {"b": b, "T": Transform3D(Basis.IDENTITY, b.w(Vector3(x, 0, n)) + Vector3(0, gy - b.yoff, 0)), "x": x, "n": n}


static func _wp(c: Dictionary, p: Vector3) -> Vector3:
	return (c.T as Transform3D) * p


static func _m(c: Dictionary, p: Vector3, sz: float) -> MB:
	return (c.b as Builder)._mb(_wp(c, p), sz)


static func _mx(v: Vector3) -> float:
	return maxf(v.x, maxf(v.y, v.z))


## Yumuşak kenarlı kutu (r ≈ en ince kenarın %15'i); 4.5 cm'den ince parça düz kutu
static func _box(c: Dictionary, p: Vector3, size: Vector3, col: Color, bas := Basis.IDENTITY, r := -1.0, seg := 1) -> void:
	var mn := minf(size.x, minf(size.y, size.z))
	var mb := _m(c, p, _mx(size))
	if r < 0.0:
		r = clampf(mn * 0.15, 0.02, 0.3)
	if mn < 0.045:
		mb.add_xf("box", Transform3D(bas * Basis.from_scale(size), _wp(c, p)), col)
		return
	mb.add_soft(_wp(c, p), size, r, col, bas, seg)


## Kutu çarpışma (dönüş yalnız X ekseni: eğik rampa)
static func _col(c: Dictionary, p: Vector3, size: Vector3, rot_x := 0.0) -> void:
	(c.b as Builder)._collide(_wp(c, p), size, 0.0, Vector3(rot_x, 0, 0) if rot_x != 0.0 else Vector3.ZERO)


## Yumuşak kutu + görünen yüzeyin kendi köşelerinden dışbükey çarpışma (yuvarlak köşede teğet görünmez duvar yok)
static func _solid(c: Dictionary, p: Vector3, size: Vector3, col: Color, r := -1.0, seg := 1) -> void:
	_box(c, p, size, col, Basis.IDENTITY, r, seg)
	var t := MB.new()
	var mn := minf(size.x, minf(size.y, size.z))
	if r < 0.0:
		r = clampf(mn * 0.15, 0.02, 0.3)
	if mn < 0.045:
		_col(c, p, size)
		return
	t.add_soft(Vector3.ZERO, size, r, col, Basis.IDENTITY, seg)
	_hull_pts(c, p, t.verts)


static func _hull_pts(c: Dictionary, p: Vector3, verts: PackedVector3Array) -> void:
	var seen := {}
	var pts := PackedVector3Array()
	for v in verts:
		var k := Vector3i(roundi(v.x * 50.0), roundi(v.y * 50.0), roundi(v.z * 50.0))
		if not seen.has(k):
			seen[k] = true
			pts.append(v)
	var r := 0.0
	for v in pts:
		r = maxf(r, Vector2(v.x, v.z).length())
	(c.b as Builder)._collide_convex(_wp(c, p), pts, r)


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
	_m(c, p, maxf(L, r * 2.0)).add_xf("cyl", Transform3D(Basis(x * r * 2.0, y * L, z * r * 2.0), _wp(c, p)), col, seg)


## Dikey silindir (seg kenarlı) + istenirse kendi köşelerinden çarpışma
static func _cyl(c: Dictionary, p: Vector3, dia: float, h: float, col: Color, seg := 12, solid := false) -> void:
	var mb := _m(c, p, maxf(dia, h))
	mb.add_xf("cyl", Transform3D(Basis.from_scale(Vector3(dia, h, dia)), _wp(c, p)), col, seg)
	if solid:
		var pts := PackedVector3Array()
		for k in seg:
			var a := TAU * k / seg
			for yy in [-h * 0.5, h * 0.5]:
				pts.append(Vector3(sin(a) * dia * 0.5, yy, cos(a) * dia * 0.5))
		var t := MB.new()
		t.add_xf("cyl", Transform3D(Basis.from_scale(Vector3(dia, h, dia)), Vector3.ZERO), col, seg)
		_hull_pts(c, p, t.verts)


## Yatay boru halka (çatı / depo kuşağı)
static func _ring(c: Dictionary, p: Vector3, R: float, rt: float, col: Color, seg := 16, rs := 5) -> void:
	var mb := _m(c, p, R * 2.0)
	var base := mb.verts.size()
	var cw := _wp(c, p)
	for i in seg + 1:
		var a := TAU * i / seg
		var dv := Vector3(sin(a), 0, cos(a))
		for j in rs + 1:
			var b2 := TAU * j / rs
			var nrm := dv * cos(b2) + Vector3.UP * sin(b2)
			mb.verts.append(cw + dv * R + nrm * rt)
			mb.normals.append(nrm)
			mb.colors.append(col)
			mb.uvs.append(Vector2.ZERO)
	for i in seg:
		for j in rs:
			var v0 := base + i * (rs + 1) + j
			var v1 := v0 + rs + 1
			mb.idx.append_array([v0, v0 + 1, v1, v0 + 1, v1 + 1, v1])


## Pencere: kasa + cam / şoji (gece yanar) + denizlik. face: "f" ön (+f), "b" arka, "e" doğu (+u), "w" batı
static func _win(c: Dictionary, face: String, t: float, fv: float, y: float, ww: float, wh: float, glass := MB.WIN_KEY) -> void:
	var nrm: Vector3 = {"f": Vector3(0, 0, 1), "b": Vector3(0, 0, -1), "e": Vector3(1, 0, 0), "w": Vector3(-1, 0, 0)}[face]
	var p := Vector3(t, y, fv) if face in ["f", "b"] else Vector3(fv, y, t)
	var rt := Vector3.UP.cross(nrm).normalized()
	var bs := Basis(rt, Vector3.UP, nrm)
	_box(c, p + nrm * 0.04, Vector3(ww + 0.22, wh + 0.22, 0.1) * Vector3(1, 1, 1), DARK, bs, 0.03)
	_m(c, p, ww).add_xf("box", Transform3D(bs * Basis.from_scale(Vector3(ww, wh, 0.06)), _wp(c, p + nrm * 0.1)), glass)
	_m(c, p, ww).add_xf("box", Transform3D(bs * Basis.from_scale(Vector3(0.05, wh, 0.04)), _wp(c, p + nrm * 0.14)), DARK)
	_box(c, p + nrm * 0.14 + Vector3(0, -wh * 0.5 - 0.12, 0), Vector3(ww + 0.35, 0.1, 0.24), CONC, bs, 0.03)


# ------------------------------------------------------------------ oyuncunun evi
## Küçük daire binası (Naruto'nun dairesi dili): 2 kat sıvalı kütle, önde dolu korkuluklu kat koridoru (balkon), doğuda zeminden
## koridora, batıda koridordan çatıya dış merdiven, düz çatı + turuncu boru saçaklı parapet, merdivenli büyük su deposu, çamaşır ipi.
## ground = (en alçak, en yüksek) zemin (yerel); NAN ise b._ground_off ile ölçülür. Döner: derinlik d (kapı noktası için).
static func home(b: Builder, x: float, n: float, ground := Vector2(NAN, NAN)) -> float:
	var W := 10.0
	var D := 9.0
	var g := ground if not is_nan(ground.x) else b._ground_off(x, n, maxf(W, D) * 0.6)
	var c := _frame_c(b, x, n, g.y)
	# temel: alçak taraf taş dolgu (b.house ile aynı kural) + taş kaide
	if g.y - g.x > 0.25:
		var fb := g.x - g.y - 0.6
		_solid(c, Vector3(0, fb * 0.5, 0), Vector3(W + 0.8, -fb, D + 0.8), STONE, 0.12)
	_solid(c, Vector3(0, 0.25, 0), Vector3(W, 0.5, D), STONE, 0.08)
	var bu0 := -3.6; var bu1 := 3.4      # gövde: u (batıda / doğuda merdiven sütunları)
	var bf0 := -4.5; var bf1 := 3.2      # gövde: f (önde koridor şeridi f 3.2..4.5)
	var cu := (bu0 + bu1) * 0.5; var cf := (bf0 + bf1) * 0.5
	var bw := bu1 - bu0; var bd := bf1 - bf0
	var y0 := 0.5
	var top := y0 + FH * 2.0
	_solid(c, Vector3(cu, y0 + FH, cf), Vector3(bw, FH * 2.0, bd), PLASTER, 0.28, 2)
	_box(c, Vector3(cu, y0 + 0.55, cf), Vector3(bw + 0.08, 1.1, bd + 0.08), PLASTER_D, Basis.IDENTITY, 0.25)   # alt etek
	_box(c, Vector3(cu, y0 + FH, cf), Vector3(bw + 0.18, 0.26, bd + 0.18), PLASTER_D, Basis.IDENTITY, 0.08)   # kat bandı
	# ön cephe (sundurma altında): kapı u = 0 + iki pencere; posta kutuları; üst katta iki daire kapısı + pencereler
	_box(c, Vector3(0, y0 + 1.25, bf1 + 0.05), Vector3(1.6, 2.5, 0.14), DARK, Basis.IDENTITY, 0.03)
	_box(c, Vector3(0, y0 + 1.15, bf1 + 0.1), Vector3(1.3, 2.25, 0.08), WOOD_L)
	_box(c, Vector3(0.45, y0 + 1.1, bf1 + 0.17), Vector3(0.06, 0.24, 0.06), Color(0.85, 0.7, 0.35))
	for k in 3:
		_box(c, Vector3(1.4 + k * 0.42, y0 + 1.35, bf1 + 0.12), Vector3(0.36, 0.3, 0.2), [Color(0.75, 0.2, 0.15), METAL, Color(0.3, 0.45, 0.65)][k], Basis.IDENTITY, 0.03)
	_win(c, "f", -2.4, bf1, y0 + 1.8, 1.4, 1.2)
	_win(c, "f", 2.5, bf1, y0 + 1.8, 0.9, 1.0, MB.SHOJI_KEY)
	var y1 := y0 + FH
	for du in [-2.3, 1.6]:
		_box(c, Vector3(du, y1 + 1.15, bf1 + 0.05), Vector3(1.2, 2.3, 0.14), DARK, Basis.IDENTITY, 0.03)
		_box(c, Vector3(du, y1 + 1.05, bf1 + 0.1), Vector3(0.95, 2.1, 0.08), WOOD_L.lightened(0.1))
		_win(c, "f", du + 1.35, bf1, y1 + 1.8, 0.9, 0.9)
	# kapı yanında saksılar (anime: pencere önü bitkileri)
	for k in 3:
		var pu := 2.9 - k * 0.5
		_cyl(c, Vector3(pu, y1 + 0.2, bf1 + 0.45), 0.36, 0.4, Color(0.62, 0.38, 0.25), 8)
		_m(c, Vector3(pu, y1 + 0.6, bf1 + 0.45), 0.6).add_xf("sphere", Transform3D(Basis.from_scale(Vector3(0.5, 0.45, 0.5)), _wp(c, Vector3(pu, y1 + 0.62, bf1 + 0.45))), Color(0.36, 0.6, 0.28), 8)
	# arka ve yanlar
	for fl in 2:
		var yy := y0 + fl * FH + 1.8
		for t in [-2.2, 0.4, 2.6]:
			_win(c, "b", t, bf0, yy, 1.2, 1.1, MB.WIN_KEY if (fl + int(t)) % 2 == 0 else MB.SHOJI_KEY)
		_win(c, "w", -1.6, bu0, yy, 1.1, 1.1)
		_win(c, "e", -2.0 if fl == 0 else 0.6, bu1, yy, 1.0, 1.0)
	# klima + boru (arka)
	_box(c, Vector3(1.6, y0 + FH + 0.6, bf0 - 0.32), Vector3(0.95, 0.65, 0.5), Color(0.86, 0.87, 0.85), Basis.IDENTITY, 0.05)
	_m(c, Vector3.ZERO, 0.5).add_xf("cyl", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.46, 0.04, 0.46)), _wp(c, Vector3(1.6, y0 + FH + 0.6, bf0 - 0.58))), Color(0.32, 0.33, 0.35), 8)
	_rod(c, Vector3(bu0 + 0.3, y0, bf0 - 0.14), Vector3(bu0 + 0.3, top + 0.4, bf0 - 0.14), 0.09, METAL)
	# 2. kat koridoru (önde, tüm genişlik) + dolu korkuluk duvarı + alt dirsekler
	var cy := y1
	_solid(c, Vector3(0, cy - 0.12, (bf1 + 4.5) * 0.5), Vector3(W, 0.24, 4.5 - bf1), CONC, 0.06)
	_solid(c, Vector3(0, cy + 0.5, 4.38), Vector3(W, 1.0, 0.16), PLASTER, 0.05)
	_box(c, Vector3(0, cy + 1.04, 4.38), Vector3(W + 0.08, 0.1, 0.26), RIM.darkened(0.25), Basis.IDENTITY, 0.03)
	for bu in [-4.2, -1.4, 1.4, 4.2]:
		_box(c, Vector3(bu, cy - 0.45, 3.9), Vector3(0.18, 0.5, 1.1), CONC.darkened(0.1), Basis.IDENTITY, 0.04)
	# doğu merdiveni: zemin (arka) -> koridor (ön)
	_stairs(c, 4.2, -3.9, y0, 2.6, cy)
	_solid(c, Vector3(4.2, cy - 0.12, 2.9), Vector3(1.4, 0.24, 0.6), CONC, 0.05)
	_solid(c, Vector3(4.92, cy + 0.5, 0.2), Vector3(0.14, 1.0, 5.4), PLASTER, 0.04)   # merdiven boşluğu korkuluğu (koridor kotunda, yanda)
	# batı merdiveni: koridor (ön) -> çatı (arka)
	_stairs(c, -4.3, 2.6, cy, -3.9, top)
	_solid(c, Vector3(-4.3, cy - 0.12, 2.9), Vector3(1.4, 0.24, 0.6), CONC, 0.05)
	_solid(c, Vector3(-4.3, top - 0.12, -4.2), Vector3(1.4, 0.24, 0.6), CONC, 0.05)
	# çatı: levha + parapet (merdiven ağzında açıklık) + turuncu boru saçak
	_solid(c, Vector3(cu, top + 0.12, cf), Vector3(bw + 0.4, 0.24, bd + 0.4), CONC, 0.06)
	var pu0 := bu0 - 0.2 + 0.08; var pu1 := bu1 + 0.2 - 0.08
	var pf0 := bf0 - 0.2 + 0.08; var pf1 := bf1 + 0.2 - 0.08
	_solid(c, Vector3(cu, top + 0.6, pf1), Vector3(bw + 0.4, 0.72, 0.16), PLASTER, 0.05)
	_solid(c, Vector3(pu1, top + 0.6, cf), Vector3(0.16, 0.72, bd + 0.4), PLASTER, 0.05)
	_solid(c, Vector3(cu + 0.8, top + 0.6, pf0), Vector3(bw + 0.4 - 1.6, 0.72, 0.16), PLASTER, 0.05)
	_solid(c, Vector3(pu0, top + 0.6, cf + 0.9), Vector3(0.16, 0.72, bd + 0.4 - 1.8), PLASTER, 0.05)   # batı parapeti: arka köşede merdiven ağzı
	for e in [[Vector3(pu0, top + 1.0, pf1), Vector3(pu1, top + 1.0, pf1)], [Vector3(pu1, top + 1.0, pf1), Vector3(pu1, top + 1.0, pf0)],
			[Vector3(pu1, top + 1.0, pf0), Vector3(pu0 + 1.6, top + 1.0, pf0)], [Vector3(pu0, top + 1.0, pf1), Vector3(pu0, top + 1.0, pf0 + 1.8)]]:
		_rod(c, e[0], e[1], 0.17, RIM, 8)
		var mid: Vector3 = (e[0] + e[1]) * 0.5
		var dl: Vector3 = e[1] - e[0]
		_col(c, mid, Vector3(absf(dl.x) + 0.34, 0.34, absf(dl.z) + 0.34))
	# su deposu (büyük, ayaklı, merdivenli) + çamaşır ipi
	var tp := Vector3(1.4, top + 0.24, -1.6)
	for lx in [-0.8, 0.8]:
		for lz in [-0.8, 0.8]:
			_solid(c, tp + Vector3(lx, 0.55, lz), Vector3(0.18, 1.1, 0.18), DARK)
	_cyl(c, tp + Vector3(0, 1.1 + 1.3, 0), 2.6, 2.6, TANK, 14, true)
	_m(c, tp, 3.0).add_xf("cone", Transform3D(Basis.from_scale(Vector3(2.7, 0.5, 2.7)), _wp(c, tp + Vector3(0, 3.95, 0))), TANK.darkened(0.08), 14)
	_ring(c, tp + Vector3(0, 2.6, 0), 1.33, 0.08, Color(0.45, 0.3, 0.2), 16)
	_ring(c, tp + Vector3(0, 1.6, 0), 1.33, 0.08, Color(0.45, 0.3, 0.2), 16)
	for sx in [-0.3, 0.3]:
		_rod(c, tp + Vector3(sx, 0.0, 1.42), tp + Vector3(sx, 3.8, 1.42), 0.03, METAL, 4)
	for k in 9:
		_rod(c, tp + Vector3(-0.3, 0.4 + k * 0.4, 1.42), tp + Vector3(0.3, 0.4 + k * 0.4, 1.42), 0.025, METAL, 4)
	var lz := 1.6
	_rod(c, Vector3(-2.6, top + 0.24, lz), Vector3(-2.6, top + 2.1, lz), 0.05, DARK, 4)
	_rod(c, Vector3(-0.3, top + 0.24, lz), Vector3(-0.3, top + 2.1, lz), 0.05, DARK, 4)
	_rod(c, Vector3(-2.6, top + 2.0, lz), Vector3(-0.3, top + 2.0, lz), 0.015, DARK, 4)
	for k in 3:
		_box(c, Vector3(-2.2 + k * 0.75, top + 1.6, lz), Vector3(0.6, 0.75, 0.03), [Color(0.95, 0.55, 0.2), Color(0.95, 0.95, 0.92), Color(0.3, 0.45, 0.75)][k])
	# köy kayıtları (b.house'un yaptığı): ayak izi, peyzaj, çatı noktası
	b.last_house = {"w": W, "d": D}
	b.last_floors = 2
	b.house_ok = true
	var yo := b.yoff
	b._record_house(x, n, W, D, 0.0, g.y, "konoha")
	b.yoff = yo
	if b.key != "":
		if not Builder.roof_points.has(b.key):
			Builder.roof_points[b.key] = []
		Builder.roof_points[b.key].append(_wp(c, Vector3(cu, top + 0.3, cf)))
	return D


## Dış merdiven kolu: (u, fa, ya) -> (u, fb, yb); basamaklar + görünen taşıyıcı levha (= çarpışma) + ince küpeşte
static func _stairs(c: Dictionary, u: float, fa: float, ya: float, fb: float, yb: float) -> void:
	var run := fb - fa
	var rise := yb - ya
	var L := sqrt(run * run + rise * rise)
	var ns := int(absf(rise) / 0.2)
	for k in ns:
		var t := (k + 0.5) / ns
		_box(c, Vector3(u, ya + t * rise - 0.06, fa + t * run), Vector3(1.3, 0.12, absf(run) / ns + 0.04), CONC.lightened(0.05))
	var ang := rad_to_deg(atan2(rise, absf(run))) * (1.0 if run < 0.0 else -1.0)
	var mid := Vector3(u, (ya + yb) * 0.5 - 0.22, (fa + fb) * 0.5)
	_box(c, mid, Vector3(1.3, 0.22, L), CONC.darkened(0.12), Basis(Vector3.RIGHT, deg_to_rad(ang)), 0.04)
	_col(c, mid + Vector3(0, 0.08, 0), Vector3(1.3, 0.3, L), ang)
	for sx in [-0.62, 0.62]:
		_rod(c, Vector3(u + sx, ya + 0.95, fa), Vector3(u + sx, yb + 0.95, fb), 0.035, METAL, 4)
		for k in 3:
			var t2 := (k + 0.5) / 3.0
			_rod(c, Vector3(u + sx, ya + t2 * rise, fa + t2 * run), Vector3(u + sx, ya + t2 * rise + 0.95, fa + t2 * run), 0.025, METAL, 4)


# ------------------------------------------------------------------ inşaat alanı
## Yarım kalmış ev: taş temel + ahşap iskelet (direk, kiriş, ikinci kat kirişleri), yarım sıva duvar; önde ahşap iskele (2 kat kalas
## + çapraz bağ + iple bağlı direkler), kereste yığını, beton blok paleti, kum yığını, el arabası, çimento torbaları, merdiven.
static func construction(b: Builder, x: float, n: float, gy: float) -> void:
	var c := _frame_c(b, x, n, gy)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	# temel + iskelet
	_solid(c, Vector3(-1.0, 0.2, -0.5), Vector3(9.0, 0.4, 6.4), STONE, 0.08)
	var pw := WOOD_L
	var us := [-5.2, -1.0, 3.2]
	var fs := [-3.4, 2.4]
	for u in us:
		for f in fs:
			_solid(c, Vector3(u, 0.4 + 2.9, f), Vector3(0.22, 5.8, 0.22), pw, 0.03)
	for f in fs:
		for yy in [3.4, 6.1]:
			_solid(c, Vector3(-1.0, yy, f), Vector3(8.8, 0.24, 0.24), pw.darkened(0.08), 0.03)
	for u in us:
		_solid(c, Vector3(u, 3.4, -0.5), Vector3(0.24, 0.24, 6.2), pw.darkened(0.08), 0.03)
	for k in 5:   # ikinci kat döşeme kirişleri (bir kısmı)
		_box(c, Vector3(-4.4 + k * 1.0, 3.58, -0.5), Vector3(0.14, 0.12, 6.0), pw)
	_solid(c, Vector3(-3.1, 1.4, -3.4), Vector3(4.0, 2.0, 0.2), Color(0.9, 0.86, 0.76), 0.04)   # yarım sıva duvar (arka)
	_solid(c, Vector3(-5.2, 1.0, -0.5), Vector3(0.2, 1.2, 5.6), Color(0.9, 0.86, 0.76), 0.04)
	_rod(c, Vector3(-1.0, 3.55, 2.4), Vector3(3.2, 6.0, 2.4), 0.05, pw.darkened(0.2), 4)   # çapraz bağ
	# ön iskele: direkler (iple bağlı), iki kat kalas, korkuluk
	var sf := 3.6
	for u in [-5.0, -1.0, 3.0]:
		_rod(c, Vector3(u, 0.0, sf), Vector3(u, 6.2, sf), 0.09, Color(0.62, 0.48, 0.3), 6)
		_col(c, Vector3(u, 3.1, sf), Vector3(0.18, 6.2, 0.18))
		for yy in [1.95, 4.15]:
			_cyl(c, Vector3(u, yy, sf), 0.24, 0.18, Color(0.82, 0.74, 0.55), 6)   # ip bağı
		_rod(c, Vector3(u, 0.0, sf + 0.9), Vector3(u, 6.0, sf + 0.9), 0.07, Color(0.62, 0.48, 0.3), 6)
		_col(c, Vector3(u, 3.0, sf + 0.9), Vector3(0.14, 6.0, 0.14))
	for yy in [2.0, 4.2]:
		for k in 3:
			_solid(c, Vector3(-1.0, yy, sf + 0.15 + k * 0.3), Vector3(8.4, 0.08, 0.28), Color(0.6, 0.46, 0.28).lightened(k * 0.04), 0.02)
		_rod(c, Vector3(-5.0, yy + 1.0, sf + 0.9), Vector3(3.0, yy + 1.0, sf + 0.9), 0.04, Color(0.55, 0.42, 0.26), 4)
	_rod(c, Vector3(-5.0, 0.2, sf + 0.9), Vector3(-1.0, 4.2, sf + 0.9), 0.04, Color(0.55, 0.42, 0.26), 4)
	_rod(c, Vector3(-1.0, 0.2, sf + 0.9), Vector3(3.0, 4.2, sf + 0.9), 0.04, Color(0.55, 0.42, 0.26), 4)
	# iskeleye dayalı merdiven
	var la := Vector3(4.0, 0.0, sf + 1.6); var lb := Vector3(3.4, 2.1, sf + 0.6)
	for sx in [-0.25, 0.25]:
		_rod(c, la + Vector3(sx, 0, 0), lb + Vector3(sx, 0, 0), 0.035, WOOD_L, 4)
	for k in 6:
		var t := (k + 0.5) / 6.0
		var q := la.lerp(lb, t)
		_rod(c, q + Vector3(-0.25, 0, 0), q + Vector3(0.25, 0, 0), 0.025, WOOD_L, 4)
	# kereste yığını (doğu)
	for row in 3:
		for k in 5 - row:
			_box(c, Vector3(7.0 + (k - (4 - row) * 0.5) * 0.34, 0.15 + row * 0.24, -1.6), Vector3(0.3, 0.22, 4.2), WOOD_L.darkened(rng.randf() * 0.15), Basis.IDENTITY, 0.02)
	_col(c, Vector3(7.0, 0.38, -1.6), Vector3(1.75, 0.76, 4.2))
	for k in 2:
		_box(c, Vector3(7.0 + (k - 0.5) * 1.2, 0.05, -1.6 + (k - 0.5) * 3.2), Vector3(0.12, 0.1, 0.12), DARK)
	# beton blok paleti
	_solid(c, Vector3(6.6, 0.07, 2.2), Vector3(1.6, 0.14, 1.2), WOOD.lightened(0.2), 0.02)
	for ly in 3:
		for k in 3:
			for j in 2:
				_box(c, Vector3(6.1 + k * 0.5, 0.24 + ly * 0.21, 1.9 + j * 0.6), Vector3(0.46, 0.19, 0.56), CONC.darkened(rng.randf() * 0.08), Basis.IDENTITY, 0.02)
	_col(c, Vector3(6.6, 0.45, 2.2), Vector3(1.5, 0.66, 1.2))
	# kum yığını (koni, kendi köşelerinden çarpışma) + kürek
	var sp := Vector3(-8.0, 0.0, 1.5)
	var mb := _m(c, sp, 3.0)
	mb.add_xf("cone", Transform3D(Basis.from_scale(Vector3(3.0, 1.2, 3.0)), _wp(c, sp + Vector3(0, 0.6, 0))), SAND, 12)
	var t2 := MB.new()
	t2.add_xf("cone", Transform3D(Basis.from_scale(Vector3(3.0, 1.2, 3.0)), Vector3.ZERO), SAND, 12)
	_hull_pts(c, sp + Vector3(0, 0.6, 0), t2.verts)
	_rod(c, sp + Vector3(0.6, 0.9, 0.2), sp + Vector3(1.4, 2.0, 0.5), 0.03, WOOD_L, 4)
	_box(c, sp + Vector3(0.5, 0.75, 0.15), Vector3(0.26, 0.34, 0.04), METAL, Basis(Vector3(0, 0, 1), 0.6))
	# çimento torbaları
	for k in 4:
		_box(c, Vector3(-7.6 + (k % 2) * 0.75, 0.15 + (k / 2) * 0.28, -2.4), Vector3(0.7, 0.28, 0.48), Color(0.86, 0.84, 0.78), Basis.IDENTITY, 0.1, 1)
		_col(c, Vector3(-7.6 + (k % 2) * 0.75, 0.15 + (k / 2) * 0.28, -2.4), Vector3(0.66, 0.26, 0.44))
	# el arabası
	var wp := Vector3(-6.2, 0.0, 4.4)
	_m(c, wp, 1.6).add_xf("frustum", Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(1.0, 0.45, 0.8)), _wp(c, wp + Vector3(0, 0.62, 0))), Color(0.3, 0.45, 0.6), 8)
	_m(c, wp, 0.6).add_xf("cyl", Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5) * Basis.from_scale(Vector3(0.44, 0.1, 0.44)), _wp(c, wp + Vector3(0, 0.22, -0.55))), DARK, 10)
	var tw := MB.new()
	tw.add_xf("frustum", Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(1.0, 0.45, 0.8)), Vector3.ZERO), DARK, 8)
	_hull_pts(c, wp + Vector3(0, 0.62, 0), tw.verts)
	for sx in [-0.3, 0.3]:
		_rod(c, wp + Vector3(sx, 0.22, -0.55), wp + Vector3(sx, 0.62, 0.9), 0.03, DARK, 4)
		_rod(c, wp + Vector3(sx, 0.4, 0.35), wp + Vector3(sx, 0.0, 0.45), 0.025, DARK, 4)


# ------------------------------------------------------------------ park
## Oyun parkı: salıncak (A çerçeve, iki oturak), kum havuzu (ahşap kenar + oyuncak kova), kenarında halka oturaklı ağaç, eski bank
## yerlerinde ahşap banklar (yeşil ayaklı), iki park feneri. gyf(x, n) -> yerel zemin yüksekliği.
static func park(b: Builder, x: float, n: float, gyf: Callable) -> void:
	# salıncak (kuzeybatı)
	var sx0 := -11.0; var sf0 := -6.0
	var c := _frame_c(b, x + sx0, n - sf0, float(gyf.call(x + sx0, n - sf0)))
	var post := Color(0.85, 0.3, 0.22)
	for su in [-2.4, 2.4]:
		for sfo in [-0.9, 0.9]:
			_rod(c, Vector3(su, 0, sfo), Vector3(su, 2.6, 0), 0.08, post, 6)
			# bacak başına kendi eğik çarpışması (iki bacak arası boş)
			var Lg := Vector2(0.9, 2.6).length()
			_col(c, Vector3(su, 1.3, sfo * 0.5), Vector3(0.1, Lg, 0.1), rad_to_deg(atan2(-sfo, 2.6)))
	_rod(c, Vector3(-2.6, 2.62, 0), Vector3(2.6, 2.62, 0), 0.08, post.darkened(0.15), 8)
	_col(c, Vector3(0, 2.62, 0), Vector3(5.2, 0.18, 0.18))
	for su in [-1.0, 1.0]:
		for o in [-0.25, 0.25]:
			_rod(c, Vector3(su + o, 2.58, 0), Vector3(su + o, 0.55, 0), 0.012, METAL, 4)
		_box(c, Vector3(su, 0.52, 0), Vector3(0.62, 0.06, 0.26), Color(0.95, 0.8, 0.3))
	# kum havuzu (kuzeydoğu)
	var kx := 11.0; var kf := -5.0
	c = _frame_c(b, x + kx, n - kf, float(gyf.call(x + kx, n - kf)))
	for e in [[Vector3(0, 0.15, -2.0), Vector3(4.3, 0.3, 0.3)], [Vector3(0, 0.15, 2.0), Vector3(4.3, 0.3, 0.3)],
			[Vector3(-2.0, 0.15, 0), Vector3(0.3, 0.3, 3.7)], [Vector3(2.0, 0.15, 0), Vector3(0.3, 0.3, 3.7)]]:
		_solid(c, e[0], e[1], WOOD_L, 0.04)
	_box(c, Vector3(0, 0.08, 0), Vector3(3.7, 0.12, 3.7), SAND, Basis.IDENTITY, 0.04)
	_m(c, Vector3.ZERO, 1.2).add_xf("hemi", Transform3D(Basis.from_scale(Vector3(1.2, 0.5, 1.0)), _wp(c, Vector3(-0.6, 0.12, 0.5))), SAND.darkened(0.06), 10)
	_cyl(c, Vector3(0.9, 0.3, -0.6), 0.3, 0.32, Color(0.25, 0.5, 0.85), 8)
	_rod(c, Vector3(0.75, 0.45, -0.6), Vector3(1.05, 0.45, -0.6), 0.01, DARK, 4)
	# halka oturaklı ağaç (güneyde değil kuzeyde: top oyunu ve güvercin alanı boş kalsın)
	var tx := 0.0; var tf := -14.0
	var tgy := float(gyf.call(x + tx, n - tf))
	c = _frame_c(b, x + tx, n - tf, tgy)
	var trng := RandomNumberGenerator.new()
	trng.seed = 5150
	b.tree(x + tx, n - tf, 1.25, trng, tgy)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var dv := Vector3(sin(a), 0, cos(a))
		var bs := Basis(Vector3.UP, a)
		_box(c, dv * 2.0 + Vector3(0, 0.45, 0), Vector3(1.6, 0.08, 0.5), WOOD_L, bs, 0.02)
		_box(c, dv * 2.0 + Vector3(0, 0.22, 0), Vector3(0.1, 0.44, 0.4), WOOD, bs)
		(c.b as Builder)._collide(_wp(c, dv * 2.0 + Vector3(0, 0.45, 0)), Vector3(1.6, 0.08, 0.5), rad_to_deg(a))
		(c.b as Builder)._collide(_wp(c, dv * 2.0 + Vector3(0, 0.22, 0)), Vector3(0.1, 0.44, 0.4), rad_to_deg(a))
	# banklar: eski yerlerde (yerel f 30), oturma yüzü kuzeye (park içine)
	for k in 4:
		var bu := -20.0 + k * 13.0
		c = _frame_c(b, x + bu, n - 30.0, float(gyf.call(x + bu, n - 30.0)))
		_box(c, Vector3(0, 0.45, 0), Vector3(2.2, 0.07, 0.48), WOOD_L, Basis.IDENTITY, 0.02)
		for j in 2:
			_box(c, Vector3(0, 0.72 + j * 0.2, 0.26), Vector3(2.2, 0.12, 0.05), WOOD_L)
		for su in [-0.9, 0.9]:
			_box(c, Vector3(su, 0.22, 0), Vector3(0.08, 0.44, 0.44), Color(0.2, 0.36, 0.24))
			_box(c, Vector3(su, 0.68, 0.26), Vector3(0.06, 0.5, 0.06), Color(0.2, 0.36, 0.24))
		_col(c, Vector3(0, 0.45, 0), Vector3(2.2, 0.07, 0.48))
		for j in 2:
			_col(c, Vector3(0, 0.72 + j * 0.2, 0.26), Vector3(2.2, 0.12, 0.05))
		for su in [-0.9, 0.9]:
			_col(c, Vector3(su, 0.22, 0), Vector3(0.08, 0.44, 0.44))
	# park fenerleri
	for lp in [Vector2(-6.0, 22.0), Vector2(7.0, 22.0)]:
		c = _frame_c(b, x + lp.x, n - lp.y, float(gyf.call(x + lp.x, n - lp.y)))
		_cyl(c, Vector3(0, 0.15, 0), 0.4, 0.3, STONE, 8, true)
		_rod(c, Vector3(0, 0.3, 0), Vector3(0, 3.2, 0), 0.06, DARK, 6)
		_col(c, Vector3(0, 1.75, 0), Vector3(0.08, 2.9, 0.08))
		_box(c, Vector3(0, 3.35, 0), Vector3(0.36, 0.42, 0.36), Color(1.0, 0.9, 0.6), Basis.IDENTITY, 0.04)
		_box(c, Vector3(0, 3.62, 0), Vector3(0.5, 0.1, 0.5), DARK, Basis.IDENTITY, 0.03)

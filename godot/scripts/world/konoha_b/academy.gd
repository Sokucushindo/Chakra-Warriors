extends RefCounted
## Konoha Ninja Akademisi — elle 3B model (2026-12-03).
## Kaynak: refs/konoha/Academy.png (sokak tarafı: turuncu kiremitli alçak ön kanat, kırmızı silindir ana bina + iki kiremit etek,
## tepede kıvrık boynuzlar, 火 levhası, mavi etekli beyaz kule), _tmp/bld/academy/ref/Ninja_Academy.png (avlu girişi: pembe
## giriş bloğu, iki yarım kiremit saçak, yuvarlak 忍 levhası; katlar arası kiremit saçak bantlı iki katlı kanat).
## Yerel eksen: u sağ (dn=-1'de doğu), f ön (avluya doğru), y yukarı. Builder yereli: (x + s*u, y, n - s*f), s = 1 (dn<0) / -1.
##
## BAĞLANTI NOKTALARI (yerel u, f; eski build_konoha.gd Akademi bölümüyle aynı ayak izi 100 x 34):
##  - giriş kapısı / iç mekân tetikleyicisi: (0, 19)  (eski _door(ax, an-19)); giriş bloğu önü f=19.9, basamak f 21.4'e kadar
##  - ön cephe f=17 (u -50..50), arka cephe f=-17, yan cepheler u=±50
##  - arka kapılar (bahçe patikası): (-30, -17) ve (32, -17)
##  - silindir ana bina merkezi (14, -2) r 17 (arka cepheden 2 m taşar), beyaz kule (-22, -3) r 6.6
##  - bu dosya arka / yan cepheleri de kurar: _academy_back içindeki FacadeKit.dress / back_door / silindir pencereleri gereksiz
##    (alet kulübesi ve bostan ayrı kalabilir)

const TAN := Color(0.84, 0.66, 0.42)
const TAN_D := Color(0.66, 0.5, 0.32)
const STONE := Color(0.6, 0.57, 0.52)
const TILE := Color(0.92, 0.56, 0.2)
const TILE_RIB := Color(0.97, 0.65, 0.28)
const TILE_EDGE := Color(0.6, 0.31, 0.14)
const RED := Color(0.74, 0.2, 0.16)
const RED_D := Color(0.55, 0.14, 0.11)
const WHITE := Color(0.93, 0.93, 0.9)
const WOOD := Color(0.38, 0.26, 0.16)
const PIPE := Color(0.62, 0.63, 0.65)
const HORN := Color(0.66, 0.74, 0.8)
const SKY := Color(0.3, 0.56, 0.68)
const SKY_RIB := Color(0.42, 0.68, 0.78)
const BAND := Color(0.62, 0.3, 0.24)
const DARK := Color(0.17, 0.15, 0.17)
const PINK := Color(0.86, 0.52, 0.48)
const C_U := 14.0
const C_F := -2.0
const C_R := 17.0
const T_U := -22.0
const T_F := -3.0
## ön kanat tek eğimli çatı parçaları: [u0, u1, arka (duvar dibi) y, saçak y]; sol uç (-50..-37) ayrı alınlıklı blok
const SEGS := [[-37.0, -12.0, 12.6, 9.0], [-12.0, 12.0, 13.2, 9.4], [12.0, 50.0, 12.6, 9.0]]


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var s := 1.0 if dn < 0.0 else -1.0
	var bas := Basis.IDENTITY if dn < 0.0 else Basis(Vector3.UP, PI)
	var c := {"b": b, "T": Transform3D(bas, b.w(Vector3(x, 0, n))), "yaw": 0.0 if dn < 0.0 else 180.0, "x": x, "n": n, "s": s}
	_front_wing(c)
	_back_wing(c)
	_porch(c)
	_rotunda(c)
	_tower(c)
	_roof_gear(c)


# ------------------------------------------------------------------ temel yardımcılar (yerel u, y, f)
static func _wp(c: Dictionary, p: Vector3) -> Vector3:
	return (c.T as Transform3D) * p


static func _bl(c: Dictionary, p: Vector3) -> Vector3:   # Builder yereli (kanji için)
	return Vector3(c.x + c.s * p.x, p.y, c.n - c.s * p.z)


static func _m(c: Dictionary, p: Vector3, sz: float) -> MB:
	return (c.b as Builder)._mb(_wp(c, p), sz)


static func _mx(v: Vector3) -> float:
	return maxf(v.x, maxf(v.y, v.z))


static func _bev(c: Dictionary, p: Vector3, size: Vector3, bv: float, col: Color, bas := Basis.IDENTITY) -> void:
	_soft(c, p, size, col, bas, bv)


static func _box(c: Dictionary, p: Vector3, size: Vector3, col: Color, bas := Basis.IDENTITY) -> void:
	_soft(c, p, size, col, bas, 0.0)


## Yumuşak kenarlı kutu (BRIEF "yumuşak kenar"): r ≈ en ince kenarın %15'i (en az rmin), 0.02..0.35; kalın kütlede seg 2;
## 25 cm'den ince şeritler (derz, çıta, mertek, boru kelepçesi) ve 0.8 m'den küçük süsler düz kutu (90 bin üçgen bütçesi)
static func _soft(c: Dictionary, p: Vector3, size: Vector3, col: Color, bas: Basis, rmin: float) -> void:
	var mn := minf(size.x, minf(size.y, size.z))
	var mb := _m(c, p, _mx(size))
	var xb := (c.T as Transform3D).basis * bas
	if mn < 0.25 or _mx(size) < 0.8:   # ince çıta / küçük süs: düz kutu (üçgen bütçesi)
		mb.add_xf("box", Transform3D(xb * Basis.from_scale(size), _wp(c, p)), col)
		return
	var r := clampf(maxf(rmin, mn * 0.15), 0.02, 0.35)
	mb.add_soft(_wp(c, p), size, r, col, xb, 2 if mn >= 1.5 else 1)


## z ekseni s yönünde, y ekseni up'a en yakın dik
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


## Döner yüzey (profil Vector2(r, y), alttan üste dış yüze bakacak sırada); hard = köşeler keskin
static func _rev(c: Dictionary, ctr: Vector3, prof: Array, col: Color, seg := 32, hard := true) -> void:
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


## Dışbükey prizma: ax=0 -> kesit Vector2(y, f), u a0..a1 boyunca; ax=2 -> kesit Vector2(u, y), f a0..a1 boyunca.
## Yüzler gövde merkezine göre dışa çevrilir (add_slab 4 köşeli kesitte boş kalıyordu).
static func _prism(c: Dictionary, pts: Array, a0: float, a1: float, ax: int, col: Color) -> void:
	var R: Array = []
	for k in [a0, a1]:
		var ring: Array = []
		for p in pts:
			ring.append(_wp(c, Vector3(k, p.x, p.y)) if ax == 0 else _wp(c, Vector3(p.x, p.y, k)))
		R.append(ring)
	var cen := Vector3.ZERO
	for r in R:
		for q in r:
			cen += q
	cen /= float(pts.size() * 2)
	var mb: MB = (c.b as Builder)._mb(cen, INF)
	_face(mb, R[0], cen, col)
	_face(mb, R[1], cen, col)
	var n := pts.size()
	for i in n:
		var j := (i + 1) % n
		_face(mb, [R[0][i], R[0][j], R[1][j], R[1][i]], cen, col)


static func _face(mb: MB, pts: Array, body: Vector3, col: Color) -> void:
	var fc := Vector3.ZERO
	for q in pts:
		fc += q
	fc /= float(pts.size())
	var nv: Vector3 = ((pts[1] - pts[0]).cross(pts[2] - pts[0])).normalized()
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


static func _col(c: Dictionary, p: Vector3, size: Vector3, bas := Basis.IDENTITY) -> void:
	var b: Builder = c.b
	if bas == Basis.IDENTITY:
		b._collide(_wp(c, p), size, c.yaw)
		return
	var wb: Basis = (c.T as Transform3D).basis * bas
	var pts := PackedVector3Array()
	for sx in [-0.5, 0.5]:
		for sy in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				pts.append(wb * Vector3(sx * size.x, sy * size.y, sz * size.z))
	b._collide_convex(_wp(c, p), pts, maxf(size.x, size.z) * 0.5)


## Kiremit düzlemi: A-B üst kenar, D aşağı eğim vektörü (saçak taşması dahil). Pahlı levha + eğim boyunca oluk sırtları
## + (noses) sırt uçlarında yuvarlak kiremit ağızları + saçak tahtası.
static func _tiles(c: Dictionary, A: Vector3, B: Vector3, D: Vector3, step := 0.9, col := TILE, rib := TILE_RIB, solid := true, noses := true, fascia := true) -> void:
	var ab := B - A
	var W := ab.length()
	var x := ab / W
	var nv := x.cross(D).normalized()
	if nv.y < 0.0:
		nv = -nv
	var bas := Basis(x, nv, x.cross(nv))
	var L := D.length()
	var th := 0.3
	var ctr := (A + B) * 0.5 + D * 0.5 + nv * (th * 0.5)
	_bev(c, ctr, Vector3(W, th, L), 0.06, col, bas)
	if solid:
		_col(c, ctr + D / L * 0.07 - nv * 0.1, Vector3(W, 0.6, L + 0.14), bas)   # saçak tahtası / kiremit ağızları dahil
	var k := maxi(1, int(W / step))
	var dn := D / L
	for i in k:
		var a := A + x * ((i + 0.5) * W / k) + nv * (th + 0.06)
		_beam(c, a, a + D, nv, 0.24, 0.13, rib)
		if noses:
			_rod(c, a + D - dn * 0.08, a + D + dn * 0.1, 0.12, rib, 6)
	if fascia:
		var lo := A + D - nv * 0.02 + dn * 0.02
		_beam(c, lo, lo + ab, nv, 0.26, 0.5, TILE_EDGE, 0.05)


## Döner kiremit etek (silindirin çevresinde): üst yüz, alt (sofit), saçak bandı, sırtlar, çarpışma (kesik koni)
static func _skirt(c: Dictionary, ctr: Vector3, r_in: float, r_out: float, y_in: float, y_out: float, col: Color, rib: Color, ribs: int, seg := 48, noses := false) -> void:
	_rev(c, ctr, [Vector2(r_out, y_out), Vector2(r_in, y_in)], col, seg)
	_rev(c, ctr, [Vector2(r_in, y_in - 0.45), Vector2(r_out, y_out - 0.35)], col.darkened(0.25), seg)
	_rev(c, ctr, [Vector2(r_out + 0.06, y_out - 0.6), Vector2(r_out + 0.06, y_out + 0.08)], TILE_EDGE if col == TILE else col.darkened(0.45), seg)
	var dr := r_in - r_out
	var dy := y_in - y_out
	var nl := Vector2(dy, -dr).normalized()
	for i in ribs:
		var a := TAU * i / ribs
		var e := Vector3(sin(a), 0, cos(a))
		var nv := e * nl.x + Vector3.UP * nl.y
		var p0 := ctr + e * (r_out - 0.05) + Vector3.UP * y_out + nv * 0.07
		var p1 := ctr + e * r_in + Vector3.UP * y_in + nv * 0.07
		_beam(c, p0, p1, nv, 0.26, 0.13, rib)
		if noses:
			var dd := (p0 - p1).normalized()
			_rod(c, p0 - dd * 0.06, p0 + dd * 0.12, 0.12, rib, 6)
	var hp := PackedVector3Array()   # 16'gen yerine sık ve kenar halkasını da kapsayan kabuk (iç teğet çokgen kenarda boşluk bırakıyordu)
	var cy := (y_in + y_out) * 0.5
	for i in 40:
		var a := TAU * i / 40.0
		var rb := r_out + 0.04
		hp.append((c.T as Transform3D).basis * Vector3(sin(a) * rb, y_out - 0.6 - cy, cos(a) * rb))
		hp.append((c.T as Transform3D).basis * Vector3(sin(a) * rb, y_out + 0.08 - cy, cos(a) * rb))
		hp.append((c.T as Transform3D).basis * Vector3(sin(a) * r_in, y_in - cy, cos(a) * r_in))
	(c.b as Builder)._collide_convex(_wp(c, ctr + Vector3.UP * cy), hp, r_out)


static func _ring(c: Dictionary, ctr: Vector3, r: float, y: float, rad: float, col: Color, k := 32) -> void:
	for i in k:
		var a0 := TAU * i / k
		var a1 := TAU * (i + 1) / k
		_rod(c, ctr + Vector3(sin(a0) * r, y, cos(a0) * r), ctr + Vector3(sin(a1) * r, y, cos(a1) * r), rad, col, 6)


## Ahşap çerçeveli pencere: dört pahlı çerçeve çubuğu + taşan denizlik + cam + kayıt (orta dikme, üst kayıt)
static func _win(c: Dictionary, p: Vector3, nrm: Vector3, w: float, h: float, frame := WOOD, glass := MB.WIN_KEY, cross := true) -> void:
	var x := Vector3.UP.cross(nrm).normalized()
	var bas := Basis(x, Vector3.UP, nrm)
	var fd := 0.22
	var t := 0.16
	_box(c, p + nrm * fd * 0.5 + Vector3.UP * (h * 0.5 + t * 0.5), Vector3(w + t * 2.0, t, fd), frame, bas)
	_bev(c, p + nrm * (fd * 0.5 + 0.06) - Vector3.UP * (h * 0.5 + t * 0.6), Vector3(w + t * 2.0 + 0.3, t * 1.2, fd + 0.14), 0.04, frame, bas)
	for sx in [-1.0, 1.0]:
		_box(c, p + nrm * fd * 0.5 + x * sx * (w * 0.5 + t * 0.5), Vector3(t, h, fd), frame, bas)
	_box(c, p + nrm * 0.03, Vector3(w, h, 0.04), glass, bas)
	if cross:
		_box(c, p + nrm * 0.08, Vector3(0.08, h, 0.05), frame, bas)
		_box(c, p + nrm * 0.08 + Vector3.UP * h * 0.18, Vector3(w, 0.07, 0.05), frame, bas)


## Küçük kare menfez / küçük pencere (ref: duvarlardaki ikili koyu kareler)
static func _vent(c: Dictionary, p: Vector3, nrm: Vector3, w := 0.5, h := 0.42, frame := TAN_D) -> void:
	var x := Vector3.UP.cross(nrm).normalized()
	var bas := Basis(x, Vector3.UP, nrm)
	_box(c, p + nrm * 0.04, Vector3(w + 0.16, h + 0.16, 0.08), frame, bas)
	_box(c, p + nrm * 0.1, Vector3(w, h, 0.04), DARK, bas)


## Cephe dili: kaide, köşe / ara pilastrlar, saçak altı kornişi, yatay boru (flanşlı) + iniş boruları.
## p0: cephenin sol alt ucu (dışarıdan bakınca), dx: cephe boyunca birim, nrm: dışa normal, L: boy, H: duvar yüksekliği
static func _wall(c: Dictionary, p0: Vector3, dx: Vector3, nrm: Vector3, L: float, H: float, pil: Array, pipe_y: float, drops: Array, skip: Array) -> void:
	var bas := Basis(dx, Vector3.UP, nrm)
	_bev(c, p0 + dx * L * 0.5 + Vector3.UP * 0.35 + nrm * 0.06, Vector3(L + 0.3, 0.7, 0.32), 0.06, STONE, bas)
	_bev(c, p0 + dx * L * 0.5 + Vector3.UP * (H - 0.28) + nrm * 0.1, Vector3(L + 0.2, 0.5, 0.36), 0.06, TAN_D, bas)
	for t in pil:
		_bev(c, p0 + dx * float(t) + Vector3.UP * (H * 0.5) + nrm * 0.1, Vector3(0.7, H - 0.3, 0.3), 0.08, TAN.darkened(0.06), bas)
		var pc := p0 + dx * float(t) + Vector3.UP * (H * 0.5) + nrm * 0.1
		_col(c, pc, Vector3(absf(dx.x) * 0.7 + absf(nrm.x) * 0.3, H - 0.3, absf(dx.z) * 0.7 + absf(nrm.z) * 0.3))   # köşe / ara pilastr katı
	if pipe_y > 0.0:
		var runs: Array = [[0.4, L - 0.4]]
		for sk in skip:
			var nr: Array = []
			for r in runs:
				if sk[1] <= r[0] or sk[0] >= r[1]:
					nr.append(r)
				else:
					if sk[0] > r[0]:
						nr.append([r[0], sk[0]])
					if sk[1] < r[1]:
						nr.append([sk[1], r[1]])
			runs = nr
		for r in runs:
			var a: Vector3 = p0 + dx * float(r[0]) + Vector3.UP * pipe_y + nrm * 0.42
			var e: Vector3 = p0 + dx * float(r[1]) + Vector3.UP * pipe_y + nrm * 0.42
			_rod(c, a, e, 0.17, PIPE, 8)
			_col(c, (a + e) * 0.5 - nrm * 0.21, Vector3(absf((e - a).dot(Vector3(1, 0, 0))) + 0.34, 0.5, absf((e - a).dot(Vector3(0, 0, 1))) + 0.34) + Vector3(absf(nrm.x), 0, absf(nrm.z)) * 0.42)   # boru katı (duvara kadar)
			var nf := int((float(r[1]) - float(r[0])) / 5.0)
			for k in nf + 1:
				var q := a.lerp(e, float(k) / maxf(1.0, nf))
				_rod(c, q - dx * 0.08, q + dx * 0.08, 0.24, PIPE.darkened(0.12), 8)
				_box(c, q - nrm * 0.22, Vector3(0.12, 0.12, 0.4), PIPE.darkened(0.25), bas)
	for t in drops:
		var top: Vector3 = p0 + dx * float(t) + Vector3.UP * (H - 0.5) + nrm * 0.36
		_rod(c, top, p0 + dx * float(t) + Vector3.UP * 0.15 + nrm * 0.36, 0.13, PIPE, 8)
		(c.b as Builder)._collide_cyl(_wp(c, p0 + dx * float(t) + Vector3.UP * (H * 0.5) + nrm * 0.36), 0.18, H)
		_rod(c, top + Vector3.UP * 0.05, top + Vector3.UP * 0.05 - nrm * 0.36, 0.11, PIPE, 6)
		_box(c, p0 + dx * float(t) + Vector3.UP * 0.18 + nrm * 0.5, Vector3(0.36, 0.12, 0.36), PIPE.darkened(0.2), bas)


# ------------------------------------------------------------------ ön kanat (tek kat, tek eğimli kiremit çatı parçaları)
static func _front_wing(c: Dictionary) -> void:
	var b: Builder = c.b
	for sg in SEGS:
		var u0: float = sg[0]; var u1: float = sg[1]; var yb: float = sg[2]; var ye: float = sg[3]
		var um := (u0 + u1) * 0.5
		_prism(c, [Vector2(0, 0), Vector2(0, 17), Vector2(ye, 17), Vector2(yb, 0)], u0, u1, 0, TAN)
		_col(c, Vector3(um, ye * 0.5, 8.5), Vector3(u1 - u0, ye, 17.0))
		var ov := 1.3
		var A := Vector3(u0 - 0.4, yb, 0.0)
		var B := Vector3(u1 + 0.4, yb, 0.0)
		_tiles(c, A, B, Vector3(0, -(yb - ye) * (17.0 + ov) / 17.0, 17.0 + ov), 0.9)
		_bev(c, Vector3(um, yb + 0.25, 0.2), Vector3(u1 - u0 + 0.8, 0.35, 0.5), 0.06, TILE_EDGE)   # duvar dibi kenet
		# açıkta kalan parça ucuna eğik saçak tahtası (komşudan yüksek olan orta parça ve sağ uç)
		for side in [u0, u1]:
			var nb_h := 0.0
			for o in SEGS:
				if absf(float(o[0]) - side) < 0.1 or absf(float(o[1]) - side) < 0.1:
					if o != sg:
						nb_h = float(o[2])
			if side == -37.0:
				nb_h = 99.0   # alınlıklı blok kapatıyor
			if nb_h < yb:
				var so := 0.4 if side == u1 else -0.4
				_beam(c, Vector3(side + so, yb + 0.2, 0.0), Vector3(side + so, ye - 0.25 * ov, 17.0 + ov), Vector3.UP, 0.3, 0.6, TILE_EDGE, 0.05)
	# sol uç: ön cepheye alınlık veren blok (ref: sol önde kendi beşik çatılı çıkıntı)
	var gu := -43.5
	_prism(c, [Vector2(-50, 0), Vector2(-37, 0), Vector2(-37, 9), Vector2(gu, 13.6), Vector2(-50, 9)], 0.0, 17.0, 2, TAN)
	b._collide(_wp(c, Vector3(gu, 4.5, 8.5)), Vector3(13.0, 9.0, 17.0), c.yaw)
	for sx in [-1.0, 1.0]:
		var run := 6.5 + 0.9
		_tiles(c, Vector3(gu, 13.6, -0.2), Vector3(gu, 13.6, 18.4), Vector3(sx * run, -4.6 * run / 6.5, 0), 0.9)
		# alınlık (ön) eğik kenar tahtası
		_beam(c, Vector3(gu, 13.95, 18.45), Vector3(gu + sx * run, 13.6 - 4.6 * run / 6.5 + 0.2, 18.45), Vector3(0, 0, 1), 0.5, 0.3, TILE_EDGE, 0.05)
	_rod(c, Vector3(gu, 13.95, -0.2), Vector3(gu, 13.95, 18.6), 0.32, TILE_EDGE, 8)   # mahya
	_bev(c, Vector3(gu, 13.9, 18.7), Vector3(0.9, 1.0, 0.5), 0.12, TILE_EDGE)          # mahya ucu
	# alınlık üçgeninde yuvarlak menfez + yatay kiriş
	_rod(c, Vector3(gu, 11.0, 17.0), Vector3(gu, 11.0, 17.18), 0.85, TAN_D, 16)
	_rod(c, Vector3(gu, 11.0, 17.1), Vector3(gu, 11.0, 17.24), 0.6, DARK, 12)
	_bev(c, Vector3(gu, 9.1, 17.15), Vector3(13.2, 0.35, 0.3), 0.05, TAN_D)
	# ön cephe
	var fr := Vector3(0, 0, 1)
	_wall(c, Vector3(-50, 0, 17.0), Vector3(1, 0, 0), fr, 100.0, 9.0, [0.0, 13.0, 25.5, 38.0, 62.0, 74.5, 87.0, 100.0], 1.05,
		[6.0, 30.0, 70.0, 94.0], [[44.0, 56.0]])
	# ince ikinci boru hattı (ref: ön duvarda pencere üstü hizasında yatay boru), girişte kesik
	for run in [[-49.6, -5.2], [5.2, 49.6]]:
		_rod(c, Vector3(run[0], 6.15, 17.32), Vector3(run[1], 6.15, 17.32), 0.09, PIPE, 6)
		var nb := int((run[1] - run[0]) / 4.0)
		for k in nb + 1:
			_box(c, Vector3(lerpf(run[0], run[1], float(k) / nb), 6.15, 17.16), Vector3(0.1, 0.1, 0.32), PIPE.darkened(0.25))
	var wins := [-43.5, -33.85, -27.65, -21.35, -15.15, -9.0, 9.0, 15.15, 21.35, 27.65, 33.85, 40.4, 46.6]
	for u in wins:
		_win(c, Vector3(u, 4.4, 17.0), fr, 2.3, 1.9)
		for vx in [-0.5, 0.5]:
			_vent(c, Vector3(u + vx, 7.3, 17.0), fr)
	# yan cepheler (ön kanat)
	for sx in [-1.0, 1.0]:
		var nrm := Vector3(sx, 0, 0)
		var dx := Vector3.UP.cross(nrm)
		var p0 := Vector3(sx * 50.0, 0, 0.0 if sx < 0.0 else 17.0)
		_wall(c, p0, dx, nrm, 17.0, 9.0, [0.0, 17.0], 0.0, [], [])
		for f in [5.0, 11.5]:
			_win(c, Vector3(sx * 50.0, 4.4, f), nrm, 2.1, 1.8)
			_vent(c, Vector3(sx * 50.0, 7.3, f), nrm)


# ------------------------------------------------------------------ arka kanat (iki kat, beşik çatı, katlar arası kiremit saçak)
static func _back_wing(c: Dictionary) -> void:
	_prism(c, [Vector2(0, -17), Vector2(0, 0), Vector2(14, 0), Vector2(18.6, -8.5), Vector2(14, -17)], -50.0, 50.0, 0, TAN.darkened(0.04))
	_col(c, Vector3(0, 7.0, -8.5), Vector3(100.0, 14.0, 17.0))
	for sf in [-1.0, 1.0]:
		var run := 8.5 + 1.2
		_tiles(c, Vector3(-51.0, 18.6, -8.5), Vector3(51.0, 18.6, -8.5), Vector3(0, -4.6 * run / 8.5, sf * run), 0.95)
	_rod(c, Vector3(-51.2, 18.95, -8.5), Vector3(51.2, 18.95, -8.5), 0.42, TILE_EDGE, 8)   # mahya
	for su in [-1.0, 1.0]:
		_bev(c, Vector3(su * 51.3, 19.0, -8.5), Vector3(0.6, 1.3, 1.2), 0.15, TILE_EDGE)   # mahya ucu (onigawara)
		for sf in [-1.0, 1.0]:   # alınlık kenar tahtası
			_beam(c, Vector3(su * 51.05, 19.0, -8.5), Vector3(su * 51.05, 14.0 - 4.6 * 1.2 / 8.5 + 0.2, -8.5 + sf * 9.7), Vector3.UP, 0.3, 0.6, TILE_EDGE, 0.05)
		_rod(c, Vector3(su * 50.0, 16.0, -8.5), Vector3(su * 50.18, 16.0, -8.5), 0.9, TAN_D, 16)
		_rod(c, Vector3(su * 50.1, 16.0, -8.5), Vector3(su * 50.24, 16.0, -8.5), 0.65, DARK, 12)
	_bev(c, Vector3(0, 13.75, 0.08), Vector3(100.2, 0.4, 0.3), 0.05, TAN_D)   # ön yüz saçak bandı (ön çatının üstü)
	# arka cephe: silindirin arkadan taşan bölümü (u 14 ± 8) boş
	var bk := Vector3(0, 0, -1)
	var cyl_skip := [[C_U - 9.6, C_U + 9.6]]
	_wall(c, Vector3(50, 0, -17.0), Vector3(-1, 0, 0), bk, 100.0, 14.0, [0.0, 12.5, 25.0, 75.0, 87.5, 100.0], 1.05,
		[3.0, 42.0, 97.0], [[50.0 - C_U - 9.6, 50.0 - C_U + 9.6], [50.0 - 32.0 - 1.8, 50.0 - 32.0 + 1.8], [50.0 + 30.0 - 1.8, 50.0 + 30.0 + 1.8]])
	for i in 8:
		var cu := -43.75 + i * 12.5
		for o in [-3.1, 3.1]:
			var u: float = cu + o
			if absf(u - C_U) < 10.0:
				continue
			_win(c, Vector3(u, 10.6, -17.0), bk, 2.3, 1.9)
			if absf(u + 30.0) > 2.8 and absf(u - 32.0) > 2.8:
				_win(c, Vector3(u, 3.9, -17.0), bk, 2.3, 1.9)
			_vent(c, Vector3(u, 12.9, -17.0), bk)
	# katlar arası kiremit saçak (avlu kanadı dili): arka cephede silindir iki yanında + iki yan cephede
	for seg in [[-51.5, C_U - 8.2], [C_U + 8.2, 51.5]]:
		_tiles(c, Vector3(seg[1], 7.7, -17.0), Vector3(seg[0], 7.7, -17.0), Vector3(0, -0.6, -1.5), 0.9, TILE, TILE_RIB, true, false)
	for sx in [-1.0, 1.0]:
		_tiles(c, Vector3(sx * 50.0, 7.7, -18.5), Vector3(sx * 50.0, 7.7, 0.0), Vector3(sx * 1.5, -0.6, 0), 0.9, TILE, TILE_RIB, true, false)
	# arka kapılar
	for du in [-30.0, 32.0]:
		var p := Vector3(du, 0, -17.0)
		var bs := Basis(Vector3(-1, 0, 0), Vector3.UP, bk)
		_bev(c, p + Vector3(0, 1.5, -0.05), Vector3(2.0, 3.0, 0.14), 0.04, WOOD.lightened(0.08), bs)
		_bev(c, p + Vector3(0, 3.15, -0.12), Vector3(2.6, 0.3, 0.26), 0.05, WOOD, bs)
		for sx in [-1.0, 1.0]:
			_bev(c, p + Vector3(sx * 1.15, 1.5, -0.12), Vector3(0.3, 3.0, 0.26), 0.05, WOOD, bs)
		for k in 2:
			_bev(c, p + Vector3(0, 0.9 + k * 1.3, -0.13), Vector3(1.5, 0.9, 0.06), 0.03, WOOD.darkened(0.15), bs)
		_rod(c, p + Vector3(0.7, 1.45, -0.14), p + Vector3(0.7, 1.45, -0.28), 0.05, PIPE, 6)
		_tiles(c, Vector3(du + 1.7, 3.75, -17.0), Vector3(du - 1.7, 3.75, -17.0), Vector3(0, -0.4, -1.2), 0.7, TILE, TILE_RIB, false, true)
		_bev(c, p + Vector3(0, 0.12, -0.75), Vector3(2.8, 0.24, 1.5), 0.05, STONE, bs)
		_col(c, p + Vector3(0, 0.12, -0.75), Vector3(2.8, 0.24, 1.5))
	# yan cepheler (arka kanat, iki kat)
	for sx in [-1.0, 1.0]:
		var nrm := Vector3(sx, 0, 0)
		var dx := Vector3.UP.cross(nrm)
		var p0 := Vector3(sx * 50.0, 0, -17.0 if sx < 0.0 else 0.0)
		_wall(c, p0, dx, nrm, 17.0, 14.0, [0.0, 17.0], 0.0, [8.5], [])
		for f in [-4.6, -12.4]:
			_win(c, Vector3(sx * 50.0, 3.9, f), nrm, 2.1, 1.8)
			_win(c, Vector3(sx * 50.0, 10.6, f), nrm, 2.1, 1.8)


# ------------------------------------------------------------------ giriş bloğu (avluya bakan kapı)
static func _porch(c: Dictionary) -> void:
	var b: Builder = c.b
	var fr := Vector3(0, 0, 1)
	_bev(c, Vector3(0, 3.1, 18.45), Vector3(9.0, 6.2, 2.9), 0.1, PINK)
	_col(c, Vector3(0, 3.1, 18.5), Vector3(9.4, 6.2, 3.1))
	_bev(c, Vector3(0, 0.3, 18.5), Vector3(9.4, 0.6, 3.1), 0.06, STONE)
	for sx in [-1.0, 1.0]:
		_bev(c, Vector3(sx * 4.4, 3.1, 19.85), Vector3(0.55, 6.2, 0.3), 0.08, PINK.darkened(0.12))
		_vent(c, Vector3(sx * 2.9, 4.7, 19.9), fr, 0.42, 0.42, PINK.darkened(0.2))
		_vent(c, Vector3(sx * 3.5, 4.7, 19.9), fr, 0.42, 0.42, PINK.darkened(0.2))
	# kapı: çerçeve, iki kırmızı kanat (gömme panelli), kulp; üstte küçük vasistas
	_bev(c, Vector3(0, 3.25, 19.98), Vector3(3.4, 0.3, 0.26), 0.05, WOOD)
	for sx in [-1.0, 1.0]:
		_bev(c, Vector3(sx * 1.55, 1.55, 19.98), Vector3(0.3, 3.1, 0.26), 0.05, WOOD)
		_bev(c, Vector3(sx * 0.7, 1.55, 19.92), Vector3(1.38, 3.0, 0.12), 0.03, RED)
		for k in 2:
			_bev(c, Vector3(sx * 0.7, 0.85 + k * 1.45, 19.99), Vector3(1.0, 1.1, 0.05), 0.02, RED_D)
		_rod(c, Vector3(sx * 0.2, 1.5, 19.98), Vector3(sx * 0.2, 1.5, 20.12), 0.05, PIPE, 6)
	_win(c, Vector3(0, 4.35, 19.9), fr, 2.0, 0.7, WOOD, MB.WIN_KEY, false)
	# basamaklar
	_bev(c, Vector3(0, 0.22, 20.25), Vector3(6.0, 0.44, 0.7), 0.04, STONE)
	_bev(c, Vector3(0, 0.11, 20.95), Vector3(7.0, 0.22, 0.9), 0.04, STONE.darkened(0.06))
	_col(c, Vector3(0, 0.22, 20.25), Vector3(6.0, 0.44, 0.7))
	_col(c, Vector3(0, 0.11, 20.95), Vector3(7.0, 0.22, 0.9))
	# iki yarım kiremit saçak (ortada levha direği)
	for sx in [-1.0, 1.0]:
		_tiles(c, Vector3(sx * 0.35, 7.5, 17.0), Vector3(sx * 5.4, 7.5, 17.0), Vector3(0, -1.3, 3.75), 0.75)
		_beam(c, Vector3(sx * 5.4, 7.75, 17.0), Vector3(sx * 5.4, 6.45, 20.75), Vector3.UP, 0.25, 0.45, TILE_EDGE, 0.04)
	# yuvarlak 忍 levhası (yeşil halka, kırmızı iç) + üstte 忍者学校 tabelası
	_rod(c, Vector3(0, 8.4, 19.75), Vector3(0, 8.4, 20.15), 1.85, Color(0.26, 0.56, 0.32), 24)
	_rod(c, Vector3(0, 8.4, 20.1), Vector3(0, 8.4, 20.25), 1.45, Color(0.82, 0.24, 0.2), 24)
	b.kanji(_bl(c, Vector3(0, 8.4, 20.3)), "忍", 2.0, Color(0.1, 0.08, 0.08), -c.yaw)
	_bev(c, Vector3(0, 6.9, 19.7), Vector3(0.5, 1.5, 0.4), 0.06, WOOD)
	for sx in [-1.0, 1.0]:
		_bev(c, Vector3(sx * 2.0, 9.9, 19.6), Vector3(0.22, 2.6, 0.22), 0.04, WOOD)
	_bev(c, Vector3(0, 11.2, 19.6), Vector3(4.9, 1.25, 0.24), 0.06, WOOD)
	_bev(c, Vector3(0, 11.2, 19.66), Vector3(4.5, 0.95, 0.2), 0.04, WHITE)
	b.kanji(_bl(c, Vector3(0, 11.2, 19.8)), "忍者学校", 0.85, Color(0.12, 0.1, 0.1), -c.yaw)


# ------------------------------------------------------------------ kırmızı silindir ana bina
static func _roof_y(u: float, f: float) -> float:
	if absf(u) > 50.6:
		return 0.0
	if f >= 0.0 and f <= 18.3:
		return 13.2 - f / 17.0 * 3.8
	if f < 0.0 and f >= -18.2:
		return 14.0 + 4.6 * maxf(0.0, 1.0 - absf(f + 8.5) / 8.5)
	return 0.0


static func _rotunda(c: Dictionary) -> void:
	var b: Builder = c.b
	var C := Vector3(C_U, 0, C_F)
	_rev(c, C, [Vector2(C_R, 0.0), Vector2(C_R, 28.3)], RED, 48, false)
	b._collide_cyl(_wp(c, C + Vector3.UP * 14.1), C_R, 28.2)
	# alt etek (arka çatı mahyasının üstünde) + üst büyük etek
	_skirt(c, C, C_R, 20.8, 15.4, 13.4, TILE, TILE_RIB, 112, 48)
	_skirt(c, C, C_R + 0.1, 25.2, 28.2, 24.3, TILE, TILE_RIB, 132, 48, true)
	_rev(c, C, [Vector2(C_R + 0.1, 28.25), Vector2(13.4, 28.25)], TILE_EDGE, 48)
	_ring(c, C, C_R + 0.3, 15.9, 0.16, PIPE, 36)     # etek üstünde boru
	_ring(c, C, 22.6, 25.05, 0.13, PIPE, 36)         # kiremit üstünde ince ray (ref: eteğin üstünü dolaşan boru)
	# pencereler: etekler arası bant (ikili küçük pencere sırası + üst sıra beyaz çerçeveli)
	for k in 22:
		var a := TAU * (k + 0.5) / 22.0
		var e := Vector3(sin(a), 0, cos(a))
		var t := Vector3.UP.cross(e)
		for o in [-0.55, 0.55]:
			_vent(c, C + e * C_R + t * o + Vector3.UP * 17.6, e, 0.6, 0.75, RED_D)
		if k % 2 == 0:
			_win(c, C + e * C_R + Vector3.UP * 21.4, e, 1.5, 1.7, WHITE, Color(0.22, 0.26, 0.34), false)
	# alt bölüm (çatıların üstünde kalan yerlerde)
	for k in 28:
		var a := TAU * (k + 0.5) / 28.0
		var e := Vector3(sin(a), 0, cos(a))
		var wp := C + e * C_R
		for y in [11.0]:
			if wp.z > -17.5 and y - 0.6 > _roof_y(wp.x, wp.z) + 0.4:
				_vent(c, wp + Vector3.UP * y, e, 0.6, 0.75, RED_D)
	# arkadan taşan kavis: iki katlı pencereler (arka cephe dili)
	for ad in [164.0, 180.0, 196.0]:
		var a := deg_to_rad(ad)
		var e := Vector3(sin(a), 0, cos(a))
		_win(c, C + e * C_R + Vector3.UP * 3.9, e, 2.1, 1.9)
		_win(c, C + e * C_R + Vector3.UP * 10.6, e, 2.1, 1.9)
	_rev(c, C, [Vector2(C_R + 0.3, 0.0), Vector2(C_R + 0.3, 0.7), Vector2(C_R, 0.75)], STONE, 48)
	b._collide_cyl(_wp(c, C + Vector3.UP * 0.37), C_R + 0.3, 0.75)
	# tepe tamburu + açık renk kenar halkası + düz dam
	_rev(c, C, [Vector2(13.5, 27.6), Vector2(13.5, 33.3)], RED, 48, false)
	_rev(c, C, [Vector2(13.25, 33.1), Vector2(14.25, 33.1), Vector2(14.25, 34.3), Vector2(13.25, 34.3), Vector2(13.25, 33.1)], Color(0.86, 0.84, 0.8), 48)
	_rev(c, C, [Vector2(13.3, 33.95), Vector2(0.01, 34.05)], Color(0.55, 0.43, 0.38), 48)
	b._collide_cyl(_wp(c, C + Vector3.UP * 31.0), 14.2, 6.6)
	_ring(c, C, 13.75, 30.2, 0.13, PIPE, 32)
	# tamburdaki küçük pencereler
	for k in 16:
		var a := TAU * (k + 0.25) / 16.0
		var e := Vector3(sin(a), 0, cos(a))
		_vent(c, C + e * 13.5 + Vector3.UP * 31.4, e, 0.55, 0.7, RED_D)
	# ön kenarda küçük gri kutu (ref) + damda havalandırma
	var ef := Vector3(0, 0, 1)
	_bev(c, C + ef * 13.6 + Vector3.UP * 35.0, Vector3(1.8, 1.4, 1.2), 0.1, Color(0.72, 0.72, 0.7))
	_bev(c, C + ef * 13.6 + Vector3.UP * 35.8, Vector3(2.1, 0.25, 1.5), 0.05, Color(0.55, 0.55, 0.55))
	_rev(c, C + Vector3(-3.0, 34.0, 2.0), [Vector2(1.1, 0.0), Vector2(1.1, 1.6), Vector2(1.5, 1.6), Vector2(0.01, 2.3)], Color(0.6, 0.6, 0.62), 12)
	b._collide_cyl(_wp(c, C + Vector3(-3.0, 34.8, 2.0)), 1.1, 1.6)
	b.frustum_shape(_wp(c, C + Vector3(-3.0, 35.95, 2.0)), 1.5, 0.05, 0.7)
	_col(c, C + ef * 13.6 + Vector3.UP * 35.1, Vector3(2.0, 1.6, 1.4))
	# boynuzlar: tamburun kenarından yükselen, dışa açılıp ucu içe kıvrılan diş sırası (önde boş)
	var Lo = LazyFx.g("Loft")
	var angs := [58.0, 92.0, 126.0, 160.0, 200.0, 234.0, 268.0, 302.0]
	var hs := [12.0, 10.5, 13.5, 9.5, 9.5, 13.5, 10.5, 12.0]
	for i in angs.size():
		var a := deg_to_rad(angs[i])
		var e := Vector3(sin(a), 0, cos(a))
		var h: float = hs[i]
		var pts := [C + e * 13.7 + Vector3.UP * 33.2, C + e * 15.6 + Vector3.UP * (34.0 + h * 0.3), C + e * 16.6 + Vector3.UP * (34.0 + h * 0.68),
			C + e * 15.6 + Vector3.UP * (34.0 + h)]
		var wpts := []
		for p in pts:
			wpts.append(_wp(c, p))
		var rad := [Vector2(1.6, 0.75), Vector2(1.3, 0.62), Vector2(0.8, 0.42), Vector2(0.08, 0.08)]
		var hm := _m(c, pts[1], h)
		var n0 := hm.verts.size()
		Lo.tube(hm, wpts, rad, HORN, 8, 3, true, true, Callable(), (c.T as Transform3D).basis * e)
		# çarpışma: borunun kendi köşelerinden, ardışık 3 halkalık parçalar (kıvrımın içi boş kalsın)
		var n1 := hm.verts.size()
		var st := 0
		while n0 + st < n1:
			var e0 := mini(n0 + st + 24, n1)
			var cen := Vector3.ZERO
			for vi in range(n0 + st, e0):
				cen += hm.verts[vi]
			cen /= float(e0 - n0 - st)
			var cp := PackedVector3Array()
			for vi in range(n0 + st, e0):
				cp.append(hm.verts[vi] - cen)
			if cp.size() >= 4:
				b._collide_convex(cen, cp, 1.5)
			st += 16
	# 火 levhası: sol önde, üst eteğin üstünde dikili, gri kalın çerçeveli turuncu-kırmızı disk
	var pa := deg_to_rad(-38.0)
	var pe := Vector3(sin(pa), 0, cos(pa))
	var fa := deg_to_rad(-22.0)
	var fd := Vector3(sin(fa), 0, cos(fa))
	var P := C + pe * 17.6 + Vector3.UP * 31.4
	_rod(c, P - fd * 0.35, P + fd * 0.35, 3.75, Color(0.62, 0.64, 0.66), 24)
	_rod(c, P + fd * 0.2, P + fd * 0.45, 3.2, Color(0.86, 0.36, 0.2), 24)
	b.kanji(_bl(c, P + fd * 0.5), "火", 4.2, Color(0.32, 0.07, 0.05), -(rad_to_deg(fa) + c.yaw))
	_beam(c, P - fd * 0.3, C + pe * 13.6 + Vector3.UP * 31.4, Vector3.UP, 0.4, 0.4, PIPE.darkened(0.2), 0.04)
	_rod(c, P + Vector3.UP * -3.6, C + pe * 17.4 + Vector3.UP * 27.9, 0.25, PIPE.darkened(0.2), 6)


# ------------------------------------------------------------------ beyaz sivri kule (mavi kiremit etekli)
static func _tower(c: Dictionary) -> void:
	var b: Builder = c.b
	var P := Vector3(T_U, 0, T_F)
	var prof := [Vector2(6.6, 0.0), Vector2(6.6, 11.6)]
	for k in 5:
		var y := 11.9 + k * 1.15
		prof.append_array([Vector2(6.6, y), Vector2(6.38, y + 0.12), Vector2(6.38, y + 0.32), Vector2(6.6, y + 0.44)])
	prof.append(Vector2(6.6, 17.6))
	_rev(c, P, prof, WHITE, 32)
	b._collide_cyl(_wp(c, P + Vector3.UP * 8.8), 6.6, 17.6)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		var e := Vector3(sin(a), 0, cos(a))
		var wp := P + e * 6.6
		if 16.9 > _roof_y(wp.x, wp.z) + 0.4:
			_vent(c, wp + Vector3.UP * 16.9, e, 0.45, 0.6, Color(0.7, 0.7, 0.7))
	_rev(c, P, [Vector2(6.0, 17.4), Vector2(6.0, 22.6)], WHITE, 24, false)
	_skirt(c, P, 5.7, 11.0, 22.5, 17.3, SKY, SKY_RIB, 52, 32)
	# sivri gövde: alttan üste daralan, her bölüm hafif şişkin; aralarda kızıl bantlar
	var ys := [22.3, 25.7, 28.7, 31.4, 33.8, 35.9]
	var rs := [5.3, 4.6, 3.9, 3.2, 2.5, 1.8]
	for k in 5:
		var y0: float = ys[k]; var y1: float = ys[k + 1]
		var r0: float = rs[k]; var r1: float = rs[k + 1]
		_rev(c, P, [Vector2(r0, y0), Vector2(r0 + 0.3, y0 + (y1 - y0) * 0.3), Vector2((r0 + r1) * 0.5 + 0.2, y0 + (y1 - y0) * 0.7), Vector2(r1 + 0.1, y1)], WHITE, 24, false)
		_rev(c, P, [Vector2(r1 + 0.05, y1 - 0.28), Vector2(r1 + 0.38, y1 - 0.22), Vector2(r1 + 0.38, y1 + 0.22), Vector2(r1 + 0.05, y1 + 0.28)], BAND, 24)
		if k < 3:
			for j in 4:
				var a := TAU * (j + 0.5 * (k % 2)) / 4.0 + 0.4
				var e := Vector3(sin(a), 0, cos(a))
				var rm := (r0 + r1) * 0.5 + 0.25
				_vent(c, P + e * rm + Vector3.UP * (y0 + (y1 - y0) * 0.5), e, 0.4, 0.55, Color(0.78, 0.78, 0.78))
	for k in 5:
		var y0: float = ys[k]; var y1: float = ys[k + 1]
		var r0: float = rs[k]; var r1: float = rs[k + 1]
		var cp := PackedVector3Array()
		var cen := _wp(c, P + Vector3.UP * ((y0 + y1) * 0.5))
		for lv in [[r0 + 0.3, y0], [r0 + 0.3, y0 + (y1 - y0) * 0.3], [(r0 + r1) * 0.5 + 0.2, y0 + (y1 - y0) * 0.7], [r1 + 0.38, y1]]:
			for i in 12:
				var a := TAU * i / 12.0
				cp.append(_wp(c, P + Vector3(sin(a) * float(lv[0]), float(lv[1]), cos(a) * float(lv[0]))) - cen)
		b._collide_convex(cen, cp, r0)
	b.frustum_shape(_wp(c, P + Vector3.UP * 36.85), 1.8, 0.9, 1.9)
	var sp := PackedVector3Array()
	for j in 7:
		var th := PI * j / 6.0
		for i in 10:
			var a := TAU * i / 10.0
			sp.append((c.T as Transform3D).basis * Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a)) * 2.3)
	b._collide_convex(_wp(c, P + Vector3.UP * 39.6), sp, 2.3)
	_rev(c, P, [Vector2(1.8, 35.9), Vector2(1.0, 36.6), Vector2(0.9, 37.4)], WHITE, 16, false)
	_rev(c, P, [Vector2(0.9, 37.2), Vector2(1.5, 37.3), Vector2(1.5, 37.7), Vector2(0.9, 37.8)], BAND, 16)
	_m(c, P + Vector3.UP * 39.6, 4.6).add_xf("sphere", Transform3D((c.T as Transform3D).basis.scaled(Vector3.ONE * 4.6), _wp(c, P + Vector3.UP * 39.6)), Color(0.8, 0.82, 0.86), 16)
	_rod(c, P + Vector3.UP * 41.8, P + Vector3.UP * 43.4, 0.12, Color(0.55, 0.56, 0.58), 6)


# ------------------------------------------------------------------ çatı donanımı: ön kanat solunda beyaz tank / baca sırası (ref sol alt)
static func _roof_gear(c: Dictionary) -> void:
	var f0 := 9.0
	var ry := 12.6 - f0 / 17.0 * 3.6
	var deck := ry + 0.9
	_bev(c, Vector3(-32.5, deck, f0), Vector3(7.6, 0.25, 3.2), 0.04, PIPE.darkened(0.3))
	for sx in [-1.0, 1.0]:
		for sf in [-1.0, 1.0]:
			var lf: float = f0 + sf * 1.4
			var ly: float = 12.6 - lf / 17.0 * 3.6
			_box(c, Vector3(-32.5 + sx * 3.6, (ly + deck) * 0.5, lf), Vector3(0.18, deck - ly, 0.18), PIPE.darkened(0.3))
	for k in 4:
		var u := -35.4 + k * 1.95
		var h := 2.4 + (k % 2) * 1.1
		_rev(c, Vector3(u, deck + 0.12, f0), [Vector2(0.75, 0.0), Vector2(0.75, h), Vector2(0.82, h), Vector2(0.82, h + 0.15), Vector2(0.4, h + 0.4), Vector2(0.01, h + 0.45)], WHITE, 14)
		_rev(c, Vector3(u, deck + 0.12, f0), [Vector2(0.77, h * 0.55), Vector2(0.8, h * 0.55), Vector2(0.8, h * 0.55 + 0.2), Vector2(0.77, h * 0.55 + 0.2)], BAND, 14)
	(c.b as Builder)._collide(_wp(c, Vector3(-32.5, deck, f0)), Vector3(7.6, 0.3, 3.2), c.yaw)
	for k in 4:
		var h := 2.4 + (k % 2) * 1.1
		(c.b as Builder)._collide_cyl(_wp(c, Vector3(-35.4 + k * 1.95, deck + 0.12 + (h + 0.3) * 0.5, f0)), 0.82, h + 0.3)

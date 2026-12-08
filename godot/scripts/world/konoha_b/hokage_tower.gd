extends RefCounted
## Hokage Konutu / Kulesi (Konoha) — elle 3B model, dış görünüş (2026-12-03). İç mekân ayrı (interiors.gd "kage" odası), dokunulmadı.
## Kaynaklar (_tmp/bld/hokage_tower/ref): Hokage_Residence.png (Narutopedia ana görseli, gece havadan): yan yana iki yuvarlak "davul"
## kule, her biri alttan üste daralan katlı silindir; her katın üstünde dışa eğimli kahverengi kiremit etek (ışınsal kiremit sıraları),
## en üstte etekle çevrili DÜZ beton çatı + alçak kenar duvarı, büyük kulenin çatısına boyalı 火, çatıda küçük yuvarlak çıkış kulübesi
## (küçük konik şapka), duvarlarda küçük dik pencereler, iniş boruları, tek tük pencere saçağı ve havalandırma ızgarası; yanında su
## depolu düz çatılı kutu binalar. Narutopedia metni: "dairesel tasarımlı, köyün en büyük yapılarından, çatısına 火 boyalı".
## Renk: duvar kırmızı-turuncu (oyunun eski Hokage kulesi + koordinatör), kiremit kahverengi (ref), çatı gri beton (ref).
## Yerel eksen: u sağ (dn=-1'de doğu), f ön (dn=-1'de güney = giriş), y yukarı. Açı a: 0 = arka, 180 = ön (giriş).
##
## BAĞLANTI NOKTALARI (yerel u, f; eski KageHall.konoha_tower(b, decor, tn) ile aynı ayak izi, dn = -1, x = 0, n = tn):
##  - ana kule merkezi (0, 0): taş kaide r 39 (üst y 0.6), 1. kat r 35, 2. kat r 31, 3. kat r 27, çatı terası y 60 (kenar duvarlı, yürünür)
##  - giriş kapısı f 35.3 (a = 180); iç mekân tetikleyicisi (0, 37) = eski _door(0, tn - 37); revak dikmeleri f 40, basamak f 41'e kadar
##  - tören meydanı önü (tfront) = f 41 -> eski dönüş değeri tn - 41 ile aynı; place() bunu döndürür
##  - doğu idari kanat u 42..102, f -26..14, y 0..26 (+ su depoları); batı ikinci davul kule merkezi (-68, -6) r 19, çatı y 33
##  - kapalı köprüler: doğu (34.5..42, f -6, y 14..18), batı (-49..-34.5, f -6, y 12..16)
##  - eski konoha_tower'daki FacadeKit / arşiv (書) / 火影 revak pano kanjisi: revak panosu burada da var (aynı yazı)

const WALL := Color(0.72, 0.36, 0.26)
const WALL_D := Color(0.56, 0.27, 0.2)
const TILE := Color(0.56, 0.33, 0.2)
const TILE_RIB := Color(0.65, 0.4, 0.25)
const ROOF_U := Color(0.36, 0.22, 0.15)
const ROOF_E := Color(0.42, 0.24, 0.16)
const DECK := Color(0.66, 0.68, 0.64)
const DECK_J := Color(0.56, 0.58, 0.55)
const RIM := Color(0.76, 0.76, 0.72)
const STONE := Color(0.62, 0.59, 0.54)
const FRAME := Color(0.28, 0.2, 0.16)
const PIPE := Color(0.5, 0.5, 0.52)
const CREAM := Color(0.92, 0.87, 0.75)
const CREAM_D := Color(0.78, 0.73, 0.62)
const RED := Color(0.72, 0.18, 0.14)
const INK := Color(0.42, 0.08, 0.06)
const TANK := Color(0.8, 0.82, 0.84)
const SEG := 5.0
const MAIN := Vector3.ZERO
const WEST := Vector3(-68.0, 0.0, -6.0)
const FRONT := 41.0


## Köye takma yardımcısı: zemine oturtur, kurar, tören meydanı önünü (eski konoha_tower dönüşü, n - 41) döndürür
static func place(b: Builder, x: float, n: float, dn: float) -> float:
	var yo := b.yoff
	b.yoff = KageHall._g(b, x, n)
	build(b, x, n, dn)
	b.yoff = yo
	var s := 1.0 if dn < 0.0 else -1.0
	return n - s * FRONT


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var s := 1.0 if dn < 0.0 else -1.0
	var bas := Basis.IDENTITY if dn < 0.0 else Basis(Vector3.UP, PI)
	var c := {"b": b, "T": Transform3D(bas, b.w(Vector3(x, 0, n))), "yaw": 0.0 if dn < 0.0 else 180.0, "x": x, "n": n, "s": s}
	_main_tower(c)
	_porch(c)
	_west_tower(c)
	_east_wing(c)
	_bridges(c)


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
## 15 cm'den ince şeritler (çerçeve, cam, kiremit sırası) ve 0.5 m'den küçük süsler düz kutu
static func _soft(c: Dictionary, p: Vector3, size: Vector3, col: Color, bas: Basis, rmin: float) -> void:
	var mn := minf(size.x, minf(size.y, size.z))
	var mb := _m(c, p, _mx(size))
	var xb := (c.T as Transform3D).basis * bas
	if mn < 0.15 or _mx(size) < 0.5:
		mb.add_xf("box", Transform3D(xb * Basis.from_scale(size), _wp(c, p)), col)
		return
	var r := clampf(maxf(rmin, mn * 0.15), 0.02, 0.35)
	mb.add_soft(_wp(c, p), size, r, col, xb, 2 if mn >= 1.0 else 1)


static func _frame(sv: Vector3, up: Vector3) -> Basis:
	var z := sv.normalized()
	var y := (up - z * up.dot(z)).normalized()
	return Basis(y.cross(z), y, z)


static func _beam(c: Dictionary, a: Vector3, e: Vector3, up: Vector3, w: float, h: float, col: Color, bv := 0.0) -> void:
	var L := a.distance_to(e)
	if L < 0.01:
		return
	_bev(c, (a + e) * 0.5, Vector3(w, h, L), bv, col, _frame(e - a, up))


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


## Dışbükey çokgen yüz (dünya uzayı); body noktasına göre dışa çevrilir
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


## Kutupsal nokta: cen merkezli, a derece (0 = arka, 180 = ön), r yarıçap
static func _P(cen: Vector3, a: float, r: float, y: float) -> Vector3:
	var ar := deg_to_rad(a)
	return cen + Vector3(sin(ar) * r, y, -cos(ar) * r)


## Radyal yöne bakan taban (z = dışa)
static func _rad_basis(a: float) -> Basis:
	return Basis(Vector3.UP, -deg_to_rad(a))


## Kesit süpürme: prof (r, y) dışbükey kapalı kesit, a0..a1 yayı; kenar sınıfı 0 alt, 1 dış, 2 üst, 3 iç; skip gizli kenarlar;
## solid = dilim başına dışbükey çarpışma (komşu dilimle hafif bindirmeli)
static func _sweep(c: Dictionary, cen: Vector3, a0: float, a1: float, prof: Array, ecol: Array, skip := [], solid := true, seg := SEG) -> void:
	var k := maxi(1, int(ceil((a1 - a0) / seg - 0.001)))
	var da := (a1 - a0) / k
	var pc := Vector2.ZERO
	for q in prof:
		pc += q
	pc /= float(prof.size())
	var hgt := 0.0
	for q in prof:
		hgt = maxf(hgt, absf(q.y - pc.y) * 2.0)
	var full := absf(a1 - a0 - 360.0) < 0.01
	for i in k:
		var a := a0 + i * da
		var e := a + da
		var mid := _P(cen, a + da * 0.5, pc.x, pc.y)
		var mb := _m(c, mid, maxf(deg_to_rad(da) * pc.x, hgt))
		var body := _wp(c, mid)
		for j in prof.size():
			var p: Vector2 = prof[j]
			var q: Vector2 = prof[(j + 1) % prof.size()]
			var cls := j
			if prof.size() != 4:
				var nr := q.y - p.y; var ny := p.x - q.x
				cls = (2 if ny > 0.0 else 0) if absf(ny) >= absf(nr) else (1 if nr > 0.0 else 3)
			if cls in skip:
				continue
			_face(mb, [_wp(c, _P(cen, a, p.x, p.y)), _wp(c, _P(cen, a, q.x, q.y)), _wp(c, _P(cen, e, q.x, q.y)), _wp(c, _P(cen, e, p.x, p.y))], body, ecol[cls % ecol.size()])
		if not full and (i == 0 or i == k - 1):
			for aa in ([a] if i == 0 else []) + ([e] if i == k - 1 else []):
				var cap: Array = []
				for p in prof:
					cap.append(_wp(c, _P(cen, aa, p.x, p.y)))
				_face(mb, cap, body, ecol[0])
		if solid:
			var pts: Array = []
			var ca := a - (0.03 if (i > 0 or full) else 0.0)
			var ce := e + (0.03 if (i < k - 1 or full) else 0.0)
			for p in prof:
				pts.append(_P(cen, ca, p.x, p.y))
				pts.append(_P(cen, ce, p.x, p.y))
			_col_pts(c, pts)


static func _rect(r0: float, r1: float, y0: float, y1: float, rad := 0.0) -> Array:
	if rad <= 0.0:
		return [Vector2(r0, y0), Vector2(r1, y0), Vector2(r1, y1), Vector2(r0, y1)]
	rad = minf(rad, minf(r1 - r0, y1 - y0) * 0.45)
	var out := []
	var cs := [[Vector2(r1 - rad, y0 + rad), -90.0], [Vector2(r1 - rad, y1 - rad), 0.0], [Vector2(r0 + rad, y1 - rad), 90.0], [Vector2(r0 + rad, y0 + rad), 180.0]]
	for cc in cs:
		for kk in 3:
			var an := deg_to_rad(float(cc[1]) + kk * 45.0)
			out.append((cc[0] as Vector2) + Vector2(cos(an), sin(an)) * rad)
	return out


## Döner yüzey (Furni.revolve), köşeler keskin
static func _rev(c: Dictionary, ctr: Vector3, prof: Array, col: Color, seg := 16) -> void:
	var pr: Array = []
	for i in prof.size():
		pr.append(prof[i])
		if i > 0 and i < prof.size() - 1:
			pr.append(prof[i])
	var mx := 0.0
	for p in prof:
		mx = maxf(mx, maxf(p.x * 2.0, p.y))
	LazyFx.g("Furni").revolve(_m(c, ctr, mx), Transform3D((c.T as Transform3D).basis, _wp(c, ctr)), pr, col, seg)


## Pahlı kaide çarpışması: r'de -3..0 dik, 0..bev arası 45° içe eğim (yürüyerek çıkılır); görünen _rev profiliyle aynı
static func _col_bevel(c: Dictionary, ctr: Vector3, r: float, bev: float, seg: int) -> void:
	var pts: Array = []
	for q in seg:
		var t := TAU * q / seg
		var d := Vector3(cos(t), 0.0, sin(t))
		pts.append(ctr + d * r + Vector3(0, -3.0, 0))
		pts.append(ctr + d * r)
		pts.append(ctr + d * (r - bev) + Vector3(0, bev, 0))
	_col_pts(c, pts)


## Görünen n-gen ile birebir silindir çarpışması (a = 0'dan başlayan seg köşe, Furni.revolve ile aynı açılar)
static func _col_cyl(c: Dictionary, ctr: Vector3, r: float, y0: float, y1: float, seg: int) -> void:
	var pts: Array = []
	for q in seg:
		var t := TAU * q / seg
		for yy in [y0, y1]:
			pts.append(ctr + Vector3(cos(t) * r, yy, sin(t) * r))
	_col_pts(c, pts)


## Yerel dışbükey levha: üst yüz col, alt ROOF_U, kenar ROOF_E; dışbükey çarpışma
static func _plane(c: Dictionary, pts: Array, col: Color, th := 0.35, solid := true) -> void:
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
		var cp: Array = []
		for p in pts:
			cp.append(p)
			cp.append(p - nv * maxf(th, 0.5))
		_col_pts(c, cp)


# ------------------------------------------------------------------ davul kule parçaları
## Duvar halkası (dış yüz + üst; alt / iç gizli), dibinde koyu süpürgelik
static func _drum(c: Dictionary, cen: Vector3, r: float, y0: float, y1: float, sk := 0.0) -> void:
	_sweep(c, cen, -180.0, 180.0, _rect(r - 1.0, r, y0, y1), [WALL, WALL, WALL_D, WALL], [0, 3])
	if sk > 0.0:
		_sweep(c, cen, -180.0, 180.0, _rect(r - 0.2, r + 0.25, y0, y0 + sk, 0.1), [WALL_D], [0, 3])


## Kiremit etek: içte (ri, yi) yukarıda, dışta (ro, yo) aşağıda; kalınlık th; üstünde ışınsal kiremit sıraları, dış uçta alın tahtası
static func _skirt(c: Dictionary, cen: Vector3, ri: float, yi: float, ro: float, yo: float, th: float, rib_step := 2.5) -> void:
	var prof := [Vector2(ri, yi - th * 1.4), Vector2(ro, yo - th), Vector2(ro, yo), Vector2(ri, yi)]
	_sweep(c, cen, -180.0, 180.0, prof, [ROOF_U, ROOF_E, TILE, TILE], [3])
	var n := int(360.0 / rib_step)
	var sl := (yi - yo) / (ro - ri)
	for i in n:
		var a := i * rib_step
		var p0 := _P(cen, a, ri + 0.4, yi - sl * 0.4 + 0.07)
		var p1 := _P(cen, a, ro - 0.05, yo + sl * 0.05 + 0.07)
		_beam(c, p0, p1, Vector3.UP, 0.16, 0.12, TILE_RIB)
	# alın tahtası çizgisi (etek ucunda koyu şerit)
	_sweep(c, cen, -180.0, 180.0, _rect(ro - 0.02, ro + 0.12, yo - th - 0.12, yo + 0.04), [ROOF_E.darkened(0.2)], [0, 3])


## Düz beton çatı terası + kenar duvarı (ref: etekle çevrili düz çatı, alçak kenar)
static func _deck(c: Dictionary, cen: Vector3, r: float, y: float) -> void:
	_rev(c, cen + Vector3(0, y - 0.8, 0), [Vector2(0.0, 0.0), Vector2(r + 0.3, 0.0), Vector2(r + 0.3, 0.8), Vector2(0.0, 0.8)], DECK, 72)
	_col_cyl(c, cen, r + 0.3, y - 0.8, y, 72)
	# beton derzleri (ref: çatıda levha çizgileri)
	var step := 4.0
	var k := int(r / step)
	for i in range(-k, k + 1):
		var u := i * step
		var h := sqrt(maxf(r * r - u * u, 0.0)) - 0.3
		if h > 1.0:
			_box(c, cen + Vector3(u, y + 0.01, 0), Vector3(0.1, 0.02, h * 2.0), DECK_J)
			_box(c, cen + Vector3(0, y + 0.012, u), Vector3(h * 2.0, 0.02, 0.1), DECK_J)
	# kenar duvarı (balkon korkuluğu yerine: ref'te alçak beton kenar)
	_sweep(c, cen, -180.0, 180.0, _rect(r, r + 1.0, y - 0.6, y + 1.15, 0.15), [RIM, RIM, RIM, RIM.darkened(0.08)], [0])


## Küçük dik pencereler (ref): çerçeve + cam (WIN_KEY: gece bir kısmı yanar) + taş denizlik; gap: ön giriş boşluğu (derece)
static func _windows(c: Dictionary, cen: Vector3, r: float, ys: Array, step: float, gap := 0.0, off := 0.0) -> void:
	var n := int(360.0 / step)
	for i in n:
		var a := i * step + off
		if gap > 0.0 and absf(wrapf(a - 180.0, -180.0, 180.0)) < gap:
			continue
		var bs := _rad_basis(a)
		for y in ys:
			_box(c, _P(cen, a, r + 0.04, y), Vector3(1.75, 3.0, 0.12), FRAME, bs)
			_box(c, _P(cen, a, r + 0.1, y + 0.1), Vector3(1.3, 2.4, 0.06), MB.WIN_KEY, bs)
			_box(c, _P(cen, a, r + 0.12, y + 0.1), Vector3(0.08, 2.4, 0.06), FRAME, bs)
			_box(c, _P(cen, a, r + 0.12, float(y) - 1.55), Vector3(2.0, 0.14, 0.32), STONE, bs)


## İniş boruları (ref: duvar boyunca dikey borular), kelepçeli
static func _pipes(c: Dictionary, cen: Vector3, r: float, y0: float, y1: float, angs: Array) -> void:
	for a in angs:
		_rod(c, _P(cen, a, r + 0.3, y0), _P(cen, a, r + 0.3, y1), 0.14, PIPE, 6)
		var yy := y0 + 2.0
		while yy < y1:
			_box(c, _P(cen, a, r + 0.2, yy), Vector3(0.45, 0.1, 0.3), PIPE.darkened(0.2), _rad_basis(a))
			yy += 3.0


## Pencere saçağı (ref: tek tük pencerenin üstünde küçük kiremit saçak)
static func _awning(c: Dictionary, cen: Vector3, r: float, a: float, y: float, w := 4.2) -> void:
	var out := _P(cen, a, r, 0) - cen
	out = Vector3(out.x, 0, out.z).normalized()
	var side := Vector3.UP.cross(out).normalized()
	var p0 := _P(cen, a, r - 0.1, y + 0.7)
	var p1 := _P(cen, a, r + 1.7, y)
	_plane(c, [p0 - side * w * 0.5, p0 + side * w * 0.5, p1 + side * w * 0.5, p1 - side * w * 0.5], TILE, 0.18, false)
	for kk in 9:
		var t := -0.5 + kk / 8.0
		_beam(c, p0 + side * w * t + Vector3.UP * 0.05, p1 + side * w * t + Vector3.UP * 0.05, Vector3.UP, 0.12, 0.08, TILE_RIB)
	for sx in [-1.0, 1.0]:
		_beam(c, _P(cen, a, r, y - 0.6) + side * w * 0.4 * sx, p1 + side * w * 0.4 * sx - Vector3.UP * 0.12, Vector3.UP, 0.12, 0.12, FRAME)


# ------------------------------------------------------------------ ana kule (r 35 / 31 / 27, çatı terası y 60, 火)
static func _main_tower(c: Dictionary) -> void:
	# taş kaide (3 m gömülü: zemin eğiminde havada kalmasın)
	# üst kenar 45° pahlı (2026-12-07 Discord konohaoh.png: meydandan çim kaideye 0.5 m dik kenar görünmez engel gibi duruyordu,
	# zıplamadan geçilmiyordu); görünüş ve çarpışma aynı profil
	_rev(c, MAIN + Vector3(0, -3.0, 0), [Vector2(0.0, 0.0), Vector2(39.0, 0.0), Vector2(39.0, 3.0), Vector2(38.4, 3.6), Vector2(0.0, 3.6)], STONE, 72)
	_col_bevel(c, MAIN, 39.0, 0.6, 72)
	_sweep(c, MAIN, -180.0, 180.0, _rect(38.95, 39.1, -0.32, -0.04), [STONE.darkened(0.12)], [0, 3], false)   # kaide derz şeridi
	# katlar: her biri üstteki eteğin içine biter
	_drum(c, MAIN, 35.0, 0.6, 21.0, 1.4)
	_drum(c, MAIN, 31.0, 21.0, 42.4)
	_drum(c, MAIN, 27.0, 42.4, 59.8)
	_skirt(c, MAIN, 30.8, 23.6, 40.5, 18.8, 0.9)
	_skirt(c, MAIN, 26.8, 45.0, 36.0, 40.4, 0.85)
	_skirt(c, MAIN, 26.4, 60.6, 32.5, 57.2, 0.75)
	_deck(c, MAIN, 26.0, 60.0)
	# pencereler (girişin üstü boş)
	_windows(c, MAIN, 35.0, [6.4, 14.6], 12.0, 15.0, 6.0)
	_windows(c, MAIN, 31.0, [28.6, 37.0], 13.0, 0.0, 2.0)
	_windows(c, MAIN, 27.0, [49.6, 55.4], 15.0, 0.0, 7.5)
	_pipes(c, MAIN, 35.0, 0.6, 20.6, [62.0, 118.0, 242.0, 298.0])
	_pipes(c, MAIN, 31.0, 22.4, 42.0, [30.0, 150.0, 210.0, 330.0])
	_pipes(c, MAIN, 27.0, 44.6, 59.0, [92.0, 268.0])
	_awning(c, MAIN, 35.0, 132.0, 9.0)
	_awning(c, MAIN, 35.0, 228.0, 9.0)
	_awning(c, MAIN, 31.0, 72.0, 31.4)
	# havalandırma ızgarası (ref: alt katta yatay çıtalı panjur)
	for a in [100.0, 260.0]:
		var bs := _rad_basis(a)
		_box(c, _P(MAIN, a, 35.06, 3.2), Vector3(3.0, 2.2, 0.12), FRAME, bs)
		for kk in 6:
			_box(c, _P(MAIN, a, 35.14, 2.3 + kk * 0.36), Vector3(2.7, 0.1, 0.16), PIPE, bs)
	# çatı çıkış kulübesi (ref: 火'ın sağ altında küçük yuvarlak kulübe, konik kiremit şapka)
	var hut := MAIN + Vector3(9.5, 60.0, 9.0)
	_rev(c, hut, [Vector2(2.6, 0.0), Vector2(2.6, 3.2)], WALL, 20)
	_col_cyl(c, hut, 2.6, 0.0, 3.2, 20)
	_rev(c, hut + Vector3(0, 3.1, 0), [Vector2(0.0, -0.2), Vector2(3.5, -0.2), Vector2(3.5, 0.15), Vector2(1.0, 1.3), Vector2(0.0, 1.45)], TILE, 20)
	var hp: Array = []   # şapka çarpışması: aynı koni kesiti
	for q in 20:
		var t := TAU * q / 20.0
		for pr in [Vector2(3.5, 2.9), Vector2(3.5, 3.25), Vector2(1.0, 4.4)]:
			hp.append(hut + Vector3(cos(t) * pr.x, pr.y, sin(t) * pr.x))
	_col_pts(c, hp)
	_rev(c, hut + Vector3(0, 4.5, 0), [Vector2(0.0, 0.0), Vector2(0.35, 0.0), Vector2(0.0, 0.6)], TILE_RIB, 8)
	_box(c, hut + Vector3(0, 1.15, 2.62), Vector3(1.2, 2.2, 0.12), FRAME)   # kapı (öne)
	_box(c, hut + Vector3(0, 1.15, 2.66), Vector3(1.0, 2.0, 0.06), Color(0.46, 0.3, 0.18))
	_box(c, hut + Vector3(2.62, 1.9, 0), Vector3(0.1, 0.8, 0.6), MB.WIN_KEY)
	# 火: çatıya boyalı (ref: büyük kulenin çatısında, kulübenin sol üstünde); karakter yukarısı = arka (kuzey)
	_fire_kanji(c, MAIN + Vector3(-2.5, 60.03, -3.0), 12.5)


## 火 fırça vuruşları (çatıya boyalı ince levhalar): sol nokta, sağ nokta, 丿, ㇏
static func _fire_kanji(c: Dictionary, o: Vector3, S: float) -> void:
	var strokes := [
		[[-0.78, 0.42], [-0.62, 0.22], [-0.48, -0.02]],     # sol nokta (yukarıdan aşağı-sağa)
		[[0.8, 0.5], [0.64, 0.3], [0.48, 0.06]],            # sağ nokta (aşağı-sola)
		[[0.02, 0.95], [0.02, 0.4], [-0.08, -0.1], [-0.4, -0.55], [-0.86, -0.92]],   # 丿: dik iniş, sola süpürme
		[[-0.06, -0.08], [0.3, -0.48], [0.62, -0.78], [0.9, -0.9]],                  # ㇏: sağa açılan
	]
	var widths := [[0.2, 0.2, 0.12], [0.2, 0.2, 0.12], [0.2, 0.2, 0.19, 0.15, 0.08], [0.14, 0.17, 0.2, 0.12]]
	for si in strokes.size():
		var pts: Array = strokes[si]
		var ws: Array = widths[si]
		for i in pts.size() - 1:
			var a := o + Vector3(pts[i][0] * S, 0, -pts[i][1] * S)
			var e := o + Vector3(pts[i + 1][0] * S, 0, -pts[i + 1][1] * S)
			var w := (float(ws[i]) + float(ws[i + 1])) * 0.5 * S * 1.5
			var d := (e - a).normalized() * w * 0.35   # dirsekte hafif bindirme: kırık görünmesin
			_beam(c, a - d, e + d, Vector3.UP, w, 0.04, INK)


# ------------------------------------------------------------------ giriş revakı (kapı f 35.3, iki kırmızı dikme, kiremit saçak, 火影 pano)
static func _porch(c: Dictionary) -> void:
	var fw := 35.0
	# kapı kasası gövdeye gömülü, kanatlar önünde
	_bev(c, Vector3(0, 4.0, fw + 0.1), Vector3(7.8, 6.8, 0.9), 0.06, FRAME)
	for sx in [-1.0, 1.0]:
		_box(c, Vector3(sx * 1.78, 3.8, fw + 0.6), Vector3(3.4, 6.0, 0.1), Color(0.5, 0.31, 0.17))
		for q in 3:
			_box(c, Vector3(sx * 1.78, 1.6 + q * 2.0, fw + 0.67), Vector3(3.2, 0.12, 0.05), Color(0.36, 0.22, 0.12))
		_box(c, Vector3(sx * 0.4, 3.8, fw + 0.7), Vector3(0.12, 0.9, 0.08), Color(0.85, 0.68, 0.3))
	_col(c, Vector3(0, 4.0, fw + 0.2), Vector3(7.8, 6.8, 1.0))
	# kaide önünden zemine iki basamak
	for i in 2:
		var yy := 0.15 + i * 0.2
		_bev(c, Vector3(0, yy, 39.6 + (1 - i) * 0.7), Vector3(12.0, 0.3 + i * 0.4, 1.4), 0.06, STONE.lightened(0.05))
	# basamak çarpışması tek yumuşak rampa (2026-12-08 kullanıcı: düz yürüyerek / koşarak girilmiyor, zıplamak gerekiyordu): ölçüm (dbg_hokage_entry)
	# meydan zemini 0.9, alt basamak 0.3 (çukur), üst 0.7, basamakla kaide pahı arası 0.06 oyuk -> meydandan kaide üstüne (0.6) kesintisiz eğim
	var rp: Array = []
	for sx in [-6.5, 6.5]:
		rp.append_array([Vector3(sx, 0.9, 43.5), Vector3(sx, 0.6, 38.2), Vector3(sx, -1.5, 43.5), Vector3(sx, -1.5, 38.2)])
	_col_pts(c, rp)
	# dikmeler + taş ayaklar
	for sx in [-1.0, 1.0]:
		_rev(c, Vector3(sx * 5.6, 0.6, 39.6), [Vector2(0.55, 0.0), Vector2(0.55, 7.2)], RED, 12)
		_rev(c, Vector3(sx * 5.6, 0.6, 39.6), [Vector2(0.9, 0.0), Vector2(0.9, 0.4), Vector2(0.6, 0.55)], STONE.darkened(0.1), 12)
		_col_cyl(c, Vector3(sx * 5.6, 0.6, 39.6), 0.6, 0.0, 7.2, 12)
		var fp: Array = []
		for q in 12:
			var t := TAU * q / 12.0
			for pr in [Vector2(0.9, 0.0), Vector2(0.9, 0.4), Vector2(0.6, 0.55)]:
				fp.append(Vector3(sx * 5.6 + cos(t) * pr.x, 0.6 + pr.y, 39.6 + sin(t) * pr.x))
		_col_pts(c, fp)
	# kiriş + saçak (eteklerle aynı kahverengi kiremit, dışa eğimli)
	_bev(c, Vector3(0, 7.6, 39.6), Vector3(13.6, 0.8, 0.9), 0.08, RED.darkened(0.15))
	_beam(c, Vector3(-5.6, 7.6, 35.0), Vector3(-5.6, 7.6, 39.6), Vector3.UP, 0.6, 0.7, RED.darkened(0.15))
	_beam(c, Vector3(5.6, 7.6, 35.0), Vector3(5.6, 7.6, 39.6), Vector3.UP, 0.6, 0.7, RED.darkened(0.15))
	var W := 8.3
	var p0y := 10.4; var p1y := 8.1
	_plane(c, [Vector3(-W, p0y, 34.4), Vector3(W, p0y, 34.4), Vector3(W, p1y, 41.8), Vector3(-W, p1y, 41.8)], TILE, 0.4)
	for i in 21:
		var u := -W + 0.4 + i * (2.0 * W - 0.8) / 20.0
		_beam(c, Vector3(u, p0y + 0.07, 34.8), Vector3(u, p1y + 0.07, 41.7), Vector3.UP, 0.16, 0.12, TILE_RIB)
	_box(c, Vector3(0, p1y - 0.28, 41.86), Vector3(2.0 * W + 0.1, 0.42, 0.14), ROOF_E.darkened(0.2))
	# 火影 pano (eski kuleden aynı yazı) saçak kirişinin önünde
	_bev(c, Vector3(0, 6.55, 40.15), Vector3(4.4, 1.5, 0.22), 0.05, CREAM)
	_box(c, Vector3(0, 6.55, 40.04), Vector3(4.7, 1.8, 0.1), FRAME)
	(c.b as Builder).kanji(_bl(c, Vector3(0, 6.55, 40.3)), "火影", 1.2, RED.darkened(0.25), c.yaw)
	# gece: saçak altı iki lamba
	for sx in [-1.0, 1.0]:
		_box(c, Vector3(sx * 3.2, 8.2, 38.0), Vector3(0.7, 0.4, 0.7), MB.WIN_LIT)
		_box(c, Vector3(sx * 3.2, 8.6, 38.0), Vector3(0.08, 0.5, 0.08), FRAME)


static func _bl(c: Dictionary, p: Vector3) -> Vector3:   # Builder yereli (kanji için)
	return Vector3(float(c.x) + float(c.s) * p.x, p.y, float(c.n) - float(c.s) * p.z)


# ------------------------------------------------------------------ batı ikinci davul (ref: soldaki daha küçük, çatısı yazısız)
static func _west_tower(c: Dictionary) -> void:
	_rev(c, WEST + Vector3(0, -3.0, 0), [Vector2(0.0, 0.0), Vector2(21.0, 0.0), Vector2(21.0, 3.0), Vector2(20.4, 3.6), Vector2(0.0, 3.6)], STONE, 48)
	_col_bevel(c, WEST, 21.0, 0.6, 48)
	_drum(c, WEST, 19.0, 0.6, 17.3, 1.2)
	_drum(c, WEST, 16.0, 17.3, 32.6)
	_skirt(c, WEST, 15.8, 19.0, 23.0, 16.1, 0.5, 3.0)
	_skirt(c, WEST, 15.4, 33.3, 19.8, 31.1, 0.45, 3.0)
	_deck(c, WEST, 15.0, 32.6)
	_windows(c, WEST, 19.0, [5.0, 11.6], 18.0, 0.0, 9.0)
	_windows(c, WEST, 16.0, [23.4, 28.6], 20.0, 0.0, 5.0)
	_pipes(c, WEST, 19.0, 0.6, 16.4, [150.0, 300.0])
	_awning(c, WEST, 16.0, 200.0, 26.2, 3.6)
	# ön (güney) kapı + küçük saçak
	var a := 170.0
	var bs := _rad_basis(a)
	_box(c, _P(WEST, a, 19.05, 2.1), Vector3(2.4, 3.2, 0.14), FRAME, bs)
	_box(c, _P(WEST, a, 19.12, 2.0), Vector3(2.0, 2.9, 0.06), Color(0.5, 0.31, 0.17), bs)
	_awning(c, WEST, 19.0, a, 4.2, 3.6)
	# yanan kapı lambası
	_box(c, _P(WEST, a + 6.0, 19.15, 3.6), Vector3(0.5, 0.5, 0.2), MB.WIN_LIT, bs)


# ------------------------------------------------------------------ doğu idari kanat (ref: düz çatılı kutu bina + su depoları)
static func _east_wing(c: Dictionary) -> void:
	var cu := 72.0; var cf := -6.0
	var W := 60.0; var D := 40.0; var H := 26.0
	_bev(c, Vector3(cu, H * 0.5, cf), Vector3(W, H, D), 0.3, CREAM)
	_col(c, Vector3(cu, H * 0.5, cf), Vector3(W, H, D))
	_bev(c, Vector3(cu, 0.6, cf), Vector3(W + 0.5, 1.2, D + 0.5), 0.15, STONE)   # taş süpürgelik
	_col(c, Vector3(cu, 0.6, cf), Vector3(W + 0.5, 1.2, D + 0.5))
	# kat saçak bantları (kırmızı-kahve) + üst korniş
	for fl in 3:
		var y := 8.3 + fl * 8.0
		_bev(c, Vector3(cu, y, cf), Vector3(W + 1.6, 0.35, D + 1.6), 0.06, TILE)
		_col(c, Vector3(cu, y, cf), Vector3(W + 1.6, 0.35, D + 1.6))
	_bev(c, Vector3(cu, H + 0.4, cf), Vector3(W + 1.2, 0.8, D + 1.2), 0.15, RED.darkened(0.15))
	_col(c, Vector3(cu, H + 0.4, cf), Vector3(W + 1.2, 0.8, D + 1.2))
	# çatı kenar duvarı
	for sd in [[Vector3(cu, H + 1.3, cf + D * 0.5 + 0.35), Vector3(W + 1.2, 1.2, 0.5)], [Vector3(cu, H + 1.3, cf - D * 0.5 - 0.35), Vector3(W + 1.2, 1.2, 0.5)],
			[Vector3(cu + W * 0.5 + 0.35, H + 1.3, cf), Vector3(0.5, 1.2, D + 1.2)], [Vector3(cu - W * 0.5 - 0.35, H + 1.3, cf), Vector3(0.5, 1.2, D + 1.2)]]:
		_bev(c, sd[0], sd[1], 0.08, CREAM_D)
		_col(c, sd[0], sd[1])
	# pencereler: ön / arka 9, yanlar 5 (batı yüzünde köprü ağzı boş)
	for fl in 3:
		var y := 4.5 + fl * 8.0
		for i in 9:
			var u := cu - 25.0 + i * 6.25
			for side in [1.0, -1.0]:
				var ff: float = cf + side * (D * 0.5 + 0.02)
				_box(c, Vector3(u, y, ff), Vector3(3.6, 3.2, 0.14), FRAME)
				_box(c, Vector3(u, y, ff + side * 0.05), Vector3(3.1, 2.7, 0.08), MB.WIN_KEY)
				_box(c, Vector3(u, y - 1.75, ff + side * 0.12), Vector3(3.9, 0.14, 0.4), STONE)
		for i in 5:
			var f := cf - 15.0 + i * 7.5
			for side in [1.0, -1.0]:
				if side < 0.0 and absf(f - cf) < 4.0 and fl == 1:
					continue
				var uu: float = cu + side * (W * 0.5 + 0.02)
				_box(c, Vector3(uu, y, f), Vector3(0.14, 3.2, 3.6), FRAME)
				_box(c, Vector3(uu + side * 0.05, y, f), Vector3(0.08, 2.7, 3.1), MB.WIN_KEY)
	# ön giriş kapısı + saçak
	var du := 58.0; var fz := cf + D * 0.5
	_box(c, Vector3(du, 1.9, fz + 0.05), Vector3(3.0, 3.4, 0.14), FRAME)
	_box(c, Vector3(du, 1.85, fz + 0.1), Vector3(2.6, 3.1, 0.06), Color(0.5, 0.31, 0.17))
	_plane(c, [Vector3(du - 2.6, 4.4, fz), Vector3(du + 2.6, 4.4, fz), Vector3(du + 2.6, 3.8, fz + 1.9), Vector3(du - 2.6, 3.8, fz + 1.9)], TILE, 0.18)
	_box(c, Vector3(du + 2.0, 3.0, fz + 0.12), Vector3(0.4, 0.4, 0.2), MB.WIN_LIT)
	# iniş boruları
	for u in [cu - 29.6, cu + 29.6]:
		_rod(c, Vector3(u, 0.6, fz + 0.3), Vector3(u, H, fz + 0.3), 0.14, PIPE, 6)
	# çatıda su depoları (ref: kutu binaların çatısında yuvarlak depolar) + ayaklar
	for t in 3:
		var tp := Vector3(cu - 18.0 + t * 16.0, H + 0.0, cf + 6.0)
		for lx in [-1.6, 1.6]:
			for lz in [-1.6, 1.6]:
				_box(c, tp + Vector3(lx, 1.0, lz), Vector3(0.3, 2.0, 0.3), FRAME)
		_rev(c, tp + Vector3(0, 2.0, 0), [Vector2(2.5, 0.0), Vector2(2.5, 4.4)], TANK, 16)
		_col_cyl(c, tp + Vector3(0, 2.0, 0), 2.5, 0.0, 4.4, 16)
		_rev(c, tp + Vector3(0, 6.4, 0), [Vector2(0.0, 0.0), Vector2(2.75, 0.0), Vector2(2.75, 0.2), Vector2(0.0, 1.1)], TANK.darkened(0.25), 16)
		var tq: Array = []
		for q in 16:
			var tt := TAU * q / 16.0
			for pr in [Vector2(2.75, 6.4), Vector2(2.75, 6.6), Vector2(0.3, 7.4)]:
				tq.append(tp + Vector3(cos(tt) * pr.x, pr.y, sin(tt) * pr.x))
		_col_pts(c, tq)
		_sweep(c, tp + Vector3(0, 0, 0), -180.0, 180.0, _rect(2.5, 2.62, 3.6, 3.8), [TANK.darkened(0.3)], [0, 3], false, 30.0)
	# anten
	_rod(c, Vector3(cu - 18.0, H + 1.9, cf - 14.0), Vector3(cu - 18.0, H + 8.0, cf - 14.0), 0.1, FRAME, 6)
	for kk in 3:
		_box(c, Vector3(cu - 18.0, H + 5.0 + kk * 0.9, cf - 14.0), Vector3(2.4 - kk * 0.5, 0.08, 0.08), FRAME)


# ------------------------------------------------------------------ kapalı köprüler (kule <-> kanatlar)
static func _bridges(c: Dictionary) -> void:
	for br in [[34.0, 42.5, 14.0, 18.0], [-49.5, -34.0, 12.0, 16.0]]:
		var u0: float = br[0]; var u1: float = br[1]; var y0: float = br[2]; var y1: float = br[3]
		var cu := (u0 + u1) * 0.5; var L := u1 - u0
		_bev(c, Vector3(cu, (y0 + y1) * 0.5, -6.0), Vector3(L, y1 - y0, 5.6), 0.2, CREAM.darkened(0.04))
		_col(c, Vector3(cu, (y0 + y1) * 0.5, -6.0), Vector3(L, y1 - y0, 5.6))
		_bev(c, Vector3(cu, y1 + 0.2, -6.0), Vector3(L, 0.4, 6.6), 0.1, TILE)
		_col(c, Vector3(cu, y1 + 0.2, -6.0), Vector3(L, 0.4, 6.6))
		_bev(c, Vector3(cu, y0 - 0.2, -6.0), Vector3(L, 0.4, 6.0), 0.1, WALL_D)
		var k := int(L / 3.0)
		for i in k:
			var u := u0 + (i + 0.5) * L / k
			for sd in [1.0, -1.0]:
				_box(c, Vector3(u, (y0 + y1) * 0.5 + 0.2, -6.0 + sd * 2.82), Vector3(1.6, 1.8, 0.1), MB.WIN_KEY)

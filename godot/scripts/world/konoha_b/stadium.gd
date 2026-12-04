extends RefCounted
## Chūnin Sınavı stadyumu (Konoha) — elle 3B model (2026-12-03).
## Kaynaklar (_tmp/bld/stadium/ref): Konoha_Stadium.png + Konohagakure_Stadium.png (havadan, Boruto dönemi), Konoha_Crush.png +
## b_Invasion_of_Konoha.png (Part I dış duvar: pas-ten renkli panelli yüksek dış duvar, üstte korkuluk), Gaara_vs_Sasuke.png +
## Gaara_facing_Sasuke.png (yeşil kavisli iç saha duvarı), Naruto_vs_Neji.png + b_Shikamaru_vs_Temari.png (toprak saha, kenarda çim
## ve ağaçlar). Ortak tasarım: yuvarlak toprak saha, çevresinde yüksek kavisli iç duvar, üstünde basamaklı tribün, tribün dilimlerinin
## üstünde kırmızı kavisli çatılar, bir yanda saha üstüne bakan kule (gözlem penceresi + Kage locası), karşıda giriş tüneli ve
## dış kapı saçağı, en dışta dibinde sütun sırası olan yüksek dış duvar, çevresinde taş döşeli halka meydan.
## Yerel eksen: u sağ (dn=-1'de doğu), f ön (dn=-1'de güney = giriş kapısı), y yukarı. Açı a: 0 = arka (Kage kulesi), 180 = giriş.
##
## BAĞLANTI NOKTALARI (yerel u, f; eski Stadium.build(b, 1050, -700, gy, konoha, kage_dir 0) ile aynı yer ve ölçüler, dn = -1):
##  - merkez (0, 0); saha yarıçapı 58 (düz, y 0.06); dövüşçü noktaları (0, ±14)
##  - seyirci basamakları: t = 0..5, yarıçap 60.2 + 2.4 t (basamak ortası), üst yüz y 9.8 + 1.6 t (Exams.spawn_audience ile aynı)
##  - giriş tüneli a = 180 (f +58..+78, genişlik ~9 m, yükseklik 5.5); dış kapı saçağı f ≈ 81; "[F] Chūnin Sınavı başvurusu" (0, 84)
##  - Kage locası (0, -60), platform üstü y 12.3, iki koltuk u ±2; Kage kulesi u ±11, f -63..-86, y 0..28 (+ çatı)
##  - dış duvar yarıçap 77.6; meydan halkası 96'ya kadar (yalnız görsel döşeme)

const FIELD := Color(0.7, 0.6, 0.43)
const FIELD_D := Color(0.62, 0.52, 0.37)
const GRASS := Color(0.42, 0.56, 0.28)
const INNER := Color(0.5, 0.6, 0.47)
const INNER_D := Color(0.4, 0.49, 0.38)
const STAND := Color(0.74, 0.72, 0.66)
const RISER := Color(0.6, 0.58, 0.53)
const BENCH := Color(0.5, 0.36, 0.25)
const OUTER := Color(0.64, 0.46, 0.36)
const OUTER_D := Color(0.5, 0.36, 0.28)
const COPING := Color(0.64, 0.62, 0.58)
const RAIL := Color(0.36, 0.34, 0.33)
const ROOF := Color(0.64, 0.29, 0.25)
const ROOF_U := Color(0.42, 0.24, 0.2)
const ROOF_E := Color(0.58, 0.24, 0.2)
const TOWER := Color(0.87, 0.85, 0.79)
const TOWER_D := Color(0.7, 0.68, 0.63)
const WOOD := Color(0.42, 0.27, 0.19)
const PAVE := Color(0.8, 0.74, 0.6)
const PAVE_D := Color(0.7, 0.64, 0.5)
const SEG := 5.0   # derece / dilim (72 dilim)
const GATE := 4.0  # giriş tüneli yarım açı (derece)
const TOWER_A := 11.0   # kulenin kapladığı yarım açı (tribün yok)
const R_FIELD := 58.0


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var s := 1.0 if dn < 0.0 else -1.0
	var bas := Basis.IDENTITY if dn < 0.0 else Basis(Vector3.UP, PI)
	var c := {"b": b, "T": Transform3D(bas, b.w(Vector3(x, 0, n))), "yaw": 0.0 if dn < 0.0 else 180.0, "x": x, "n": n, "s": s}
	_field(c)
	_inner_wall(c)
	_stands(c)
	_outer_wall(c)
	_canopies(c)
	_tower(c)
	_gate(c)
	_plaza(c)
	_trees(c)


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
## 15 cm'den ince şeritler (derz, çıta, kafes çubuğu, mertek) ve 0.5 m'den küçük süsler düz kutu
static func _soft(c: Dictionary, p: Vector3, size: Vector3, col: Color, bas: Basis, rmin: float) -> void:
	var mn := minf(size.x, minf(size.y, size.z))
	var mb := _m(c, p, _mx(size))
	var xb := (c.T as Transform3D).basis * bas
	if mn < 0.15 or _mx(size) < 0.5:   # ince çıta / küçük süs: düz kutu (üçgen bütçesi)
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


## Kutupsal nokta: a derece (0 = arka / kule, 180 = giriş), r yarıçap
static func _P(a: float, r: float, y: float) -> Vector3:
	var ar := deg_to_rad(a)
	return Vector3(sin(ar) * r, y, -cos(ar) * r)


## Kesit süpürme: prof (r, y) dışbükey kapalı kesit, a0..a1 yayı boyunca SEG dilimlerle; ecol kenar renkleri (prof[i]->prof[i+1]),
## skip gizli kenarlar, caps uç kapakları, solid dilim başına dışbükey çarpışma
static func _sweep(c: Dictionary, a0: float, a1: float, prof: Array, ecol: Array, skip := [], caps := true, solid := true, seg := SEG) -> void:
	var k := maxi(1, int(ceil((a1 - a0) / seg - 0.001)))
	var da := (a1 - a0) / k
	var pc := Vector2.ZERO
	for q in prof:
		pc += q
	pc /= float(prof.size())
	var hgt := 0.0
	for q in prof:
		hgt = maxf(hgt, absf(q.y - pc.y) * 2.0)
	for i in k:
		var a := a0 + i * da
		var e := a + da
		var am := a + da * 0.5
		var mid := _P(am, pc.x, pc.y)
		var chord := deg_to_rad(da) * pc.x
		var mb := _m(c, mid, maxf(chord, hgt))
		var body := _wp(c, mid)
		for j in prof.size():
			var p: Vector2 = prof[j]
			var q: Vector2 = prof[(j + 1) % prof.size()]
			var cls := j
			if prof.size() != 4:   # yuvarlatılmış kesit: kenar sınıfı yönünden (0 alt, 1 dış, 2 üst, 3 iç)
				var nr := q.y - p.y; var ny := p.x - q.x
				cls = (2 if ny > 0.0 else 0) if absf(ny) >= absf(nr) else (1 if nr > 0.0 else 3)
			if cls in skip:
				continue
			_face(mb, [_wp(c, _P(a, p.x, p.y)), _wp(c, _P(a, q.x, q.y)), _wp(c, _P(e, q.x, q.y)), _wp(c, _P(e, p.x, p.y))], body, ecol[cls % ecol.size()])
		if caps and (i == 0 or i == k - 1):
			for aa in ([a] if i == 0 else []) + ([e] if i == k - 1 else []):
				var cap: Array = []
				for p in prof:
					cap.append(_wp(c, _P(aa, p.x, p.y)))
				_face(mb, cap, body, ecol[0])
		if solid:
			var pts: Array = []
			var ca := a - (0.03 if i > 0 else 0.0)   # komşu dilimlerle hafif bindirme: ortak yüzeyde ışın kaçmasın
			var ce := e + (0.03 if i < k - 1 else 0.0)
			for p in prof:
				pts.append(_P(ca, p.x, p.y))
				pts.append(_P(ce, p.x, p.y))
			_col_pts(c, pts)


static func _rect(r0: float, r1: float, y0: float, y1: float, rad := 0.0) -> Array:
	if rad <= 0.0:
		return [Vector2(r0, y0), Vector2(r1, y0), Vector2(r1, y1), Vector2(r0, y1)]
	# yuvarlatılmış köşeli kesit (BRIEF "yumuşak kenar"): her köşe 2 dilim
	rad = minf(rad, minf(r1 - r0, y1 - y0) * 0.45)
	var out := []
	var cs := [[Vector2(r1 - rad, y0 + rad), -90.0], [Vector2(r1 - rad, y1 - rad), 0.0], [Vector2(r0 + rad, y1 - rad), 90.0], [Vector2(r0 + rad, y0 + rad), 180.0]]
	for cc in cs:
		for k in 3:
			var an := deg_to_rad(float(cc[1]) + k * 45.0)
			out.append((cc[0] as Vector2) + Vector2(cos(an), sin(an)) * rad)
	return out


## Açı aralığından [lo, hi] boşluklarını çıkarır
static func _spans(a0: float, a1: float, gaps: Array) -> Array:
	var out := [[a0, a1]]
	for g in gaps:
		var nx := []
		for sp in out:
			if g[1] <= sp[0] or g[0] >= sp[1]:
				nx.append(sp)
				continue
			if g[0] > sp[0]:
				nx.append([sp[0], g[0]])
			if g[1] < sp[1]:
				nx.append([g[1], sp[1]])
		out = nx
	return out


## Yerel dışbükey çatı levhası: üst yüz col, alt ROOF_U, kenar ROOF_E; dışbükey çarpışma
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


# ------------------------------------------------------------------ saha
static func _field(c: Dictionary) -> void:
	# toprak saha: merkezden dışa halkalar; kenarda çim kuşağı (ref: Shikamaru / Temari, Naruto / Neji sahneleri)
	var rings := [[0.0, 20.0, FIELD], [20.0, 44.0, FIELD], [44.0, 51.0, FIELD_D.lerp(GRASS, 0.35)], [51.0, R_FIELD + 0.2, GRASS]]
	for rg in rings:
		var r0: float = rg[0]; var r1: float = rg[1]
		var k := 24 if r1 <= 20.0 else 72
		for i in k:
			var a := 360.0 * i / k
			var e := 360.0 * (i + 1) / k
			var mid := _P(a + 180.0 / k, (r0 + r1) * 0.5, 0.06)
			var mb := _m(c, mid, INF)
			var below := _wp(c, mid - Vector3.UP)
			if r0 <= 0.0:
				_face(mb, [_wp(c, Vector3(0, 0.06, 0)), _wp(c, _P(a, r1, 0.06)), _wp(c, _P(e, r1, 0.06))], below, rg[2])
			else:
				_face(mb, [_wp(c, _P(a, r0, 0.06)), _wp(c, _P(a, r1, 0.06)), _wp(c, _P(e, r1, 0.06)), _wp(c, _P(e, r0, 0.06))], below, rg[2])
	# toprakta koyu lekeler / çim adaları (düz, ince)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5807
	for i in 26:
		var a := rng.randf() * 360.0
		var r := rng.randf_range(6.0, 46.0)
		var p := _P(a, r, 0.075)
		var rad := rng.randf_range(1.2, 3.6)
		var col := FIELD_D if i % 3 != 0 else GRASS.lerp(FIELD, 0.3)
		var pts: Array = []
		for j in 9:
			var t := TAU * j / 9.0
			var rr := rad * rng.randf_range(0.7, 1.15)
			pts.append(_wp(c, p + Vector3(cos(t) * rr, 0, sin(t) * rr * rng.randf_range(0.7, 1.0))))
		_face(_m(c, p, rad * 2.0), pts, _wp(c, p - Vector3.UP), col)
	# sahanın ince zemini (oyuncu sahaya inince toprakta yürür)
	(c.b as Builder)._collide_cyl(_wp(c, Vector3(0, 0.03, 0)), R_FIELD + 0.2, 0.06)


# ------------------------------------------------------------------ iç duvar (yeşil, saha kenarı) + korkuluklu ön parapet
static func _inner_wall(c: Dictionary) -> void:
	for sp in _spans(-180.0, 180.0, [[180.0 - GATE, 180.0 + GATE], [-180.0, -180.0 + GATE]]):
		# alt koyu bant + gövde (iç yüz sahaya bakar)
		_sweep(c, sp[0], sp[1], _rect(58.0, 59.4, 0.0, 0.6), [INNER_D, INNER_D, INNER_D, INNER_D], [0], true, true)
		_sweep(c, sp[0], sp[1], _rect(58.0, 59.4, 0.6, 9.0, 0.2), [INNER, INNER, COPING, INNER], [0, 1], true, true)
	# tünel üstü lento (giriş tünelinin üstünde duvar sürer)
	_sweep(c, 180.0 - GATE, 180.0 + GATE, _rect(58.0, 59.4, 5.5, 9.0), [INNER_D, INNER, INNER, INNER])
	# panel derzleri (dikey, iç yüzde) — ince, çarpışmasız
	for i in 72:
		var a := i * SEG
		if absf(a - 180.0) < GATE + 0.5:
			continue
		_box(c, _P(a, 57.97, 4.8), Vector3(0.12, 8.4, 0.06), INNER_D, Basis(Vector3.UP, deg_to_rad(-a)))
	# ön parapet (tribünün önü, 1 m) + üst metal korkuluk
	_sweep(c, -180.0, 180.0, _rect(58.0, 58.7, 9.0, 10.8, 0.14), [COPING, COPING, COPING, INNER], [0], false, true)
	for i in 72:
		var a := i * SEG
		_rod(c, _P(a, 58.35, 10.8), _P(a, 58.35, 11.7), 0.05, RAIL, 6)
		_rod(c, _P(a, 58.35, 11.7), _P(a + SEG, 58.35, 11.7), 0.05, RAIL, 6)


# ------------------------------------------------------------------ tribün basamakları (6 sıra) + oturaklar + üst gezinti yolu
static func _stands(c: Dictionary) -> void:
	var gaps := [[-TOWER_A, TOWER_A]]
	for sp in _spans(-180.0, 180.0, gaps):
		var a0: float = sp[0]; var a1: float = sp[1]
		for t in 6:
			var r0 := 59.0 + 2.4 * t
			var r1 := r0 + 2.4
			var top := 9.8 + 1.6 * t
			var y0 := 9.0 if t == 0 else top - 1.6
			# basamak bloğu: üst + ön yüz (arka yüzü bir üst basamak örter)
			_sweep(c, a0, a1, _rect(r0, r1, y0, top, 0.08), [RISER, RISER, STAND if t % 2 == 0 else STAND.darkened(0.05), RISER], [0, 1], true, true)
			# oturak (ahşap uzun bank) — ince, çarpışmasız
			_sweep(c, a0 + 0.4, a1 - 0.4, _rect(r0 + 0.3, r0 + 0.85, top, top + 0.42, 0.06), [BENCH.darkened(0.2), BENCH, BENCH.lightened(0.08), BENCH], [0], true, false, SEG * 2.0)
		# üst gezinti yolu (son basamağın arkası)
		_sweep(c, a0, a1, _rect(73.4, 75.6, 17.8 - 1.6, 17.8, 0.1), [RISER, RISER, STAND.darkened(0.08), RISER], [0, 1], true, true)
		# basamak gövdelerinin altı: iç duvarla dış duvar arası dolu (tribün altı)
		_sweep(c, a0, a1, [Vector2(59.4, 0.0), Vector2(75.6, 0.0), Vector2(75.6, 16.2), Vector2(59.4, 9.0)], [RISER], [0, 1, 2, 3], false, false)
	# tribün altı çarpışma kütlesi (giriş tüneli ve kule boşluğu hariç)
	for sp in _spans(-180.0, 180.0, [[180.0 - GATE, 180.0 + GATE], [-180.0, -180.0 + GATE]]):
		_sweep(c, sp[0], sp[1], _rect(59.4, 75.6, 0.0, 9.0), [RISER], [0, 1, 2, 3], false, true)
	_sweep(c, 180.0 - GATE, 180.0 + GATE, _rect(59.4, 75.6, 5.5, 9.0), [RISER.darkened(0.25), RISER, RISER, RISER], [1, 2, 3], false, true)
	# merdivenler: sahadan bakınca tribünü bölen dik geçitler (her 30 derecede, koyu şerit)
	for i in 12:
		var a := 15.0 + i * 30.0
		if absf(a) < TOWER_A + 2.0 or absf(a - 360.0) < TOWER_A + 2.0:
			continue
		for t in 6:
			var r0 := 59.0 + 2.4 * t
			var top := 9.8 + 1.6 * t
			for hs in 2:
				var bc := _P(a, r0 + 0.6 + hs * 1.2, top + hs * 0.8)
				var bb := Basis(Vector3.UP, deg_to_rad(-a))
				_box(c, bc, Vector3(1.6, 0.8, 1.2), RISER.darkened(0.12), bb)
				var cps: Array = []
				for sx in [-0.8, 0.8]:
					for sy in [-0.4, 0.4]:
						for sz in [-0.6, 0.6]:
							cps.append(bc + bb * Vector3(sx, sy, sz))
				_col_pts(c, cps)


# ------------------------------------------------------------------ dış duvar (pas-ten, panelli, dipte sütunlar, üstte korkuluk)
static func _outer_wall(c: Dictionary) -> void:
	var gaps := [[-8.0, 8.0]]   # kule (u ±11) duvarı r 75.6-77.6'da ±8.1-8.4 derece kaplar
	for sp in _spans(-180.0, 180.0, gaps):
		var a0: float = sp[0]; var a1: float = sp[1]
		# dipte geri çekik koyu kaide (sütunların arkası)
		var gg := [[180.0 - GATE, 180.0 + GATE], [-180.0 - GATE, -180.0 + GATE]]
		for s2 in _spans(a0, a1, gg):
			_sweep(c, s2[0], s2[1], _rect(75.6, 76.8, 0.0, 2.4), [OUTER_D.darkened(0.3)], [3], true, true)
			_sweep(c, s2[0], s2[1], _rect(75.6, 77.6, 2.4, 19.4, 0.25), [OUTER_D, OUTER, COPING, OUTER], [], true, true)
		# gövde (giriş tünelinin üstünde 5.5 m'den başlar)
		for g in gg:
			var lo := maxf(a0, g[0]); var hi := minf(a1, g[1])
			if hi - lo > 0.1:
				_sweep(c, lo, hi, _rect(75.6, 77.6, 5.5, 19.4, 0.25), [OUTER_D.darkened(0.25), OUTER, COPING, OUTER], [], true, true)
		# taç kuşağı (dışa taşan)
		_sweep(c, a0, a1, _rect(75.4, 78.2, 19.4, 19.95, 0.15), [COPING.darkened(0.1), COPING, COPING.lightened(0.05), COPING], [], true, true)
		# yatay panel derzleri
		for yy in [7.6, 13.2]:
			_sweep(c, a0, a1, _rect(77.6, 77.72, yy, yy + 0.18), [OUTER_D], [], false, false, SEG)
		# dikey nervürler + dip sütunları
		var k := int(round((a1 - a0) / SEG))
		for i in k + 1:
			var a := a0 + i * (a1 - a0) / k
			if absf(absf(a) - 180.0) < GATE + 0.5:
				continue
			_bev(c, _P(a, 77.8, 10.9), Vector3(0.7, 17.0, 0.45), 0.08, OUTER_D, Basis(Vector3.UP, deg_to_rad(-a)))
			var cp := _P(a, 77.25, 0.0)
			_rod(c, cp, cp + Vector3(0, 2.4, 0), 0.38, COPING, 10)
			var cc := PackedVector3Array()   # görünen 10'gen sütunla birebir
			for j in 10:
				var t := TAU * (j + 0.5) / 10.0
				for yy in [-1.2, 1.2]:
					cc.append((c.T as Transform3D).basis * Vector3(cos(t) * 0.38, yy, sin(t) * 0.38))
			(c.b as Builder)._collide_convex(_wp(c, cp + Vector3(0, 1.2, 0)), cc, 0.4)
		# üst korkuluk (gezinti yolu kenarı)
		for i in k:
			var a := a0 + i * (a1 - a0) / k
			_rod(c, _P(a, 75.9, 19.95), _P(a, 75.9, 21.0), 0.05, RAIL, 6)
			_rod(c, _P(a, 75.9, 21.0), _P(a + (a1 - a0) / k, 75.9, 21.0), 0.05, RAIL, 6)


# ------------------------------------------------------------------ tribün çatıları (kırmızı kavisli dilimler; ref: havadan iki kare)
static func _canopies(c: Dictionary) -> void:
	var secs := [[22.0, 78.0], [100.0, 160.0], [200.0, 260.0], [282.0, 338.0]]
	for sc in secs:
		var a0: float = sc[0]; var a1: float = sc[1]
		# kavisli kesit: arka (dış duvar) yüksek, ön (saha) alçak; 3 kademe (ref'teki üç şerit)
		var pr := [[63.5, 24.6], [68.0, 25.9], [72.5, 26.9], [77.2, 27.5]]
		for j in 3:
			var ri: float = pr[j][0]; var yi: float = pr[j][1]
			var ro: float = pr[j + 1][0]; var yo: float = pr[j + 1][1]
			_sweep(c, a0, a1, [Vector2(ri, yi), Vector2(ro, yo), Vector2(ro, yo - 0.4), Vector2(ri, yi - 0.4)], [ROOF.lightened(0.04 * j), ROOF_E, ROOF_U, ROOF_E], [], true, true)
			# kademe arası çıta
			_sweep(c, a0, a1, _rect(ro - 0.2, ro + 0.2, yo, yo + 0.18, 0.06), [ROOF_E], [], false, true)
		# ön kenar saçak tahtası
		_sweep(c, a0, a1, _rect(63.3, 63.6, 24.0, 24.75, 0.08), [ROOF_E], [], true, true)
		# taşıyıcılar: dış duvar üstünden kalkan dikmeler + çatı altına eğik dikme
		var k := int(round((a1 - a0) / 7.0))
		for i in k + 1:
			var a := a0 + i * (a1 - a0) / k
			var bp := _P(a, 76.4, 19.95)
			_rod(c, bp, _P(a, 76.4, 27.1), 0.28, WOOD.lightened(0.2), 8)
			(c.b as Builder)._collide_cyl(_wp(c, _P(a, 76.4, 23.5)), 0.28, 7.2)
			_beam(c, _P(a, 76.2, 22.4), _P(a, 67.5, 25.3), Vector3.UP, 0.25, 0.32, WOOD.lightened(0.2), 0.04)


# ------------------------------------------------------------------ Kage kulesi + Kage locası (çatılı köşk)
static func _tower(c: Dictionary) -> void:
	var f0 := -63.0; var f1 := -86.0; var hw := 11.0; var H := 28.0
	var cf := (f0 + f1) * 0.5
	_bev(c, Vector3(0, H * 0.5, cf), Vector3(hw * 2.0, H, f0 - f1), 0.15, TOWER)
	_col(c, Vector3(0, H * 0.5, cf), Vector3(hw * 2.0, H, f0 - f1))
	for su in [-1.0, 1.0]:
		for ff in [f0, f1]:
			_col(c, Vector3(su * hw, H * 0.5, ff), Vector3(0.9, H, 0.9))   # köşe pilastrları
	# kule önündeki tribün boşluğu: tribün altı kütlenin üst yüzü görünür döşeme
	_sweep(c, -TOWER_A, TOWER_A, _rect(59.4, 75.6, 8.6, 9.0), [RISER, RISER, STAND.darkened(0.1), RISER], [0], true, false)
	# kat bantları + köşe pilastırları
	for yy in [9.0, 18.0]:
		_bev(c, Vector3(0, yy, cf), Vector3(hw * 2.0 + 0.3, 0.4, f0 - f1 + 0.3), 0.06, TOWER_D)
	for su in [-1.0, 1.0]:
		for ff in [f0, f1]:
			_bev(c, Vector3(su * hw, H * 0.5, ff), Vector3(0.9, H, 0.9), 0.1, TOWER_D)
	# sahaya bakan gözlem penceresi (ref: kulede geniş koyu pencere) + çerçeve
	_box(c, Vector3(0, 22.5, f0 + 0.04), Vector3(15.0, 3.2, 0.1), MB.WIN_KEY)
	_bev(c, Vector3(0, 24.25, f0 + 0.15), Vector3(15.6, 0.35, 0.3), 0.04, TOWER_D)
	_bev(c, Vector3(0, 20.75, f0 + 0.2), Vector3(15.8, 0.35, 0.4), 0.04, TOWER_D)
	for i in 6:
		_box(c, Vector3(-7.5 + i * 3.0, 22.5, f0 + 0.12), Vector3(0.22, 3.2, 0.12), TOWER_D)
	# kule ön yüzünde yuvarlak arma levhası (yazısız)
	_rev(c, Vector3(0, 26.0, f0 + 0.05), [Vector2(0.0, 0.0), Vector2(1.1, 0.0), Vector2(1.1, 0.12), Vector2(0.0, 0.12)], TOWER_D, 20, Basis(Vector3.RIGHT, PI * 0.5))
	# dış (arka ve yan) yüzlerde pencere sıraları
	for fl in 3:
		var wy := 4.5 + fl * 9.0
		for i in 5:
			var uu := -8.0 + i * 4.0
			_box(c, Vector3(uu, wy, f1 - 0.04), Vector3(2.0, 2.2, 0.1), MB.WIN_KEY)
			_bev(c, Vector3(uu, wy - 1.2, f1 - 0.15), Vector3(2.4, 0.18, 0.3), 0.03, TOWER_D)
		for su in [-1.0, 1.0]:
			for i in 4:
				var ff := f0 - 4.0 - i * 5.0
				if ff > -75.0 and fl < 2:
					continue   # yanın ön kısmı tribünle örtülü
				_box(c, Vector3(su * (hw + 0.04), wy, ff), Vector3(0.1, 2.2, 2.0), MB.WIN_KEY)
	# arka giriş kapısı + saçak
	_box(c, Vector3(0, 1.8, f1 - 0.05), Vector3(3.0, 3.6, 0.12), WOOD)
	_plane(c, [Vector3(-2.6, 4.6, f1), Vector3(2.6, 4.6, f1), Vector3(2.6, 4.1, f1 - 1.8), Vector3(-2.6, 4.1, f1 - 1.8)], ROOF, 0.2, true)
	# kule çatısı: kırma, kırmızı, geniş saçak
	var e := 1.6
	var y0 := H; var y1 := H + 4.2
	var A := Vector3(-hw - e, y0, f0 + e); var B := Vector3(hw + e, y0, f0 + e)
	var C := Vector3(hw + e, y0, f1 - e); var D := Vector3(-hw - e, y0, f1 - e)
	var R0 := Vector3(-hw * 0.45, y1, cf); var R1 := Vector3(hw * 0.45, y1, cf)
	_plane(c, [A, B, R1, R0], ROOF)
	_plane(c, [C, D, R0, R1], ROOF)
	_plane(c, [B, C, R1], ROOF)
	_plane(c, [D, A, R0], ROOF)
	_beam(c, R0 + Vector3(-0.3, 0.1, 0), R1 + Vector3(0.3, 0.1, 0), Vector3.UP, 0.5, 0.4, ROOF_E, 0.08)
	# Kage locası: kuleden sahaya uzanan platform, korkuluk, iki koltuk, dört dikmeli kırmızı köşk çatısı
	var pf0 := -57.6; var pf1 := -63.0; var phw := 6.5; var py := 12.3
	Stadium.mark_kage_box(c["b"], _wp(c, Vector3(0, py, -60.0)), _wp(c, Vector3(0, 0, 0)), [_wp(c, Vector3(-2.0, py + 0.5, -61.0)), _wp(c, Vector3(2.0, py + 0.5, -61.0))], "konoha")
	_bev(c, Vector3(0, py - 0.35, (pf0 + pf1) * 0.5), Vector3(phw * 2.0, 0.7, pf1 - pf0 + 0.0), 0.08, TOWER_D)
	_col(c, Vector3(0, py - 0.35, (pf0 + pf1) * 0.5), Vector3(phw * 2.0, 0.7, pf0 - pf1))
	for su in [-1.0, 1.0]:
		_beam(c, Vector3(su * phw * 0.8, py - 0.7, pf0 + 0.4), Vector3(su * phw * 0.8, py - 3.2, f0 + 0.1), Vector3.UP, 0.4, 0.5, TOWER_D, 0.05)   # dirsek
	_bev(c, Vector3(0, py + 0.5, pf0 + 0.15), Vector3(phw * 2.0, 1.0, 0.25), 0.04, WOOD)   # ön korkuluk tahtası
	_col(c, Vector3(0, py + 0.5, pf0 + 0.15), Vector3(phw * 2.0, 1.0, 0.3))
	for su in [-1.0, 1.0]:
		_bev(c, Vector3(su * (phw - 0.12), py + 0.5, (pf0 + pf1) * 0.5), Vector3(0.25, 1.0, pf0 - pf1), 0.04, WOOD)
		_col(c, Vector3(su * (phw - 0.12), py + 0.5, (pf0 + pf1) * 0.5), Vector3(0.3, 1.0, pf0 - pf1))
		var sp := Vector3(su * 2.0, py, -61.0)
		_bev(c, sp + Vector3(0, 0.25, 0), Vector3(1.4, 0.5, 1.3), 0.08, Color(0.62, 0.16, 0.13))   # koltuk oturağı
		_bev(c, sp + Vector3(0, 0.95, -0.55), Vector3(1.4, 1.4, 0.25), 0.08, Color(0.62, 0.16, 0.13))   # sırt
		for sx in [-1.0, 1.0]:
			_bev(c, sp + Vector3(sx * 0.72, 0.5, 0), Vector3(0.14, 0.5, 1.3), 0.03, WOOD)
	# köşk dikmeleri ve çatısı (kıvrık saçak hissi: iki eğimli kademe)
	var ry := py + 4.2
	for su in [-1.0, 1.0]:
		for ff in [pf0 + 0.4, pf1 + 0.4]:
			_rod(c, Vector3(su * (phw - 0.4), py, ff), Vector3(su * (phw - 0.4), ry, ff), 0.18, Color(0.55, 0.16, 0.12), 8)
			(c.b as Builder)._collide_cyl(_wp(c, Vector3(su * (phw - 0.4), (py + ry) * 0.5, ff)), 0.18, ry - py)
	_bev(c, Vector3(0, ry + 0.2, (pf0 + pf1) * 0.5 + 0.4), Vector3(phw * 2.0, 0.4, pf0 - pf1 + 0.4), 0.05, Color(0.55, 0.16, 0.12))
	var eo := 1.4
	var ka := Vector3(-phw - eo, ry + 0.2, pf0 + eo); var kb := Vector3(phw + eo, ry + 0.2, pf0 + eo)
	var kc := Vector3(phw + eo, ry + 0.2, pf1 - 0.2); var kd := Vector3(-phw - eo, ry + 0.2, pf1 - 0.2)
	var m0 := Vector3(-phw + 0.6, ry + 1.4, (pf0 + pf1) * 0.5 + 0.2); var m1 := Vector3(phw - 0.6, ry + 1.4, (pf0 + pf1) * 0.5 + 0.2)
	var t0 := Vector3(-phw * 0.35, ry + 2.6, (pf0 + pf1) * 0.5 - 0.3); var t1 := Vector3(phw * 0.35, ry + 2.6, (pf0 + pf1) * 0.5 - 0.3)
	_plane(c, [ka, kb, m1, m0], ROOF)
	_plane(c, [kb, kc, m1], ROOF)
	_plane(c, [kd, ka, m0], ROOF)
	_plane(c, [m0, m1, t1, t0], ROOF.darkened(0.04))
	_plane(c, [m1, kc, kd, m0], ROOF.darkened(0.08))
	_beam(c, t0 + Vector3(-0.3, 0.1, 0), t1 + Vector3(0.3, 0.1, 0), Vector3.UP, 0.35, 0.3, ROOF_E, 0.05)
	# kuleye tribünden geçiş: köşk yanlarına alçak duvar (tribün basamaklarının ucunu kapatır)
	for su in [-1.0, 1.0]:
		_bev(c, Vector3(su * (hw + 0.4), 13.5, -69.0), Vector3(0.8, 9.0, 12.0), 0.08, TOWER_D)
		_col(c, Vector3(su * (hw + 0.4), 13.5, -69.0), Vector3(0.8, 9.0, 12.0))


# ------------------------------------------------------------------ giriş: tünel iç yüzleri + dış kapı saçağı
static func _gate(c: Dictionary) -> void:
	# tünel tavanı ve zemin döşemesi
	var pts: Array = []
	for rr in [58.0, 77.6]:
		for aa in [180.0 - GATE, 180.0 + GATE]:
			pts.append(_P(aa, rr, 0.07))
	_face(_m(c, _P(180.0, 68.0, 0.07), 20.0), [_wp(c, pts[0]), _wp(c, pts[1]), _wp(c, pts[3]), _wp(c, pts[2])], _wp(c, _P(180.0, 68.0, -1.0)), PAVE_D)
	# tünel yan duvarları (tribün altı kütlenin kesik yüzleri)
	for aa in [180.0 - GATE, 180.0 + GATE]:
		var cap: Array = []
		for q in [Vector2(59.4, 0.0), Vector2(75.6, 0.0), Vector2(75.6, 5.5), Vector2(59.4, 5.5)]:
			cap.append(_wp(c, _P(aa, q.x, q.y)))
		_face(_m(c, _P(aa, 67.5, 2.7), 16.0), cap, _wp(c, _P(180.0 + (aa - 180.0) * 2.0, 67.5, 2.7)), RISER.darkened(0.1))
		for rr in [62.0, 67.0, 72.0]:
			_bev(c, _P(aa, rr, 2.75), Vector3(0.5, 5.5, 0.5), 0.06, RISER.darkened(0.2), Basis(Vector3.UP, deg_to_rad(-aa)))
	# tünel içi lambalar (tavanda)
	for rr in [62.0, 67.0, 72.0]:
		_box(c, _P(180.0, rr, 5.35), Vector3(1.2, 0.2, 0.6), MB.WIN_LIT)   # gece hep yanar
	# dış saçak (ref: kırmızı kavisli çatılı kapı, iki çift dikme)
	var gf := 81.0
	for su in [-1.0, 1.0]:
		for ff in [78.2, gf + 2.2]:
			_rod(c, Vector3(su * 4.6, 0.0, ff), Vector3(su * 4.6, 6.0, ff), 0.24, COPING, 10)
			(c.b as Builder)._collide_cyl(_wp(c, Vector3(su * 4.6, 3.0, ff)), 0.24, 6.0)
	_bev(c, Vector3(0, 6.2, (78.2 + gf + 2.2) * 0.5), Vector3(9.8, 0.4, gf + 2.2 - 78.2 + 0.6), 0.05, WOOD)
	# kavisli çatı: dışa doğru yuvarlanan 4 şerit
	var segs := [[77.8, 7.4], [80.2, 7.7], [82.4, 7.4], [84.0, 6.7], [84.8, 6.0]]
	for j in segs.size() - 1:
		var fa: float = segs[j][0]; var ya: float = segs[j][1]
		var fb: float = segs[j + 1][0]; var yb: float = segs[j + 1][1]
		_plane(c, [Vector3(-5.8, ya, fa), Vector3(5.8, ya, fa), Vector3(5.8, yb, fb), Vector3(-5.8, yb, fb)], ROOF, 0.3, true)
	for su in [-1.0, 1.0]:
		var pp: Array = [Vector3(su * 5.8, 6.2, 77.8)]
		for sg in segs:
			pp.append(Vector3(su * 5.8, sg[1], sg[0]))
		for j in pp.size() - 1:
			_beam(c, pp[j], pp[j + 1], Vector3(su, 0, 0), 0.2, 0.5, ROOF_E, 0.03)
	for su in [-1.0, 1.0]:
		_box(c, Vector3(su * 3.0, 5.85, 81.0), Vector3(0.6, 0.3, 0.6), MB.WIN_LIT)   # saçak altı lamba (gece yanar)
	# saçak önünde yuvarlak arma levhası (yazısız)
	_rev(c, Vector3(0, 6.8, 84.75), [Vector2(0.0, 0.0), Vector2(0.75, 0.0), Vector2(0.75, 0.1), Vector2(0.0, 0.1)], COPING, 16, Basis(Vector3.RIGHT, -PI * 0.5))


static func _rev(c: Dictionary, ctr: Vector3, prof: Array, col: Color, seg := 16, rot := Basis.IDENTITY) -> void:
	var pr: Array = []
	for i in prof.size():
		pr.append(prof[i])
		if i > 0 and i < prof.size() - 1:
			pr.append(prof[i])
	var mx := 0.0
	for p in prof:
		mx = maxf(mx, maxf(p.x * 2.0, p.y))
	LazyFx.g("Furni").revolve(_m(c, ctr, mx), Transform3D((c.T as Transform3D).basis * rot, _wp(c, ctr)), pr, col, seg)


# ------------------------------------------------------------------ dış meydan halkası (döşeme, yalnız görsel)
static func _plaza(c: Dictionary) -> void:
	for i in 72:
		var a := i * SEG
		var e := a + SEG
		var mid := _P(a + SEG * 0.5, 87.0, 0.05)
		var mb := _m(c, mid, INF)
		var below := _wp(c, mid - Vector3.UP)
		_face(mb, [_wp(c, _P(a, 77.6, 0.05)), _wp(c, _P(a, 96.0, 0.05)), _wp(c, _P(e, 96.0, 0.05)), _wp(c, _P(e, 77.6, 0.05))], below, PAVE if i % 2 == 0 else PAVE.darkened(0.03))
		_box(c, _P(a, 86.8, 0.06), Vector3(0.12, 0.02, 18.4), PAVE_D, Basis(Vector3.UP, deg_to_rad(-a)))
	for rr in [84.0, 90.0]:
		_sweep(c, -180.0, 180.0, _rect(rr - 0.06, rr + 0.06, 0.05, 0.07), [PAVE_D], [], false, false)
	# dış kenar bordürü
	_sweep(c, -180.0, 180.0, _rect(95.7, 96.3, 0.0, 0.17), [STAND.darkened(0.1)], [], false, false)


# ------------------------------------------------------------------ saha kenarındaki ağaçlar (ref: Part I sahnelerinde duvar dibinde ağaçlar)
static func _trees(c: Dictionary) -> void:
	var b: Builder = c.b
	var rng := RandomNumberGenerator.new()
	rng.seed = 7123
	for k in 20:
		var a := 360.0 * k / 20.0 + rng.randf_range(-4.0, 4.0)
		if absf(a - 180.0) < 16.0 or a < 14.0 or a > 346.0:
			continue
		var p := _P(a, R_FIELD - rng.randf_range(3.5, 5.5), 0.0)
		b.tree(float(c.x) + float(c.s) * p.x, float(c.n) - float(c.s) * p.z, rng.randf_range(0.8, 1.05), rng, 0.0)

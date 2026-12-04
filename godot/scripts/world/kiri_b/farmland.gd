extends RefCounted
## Kiri dış kuşak ekonomik peyzajı (2026-12-05, ikinci geçiş): parke yerine toprak / çimen zemin, kenar kenara döşenmiş
## tarlalar. Kuşak halkası r 740-868, 32 m'lik dört halka; her halka yaya bölünmüş hücreler (yerel dikdörtgen, teğet x radyal).
##  - ÇELTİK TERASLARI (batı / güneybatı): kayalığa doğru 0.35 m'lik basamaklarla yükselen teraslar (iç kenarı yürünür
##    toprak rampa, görünen şekilden dışbükey çarpışma), her hücrede setle ikiye bölünmüş tarla: genç / boy atmış / olgun /
##    su basılmış fide / biçilmiş anız (kurutma sehpası, saman yığını). Her 4 hücrede bir taş kenarlı sulama kanalı (teraslardan
##    çağlayarak iner) + savak kapağı; setlerde korkuluklar (kakashi), tarla sunağı.
##  - TUZLA (doğu): her hücre 4 x 5 sığ buharlaştırma havuzu; dıştan içe tuzlu su -> kristal -> beyaz kabuk geçişi, tırmıkla
##    çekilmiş tuz yığınları, sepetler, tuzlu su oluğu (sehpalı); aralarda tuz ambarı (açık sundurma).
##  - BALIK ÇİFTLİĞİ (kuzeydoğu / kuzey): 3 x 2 havuzlu kümeler, ortak taş duvarlar, duvar üstü tahta yürüyüş yolları,
##    besleme iskeleleri, ağ çerçeveleri, balık kurutma sehpaları, küçük kayıklar.
##  - SEBZE BAHÇELERİ (güneydoğu, kapı yolu çevresi): oyunun bahçe sistemi (FarmKit.veg) + çit.
##  - MEZRALAR: kuşakta her ~8 hücrede bir yer seviyesinde açıklık: tarla evleri (köyün ev sistemi, "farm" bölgesi), kurutma
##    sehpası, kuyu, odun yığını, iğne yapraklılar.
## Yerleşim village.gd'den: ok(x, n, pad) yol / göl / korunan alan / yapı alanı denetimi (Callable).

const K = preload("res://scripts/world/kiri_b/kit.gd")
const KH = preload("res://scripts/world/kiri_b/houses.gd")
const HB = preload("res://scripts/world/kiri_b/harbor.gd")
const FK = preload("res://scripts/world/farm_kit.gd")

const R0 := 740.0
const RING := 32.0
const NR := 4
const STEP := 0.35        # teras basamağı
const RAMP := 1.8         # terasın iç kenarındaki toprak rampa

const GRASS := Color(0.33, 0.45, 0.29)
const GRASS2 := Color(0.4, 0.5, 0.31)
const EARTH := Color(0.42, 0.35, 0.25)
const EARTH_D := Color(0.32, 0.26, 0.19)
const PATH := Color(0.5, 0.44, 0.34)
const SAND := Color(0.6, 0.58, 0.52)
const WATER := Color(0.33, 0.47, 0.5)
const RICE_Y := Color(0.46, 0.64, 0.3)
const RICE_G := Color(0.24, 0.46, 0.2)
const RICE_R := Color(0.8, 0.68, 0.3)
const STUB := Color(0.62, 0.54, 0.34)
const BRINE := Color(0.55, 0.66, 0.7)
const SALT := Color(0.94, 0.94, 0.93)
const MUD := Color(0.5, 0.48, 0.44)
const STONE := Color(0.6, 0.61, 0.6)
const WOOD := Color(0.46, 0.34, 0.24)
const WOOD_D := Color(0.3, 0.22, 0.16)
const STRAW := Color(0.78, 0.66, 0.38)
const NET := Color(0.34, 0.36, 0.3)

## sektörler (derece, Builder.rot açısı): [a0, a1, tür]
const SECTORS := [[192.0, 336.0, "paddy"], [74.0, 136.0, "salt"], [336.0, 434.0, "fish"], [136.0, 192.0, "veg"]]

static var _veg := {}
static var stats := {}
static var hamlets_dbg: Array = []   # test: mezra merkezleri (köy yerel)


static func _tree(t: int, v: int) -> Mesh:
	var k := t * 10 + v
	if not _veg.has(k):
		_veg[k] = Props.vegetation_mesh(t, v)
	return _veg[k]


static func kind_at(a: float) -> String:
	var aa := fposmod(a, 360.0)
	for s in SECTORS:
		var a0: float = s[0]
		var a1: float = s[1]
		if (aa >= a0 and aa < a1) or (aa + 360.0 >= a0 and aa + 360.0 < a1):
			return s[2]
	return "paddy"


# ------------------------------------------------------------------ ham üçgen (Godot: önden saat yönü)
static func _tri(m: MB, p0: Vector3, p1: Vector3, p2: Vector3, nr: Vector3, c: Color) -> void:
	var q1 := p1
	var q2 := p2
	if (p1 - p0).cross(p2 - p0).dot(nr) > 0.0:
		q1 = p2
		q2 = p1
	var i := m.verts.size()
	for p in [p0, q1, q2]:
		m.verts.append(p)
		m.normals.append(nr)
		m.colors.append(c)
		m.uvs.append(Vector2.ZERO)
	m.idx.append_array(PackedInt32Array([i, i + 1, i + 2]))


static func _quad(m: MB, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, c: Color, nr := Vector3.ZERO) -> void:
	var n := nr
	if n == Vector3.ZERO:
		n = (p1 - p0).cross(p2 - p0)
		if n.length_squared() < 1e-10:
			return
		n = n.normalized()
		if n.y < -0.01:
			n = -n
	_tri(m, p0, p1, p2, n, c)
	_tri(m, p0, p2, p3, n, c)


## yerel hücre çerçevesi: c = K.ctx; fo = dışa (kayalığa) bakan yerel f işareti
static func _cell_ctx(b, r: float, a: float) -> Dictionary:
	var o: Vector2 = Builder.rot(0.0, r, a)
	var c := K.ctx(b, o.x, o.y, a)
	var w0: Vector3 = K.wp(c, Vector3.ZERO)
	var out := Vector3(o.x, 0.0, -o.y).normalized()
	c["fo"] = 1.0 if (K.wp(c, Vector3(0, 0, 1)) - w0).dot(out) > 0.0 else -1.0
	c["x"] = o.x
	c["n"] = o.y
	return c


## yerel (u teğet, s dışa, y) -> ctx yerel
static func _L(c: Dictionary, u: float, s: float, y: float) -> Vector3:
	return Vector3(u, y, s * float(c.fo))


static func _W(c: Dictionary, u: float, s: float, y: float) -> Vector3:
	return K.wp(c, _L(c, u, s, y))


## düz yatay dikdörtgen (yerel u0..u1, s0..s1) — renk köşelerde hafif oynar
static func _flat(m: MB, c: Dictionary, u0: float, u1: float, s0: float, s1: float, y: float, col: Color, rng: RandomNumberGenerator, jit := 0.04) -> void:
	var nu := maxi(1, int((u1 - u0) / 8.0))
	for i in nu:
		var ua := lerpf(u0, u1, float(i) / nu)
		var ub := lerpf(u0, u1, float(i + 1) / nu)
		_quad(m, _W(c, ua, s0, y), _W(c, ub, s0, y), _W(c, ub, s1, y), _W(c, ua, s1, y), col.lightened(rng.randf_range(-jit, jit)), Vector3.UP)


## toprak set (yamuk kesit) yerel A -> E; hb taban yarı genişlik, ht tepe yarı genişlik, h yükseklik
static func _dike(m: MB, c: Dictionary, a: Vector2, e: Vector2, y: float, hb: float, ht: float, h: float, top: Color, side: Color) -> void:
	var d := (e - a).normalized()
	var p := Vector2(-d.y, d.x)
	var A0 := _W(c, a.x + p.x * hb, a.y + p.y * hb, y)
	var A1 := _W(c, a.x + p.x * ht, a.y + p.y * ht, y + h)
	var A2 := _W(c, a.x - p.x * ht, a.y - p.y * ht, y + h)
	var A3 := _W(c, a.x - p.x * hb, a.y - p.y * hb, y)
	var E0 := _W(c, e.x + p.x * hb, e.y + p.y * hb, y)
	var E1 := _W(c, e.x + p.x * ht, e.y + p.y * ht, y + h)
	var E2 := _W(c, e.x - p.x * ht, e.y - p.y * ht, y + h)
	var E3 := _W(c, e.x - p.x * hb, e.y - p.y * hb, y)
	_quad(m, A0, E0, E1, A1, side)
	_quad(m, A1, E1, E2, A2, top, Vector3.UP)
	_quad(m, A2, E2, E3, A3, side)


# ------------------------------------------------------------------ zemin örtüsü
## Kuşak boyunca toprak / çimen örtüsü (parke yerine): kutupsal 6 m karolar; yol üstü sıkışmış toprak patika rengi.
## skip(x, n) true ise karo atlanır (göl kıyısı, meydan, yapı alanı).
static func ground(b, r0: float, r1: float, skip: Callable, rng: RandomNumberGenerator) -> void:
	var dr := 6.0
	var r := r0
	var cnt := 0
	while r < r1:
		var rb := minf(r + dr, r1)
		var na := int(ceil(TAU * r / 6.0))
		for i in na:
			var a0 := 360.0 * i / na
			var a1 := 360.0 * (i + 1) / na
			var am := (a0 + a1) * 0.5
			var o: Vector2 = Builder.rot(0.0, (r + rb) * 0.5, am)
			if skip.call(o.x, o.y):
				continue
			var wc: Vector3 = b.w(Vector3(o.x, 0.0, o.y))
			var gy := Game.terrain_height(wc.x, wc.z) + 0.06
			var kd := kind_at(am)
			var base := GRASS
			if kd == "salt":
				base = SAND.lerp(GRASS, 0.25)
			elif kd == "fish":
				base = GRASS2
			var nz := sin(o.x * 0.031 + o.y * 0.017) * 0.5 + sin(o.x * 0.007 - o.y * 0.023) * 0.5
			var col := base.lerp(EARTH, clampf(0.25 + nz * 0.35, 0.0, 0.7)).lightened(rng.randf_range(-0.03, 0.03))
			if BuildSites._on_road(b, o.x, o.y, 1.5):
				col = PATH.lightened(rng.randf_range(-0.03, 0.03))
			var pts := []
			for q in [[r, a0], [rb, a0], [rb, a1], [r, a1]]:
				var p2: Vector2 = Builder.rot(0.0, q[0], q[1])
				var wq: Vector3 = b.w(Vector3(p2.x, 0.0, p2.y))
				wq.y = gy
				pts.append(wq)
			_quad(b._cell(wc, 2), pts[0], pts[1], pts[2], pts[3], col, Vector3.UP)
			cnt += 1
		r = rb
	stats["zemin"] = cnt


# ------------------------------------------------------------------ hücre planı
## Kuşağı hücrelere böl ve kur. ok(x, n, pad) -> bool. Döner: kurulan hücre sayıları.
static func build(b, ok: Callable, rng: RandomNumberGenerator) -> void:
	hamlets_dbg = []
	stats = {"celtik": 0, "tuz": 0, "balik": 0, "bahce": 0, "mezra": 0, "kanal": 0}
	var hamlets: Array = []
	for ri in NR:
		var r0 := R0 + ri * RING
		var r1 := r0 + RING
		var rm := (r0 + r1) * 0.5
		for sec in SECTORS:
			var a0: float = sec[0]
			var a1: float = sec[1]
			var kd: String = sec[2]
			var cw: float = {"paddy": 24.0, "salt": 22.0, "fish": 36.0, "veg": 22.0}[kd]
			var arc := deg_to_rad(a1 - a0) * rm
			var nc := maxi(1, int(round(arc / cw)))
			var da := (a1 - a0) / nc
			for ci in nc:
				var a := a0 + (ci + 0.5) * da
				var w := deg_to_rad(da) * rm
				# mezra açıklığı: halka 0-1'de her ~8 hücre genişliğinde bir (teras eteğinde yer seviyesinde köy)
				var hspan := rad_to_deg(cw * 8.0 / (R0 + RING))
				var hc := a0 + (floorf((a - a0) / hspan) + 0.5) * hspan
				if ri <= 1 and absf(a - hc) < rad_to_deg(cw * 0.75 / (R0 + RING)) and a1 - a0 > hspan * 0.6:
					if ri == 0:
						hamlets.append([R0 + RING, hc, cw * 1.5, kd])
					continue
				if not _cell_ok(b, ok, rm, a, w, RING):
					continue
				var c := _cell_ctx(b, rm, a)
				match kd:
					"paddy":
						_paddy_cell(b, c, ri, w, RING, ci, rng)
						stats["celtik"] += 1
					"salt":
						_salt_cell(b, c, ri, w, RING, ci, rng)
						stats["tuz"] += 1
					"fish":
						_fish_cell(b, c, w, RING, rng)
						stats["balik"] += 1
					"veg":
						_veg_cell(b, c, w, RING, rng)
						stats["bahce"] += 1
			await BuildSites._yield()
			if not is_instance_valid(b.root):
				return
	for h in hamlets:
		if await _hamlet(b, ok, float(h[0]), float(h[1]), float(h[2]), String(h[3]), rng):
			stats["mezra"] += 1
			hamlets_dbg.append([Builder.rot(0.0, float(h[0]), float(h[1])), String(h[3])])


static func _cell_ok(b, ok: Callable, r: float, a: float, w: float, d: float) -> bool:
	var da := rad_to_deg(w * 0.5 / r)
	var y0 := -1e9
	for q in [[0.0, 0.0], [-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0], [0.0, -1.0], [0.0, 1.0], [-1.0, 0.0], [1.0, 0.0]]:
		var o: Vector2 = Builder.rot(0.0, r + float(q[1]) * d * 0.5, a + float(q[0]) * da)
		if not ok.call(o.x, o.y, 2.0):
			return false
		var wq: Vector3 = b.w(Vector3(o.x, 0.0, o.y))
		var h := Game.terrain_height(wq.x, wq.z)
		if y0 < -1e8:
			y0 = h
		elif absf(h - y0) > 0.6:
			return false
	return true


# ------------------------------------------------------------------ çeltik terası
static func _paddy_cell(b, c: Dictionary, ri: int, w: float, d: float, ci: int, rng: RandomNumberGenerator) -> void:
	var L := ri * STEP
	var Lp := maxf(0.0, (ri - 1) * STEP)
	var hu := w * 0.5 + 0.05
	var hs := d * 0.5
	var rs := -hs + (RAMP if ri > 0 else 0.4)    # düz tepenin iç kenarı
	var mw: MB = b._cell(K.wp(c, Vector3.ZERO), 2)
	# --- teras gövdesi (görünen yüzler + dışbükey çarpışma)
	if ri > 0:
		var gs := GRASS.darkened(0.08)
		_quad(mw, _W(c, -hu, -hs, Lp), _W(c, hu, -hs, Lp), _W(c, hu, rs, L), _W(c, -hu, rs, L), gs)   # rampa
		_quad(mw, _W(c, -hu, -hs, 0.0), _W(c, hu, -hs, 0.0), _W(c, hu, -hs, Lp), _W(c, -hu, -hs, Lp), EARTH_D, (_W(c, 0, -1, 0) - _W(c, 0, 0, 0)).normalized())
		_quad(mw, _W(c, -hu, hs, 0.0), _W(c, hu, hs, 0.0), _W(c, hu, hs, L), _W(c, -hu, hs, L), EARTH_D, (_W(c, 0, 1, 0) - _W(c, 0, 0, 0)).normalized())
		for sx in [-1.0, 1.0]:
			var nr := (_W(c, sx, 0, 0) - _W(c, 0, 0, 0)).normalized()
			var u: float = sx * hu
			_quad(mw, _W(c, u, -hs, 0.0), _W(c, u, -hs, Lp), _W(c, u, rs, L), _W(c, u, hs, L), EARTH.darkened(0.1), nr)
			_tri(mw, _W(c, u, -hs, 0.0), _W(c, u, hs, L), _W(c, u, hs, 0.0), nr, EARTH.darkened(0.1))
		var w0: Vector3 = K.wp(c, Vector3.ZERO)
		var hp := PackedVector3Array()
		for q in [[-hu, -hs, 0.0], [hu, -hs, 0.0], [-hu, -hs, Lp], [hu, -hs, Lp], [-hu, rs, L], [hu, rs, L], [-hu, hs, L], [hu, hs, L], [-hu, hs, 0.0], [hu, hs, 0.0]]:
			hp.append(_W(c, q[0], q[1], q[2]) - w0)
		b._collide_convex(w0, hp, maxf(hu, hs) * 0.7)
	else:
		b.add_solid(K.wp(c, Vector3.ZERO), hu, hs, -deg_to_rad(float(c.yaw)))
	b._grass_clear(K.wp(c, Vector3.ZERO), Vector3(w + 1.0, 0.1, d + 1.0), -float(c.yaw))
	# --- sulama kanalı (her 4 hücrede bir, hücrenin +u kenarında, teraslardan çağlar)
	var chan := ci % 4 == 3
	var ue := hu - (2.0 if chan else 0.0)
	var top := L + 0.08
	_flat(mw, c, -hu, hu, rs, hs, L + 0.03, EARTH, rng)
	if chan:
		var cu := hu - 1.0
		_quad(mw, _W(c, cu - 0.6, rs, top + 0.04), _W(c, cu + 0.6, rs, top + 0.04), _W(c, cu + 0.6, hs, top + 0.04), _W(c, cu - 0.6, hs, top + 0.04), WATER.lightened(0.08), Vector3.UP)
		if ri > 0:   # basamaktan inen çağlayan
			_quad(mw, _W(c, cu - 0.6, -hs, Lp + 0.12), _W(c, cu + 0.6, -hs, Lp + 0.12), _W(c, cu + 0.6, rs, top + 0.04), _W(c, cu - 0.6, rs, top + 0.04), WATER.lightened(0.2))
		for sx in [-1.0, 1.0]:
			_dike(mw, c, Vector2(cu + sx * 0.8, -hs), Vector2(cu + sx * 0.8, hs), top - 0.05 if ri == 0 else L, 0.22, 0.16, 0.3, STONE, STONE.darkened(0.15))
		# savak kapağı (kanaldan tarlaya)
		var sv := lerpf(rs, hs, 0.3)
		K.box(c, _L(c, cu - 0.85, sv, top + 0.35), Vector3(0.12, 0.5, 1.0), WOOD, 0.0, false)
		for sz in [-0.55, 0.55]:
			K.box(c, _L(c, cu - 0.85, sv + sz, top + 0.45), Vector3(0.14, 0.9, 0.14), WOOD_D, 0.0, false)
		stats["kanal"] += 1
	# --- setler: çevre + ortadan teğet bölme
	var ms := (rs + hs) * 0.5
	var mc: MB = b._cell(K.wp(c, Vector3.ZERO), 1)
	for e in [[Vector2(-hu + 0.3, rs + 0.3), Vector2(ue - 0.3, rs + 0.3)], [Vector2(-hu + 0.3, hs - 0.3), Vector2(ue - 0.3, hs - 0.3)],
			[Vector2(-hu + 0.3, rs + 0.3), Vector2(-hu + 0.3, hs - 0.3)], [Vector2(ue - 0.3, rs + 0.3), Vector2(ue - 0.3, hs - 0.3)],
			[Vector2(-hu + 0.3, ms), Vector2(ue - 0.3, ms)]]:
		_dike(mw, c, e[0], e[1], top - 0.02, 0.5, 0.2, 0.36, Color(0.4, 0.52, 0.27).lightened(rng.randf_range(-0.04, 0.04)), EARTH)
	# --- iki tarla: durum (bölgesel dalga + rastgele)
	for half in 2:
		var s0 := (rs + 0.75) if half == 0 else (ms + 0.45)
		var s1 := (ms - 0.45) if half == 0 else (hs - 0.75)
		var u0 := -hu + 0.75
		var u1 := ue - 0.75
		var wave := sin(float(c.x) * 0.012 + float(c.n) * 0.009) * 0.5 + 0.5
		var roll := rng.randf()
		var st := "grown"
		if roll < 0.14:
			st = "flood"
		elif roll < 0.14 + wave * 0.35:
			st = "ripe"
		elif roll < 0.62:
			st = "grown"
		elif roll < 0.82:
			st = "young"
		else:
			st = "harvest"
		_field(b, c, mw, mc, u0, u1, s0, s1, top, st, rng)
	# --- korkuluk (kakashi) / tarla sunağı
	if rng.randf() < 0.18:
		_scarecrow(c, _L(c, rng.randf_range(-hu + 3.0, ue - 3.0), ms, top + 0.3), rng)
	elif rng.randf() < 0.04:
		_shrine(c, _L(c, -hu + 1.4, hs - 1.4, top + 0.3))


static func _field(b, c: Dictionary, mw: MB, mc: MB, u0: float, u1: float, s0: float, s1: float, y: float, st: String, rng: RandomNumberGenerator) -> void:
	if st == "harvest":
		_flat(mw, c, u0 - 0.2, u1 + 0.2, s0 - 0.2, s1 + 0.2, y + 0.02, EARTH.lightened(0.06), rng)
	else:
		_flat(mw, c, u0 - 0.2, u1 + 0.2, s0 - 0.2, s1 + 0.2, y + 0.06, WATER.lerp(RICE_G, 0.15 if st == "flood" else 0.3), rng, 0.03)
	match st:
		"flood":   # yeni dikilmiş fide: suda seyrek öbekler
			var s := s0 + 0.6
			while s < s1:
				var u := u0 + 0.6
				while u < u1:
					FK._tuft(mc, _W(c, u + rng.randf_range(-0.1, 0.1), s, y + 0.05), 3, rng.randf_range(0.22, 0.32), 0.02, 0.3, RICE_G, RICE_Y, rng)
					u += 1.4
				s += 1.4
		"harvest":   # anız sıraları + kurutma sehpası + saman yığını
			var s2 := s0 + 0.4
			while s2 < s1:
				_dike(mc, c, Vector2(u0, s2), Vector2(u1, s2), y, 0.12, 0.04, 0.14, STUB, STUB.darkened(0.25))
				s2 += 0.8
			if rng.randf() < 0.7:
				_hasa(c, _L(c, (u0 + u1) * 0.5, (s0 + s1) * 0.5, y), minf(u1 - u0 - 2.0, 9.0), 0.0, rng)
			if rng.randf() < 0.5:
				var sp := _L(c, u0 + 1.6, s1 - 1.4, y)
				K.prim(c, "cone", sp + Vector3(0, 0.9, 0), Vector3(1.8, 1.8, 1.8), STRAW.darkened(0.08), Vector3.ZERO, 9)
				K.prim(c, "cyl", sp + Vector3(0, 0.25, 0), Vector3(1.7, 0.5, 1.7), STRAW, Vector3.ZERO, 9)
		_:
			var h: float = {"young": 0.3, "grown": 0.55, "ripe": 0.62}[st]
			var col: Color = {"young": RICE_Y, "grown": RICE_G, "ripe": RICE_R}[st]
			var gap := 0.85 if st == "young" else 0.72
			var hb := 0.18 if st == "young" else 0.34
			var s3 := s0 + 0.3
			while s3 < s1:
				var cc := col.lightened(rng.randf_range(-0.05, 0.06))
				_dike(mc, c, Vector2(u0, s3), Vector2(u1, s3), y + 0.04, hb, 0.05, h * rng.randf_range(0.9, 1.08), cc, cc.darkened(0.22))
				s3 += gap


## kakashi: direk + kol, saman pelerin, saman kafa, hasır şapka, bez kollar
static func _scarecrow(c: Dictionary, p: Vector3, rng: RandomNumberGenerator) -> void:
	K.rod(c, p, p + Vector3(0, 2.3, 0), 0.06, WOOD_D, 5, true)
	K.rod(c, p + Vector3(-0.9, 1.65, 0), p + Vector3(0.9, 1.65, 0), 0.04, WOOD_D, 4)
	var cloth: Color = [Color(0.3, 0.36, 0.52), Color(0.52, 0.32, 0.26), Color(0.36, 0.42, 0.32)][rng.randi() % 3]
	K.prim(c, "box", p + Vector3(0, 1.62, 0), Vector3(1.5, 0.22, 0.18), cloth)
	K.prim(c, "cone", p + Vector3(0, 1.2, 0), Vector3(0.75, 0.95, 0.75), STRAW, Vector3(180, 0, 0), 8)
	K.prim(c, "sphere", p + Vector3(0, 2.0, 0), Vector3(0.42, 0.46, 0.4), Color(0.88, 0.84, 0.74), Vector3.ZERO, 8)
	K.prim(c, "cone", p + Vector3(0, 2.28, 0), Vector3(1.0, 0.3, 1.0), STRAW.darkened(0.1), Vector3.ZERO, 10)


## hasa (pirinç kurutma sehpası): direkler + 3 yatay sırık, sarkan altın demetler; ry yerel yön
static func _hasa(c: Dictionary, p: Vector3, ln: float, ry: float, rng: RandomNumberGenerator) -> void:
	var dir := Vector3(cos(deg_to_rad(ry)), 0, -sin(deg_to_rad(ry)))
	var np := maxi(2, int(ln / 3.0) + 1)
	for i in np:
		var q := p + dir * lerpf(-ln * 0.5, ln * 0.5, float(i) / (np - 1))
		K.rod(c, q + Vector3(0, -0.1, 0.25), q + Vector3(0, 2.3, 0.0), 0.06, WOOD_D, 5, i == 0 or i == np - 1)
		K.rod(c, q + Vector3(0, -0.1, -0.25), q + Vector3(0, 2.3, 0.0), 0.05, WOOD_D, 4)
	for hy in [0.95, 1.5, 2.05]:
		K.rod(c, p + dir * (-ln * 0.5 - 0.3) + Vector3(0, hy, 0), p + dir * (ln * 0.5 + 0.3) + Vector3(0, hy, 0), 0.04, WOOD, 4)
		var t := -ln * 0.5 + 0.3
		while t < ln * 0.5 - 0.2:
			if rng.randf() < 0.85:
				var q2 := p + dir * t + Vector3(0, hy - 0.28, 0)
				K.prim(c, "box", q2, Vector3(0.32, 0.55, 0.26), STRAW.lerp(RICE_R, rng.randf() * 0.5).darkened(rng.randf() * 0.08), Vector3(0, ry, rng.randf_range(-4, 4)))
			t += 0.36


## küçük tarla sunağı (hokora): taş kaide, ahşap gövde, kiremit çatı, kırmızı bez
static func _shrine(c: Dictionary, p: Vector3) -> void:
	K.box(c, p + Vector3(0, 0.25, 0), Vector3(1.0, 0.5, 1.0), STONE, 0.0, true)
	K.box(c, p + Vector3(0, 0.85, 0), Vector3(0.6, 0.7, 0.55), WOOD, 0.0, false)
	K.prim(c, "box", p + Vector3(0, 1.3, 0), Vector3(0.95, 0.12, 0.85), Color(0.28, 0.33, 0.42), Vector3(0, 0, 0))
	K.prim(c, "box", p + Vector3(0, 0.75, -0.3), Vector3(0.4, 0.25, 0.04), Color(0.78, 0.18, 0.14))


# ------------------------------------------------------------------ tuzla
static func _salt_cell(b, c: Dictionary, ri: int, w: float, d: float, ci: int, rng: RandomNumberGenerator) -> void:
	var hu := w * 0.5
	var hs := d * 0.5 - 0.4
	var mw: MB = b._cell(K.wp(c, Vector3.ZERO), 2)
	b.add_solid(K.wp(c, Vector3.ZERO), hu, hs, -deg_to_rad(float(c.yaw)))
	b._grass_clear(K.wp(c, Vector3.ZERO), Vector3(w + 1.0, 0.1, d + 1.0), -float(c.yaw))
	_flat(mw, c, -hu, hu, -hs, hs, 0.07, MUD, rng)
	# ambar hücresi: her 6 hücrede bir (iç halkalarda) açık tuz sundurması + yığınlar
	if ci % 6 == 2 and ri <= 2:
		_salt_shed(c, rng)
		return
	var nu := 4
	var ns := 5
	var cu := (w - 0.8) / nu
	var cs := (2.0 * hs) / ns
	for i in nu:
		for j in ns:
			var u0 := -hu + 0.4 + i * cu
			var s0 := -hs + j * cs
			# dışa doğru (kayalığa) buharlaşma ilerler: tuzlu su -> kristal -> beyaz kabuk
			var g := clampf((ri * ns + j) / float(NR * ns - 1) + rng.randf_range(-0.25, 0.25), 0.0, 1.0)
			var col := BRINE.lerp(Color(0.74, 0.8, 0.82), smoothstep(0.2, 0.55, g)).lerp(SALT, smoothstep(0.55, 0.85, g))
			_flat(mw, c, u0 + 0.3, u0 + cu - 0.3, s0 + 0.3, s0 + cs - 0.3, 0.12, col, rng, 0.02)
			if g > 0.7 and rng.randf() < 0.55:   # tırmıkla çekilmiş yığınlar
				for k in rng.randi_range(1, 3):
					var hp := _L(c, u0 + rng.randf_range(0.9, cu - 0.9), s0 + rng.randf_range(0.9, cs - 0.9), 0.12)
					var sz := rng.randf_range(0.6, 1.1)
					K.prim(c, "cone", hp + Vector3(0, sz * 0.3, 0), Vector3(sz * 1.5, sz * 0.6, sz * 1.5), SALT, Vector3.ZERO, 9)
				if rng.randf() < 0.35:
					var rp := _L(c, u0 + cu * 0.5, s0 + cs * 0.5, 0.14)
					K.rod(c, rp + Vector3(-1.0, 0.05, 0.3), rp + Vector3(1.0, 0.05, -0.3), 0.025, WOOD, 4)
					K.prim(c, "box", rp + Vector3(1.0, 0.07, -0.3), Vector3(0.12, 0.1, 0.6), WOOD_D)
			if rng.randf() < 0.05:   # hasır sepet
				K.prim(c, "cyl", _L(c, u0 + 0.6, s0 + 0.6, 0.35), Vector3(0.6, 0.45, 0.6), STRAW.darkened(0.15), Vector3.ZERO, 8)
	for i in nu + 1:
		_dike(mw, c, Vector2(-hu + 0.4 + i * cu, -hs), Vector2(-hu + 0.4 + i * cu, hs), 0.06, 0.32, 0.18, 0.22, MUD.lightened(0.12), MUD.darkened(0.1))
	for j in ns + 1:
		_dike(mw, c, Vector2(-hu + 0.4, -hs + j * cs), Vector2(hu - 0.4, -hs + j * cs), 0.06, 0.32, 0.18, 0.22, MUD.lightened(0.12), MUD.darkened(0.1))
	# tuzlu su oluğu (sehpalı tahta oluk, hücrenin iç kenarı boyunca) — her iki hücrede bir
	if ci % 2 == 0:
		var fs := -hs - 0.2
		K.box(c, _L(c, 0.0, fs, 0.8), Vector3(w - 0.4, 0.28, 0.55), WOOD, 0.0, false)
		K.prim(c, "box", _L(c, 0.0, fs, 0.95), Vector3(w - 0.6, 0.03, 0.36), BRINE)
		var t := -hu + 1.0
		while t < hu:
			K.box(c, _L(c, t, fs, 0.33), Vector3(0.14, 0.66, 0.5), WOOD_D, 0.0, true)
			t += 3.4


static func _salt_shed(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var L := 14.0
	var D := 7.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			K.box(c, _L(c, sx * L * 0.5, sz * D * 0.5, 1.6), Vector3(0.3, 3.2, 0.3), WOOD_D, 0.0, true)
	K.box(c, _L(c, 0.0, D * 0.5, 1.6), Vector3(L, 3.2, 0.2), WOOD.darkened(0.1), 0.0, true)   # arka duvar (kayalık yanı)
	for sx in [-1.0, 1.0]:
		K.box(c, _L(c, sx * L * 0.5, 0.0, 1.6), Vector3(0.2, 3.2, D), WOOD.darkened(0.05), 0.0, true)
	K.box(c, _L(c, 0.0, 0.0, 3.35), Vector3(L + 1.4, 0.18, D + 1.6), Color(0.3, 0.32, 0.38), 0.0, true, 7.0 * float(c.fo))
	for k in 4:
		var s := rng.randf_range(1.6, 2.2)
		K.prim(c, "cone", _L(c, -L * 0.36 + k * L * 0.24, 0.6, 0.07 + s * 0.4), Vector3(s * 1.6, s * 0.8, s * 1.6), SALT, Vector3.ZERO, 10)
	for k in 5:
		K.prim(c, "cyl", _L(c, -L * 0.4 + k * 1.1, -D * 0.5 - 1.0, 0.3), Vector3(0.7, 0.5, 0.7), STRAW.darkened(0.15), Vector3.ZERO, 8)
		K.prim(c, "cone", _L(c, -L * 0.4 + k * 1.1, -D * 0.5 - 1.0, 0.6), Vector3(0.6, 0.25, 0.6), SALT, Vector3.ZERO, 8)


# ------------------------------------------------------------------ balık çiftliği kümesi
static func _fish_cell(b, c: Dictionary, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var nu := 3
	var ns := 2
	var W := w - 2.0
	var D := d - 3.0
	var cu := W / nu
	var cs := D / ns
	var wall := 0.9
	b._grass_clear(K.wp(c, Vector3.ZERO), Vector3(w + 1.0, 0.1, d + 1.0), -float(c.yaw))
	var mw: MB = b._cell(K.wp(c, Vector3.ZERO), 2)
	_flat(mw, c, -W * 0.5, W * 0.5, -D * 0.5, D * 0.5, 0.08, Color(0.16, 0.26, 0.26), rng, 0.02)   # havuz dibi
	# tek su yüzeyi (duvarlar üstünde kalır)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(W, D)
	mi.mesh = pm
	mi.material_override = WaterWaves.flat_water_mat(Color(0.22, 0.42, 0.42, 0.84))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 900.0
	b.root.add_child(mi)
	mi.global_position = K.wp(c, Vector3(0, 0.26, 0))
	mi.rotation.y = deg_to_rad(-float(c.yaw))
	Game.add_water_mesh(mi, Vector2(W, D))
	# ortak taş duvarlar + üstünde tahta yürüyüş yolu (katı)
	for i in nu + 1:
		var u := -W * 0.5 + i * cu
		K.box(c, _L(c, u, 0.0, 0.22), Vector3(wall, 0.44, D + wall), STONE.darkened(rng.randf() * 0.06), 0.0, true, 0.0, 0.0)
		if i > 0 and i < nu:
			K.box(c, _L(c, u, 0.0, 0.5), Vector3(1.3, 0.1, D), WOOD.lightened(0.05), 0.0, true)
			for se in [-1.0, 1.0]:   # yürüyüş yolunun iki ucunda zemine inen tahta rampa
				_wedge(b, c, mw, u, se * (D * 0.5 + wall * 0.5 + 2.6), se * (D * 0.5 + wall * 0.5), 1.3, 0.55)
	for j in ns + 1:
		var s := -D * 0.5 + j * cs
		K.box(c, _L(c, 0.0, s, 0.22), Vector3(W + wall, 0.44, wall), STONE.darkened(rng.randf() * 0.06), 0.0, true, 0.0, 0.0)
		if j == 1:
			K.box(c, _L(c, 0.0, s, 0.5), Vector3(W, 0.1, 1.3), WOOD.lightened(0.05), 0.0, true)
	# her havuzda: besleme iskelesi ya da kafes, köşede ağ çerçevesi
	for i in nu:
		for j in ns:
			var pu := -W * 0.5 + (i + 0.5) * cu
			var ps := -D * 0.5 + (j + 0.5) * cs
			var r := rng.randf()
			if r < 0.4:   # yüzer kafes (halka + ağ)
				K.prim(c, "cyl", _L(c, pu, ps, 0.3), Vector3(3.2, 0.12, 3.2), WOOD_D, Vector3.ZERO, 12)
				K.prim(c, "cyl", _L(c, pu, ps, 0.22), Vector3(3.0, 0.1, 3.0), NET, Vector3.ZERO, 12)
			elif r < 0.7:   # besleme salı + kova
				K.prim(c, "box", _L(c, pu, ps, 0.32), Vector3(2.4, 0.12, 1.4), WOOD.lightened(0.1), Vector3(0, rng.randf_range(-20, 20), 0))
				K.prim(c, "cyl", _L(c, pu + 0.5, ps, 0.6), Vector3(0.5, 0.5, 0.5), WOOD_D, Vector3.ZERO, 8)
			elif r < 0.85:   # küçük kayık
				K.prim(c, "box", _L(c, pu, ps, 0.34), Vector3(1.2, 0.3, 3.4), WOOD, Vector3(0, rng.randf_range(-30, 30), 0))
	# dış kenar: ağ çerçevesi + balık kurutma sehpası
	var np := _L(c, -W * 0.5 - 1.6, 0.0, 0.0)
	for sz in [-1.6, 1.6]:
		K.rod(c, np + Vector3(0, 0, sz), np + Vector3(0, 2.4, sz), 0.07, WOOD_D, 5, true)
	K.rod(c, np + Vector3(0, 2.3, -1.7), np + Vector3(0, 2.3, 1.7), 0.05, WOOD_D, 4)
	K.prim(c, "box", np + Vector3(0, 1.4, 0), Vector3(0.04, 1.7, 3.1), NET)
	if rng.randf() < 0.6:
		var fp := _L(c, W * 0.5 + 1.4, rng.randf_range(-D * 0.3, D * 0.3), 0.0)
		for sz in [-2.0, 2.0]:
			K.rod(c, fp + Vector3(0, 0, sz), fp + Vector3(0, 1.9, sz), 0.05, WOOD_D, 4, true)
		K.rod(c, fp + Vector3(0, 1.85, -2.1), fp + Vector3(0, 1.85, 2.1), 0.035, WOOD, 4)
		var t := -1.8
		while t < 1.8:
			K.prim(c, "box", fp + Vector3(0, 1.55, t), Vector3(0.08, 0.5, 0.16), Color(0.62, 0.6, 0.55).darkened(rng.randf() * 0.2), Vector3(0, 0, rng.randf_range(-6, 6)))
			t += 0.3


## Rampa kama: yerel u ekseninde genişlik w, s_a'da zemin (0) -> s_b'de ytop; görünen yüzler + dışbükey çarpışma
static func _wedge(b, c: Dictionary, m: MB, u: float, s_a: float, s_b: float, w: float, ytop: float) -> void:
	var hw := w * 0.5
	var A0 := _W(c, u - hw, s_a, 0.02)
	var A1 := _W(c, u + hw, s_a, 0.02)
	var B0 := _W(c, u - hw, s_b, ytop)
	var B1 := _W(c, u + hw, s_b, ytop)
	var C0 := _W(c, u - hw, s_b, 0.0)
	var C1 := _W(c, u + hw, s_b, 0.0)
	_quad(m, A0, A1, B1, B0, WOOD.lightened(0.08))
	var nl := (_W(c, -1, 0, 0) - _W(c, 0, 0, 0)).normalized()
	_tri(m, A0, B0, C0, nl, WOOD_D)
	_tri(m, A1, B1, C1, -nl, WOOD_D)
	var w0 := (A0 + C1) * 0.5
	var hp := PackedVector3Array()
	for q in [A0, A1, B0, B1, C0, C1]:
		hp.append(q - w0)
	b._collide_convex(w0, hp, w)


# ------------------------------------------------------------------ sebze bahçesi (oyunun bahçe sistemi) + çit
static func _veg_cell(b, c: Dictionary, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var W := w - 3.0
	var D := d - 4.0
	FK.veg(b, float(c.x), float(c.n), float(c.yaw), W, D, rng)
	b.add_solid(K.wp(c, Vector3.ZERO), W * 0.5, D * 0.5, -deg_to_rad(float(c.yaw)))
	var mw: MB = b._cell(K.wp(c, Vector3.ZERO), 1)
	for e in [[Vector2(-W * 0.5 - 0.6, -D * 0.5 - 0.6), Vector2(W * 0.5 + 0.6, -D * 0.5 - 0.6)], [Vector2(-W * 0.5 - 0.6, D * 0.5 + 0.6), Vector2(W * 0.5 + 0.6, D * 0.5 + 0.6)]]:
		var a: Vector2 = e[0]
		var z: Vector2 = e[1]
		var k := 0.0
		while k <= 1.0:
			var q := a.lerp(z, k)
			K.box(c, _L(c, q.x, q.y, 0.5), Vector3(0.12, 1.0, 0.12), WOOD_D, 0.0, false)
			k += 2.5 / a.distance_to(z)
		_dike(mw, c, a, z, 0.82, 0.04, 0.03, 0.06, WOOD, WOOD)
		_dike(mw, c, a, z, 0.42, 0.04, 0.03, 0.06, WOOD, WOOD)


# ------------------------------------------------------------------ mezra
## Teras eteğinde yer seviyesinde küçük köy: 2-4 tarla evi (köyün ev sistemi), kurutma sehpası, kuyu, odun yığını, ağaçlar
static func _hamlet(b, ok: Callable, r: float, a: float, w: float, kd: String, rng: RandomNumberGenerator) -> bool:
	var o: Vector2 = Builder.rot(0.0, r, a)
	if not ok.call(o.x, o.y, 10.0):
		return false
	var c := _cell_ctx(b, r, a)
	var built := 0
	var spots := [[-w * 0.25, -RING * 0.45], [w * 0.25, -RING * 0.3], [0.0, RING * 0.35], [-w * 0.3, RING * 0.45]]
	var n := rng.randi_range(2, 4)
	for i in n:
		var u: float = spots[i][0]
		var s: float = spots[i][1]
		var wp := K.wp(c, _L(c, u, s, 0.0))
		var lp: Vector3 = wp - b.w(Vector3.ZERO)
		var lx := lp.x
		var ln := -lp.z
		if not ok.call(lx, ln, 7.0) or not b.area_free(Vector2(wp.x, wp.z), 6.0):
			continue
		KH.zone_hint = "farm"
		KH.force_ti = [16, 19, 17, 15][rng.randi() % 4] if kd != "fish" else [15, 19, 16][rng.randi() % 3]
		b.house(lx, ln, 13.0, 13.0, 1, rad_to_deg(atan2(-lx, -ln)) + 180.0, "kiri", rng)
		KH.force_ti = -1
		if b.house_ok:
			built += 1
	KH.zone_hint = ""
	if built == 0:
		return false
	# ortak avlu: kurutma sehpası (ya da balık / tuz işi), kuyu, odun yığını, iğne yapraklılar
	if kd == "paddy" or kd == "veg":
		_hasa(c, _L(c, w * 0.05, 0.0, 0.0), 8.0, 0.0, rng)
	_well(c, _L(c, -w * 0.05, RING * 0.1 + 4.0, 0.0))
	for k in 3:
		K.cyl(c, _L(c, w * 0.32, -RING * 0.05 + k * 0.5, 0.25 + (k % 2) * 0.42), 0.45, 2.4, WOOD.lightened(0.1), 6, false)
	for k in rng.randi_range(2, 4):
		var tp := K.wp(c, _L(c, rng.randf_range(-w * 0.45, w * 0.45), rng.randf_range(-RING * 0.5, RING * 0.5), 0.0))
		var lt: Vector3 = tp - b.w(Vector3.ZERO)
		if not b.area_free(Vector2(tp.x, tp.z), 3.0) or not ok.call(lt.x, -lt.z, 3.0):
			continue
		var sc := rng.randf_range(0.8, 1.15)
		b.pack_mesh(_tree(1, k % 2), Vector3(lt.x, -0.15, -lt.z), rng.randf() * 360.0, sc, 1.0)
		b._collide_cyl(tp + Vector3(0, 2.5 * sc, 0), 0.4 * sc, 5.0 * sc)
	await BuildSites._yield()
	return true


static func _well(c: Dictionary, p: Vector3) -> void:
	K.lathe(c, p, [Vector2(0.9, 0.0), Vector2(0.9, 0.8), Vector2(0.7, 0.8), Vector2(0.7, 0.2), Vector2(0.0, 0.2)], STONE, 12, true)
	for sx in [-1.0, 1.0]:
		K.rod(c, p + Vector3(sx * 0.85, 0.7, 0), p + Vector3(sx * 0.85, 2.2, 0), 0.06, WOOD_D, 5)
	K.prim(c, "box", p + Vector3(0, 2.35, 0), Vector3(2.2, 0.12, 1.3), Color(0.3, 0.32, 0.38), Vector3(0, 0, 0))
	K.rod(c, p + Vector3(-0.85, 1.8, 0), p + Vector3(0.85, 1.8, 0), 0.05, WOOD, 4)
	K.prim(c, "cyl", p + Vector3(0.2, 1.3, 0), Vector3(0.35, 0.35, 0.35), WOOD, Vector3.ZERO, 8)

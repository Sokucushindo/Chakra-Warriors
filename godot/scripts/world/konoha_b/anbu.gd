extends RefCounted
## ANBU KARARGÂHI (暗部) — elle 3B model (2026-12-03). Dış cephesi animede net gösterilmeyen gizli bir yapı; mimari dil
## Narutopedia ANBU / Ne (Root) karelerinden (_tmp/bld/anbu/ref/):
##   Root_chambers.png / Danzo_talking_to_Root_members.png: büyük derzli mavi-gri beton blok duvarlar, kalın pas kızılı borular,
##     kırmızı çelik korkuluklu geçit, ızgara panel, dikey demir merdiven, platform üstünde siyah kiremit kırma çatılı köşk;
##   ANBU_interrogating_Yota.png: perçinli çelik levha duvar / kapı; Konoha_Anbu.png: beyaz maske + kırmızı çizgiler (arma).
## Eski yerleşim (SpecialBuildings.anbu) ölçüleri korunur: sur 72 x 52 (merkez n+2), kapı n-24, ana bina 40 x 24 (ön yüz n-4),
## üst kat 30 x 16, köşede gözetleme kulesi (n+22, x+30).
##
## ÇAĞRI: build(b, anx, ann, -1.0)  (dn = -1: kapı güneye; eski fonksiyonla aynı yer). Zemin y = 0 merkezdeki yer (eski _g gibi).
## Eksen: (u, y, v), u = cepheye bakınca sağ, v = DIŞARI (güney). Köy: lx = x - dn * u, ln = n + dn * v  (dn = -1: ln = n - v).
##
## BAĞLANTI NOKTALARI (u, y, v)  [eski karşılığı]
##   sur dış hattı        : u ±36.8, v -28.8..24.8 (merkez hattı u ±36, v -28 / 24; kalınlık 1.6, yükseklik 7 + kiremit başlık 7.9)
##   avlu kapısı          : açıklık u ±5.8, v 23.2..24.8, y 0..8.6 (açık, kanatlar içe açılmış) [n-24]
##   kapı kuleleri        : u ±7.5, 3.4 x 10 ; meşale alev noktaları (±7.5, 5.3, 26.0) — ışık EKLENMEDİ (Lights.add ana oturumda)
##   kapı nöbetçileri     : (±5.5, 0, 28) serbest [agn-4]
##   ana bina zemin kat   : u ±20, v -20..4, y 0..10 (ön yüz v = 4) [n-4]; kapı merkezi (0, 2.8, 3.7), açıklık u ±2.2
##   giriş noktası        : (0, 0, 5.2) / dış (0, 0, 6.8) [ann-5.2 / ann-6.8], önü boş
##   teras                : y 10 düz, kırmızı korkuluk; üst kat u ±15, v -18..-2, y 10..17, çatı tepesi y 21.7
##   gözetleme kulesi     : gövde (30, v -22) 5 x 18 x 5; platform y 18..18.5 (7.6 kare), kulübe, çatı tepesi ~22.8; ön yüzde merdiven
##   arka servis kapısı   : (8, 0, -20) dışa -v
## Avluda KAPSANMAYAN (eski kodda kalsın): çakıl zemin, 4 antrenman kütüğü (u -20..-11, v 16), 3 hedef tahtası (u 14..22, v 8).

const C_CON := Color(0.36, 0.39, 0.45)
const C_CON_D := Color(0.27, 0.29, 0.34)
const C_TILE := Color(0.11, 0.11, 0.13)
const C_RIB := Color(0.19, 0.19, 0.22)
const C_RUST := Color(0.46, 0.22, 0.16)
const C_RAIL := Color(0.62, 0.13, 0.11)
const C_STEEL := Color(0.22, 0.24, 0.27)
const C_WOOD := Color(0.22, 0.14, 0.1)
const C_SLIT := Color(0.04, 0.04, 0.05)


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var T := Transform3D(Basis(Vector3.UP, 0.0 if dn < 0.0 else PI), b.w(Vector3(x, 0, n)))
	var kyaw := 0.0 if dn < 0.0 else 180.0
	_walls(b, T)
	_gate(b, T, x, n, dn, kyaw)
	_main(b, T)
	_tower(b, T * Transform3D(Basis(), Vector3(30.0, 0, -22.0)))


# ---------------------------------------------------------------- yardımcılar

static func _yaw(F: Transform3D) -> float:
	return rad_to_deg(atan2(F.basis.z.x, F.basis.z.z))


static func _bx(b: Builder, F: Transform3D, c: Vector3, s: Vector3, bev: float, col: Color, rb := Basis()) -> void:
	# yumuşak kenar (BRIEF 2026-12-03): r en ince kenarın ~%18'i (ana kütle 0.15-0.35, kiriş / pervaz 0.03-0.1, çerçeve 0.02-0.04);
	# ana kütlede seg 2 (yuvarlak), ince parçada seg 1; < 4.5 cm düz kutu
	var p := F * c
	var mn := minf(s.x, minf(s.y, s.z))
	var mx := maxf(s.x, maxf(s.y, s.z))
	var r := clampf(maxf(mn * 0.18, bev), 0.02, 0.32)
	var seg := 2 if mn >= 1.5 else 1
	if mn < 0.13:   # ince levha / çubuk / kabartma panel: r < 2.3 cm görünmez, bütçe için düz kutu (BRIEF: küçük süste düz kutu)
		r = 0.0
	b._mb(p, mx).add_soft(p, s, r, col, F.basis * rb, seg)


static func _pr(b: Builder, F: Transform3D, kind: String, c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO, seg := 8) -> void:
	var p := F * c
	b._mb(p, maxf(s.x, maxf(s.y, s.z))).add(kind, p, s, col, rot + Vector3(0, _yaw(F), 0), seg)


static func _cl(b: Builder, F: Transform3D, c: Vector3, s: Vector3, rot := Vector3.ZERO, bev := 0.0) -> void:
	# görünen kutu _bx -> add_soft ile yuvarlak kenarlı: çarpışma aynı yarıçap / dilimle üretilen köşe noktalarının dışbükey
	# kabuğu (görünenle birebir; keskin kutu köşesi yalayan ışında / omuzda görünmez köşe kalıyordu). İnce parça: düz kutu.
	var mn := minf(s.x, minf(s.y, s.z))
	if rot != Vector3.ZERO or mn < 0.13:
		b._collide(F * c, s, _yaw(F), rot)
		return
	var h := s * 0.5
	var r := minf(clampf(maxf(mn * 0.18, bev), 0.02, 0.32), mn * 0.5 * 0.95)
	var seg := 2 if mn >= 1.5 else 1
	var inner := h - Vector3(r, r, r)
	var seen := {}
	var pts := PackedVector3Array()
	for ax in 3:
		for sgn in [-1.0, 1.0]:
			var a1 := (ax + 1) % 3
			var a2 := (ax + 2) % 3
			for k1 in 2 * seg + 2:
				for k2 in 2 * seg + 2:
					var q := Vector3.ZERO
					q[ax] = sgn * h[ax]
					q[a1] = (-h[a1] + r * k1 / seg) if k1 <= seg else (h[a1] - r * (2 * seg + 1 - k1) / seg)
					q[a2] = (-h[a2] + r * k2 / seg) if k2 <= seg else (h[a2] - r * (2 * seg + 1 - k2) / seg)
					var inn := q.clamp(-inner, inner)
					var d := q - inn
					var pos := inn + d.normalized() * r
					var key := Vector3i((pos * 1000.0).round())
					if seen.has(key):
						continue
					seen[key] = true
					pts.append(F.basis * pos)
	b._collide_convex(F * c, pts, maxf(h.x, maxf(h.y, h.z)))


static func _tube(b: Builder, F: Transform3D, pts: Array, r: float, col: Color, up := Vector3.UP, seg := 8) -> void:
	var wp := []
	var rr := []
	for p in pts:
		wp.append(F * (p as Vector3))
		rr.append(r)
	var span := (wp[0] as Vector3).distance_to(wp[wp.size() - 1])
	LazyFx.g("Loft").tube(b._mb(wp[0], span), wp, rr, col, seg, 3, true, true, Callable(), F.basis * up)


static func _quad(mb: MB, q: Array, col: Color, want: Vector3) -> void:
	var a: Vector3 = q[0]
	var nr := ((q[1] as Vector3) - a).cross((q[2] as Vector3) - a).normalized()
	if nr.dot(want) < 0.0:
		q = [q[0], q[3], q[2], q[1]]
		nr = -nr
	var base := mb.verts.size()
	for p in q:
		mb.verts.append(p)
		mb.normals.append(nr)
		mb.colors.append(col)
		mb.uvs.append(Vector2.ZERO)
	mb.idx.append_array(PackedInt32Array([base, base + 2, base + 1, base, base + 3, base + 2]))


static func _beam(b: Builder, p0: Vector3, p1: Vector3, t: float, col: Color) -> void:
	var d := p1 - p0
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var mid := (p0 + p1) * 0.5
	b._mb(mid, d.length()).add_soft(mid, Vector3(t, t, d.length()), t * 0.2, col, Basis.looking_at(d, up), 1)


## Siyah kiremit kırma çatı: F = saçak tabanı merkezi. ex, ez saçak yarı boyları, ins içeri çekilme (ez'e yakınsa mahya çizgisi),
## rise yükseklik, wx, wz duvar yarı boyları. Kiremit sıraları (yuvarlak oluk sırası) eğim boyunca, mahya başlığı + uç blokları.
static func _troof(b: Builder, F: Transform3D, ex: float, ez: float, ins: float, rise: float, wx: float, wz: float, step := 0.55) -> void:
	var big := b._mb(F.origin, 1000.0)
	var th := atan2(rise, ins)
	var soffit := Color(0.24, 0.17, 0.12)
	for k in 4:
		var G := F * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO)
		var al := ex if k % 2 == 0 else ez
		var dp := ez if k % 2 == 0 else ex
		var wa := wx if k % 2 == 0 else wz
		var wd := wz if k % 2 == 0 else wx
		var ia := minf(ins, al)
		_quad(big, [G * Vector3(-al, 0, dp), G * Vector3(al, 0, dp), G * Vector3(al - ia, rise, dp - ins), G * Vector3(-al + ia, rise, dp - ins)], C_TILE, G.basis * Vector3(0, ins, rise).normalized())
		_quad(big, [G * Vector3(-al, -0.35, dp), G * Vector3(al, -0.35, dp), G * Vector3(wa, -0.35, wd), G * Vector3(-wa, -0.35, wd)], soffit, G.basis * Vector3.DOWN)
		_bx(b, G, Vector3(0, -0.15, dp + 0.1), Vector3(al * 2.0 + 0.2, 0.4, 0.2), 0.03, C_TILE)
		_bx(b, G, Vector3(0, 0.05, dp + 0.14), Vector3(al * 2.0 + 0.3, 0.12, 0.3), 0.0, C_RIB)   # saçak ucu kiremit dizisi (keskin dış kenar = çarpışma kenarı)
		var cnt := int(floor(al * 2.0 / (step if al > 4.0 else 0.8)))
		var ln := sqrt(ins * ins + rise * rise)
		for i in cnt:
			var u := -al + (i + 0.5) * al * 2.0 / cnt
			var tm := clampf((al - absf(u)) / ins, 0.0, 1.0)
			if tm * ln < 0.4:
				continue
			var c := Vector3(u, rise * tm * 0.5, dp - ins * tm * 0.5) + Vector3(0, ins, rise).normalized() * 0.07
			var p := G * c
			b._mb(p, ln * tm).add_bevel(p, Vector3(0.16, 0.12, ln * tm), 0.0, C_RIB, G.basis * Basis(Vector3.RIGHT, th))
		_beam(b, G * Vector3(al, 0.08, dp), G * Vector3(al - ia, rise + 0.08, dp - ins), 0.36, C_RIB)
	# mahya başlığı + uç blokları (onigawara)
	var rl := maxf(ex - ins, 0.0)
	_bx(b, F, Vector3(0, rise + 0.18, 0), Vector3(rl * 2.0 + 0.6, 0.45, 0.6), 0.06, C_TILE)
	for s in [-1.0, 1.0]:
		_bx(b, F, Vector3(s * (rl + 0.3), rise + 0.42, 0), Vector3(0.4, 0.9, 0.8), 0.08, C_RIB)
	var pts := PackedVector3Array()
	var cen := F * Vector3(0, rise * 0.5, 0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for e in [Vector2(0.3, 0.15), Vector2(0.15, 0.3)]:   # saçak ucu kiremit dizisi dahil; köşe görünen gibi pahlı
				pts.append(F.basis * Vector3(sx * (ex + e.x), -0.35 - rise * 0.5, sz * (ez + e.y)))
				pts.append(F.basis * Vector3(sx * (ex + e.x), 0.11 - rise * 0.5, sz * (ez + e.y)))
			pts.append(F.basis * Vector3(sx * maxf(ex - ins, 0.05), rise * 0.5, sz * maxf(ez - ins, 0.05)))
	b._collide_convex(cen, pts, maxf(ex, ez))


## Beton yüz: büyük derzli kabartma paneller (ref: Ne karargâhının blok duvarları). F yüz yereli, duvar z = 0
static func _panels(b: Builder, F: Transform3D, x0: float, x1: float, y0: float, y1: float, pw: float, ph: float, col: Color) -> void:
	var nx := maxi(1, int(round((x1 - x0) / pw)))
	var ny := maxi(1, int(round((y1 - y0) / ph)))
	var cw := (x1 - x0) / nx
	var ch := (y1 - y0) / ny
	for i in nx:
		for j in ny:
			var c := col.darkened(0.035 * float((i * 3 + j * 5) % 3))
			_bx(b, F, Vector3(x0 + (i + 0.5) * cw, y0 + (j + 0.5) * ch, 0.04), Vector3(cw - 0.14, ch - 0.14, 0.08), 0.04, c)
	for i in nx:   # panel sütunları (8 cm kabartma); sütun arası derz açık kalır
		_cl(b, F, Vector3(x0 + (i + 0.5) * cw, (y0 + y1) * 0.5, 0.04), Vector3(cw - 0.14, y1 - y0 - 0.14, 0.08))


## Kırmızı çelik korkuluk: x0..x1 boyunca z hattında, y0 tabanında
static func _rail(b: Builder, F: Transform3D, x0: float, x1: float, z: float, y0: float, h := 1.1) -> void:
	var L := x1 - x0
	var cnt := maxi(1, int(ceil(L / 1.6)))
	for i in cnt + 1:
		_bx(b, F, Vector3(x0 + L * i / cnt, y0 + h * 0.5, z), Vector3(0.1, h, 0.1), 0.0, C_RAIL)
	_bx(b, F, Vector3((x0 + x1) * 0.5, y0 + h, z), Vector3(L + 0.1, 0.09, 0.12), 0.0, C_RAIL)
	_bx(b, F, Vector3((x0 + x1) * 0.5, y0 + h * 0.5, z), Vector3(L, 0.06, 0.06), 0.0, C_RAIL.darkened(0.15))
	_cl(b, F, Vector3((x0 + x1) * 0.5, y0 + h * 0.5, z), Vector3(L + 0.1, h, 0.14))


## Yarık pencere: koyu boşluk, çelik çerçeve, üç demir parmaklık, beton denizlik + lento
static func _slit(b: Builder, F0: Transform3D, x: float, y: float, w: float, h: float) -> void:
	var F := F0 * Transform3D(Basis(), Vector3(0, 0, 0.09))   # panel yüzünün önünde
	_bx(b, F, Vector3(x, y, 0.02), Vector3(w, h, 0.04), 0.0, C_SLIT)
	for s in [-1.0, 1.0]:
		_bx(b, F, Vector3(x + s * (w * 0.5 + 0.06), y, 0.1), Vector3(0.12, h + 0.24, 0.2), 0.0, C_STEEL)
	for k in 3:
		_bx(b, F, Vector3(x - w * 0.3 + k * w * 0.3, y, 0.1), Vector3(0.05, h, 0.05), 0.0, C_STEEL.lightened(0.1))
	_bx(b, F, Vector3(x, y - h * 0.5 - 0.08, 0.16), Vector3(w + 0.5, 0.12, 0.32), 0.0, C_CON.lightened(0.08))
	_bx(b, F, Vector3(x, y + h * 0.5 + 0.1, 0.12), Vector3(w + 0.5, 0.12, 0.24), 0.0, C_CON_D)


## ANBU maske arması (ref: beyaz maske + kırmızı yanak çizgileri, koyu göz yarıkları)
static func _mask(b: Builder, F: Transform3D, c: Vector3, s: float) -> void:
	_pr(b, F, "cyl", c + Vector3(0, 0, 0.06), Vector3(2.2 * s, 0.12, 2.9 * s), C_TILE, Vector3(90, 0, 0), 20)
	_pr(b, F, "cyl", c + Vector3(0, 0, 0.16), Vector3(1.9 * s, 0.12, 2.6 * s), Color(0.95, 0.94, 0.9), Vector3(90, 0, 0), 20)
	for sx in [-1.0, 1.0]:
		_bx(b, F, c + Vector3(sx * 0.4 * s, 0.25 * s, 0.24), Vector3(0.45 * s, 0.16 * s, 0.04), 0.0, C_SLIT, Basis(Vector3.BACK, deg_to_rad(sx * 12.0)))
		for k in 2:
			_bx(b, F, c + Vector3(sx * (0.48 + k * 0.17) * s, -0.35 * s, 0.24), Vector3(0.08 * s, 0.7 * s, 0.04), 0.0, C_RAIL, Basis(Vector3.BACK, deg_to_rad(sx * 8.0)))
		_bx(b, F, c + Vector3(sx * 0.32 * s, 0.62 * s, 0.24), Vector3(0.5 * s, 0.1 * s, 0.04), 0.0, C_RAIL, Basis(Vector3.BACK, deg_to_rad(-sx * 20.0)))


# ---------------------------------------------------------------- sur

static func _walls(b: Builder, T: Transform3D) -> void:
	# [merkez u, merkez v, açı, uzunluk] — dış yüz +z. Köşelerde kare köşe kuleleri, kapı kulelerine kadar ön parçalar.
	var segs := [[-21.6, 24.0, 0.0, 24.8], [21.6, 24.0, 0.0, 24.8], [0.0, -28.0, PI, 68.0],
		[-36.0, -2.0, -PI * 0.5, 48.0], [36.0, -2.0, PI * 0.5, 48.0]]
	for sg in segs:
		var G := T * Transform3D(Basis(Vector3.UP, float(sg[2])), Vector3(float(sg[0]), 0, float(sg[1])))
		_wall_seg(b, G, float(sg[3]))
	for cu in [-36.0, 36.0]:
		for cv in [-28.0, 24.0]:
			var C := T * Transform3D(Basis(), Vector3(cu, 0, cv))
			_bx(b, C, Vector3(0, 4.2, 0), Vector3(4.0, 8.4, 4.0), 0.1, C_CON_D)
			_bx(b, C, Vector3(0, 0.3, 0), Vector3(4.4, 0.6, 4.4), 0.06, C_CON_D.darkened(0.1))
			_bx(b, C, Vector3(0, 8.5, 0), Vector3(4.5, 0.3, 4.5), 0.05, C_CON.lightened(0.05))
			_cl(b, C, Vector3(0, 4.3, 0), Vector3(4.0, 8.6, 4.0))
			_cl(b, C, Vector3(0, 0.3, 0), Vector3(4.4, 0.6, 4.4))
			_troof(b, C * Transform3D(Basis(), Vector3(0, 8.65, 0)), 2.7, 2.7, 2.7, 1.6, 2.0, 2.0, 0.5)


static func _wall_seg(b: Builder, G: Transform3D, L: float) -> void:
	var h := 7.0
	var th := 1.6
	_bx(b, G, Vector3(0, h * 0.5, 0), Vector3(L, h, th), 0.05, C_CON_D)
	_bx(b, G, Vector3(0, 0.35, 0), Vector3(L, 0.7, th + 0.4), 0.05, C_CON_D.darkened(0.12))   # temel
	_cl(b, G, Vector3(0, h * 0.5, 0), Vector3(L, h, th))
	_panels(b, G * Transform3D(Basis(), Vector3(0, 0, th * 0.5)), -L * 0.5 + 0.2, L * 0.5 - 0.2, 0.8, h - 0.4, 3.6, 3.1, C_CON)
	var Gi := G * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -th * 0.5))
	for yy in [2.6, 4.8]:   # iç yüz: yatay döküm derzleri
		_bx(b, Gi, Vector3(0, yy, 0.02), Vector3(L - 0.2, 0.08, 0.05), 0.0, C_CON_D.darkened(0.2))
	# dış payandalar
	var nb := maxi(1, int(L / 8.0))
	for i in nb:
		var px := -L * 0.5 + (i + 0.5) * L / nb
		_bx(b, G, Vector3(px, 3.3, th * 0.5 + 0.45), Vector3(1.4, 6.6, 0.9), 0.08, C_CON_D)
		_cl(b, G, Vector3(px, 3.3, th * 0.5 + 0.45), Vector3(1.4, 6.6, 0.9))
	# kiremit başlık (iki eğik yüz + mahya)
	var sl := deg_to_rad(24.0)
	for s in [-1.0, 1.0]:
		_bx(b, G, Vector3(0, h + 0.32, s * 0.6), Vector3(L, 0.16, 1.45), 0.0, C_TILE, Basis(Vector3.RIGHT, s * sl))
	_bx(b, G, Vector3(0, h + 0.68, 0), Vector3(L, 0.24, 0.32), 0.04, C_RIB)
	for s in [-1.0, 1.0]:   # saçak ucu kiremit başları (sürekli dizi)
		_bx(b, G, Vector3(0, h + 0.02, s * 1.27), Vector3(L, 0.2, 0.18), 0.0, C_RIB)
	_cl(b, G, Vector3(0, h + 0.4, 0), Vector3(L, 0.8, 2.4))


# ---------------------------------------------------------------- kapı

static func _gate(b: Builder, T: Transform3D, x: float, n: float, dn: float, kyaw: float) -> void:
	var gv := 24.0
	for s in [-1.0, 1.0]:
		var K := T * Transform3D(Basis(), Vector3(s * 7.5, 0, gv))
		_bx(b, K, Vector3(0, 5.0, 0), Vector3(3.4, 10.0, 3.4), 0.1, C_CON_D)
		_bx(b, K, Vector3(0, 0.4, 0), Vector3(3.9, 0.8, 3.9), 0.06, C_CON_D.darkened(0.12))
		_cl(b, K, Vector3(0, 0.4, 0), Vector3(3.9, 0.8, 3.9), Vector3.ZERO, 0.06)
		_panels(b, K * Transform3D(Basis(), Vector3(0, 0, 1.7)), -1.5, 1.5, 0.9, 9.6, 3.0, 2.9, C_CON)
		_cl(b, K, Vector3(0, 5.0, 0), Vector3(3.4, 10.0, 3.4))
		_troof(b, K * Transform3D(Basis(), Vector3(0, 10.0, 0)), 2.5, 2.5, 2.5, 1.8, 1.7, 1.7, 0.5)
		# meşale: demir kol + sepet + alev (ışık ana oturumda)
		var tp := Vector3(0, 4.6, 1.7)
		_bx(b, K, tp + Vector3(0, 0.0, 0.3), Vector3(0.12, 0.12, 0.6), 0.0, C_STEEL)
		_bx(b, K, tp + Vector3(0, -0.3, 0.05), Vector3(0.1, 0.7, 0.1), 0.0, C_STEEL)
		_pr(b, K, "cone", tp + Vector3(0, 0.3, 0.6), Vector3(0.6, 0.5, 0.6), C_STEEL, Vector3(180, 0, 0), 8)
		_pr(b, K, "cone", tp + Vector3(0, 0.9, 0.6), Vector3(0.55, 0.9, 0.55), Color(1.0, 0.5, 0.12), Vector3.ZERO, 8)
		_pr(b, K, "sphere", tp + Vector3(0, 0.75, 0.6), Vector3(0.5, 0.6, 0.5), MB.SHOJI_LIT, Vector3.ZERO, 8)   # alev çekirdeği: gece yanan renk
		# açık kanat: içe dönmüş ağır ahşap kapı, demir bantlar, çivi sıraları
		var D := T * Transform3D(Basis(Vector3.UP, s * deg_to_rad(-90.0)), Vector3(s * 5.75, 0, gv - 0.6))
		var lw := 5.5
		_bx(b, D, Vector3(-s * lw * 0.5, 4.2, 0), Vector3(lw, 8.2, 0.4), 0.04, C_WOOD)
		_cl(b, D, Vector3(-s * lw * 0.5, 4.2, 0), Vector3(lw, 8.2, 0.4))
		for yy in [1.2, 4.2, 7.2]:
			for z in [-0.22, 0.22]:
				_bx(b, D, Vector3(-s * lw * 0.5, yy, z), Vector3(lw - 0.1, 0.36, 0.06), 0.0, C_STEEL)
				_cl(b, D, Vector3(-s * lw * 0.5, yy, z), Vector3(lw - 0.1, 0.36, 0.06))
				for k in 7:
					_bx(b, D, Vector3(-s * (0.4 + k * 0.78), yy, z * 1.25), Vector3(0.14, 0.14, 0.1), 0.0, C_STEEL.lightened(0.2))
	# üst kiriş + lento kirişi, kapı çatısı, 暗部 levhası, maske arması
	var Kc := T * Transform3D(Basis(), Vector3(0, 0, gv))
	_bx(b, Kc, Vector3(0, 9.3, 0), Vector3(11.6, 1.4, 2.4), 0.06, C_TILE.lightened(0.05))
	_bx(b, Kc, Vector3(0, 8.4, 0), Vector3(11.6, 0.4, 2.0), 0.03, C_WOOD)
	_cl(b, Kc, Vector3(0, 9.3, 0), Vector3(11.6, 1.4, 2.4))
	_troof(b, Kc * Transform3D(Basis(), Vector3(0, 10.0, 0)), 10.6, 2.0, 1.9, 1.4, 9.2, 1.7, 0.5)
	_bx(b, Kc, Vector3(0, 9.3, 1.28), Vector3(4.2, 1.1, 0.16), 0.03, Color(0.9, 0.88, 0.84))
	b.kanji(Vector3(x, 9.3, n + dn * (gv + 1.4)), "暗部", 0.95, Color(0.1, 0.1, 0.12), kyaw)
	# eşik + kapı altı taş döşeme
	_bx(b, Kc, Vector3(0, 0.05, 0), Vector3(11.6, 0.1, 2.4), 0.0, C_CON_D.darkened(0.15))


# ---------------------------------------------------------------- ana bina

static func _main(b: Builder, T: Transform3D) -> void:
	var M := T * Transform3D(Basis(), Vector3(0, 0, -8.0))   # zemin kat merkezi (v -8)
	# zemin kat: ön yüz ayrı (kapı girintisi), gövde v -20..3.6
	_bx(b, M, Vector3(0, 5.0, -0.2), Vector3(40.0, 10.0, 23.6), 0.08, C_CON_D)
	_cl(b, M, Vector3(0, 5.0, -0.2), Vector3(40.0, 10.0, 23.6), Vector3.ZERO, 0.08)
	_bx(b, M, Vector3(0, 0.3, 0), Vector3(41.0, 0.6, 25.0), 0.06, C_CON_D.darkened(0.12))
	_cl(b, M, Vector3(0, 0.3, 0), Vector3(41.0, 0.6, 25.0))
	var Ff := T * Transform3D(Basis(), Vector3(0, 0, 4.0))
	var dw := 2.2
	var dh := 5.6
	for s in [-1.0, 1.0]:
		var cx: float = s * (dw + (20.0 - dw) * 0.5)
		_bx(b, Ff, Vector3(cx, 5.0, -0.2), Vector3(20.0 - dw, 10.0, 0.4), 0.0, C_CON_D)
		_cl(b, Ff, Vector3(cx, 5.0, -0.2), Vector3(20.0 - dw, 10.0, 0.4))
	_bx(b, Ff, Vector3(0, (dh + 10.0) * 0.5, -0.2), Vector3(dw * 2.0, 10.0 - dh, 0.4), 0.0, C_CON_D)
	_cl(b, Ff, Vector3(0, (dh + 10.0) * 0.5, -0.2), Vector3(dw * 2.0, 10.0 - dh, 0.4))
	# cephe panelleri (kapı çevresi boş)
	_panels(b, Ff, -19.8, -dw - 1.0, 0.7, 9.6, 3.4, 2.95, C_CON)
	_panels(b, Ff, dw + 1.0, 19.8, 0.7, 9.6, 3.4, 2.95, C_CON)
	# perçinli çelik kapı (ref: sorgu odası levhaları): kalın beton çerçeve, iki kanat, perçin sıraları, kol
	for s in [-1.0, 1.0]:
		_bx(b, Ff, Vector3(s * (dw + 0.45), dh * 0.5 + 0.3, 0.2), Vector3(0.9, dh + 0.6, 0.5), 0.06, C_CON.lightened(0.06))
		_bx(b, Ff, Vector3(s * dw * 0.5, 0.6 + (dh - 0.6) * 0.5, -0.36), Vector3(dw - 0.06, dh - 0.6, 0.12), 0.02, C_STEEL)
		for yy in [1.2, 2.6, 4.0, 5.2]:
			_bx(b, Ff, Vector3(s * dw * 0.5, yy, -0.28), Vector3(dw - 0.2, 0.08, 0.05), 0.0, C_STEEL.darkened(0.25))
			for k in 4:
				_bx(b, Ff, Vector3(s * (0.28 + k * 0.52), yy + 0.18, -0.27), Vector3(0.1, 0.1, 0.06), 0.0, C_STEEL.lightened(0.25))
		_bx(b, Ff, Vector3(s * 0.3, 2.8, -0.22), Vector3(0.1, 0.9, 0.1), 0.0, Color(0.6, 0.6, 0.62))
	_bx(b, Ff, Vector3(0, dh + 0.45, 0.2), Vector3(dw * 2.0 + 1.8, 0.9, 0.5), 0.06, C_CON.lightened(0.06))
	_bx(b, Ff, Vector3(0, dh + 1.2, 0.35), Vector3(0.9, 0.5, 0.5), 0.04, C_STEEL)   # kapı üstü kafesli lamba
	_bx(b, Ff, Vector3(0, dh + 1.2, 0.62), Vector3(0.6, 0.3, 0.06), 0.0, MB.SHOJI_LIT)
	_bx(b, Ff, Vector3(0, 0.32, 0.8), Vector3(dw * 2.0 + 2.4, 0.64, 1.6), 0.04, C_CON_D.darkened(0.2))   # kapı önü sekisi (dolu blok)
	_cl(b, Ff, Vector3(0, 0.32, 0.8), Vector3(dw * 2.0 + 2.4, 0.64, 1.6), Vector3.ZERO, 0.04)
	_cl(b, Ff, Vector3(0, dh + 0.7, 0.3), Vector3(dw * 2.0 + 1.8, 1.4, 0.7))   # lento + lamba
	for s in [-1.0, 1.0]:
		_cl(b, Ff, Vector3(s * (dw + 0.45), dh * 0.5 + 0.3, 0.2), Vector3(0.9, dh + 0.6, 0.5))   # kapı söveleri
	# ön yarıklar
	for u in [-16.5, -11.5, -6.5, 6.5, 11.5, 16.5]:
		_slit(b, Ff, u, 5.2, 0.9, 2.4)
	# yan + arka yüz: panel, yarık, arka kapı
	var Fb := T * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -20.0))
	_panels(b, Fb, -19.8, 19.8, 0.7, 9.6, 3.4, 2.95, C_CON)
	for u in [-16.0, -10.0, -4.0, 2.0, 14.0]:
		_slit(b, Fb, u, 5.2, 0.9, 2.4)
	_bx(b, Fb, Vector3(-8.0, 2.1, 0.18), Vector3(2.4, 4.2, 0.24), 0.03, C_STEEL)
	_bx(b, Fb, Vector3(-8.0, 2.0, 0.32), Vector3(1.9, 3.8, 0.06), 0.0, C_STEEL.darkened(0.2))
	_bx(b, Fb, Vector3(-8.0, 4.6, 0.7), Vector3(3.2, 0.2, 1.4), 0.03, C_TILE, Basis(Vector3.RIGHT, deg_to_rad(14.0)))
	_cl(b, Fb, Vector3(-8.0, 4.6, 0.7), Vector3(3.2, 0.5, 1.45))   # kapı saçağı
	for s in [-1.0, 1.0]:
		var Fs := T * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 20.0, 0, -8.0))
		_panels(b, Fs, -11.8, 11.8, 0.7, 9.6, 3.4, 2.95, C_CON)
		for u in [-7.5, 0.0, 7.5]:
			_slit(b, Fs, u, 5.2, 0.9, 2.4)
	# pas kızılı borular (ref: Ne karargâhının kalın boruları): ön köşelerden inen iki boru, yanda yatay kanal
	for s in [-1.0, 1.0]:
		_tube(b, Ff, [Vector3(s * 19.0, 10.4, -1.0), Vector3(s * 19.0, 10.2, 0.7), Vector3(s * 19.0, 9.4, 0.7), Vector3(s * 19.0, 1.2, 0.7), Vector3(s * 19.0, 0.62, 1.3)], 0.32, C_RUST, Vector3(0, 0, 1))
		for k in 4:
			_bx(b, Ff, Vector3(s * 19.0, 2.0 + k * 2.2, 0.3), Vector3(0.9, 0.18, 0.72), 0.0, C_STEEL)
		_cl(b, Ff, Vector3(s * 19.0, 5.3, 0.5), Vector3(0.9, 10.6, 1.0))   # inen boru
	var Fe := T * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(20.0, 0, -8.0))
	_tube(b, Fe, [Vector3(-11.5, 8.2, 0.9), Vector3(-4.0, 8.2, 0.9), Vector3(4.0, 8.2, 0.9), Vector3(10.0, 8.2, 0.9), Vector3(11.0, 8.0, 1.4), Vector3(11.0, 0.8, 1.4)], 0.45, C_RUST.darkened(0.1), Vector3(0, 0, 1))
	for k in 5:
		_bx(b, Fe, Vector3(-10.0 + k * 5.0, 8.2, 0.4), Vector3(0.25, 1.1, 0.8), 0.0, C_STEEL)
	_cl(b, Fe, Vector3(-0.25, 8.2, 0.7), Vector3(23.5, 1.0, 1.4))   # yan kanal borusu
	_cl(b, Fe, Vector3(11.0, 4.3, 1.1), Vector3(1.0, 8.6, 1.0))
	# teras: kenar sekisi + kırmızı korkuluk
	for k in 4:
		var G := M * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO)
		var al := 20.0 if k % 2 == 0 else 12.0
		var dp := 12.0 if k % 2 == 0 else 20.0
		var ln := al * 2.0 if k % 2 == 0 else al * 2.0 - 0.8
		_bx(b, G, Vector3(0, 10.25, dp - 0.2), Vector3(ln, 0.5, 0.4), 0.03, C_CON)
		_cl(b, G, Vector3(0, 10.25, dp - 0.2), Vector3(ln, 0.5, 0.4))
		_rail(b, G, -al + 0.5, al - 0.5, dp - 0.2, 10.5, 1.0)
	_bx(b, M, Vector3(0, 10.02, 0), Vector3(39.2, 0.04, 23.2), 0.0, C_CON_D.darkened(0.15))
	# üst kat (köşk): v -18..-2, panel + yarık + maske arması, siyah kiremit kırma çatı
	var U := T * Transform3D(Basis(), Vector3(0, 10.0, -10.0))
	_bx(b, U, Vector3(0, 3.5, 0), Vector3(30.0, 7.0, 16.0), 0.08, C_CON_D.lightened(0.04))
	_cl(b, U, Vector3(0, 3.5, 0), Vector3(30.0, 7.0, 16.0), Vector3.ZERO, 0.08)
	_bx(b, U, Vector3(0, 0.25, 0), Vector3(30.6, 0.5, 16.6), 0.04, C_CON_D.darkened(0.1))
	for k in 4:
		var G := U * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, 8.0 if k % 2 == 0 else 15.0))
		var hl := 15.0 if k % 2 == 0 else 8.0
		_panels(b, G, -hl + 0.2, hl - 0.2, 0.5, 6.5, 3.0, 3.0, C_CON.lightened(0.04))
		_bx(b, G, Vector3(0, 6.75, 0.18), Vector3(hl * 2.0 + 0.36, 0.5, 0.36), 0.04, C_WOOD)   # saçak altı kiriş
		var us := [-11.0, -6.0, 6.0, 11.0] if k % 2 == 0 else [-4.0, 0.0, 4.0]
		for u in us:
			_slit(b, G, u, 3.6, 0.8, 2.0)
	_mask(b, U * Transform3D(Basis(), Vector3(0, 0, 8.0)), Vector3(0, 3.7, 0.05), 1.0)
	_troof(b, U * Transform3D(Basis(), Vector3(0, 7.0, 0)), 17.0, 10.0, 9.6, 4.7, 15.0, 8.0, 0.7)
	# terasta su tankı (ayaklı) + havalandırma
	var tk := Vector3(-17.5, 10.0, -17.5)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_bx(b, T, tk + Vector3(sx * 0.9, 0.6, sz * 0.9), Vector3(0.14, 1.2, 0.14), 0.0, C_STEEL)
	_pr(b, T, "cyl", tk + Vector3(0, 2.3, 0), Vector3(2.6, 2.2, 2.6), C_RUST.lightened(0.15), Vector3.ZERO, 14)
	_pr(b, T, "cyl", tk + Vector3(0, 3.45, 0), Vector3(2.75, 0.12, 2.75), C_STEEL, Vector3.ZERO, 14)
	b._collide_cyl(T * (tk + Vector3(0, 1.75, 0)), 1.3, 3.5)


# ---------------------------------------------------------------- gözetleme kulesi

static func _tower(b: Builder, K: Transform3D) -> void:
	var h := 18.0
	_bx(b, K, Vector3(0, h * 0.5, 0), Vector3(5.0, h, 5.0), 0.1, C_CON_D)
	_bx(b, K, Vector3(0, 0.4, 0), Vector3(5.8, 0.8, 5.8), 0.06, C_CON_D.darkened(0.12))
	_cl(b, K, Vector3(0, 0.4, 0), Vector3(5.8, 0.8, 5.8), Vector3.ZERO, 0.06)
	_cl(b, K, Vector3(0, h * 0.5, 0), Vector3(5.0, h, 5.0), Vector3.ZERO, 0.1)
	for k in 4:
		var G := K * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, 2.5))
		_panels(b, G, -2.3, 2.3, 0.9, h - 0.3, 2.4, 2.8, C_CON)
		if k != 0:
			for yy in [6.0, 12.0]:
				_slit(b, G, 0.0, yy, 0.5, 1.4)
	# ön yüzde dikey demir merdiven (ref: Ne şaftının merdiveni), kafesli üst kısım
	var Fl := K * Transform3D(Basis(), Vector3(0, 0, 2.6))
	for s in [-1.0, 1.0]:
		_bx(b, Fl, Vector3(s * 0.32, h * 0.5 + 0.5, 0.25), Vector3(0.08, h + 1.0, 0.08), 0.0, C_STEEL)
		for k in 6:
			_bx(b, Fl, Vector3(s * 0.32, 1.0 + k * 3.2, 0.12), Vector3(0.06, 0.06, 0.26), 0.0, C_STEEL)
	for k in int(h / 0.35):
		_bx(b, Fl, Vector3(0, 0.4 + k * 0.35, 0.25), Vector3(0.64, 0.05, 0.05), 0.0, C_STEEL.lightened(0.1))
	for k in 9:
		var yy := 8.0 + k * 1.2
		_pr(b, Fl, "torus", Vector3(0, yy, 0.8), Vector3(1.2, 0.6, 1.2), C_STEEL, Vector3(0, 0, 0), 10)
	# platform + kırmızı korkuluk
	_bx(b, K, Vector3(0, h + 0.25, 0), Vector3(7.6, 0.5, 7.6), 0.06, C_CON)
	_cl(b, K, Vector3(0, h + 0.25, 0), Vector3(7.6, 0.5, 7.6))
	for k in 4:
		var G := K * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO)
		for s in [-1.0, 1.0]:   # konsol dirsekleri
			_bx(b, G, Vector3(s * 2.0, h - 0.6, 3.0), Vector3(0.3, 1.2, 1.1), 0.0, C_STEEL, Basis(Vector3.RIGHT, deg_to_rad(-25.0)))
		if k == 0:
			_rail(b, G, -3.7, -0.6, 3.65, h + 0.5, 1.1)
			_rail(b, G, 0.6, 3.7, 3.65, h + 0.5, 1.1)
		else:
			_rail(b, G, -3.7, 3.7, 3.65, h + 0.5, 1.1)
	# kulübe: geniş gözetleme yarıkları, siyah kiremit çatı, köşede projektör
	_bx(b, K, Vector3(0, h + 0.5 + 1.3, -0.4), Vector3(4.4, 2.6, 4.4), 0.06, C_CON_D.lightened(0.04))
	_cl(b, K, Vector3(0, h + 0.5 + 1.3, -0.4), Vector3(4.4, 2.6, 4.4))
	for k in 4:
		var G := K * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3(0, 0, -0.4)) * Transform3D(Basis(), Vector3(0, 0, 2.2))
		_bx(b, G, Vector3(0, h + 2.1, 0.02), Vector3(3.4, 0.7, 0.05), 0.0, C_SLIT)
		_bx(b, G, Vector3(0, h + 1.7, 0.1), Vector3(3.6, 0.12, 0.2), 0.0, C_STEEL)
	_troof(b, K * Transform3D(Basis(), Vector3(0, h + 3.1, -0.4)), 3.4, 3.4, 3.4, 1.6, 2.2, 2.2, 0.5)
	var sp := Vector3(2.9, h + 0.5, 2.9)
	_bx(b, K, sp + Vector3(0, 0.6, 0), Vector3(0.14, 1.2, 0.14), 0.0, C_STEEL)
	_pr(b, K, "cyl", sp + Vector3(0, 1.4, 0.1), Vector3(0.7, 0.8, 0.7), C_STEEL, Vector3(70, 0, 0), 10)
	_pr(b, K, "cyl", sp + Vector3(0, 1.55, 0.48), Vector3(0.6, 0.06, 0.6), Color(0.95, 0.92, 0.75), Vector3(70, 0, 0), 10)

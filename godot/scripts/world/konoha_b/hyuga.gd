extends RefCounted
## HYŪGA KONAĞI (日向) — elle 3B model (2026-12-03). Kaynak: Narutopedia kareleri (_tmp/bld/hyuga/ref/, refsheet.jpg):
##   Hiashing_training_Neji.png: kum zeminli iç avlu, ortada tek büyük ağaç; avluyu saran İKİ katlı ahşap çatkılı yapılar —
##     altta ızgara camlı / shōji sürgü panolar, katlar arasında kızıl kahve kiremitli sundurma (hisashi), üstte sürekli pencere
##     bandı, en üstte gümüş-gri kiremitli kırma çatı, bina dibinde açık gri taş kenar;
##   Himawari_at_Hyuga_estate.png: dış sur = beyaz sıvalı duvar, koyu gri kiremit başlık, altta kesme taş (ishigaki) kaide;
##     kapı önü kum / toprak; Hyuga_Clan_Meeting.png: ahşap döşemeli dōjō salonu (iç; dışta salonu batı kanadı olarak koydum).
## Eski yerleşim (build_konoha "Hyuga Konağı (batı)") ölçüleri korunur: sur 150 x 110 (yx, yn merkez), güneyde 14 m kapı,
## ana ev 78 x 30 (ön yüz yn, arka yn+30), yükseltilmiş döşeme 88 x 40, yan ev x+34..62 / n-32..-12, dōjō avlusu x-50..0 /
## n-43..-13, vuruş kütükleri (x-46+4k, n-45.5), dış kapı n-55, taş yol + fenerler x±4, gölet (x+22, n-40).
##
## ÇAĞRI: build(b, yx, yn, -1.0)  (dn = -1: kapı güneye, eski yerle aynı). Zemin y = 0 merkezdeki yer.
## Eksen: (u, y, v), u = cepheye bakınca sağ, v = DIŞARI (güney). Köy: lx = x - dn * u, ln = n + dn * v  (dn = -1: ln = n - v).
##
## BAĞLANTI NOKTALARI (u, y, v)  [eski karşılığı]
##   sur                  : dış hat u ±75.5, v -55.5..55.5, yükseklik 5.0 (taş kaide 1.2 + sıva + kiremit başlık) [wall_rect 150 x 110]
##   dış kapı             : direkler u ±7.2 (v 55), açıklık u ±6.6, y 0..5.6, kapı çatısı tepe ~8.9 [n-55]; _act (0, 0, 56) önü boş
##   ana ev               : gövde u ±39, v -30..0, y 1.2..10.6; döşeme / engawa u ±44, v -33..7, üst y 1.2 [n..n+30]
##   ana giriş            : sürgü kapı merkezi (0, 3.6, 0), açıklık u ±2.4, y 1.2..5.6; taş basamaklar v 7..9.6 (0.8 / 0.4)
##   arka kapılar         : (-6, 1.2, -30) ve (18, 1.2, -30), 3 m genişlik, dışa -v (GardenKit "hyuga" kapıları) [n+30]
##   yan ev               : gövde u 34..62, v 12..32, y 0.8..5.6, ön (güney) engawa v 32..34 [x+34..62, n-32..-12]
##   batı dōjō kanadı     : u -72..-58, v 8..44, iki kat (y 1.0..9.0), avluya (doğu) bakar — YENİ (ref: avluyu saran yapılar)
##   dōjō avlusu          : kum zemin u -55..-2, v 9..51; büyük ağaç (-50, 0, 16); eş noktaları (-30, v 26), (-16, v 30) boş
##   vuruş kütükleri      : (-46 + 4k, 0, 45.5), k 0..3, r 0.6 [hposts n-44.2 önleri boş]
##   taş yol / fenerler   : yol u ±2, v 9.6..54; taş fenerler (tōrō) u ±4, v 14 / 24 / 34 / 44 (gece yanar)
##   gölet                : (22, 0.12, 40) çap 16, kenarında 7 kaya
## Işık EKLENMEDİ (Lights.add ana oturumda): fener ışık kutuları (±4, 2.1, 14..44).
## KAPSANMAYAN (eski kodda kalabilir): GardenKit arka bahçe (n+30 arkası), KageHall ağaçları (u -60 v 5 ağacı batı kanadının hemen
## kuzeyinde; çakışırsa kaldırılmalı), _act / _site çağrıları.

const C_PLASTER := Color(0.93, 0.92, 0.88)
const C_STONE := Color(0.62, 0.62, 0.6)
const C_STONE_D := Color(0.5, 0.5, 0.49)
const C_WOOD := Color(0.36, 0.25, 0.17)
const C_WOOD_D := Color(0.25, 0.17, 0.12)
const C_FLOOR := Color(0.62, 0.46, 0.3)
const C_TILE := Color(0.46, 0.49, 0.54)
const C_RIB := Color(0.37, 0.4, 0.45)
const C_PENT := Color(0.5, 0.3, 0.22)
const C_PENT_R := Color(0.42, 0.24, 0.18)
const C_SOFFIT := Color(0.3, 0.21, 0.15)
const C_WALLCAP := Color(0.3, 0.31, 0.35)
const C_SAND := Color(0.84, 0.75, 0.58)
const C_LEAF := Color(0.3, 0.55, 0.24)


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var T := Transform3D(Basis(Vector3.UP, 0.0 if dn < 0.0 else PI), b.w(Vector3(x, 0, n)))
	var kyaw := 0.0 if dn < 0.0 else 180.0
	_walls(b, T)
	_gate(b, T, x, n, dn, kyaw)
	_main(b, T)
	_annex(b, T)
	_hall(b, T)
	_court(b, T)
	_garden(b, T, x, n, dn)


# ---------------------------------------------------------------- yardımcılar

static func _yaw(F: Transform3D) -> float:
	return rad_to_deg(atan2(F.basis.z.x, F.basis.z.z))


static func _bx(b: Builder, F: Transform3D, c: Vector3, s: Vector3, bev: float, col: Color, rb := Basis()) -> void:
	# yumuşak kenar (BRIEF 2026-12-03): r en ince kenarın ~%18'i; ana kütlede seg 2, ince parçada seg 1; < 13 cm düz kutu (bütçe)
	var p := F * c
	var mn := minf(s.x, minf(s.y, s.z))
	var mx := maxf(s.x, maxf(s.y, s.z))
	var r := clampf(maxf(mn * 0.18, bev), 0.02, 0.32)
	var seg := 2 if mn >= 1.5 else 1
	if mn < 0.13:
		r = 0.0
	b._mb(p, mx).add_soft(p, s, r, col, F.basis * rb, seg)


static func _pr(b: Builder, F: Transform3D, kind: String, c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO, seg := 8) -> void:
	var p := F * c
	b._mb(p, maxf(s.x, maxf(s.y, s.z))).add(kind, p, s, col, rot + Vector3(0, _yaw(F), 0), seg)


static func _cl(b: Builder, F: Transform3D, c: Vector3, s: Vector3, rot := Vector3.ZERO, bev := 0.0) -> void:
	# görünen _bx kutusuyla aynı yarıçap / dilimden dışbükey kabuk (yuvarlak köşede görünmez keskin köşe kalmasın)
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
					var pos := inn + (q - inn).normalized() * r
					var key := Vector3i((pos * 1000.0).round())
					if seen.has(key):
						continue
					seen[key] = true
					pts.append(F.basis * pos)
	b._collide_convex(F * c, pts, maxf(h.x, maxf(h.y, h.z)))


static func _bc(b: Builder, F: Transform3D, c: Vector3, s: Vector3, bev: float, col: Color) -> void:
	_bx(b, F, c, s, bev, col)
	_cl(b, F, c, s, Vector3.ZERO, bev)


## görünen elipsoit (küre seg) ile aynı biçimde çarpışma kabuğu
static func _ell(b: Builder, F: Transform3D, c: Vector3, s: Vector3, col: Color, seg := 8) -> void:
	_pr(b, F, "sphere", c, s, col, Vector3.ZERO, seg)
	# kabuk = görünen küre ağının kendi köşeleri (aynı dilim): yandan / üstten sıyıran ışın farkı kalmasın
	var av: PackedVector3Array = MB._prim_arrays("sphere", seg)[Mesh.ARRAY_VERTEX]
	var bs := Basis.from_euler(Vector3(0, deg_to_rad(_yaw(F)), 0)) * Basis.from_scale(s)
	var seen := {}
	var pts := PackedVector3Array()
	for v in av:
		var key := Vector3i(roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0))
		if seen.has(key):
			continue
		seen[key] = true
		pts.append(bs * v)
	b._collide_convex(F * c, pts, maxf(s.x, maxf(s.y, s.z)) * 0.5)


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


## Kiremit kırma çatı (ana ev / yan ev / kanat / kapı): F = saçak tabanı merkezi, mahya F'nin x ekseninde. ex, ez saçak yarı boyları,
## ins içeri çekilme, rise yükseklik, wx, wz duvar yarı boyları (saçak altı). Eğim boyunca oluk kiremit sıraları, köşe mahyaları,
## mahya başlığı + uç blokları (onigawara). Çarpışma: dışbükey gövde (saçak ucu kiremit dizisi dahil).
static func _roof(b: Builder, F: Transform3D, ex: float, ez: float, ins: float, rise: float, wx: float, wz: float, tile := C_TILE, rib := C_RIB, step := 0.6) -> void:
	var big := b._mb(F.origin, 1000.0)
	var th := atan2(rise, ins)
	for k in 4:
		var G := F * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO)
		var al := ex if k % 2 == 0 else ez
		var dp := ez if k % 2 == 0 else ex
		var wa := wx if k % 2 == 0 else wz
		var wd := wz if k % 2 == 0 else wx
		var ia := minf(ins, al)
		_quad(big, [G * Vector3(-al, 0, dp), G * Vector3(al, 0, dp), G * Vector3(al - ia, rise, dp - ins), G * Vector3(-al + ia, rise, dp - ins)], tile, G.basis * Vector3(0, ins, rise).normalized())
		_quad(big, [G * Vector3(-al, -0.3, dp), G * Vector3(al, -0.3, dp), G * Vector3(wa, -0.3, wd), G * Vector3(-wa, -0.3, wd)], C_SOFFIT, G.basis * Vector3.DOWN)
		_bx(b, G, Vector3(0, -0.13, dp + 0.08), Vector3(al * 2.0 + 0.16, 0.34, 0.16), 0.0, C_WOOD_D)   # saçak alnı
		_bx(b, G, Vector3(0, 0.05, dp + 0.12), Vector3(al * 2.0 + 0.24, 0.12, 0.24), 0.0, rib)   # saçak ucu kiremit dizisi
		var cnt := int(floor(al * 2.0 / (step if al > 4.0 else 0.8)))
		var ln := sqrt(ins * ins + rise * rise)
		for i in cnt:
			var u := -al + (i + 0.5) * al * 2.0 / cnt
			var tm := clampf((al - absf(u)) / ins, 0.0, 1.0)
			if tm * ln < 0.4:
				continue
			var c := Vector3(u, rise * tm * 0.5, dp - ins * tm * 0.5) + Vector3(0, ins, rise).normalized() * 0.06
			var p := G * c
			b._mb(p, ln * tm).add_bevel(p, Vector3(0.15, 0.1, ln * tm), 0.0, rib, G.basis * Basis(Vector3.RIGHT, th))
		_beam(b, G * Vector3(al, 0.08, dp), G * Vector3(al - ia, rise + 0.08, dp - ins), 0.3, rib)
	var rl := maxf(ex - ins, 0.0)
	_bc(b, F, Vector3(0, rise + 0.16, 0), Vector3(rl * 2.0 + 0.5, 0.4, 0.5), 0.05, rib)
	for s in [-1.0, 1.0]:
		_bc(b, F, Vector3(s * (rl + 0.25), rise + 0.38, 0), Vector3(0.36, 0.8, 0.7), 0.06, rib.darkened(0.15))
	var pts := PackedVector3Array()
	var cen := F * Vector3(0, rise * 0.5, 0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for e in [Vector2(0.24, 0.12), Vector2(0.12, 0.24)]:
				pts.append(F.basis * Vector3(sx * (ex + e.x), -0.3 - rise * 0.5, sz * (ez + e.y)))
				pts.append(F.basis * Vector3(sx * (ex + e.x), 0.11 - rise * 0.5, sz * (ez + e.y)))
			pts.append(F.basis * Vector3(sx * maxf(ex - ins, 0.05), rise * 0.5, sz * maxf(ez - ins, 0.05)))
	b._collide_convex(cen, pts, maxf(ex, ez))


## Katlar arası sundurma (hisashi, ref: kızıl kahve kiremit): G = duvar yüzü (zemin, z dışarı), hl duvar yarı boyu, d derinlik,
## dl / dr komşu yüzlerin derinliği (köşeler gönye ile buluşur), yt duvardaki üst kenar, ye dış kenar yüksekliği.
static func _pent(b: Builder, G: Transform3D, hl: float, d: float, dl: float, dr: float, yt: float, ye: float) -> void:
	var big := b._mb(G.origin, 1000.0)
	var drop := yt - ye
	var q := [G * Vector3(-hl, yt, 0), G * Vector3(hl, yt, 0), G * Vector3(hl + dr, ye, d), G * Vector3(-hl - dl, ye, d)]
	_quad(big, q, C_PENT, G.basis * Vector3(0, d, drop).normalized())
	_quad(big, [G * Vector3(-hl, yt - 0.2, 0), G * Vector3(hl, yt - 0.2, 0), G * Vector3(hl + dr, ye - 0.2, d), G * Vector3(-hl - dl, ye - 0.2, d)], C_SOFFIT, G.basis * Vector3.DOWN)
	var th := atan2(drop, d)
	var sl := sqrt(d * d + drop * drop)
	var cnt := int((hl * 2.0 + dl + dr) / 0.7)
	for i in cnt:
		var u := -hl - dl + (i + 0.5) * (hl * 2.0 + dl + dr) / cnt
		var t0 := 0.0
		if u > hl:
			t0 = (u - hl) / dr
		elif u < -hl:
			t0 = (-hl - u) / dl
		if (1.0 - t0) * sl < 0.35:
			continue
		var tc := (t0 + 1.0) * 0.5
		var p := G * (Vector3(u, yt - drop * tc, d * tc) + Vector3(0, d, drop).normalized() * 0.05)
		b._mb(p, sl).add_bevel(p, Vector3(0.14, 0.09, (1.0 - t0) * sl), 0.0, C_PENT_R, G.basis * Basis(Vector3.RIGHT, th))
	_bx(b, G, Vector3((dr - dl) * 0.5, ye - 0.1, d + 0.07), Vector3(hl * 2.0 + dl + dr, 0.24, 0.14), 0.0, C_WOOD_D)
	var pts := PackedVector3Array()
	var cen := G * Vector3((dr - dl) * 0.25, (yt + ye) * 0.5, d * 0.5)
	for p in [Vector3(-hl, yt + 0.06, 0), Vector3(hl, yt + 0.06, 0), Vector3(hl + dr + 0.14, ye + 0.06, d + 0.14), Vector3(-hl - dl - 0.14, ye + 0.06, d + 0.14)]:
		pts.append(G * (p as Vector3) - cen)
		pts.append(G * ((p as Vector3) - Vector3(0, 0.3, 0)) - cen)
	b._collide_convex(cen, pts, hl + d)


## Ahşap çatkılı cephe: F = duvar yüzü (zemin, z dışarı), x -L/2..L/2. y0..y1 kat bandı; kind "shoji" (kâğıt sürgü, kumiko ızgara)
## ya da "glass" (ızgara cam bandı, ref üst kat). skips: [[x, w]] kapı boşlukları (pano konmaz).
static func _facade(b: Builder, F: Transform3D, L: float, y0: float, y1: float, pitch: float, kind: String, skips := []) -> void:
	var bays := maxi(1, int(round(L / pitch)))
	var bw := L / bays
	var h := y1 - y0
	for i in bays + 1:
		_bx(b, F, Vector3(-L * 0.5 + i * bw, y0 + h * 0.5, 0.06), Vector3(0.2, h, 0.12), 0.0, C_WOOD)
	_bx(b, F, Vector3(0, y0 + 0.14, 0.07), Vector3(L + 0.1, 0.28, 0.12), 0.0, C_WOOD_D)   # eşik
	var yk := y0 + h * (0.78 if kind == "shoji" else 0.9)
	_bx(b, F, Vector3(0, yk, 0.07), Vector3(L + 0.1, 0.16, 0.12), 0.0, C_WOOD)   # kamoi (üst ray)
	_bx(b, F, Vector3(0, y1 - 0.1, 0.07), Vector3(L + 0.1, 0.2, 0.12), 0.0, C_WOOD_D)
	var col := MB.SHOJI_KEY if kind == "shoji" else MB.WIN_KEY
	var py0 := y0 + 0.28
	var ph := yk - 0.08 - py0
	for i in bays:
		var cx := -L * 0.5 + (i + 0.5) * bw
		var skip := false
		for sk in skips:
			if absf(cx - float(sk[0])) < float(sk[1]) * 0.5 + bw * 0.4:
				skip = true
		if skip:
			continue
		if kind == "shoji":
			_bx(b, F, Vector3(cx, py0 + 0.3, 0.03), Vector3(bw - 0.2, 0.6, 0.05), 0.0, C_WOOD.lightened(0.08))   # koshi-ita (alt tahta)
			_bx(b, F, Vector3(cx, py0 + 0.6 + (ph - 0.6) * 0.5, 0.02), Vector3(bw - 0.2, ph - 0.6, 0.04), 0.0, col)
			_bx(b, F, Vector3(cx, py0 + ph * 0.5, 0.05), Vector3(0.07, ph, 0.05), 0.0, C_WOOD)   # iki sürgü kanadın birleşimi
			for k in [-0.25, 0.25]:
				_bx(b, F, Vector3(cx + bw * k, py0 + 0.6 + (ph - 0.6) * 0.5, 0.045), Vector3(0.03, ph - 0.6, 0.03), 0.0, C_WOOD.lightened(0.15))
			for k in 2:
				_bx(b, F, Vector3(cx, py0 + 0.6 + (ph - 0.6) * (k + 1) / 3.0, 0.045), Vector3(bw - 0.2, 0.03, 0.03), 0.0, C_WOOD.lightened(0.15))
		else:
			_bx(b, F, Vector3(cx, py0 + ph * 0.5, 0.02), Vector3(bw - 0.2, ph, 0.04), 0.0, col)
			_bx(b, F, Vector3(cx, py0 + ph * 0.5, 0.05), Vector3(0.06, ph, 0.05), 0.0, C_WOOD)
			_bx(b, F, Vector3(cx, py0 + ph * 0.42, 0.05), Vector3(bw - 0.2, 0.05, 0.05), 0.0, C_WOOD)


## Ahşap ızgaralı çift sürgü kapı (ana giriş / arka kapılar): F duvar yüzü; x merkez, w genişlik, y0 eşik, h yükseklik
static func _door(b: Builder, F: Transform3D, x: float, w: float, y0: float, h: float) -> void:
	_bx(b, F, Vector3(x, y0 + h + 0.1, 0.09), Vector3(w + 0.5, 0.2, 0.18), 0.0, C_WOOD_D)
	for s in [-1.0, 1.0]:
		_bx(b, F, Vector3(x + s * (w * 0.5 + 0.12), y0 + h * 0.5, 0.09), Vector3(0.24, h, 0.18), 0.0, C_WOOD_D)
		var lx: float = x + s * w * 0.25
		_bx(b, F, Vector3(lx, y0 + h * 0.5, 0.03), Vector3(w * 0.5 - 0.04, h, 0.06), 0.0, C_WOOD.lightened(0.12))
		for k in 3:
			_bx(b, F, Vector3(lx - w * 0.125 + k * w * 0.125, y0 + h * 0.5, 0.07), Vector3(0.05, h - 0.2, 0.04), 0.0, C_WOOD_D)
		for k in 5:
			_bx(b, F, Vector3(lx, y0 + 0.4 + k * (h - 0.8) / 4.0, 0.07), Vector3(w * 0.5 - 0.1, 0.05, 0.04), 0.0, C_WOOD_D)


## Taş fener (tōrō): oyunun ortak Furni.toro'su + gece her zaman yanan ışık kutusu (SHOJI_LIT)
static func _toro(b: Builder, F: Transform3D, c: Vector3, s: float) -> void:
	var p := F * c
	var xf := Transform3D(F.basis, p)
	var dummy := MB.new()   # Furni'nin ayrı parıltı ağı yok burada: ışık kutusu aşağıda yanan renkle
	var mb: MB = b._mb(p, 2.0 * s)
	var v0 := mb.verts.size()
	LazyFx.g("Furni").toro(mb, dummy, xf, s, C_STONE)
	var lp := F * (c + Vector3(0, 1.03 * s, 0))   # dikmelere değen ışık kutusu (keskin: çarpışma kabuğuyla birebir)
	b._mb(lp, 0.3 * s).add_soft(lp, Vector3(0.3 * s, 0.3 * s, 0.3 * s), 0.0, MB.SHOJI_LIT, F.basis, 1)
	# çarpışma: fenerin kendi köşelerinden dışbükey kabuklar — kaide, ince gövdenin her halka arası (bel incelir), ışık kutusu, şapka
	var hs := {}
	for i in range(v0, mb.verts.size()):
		var hy: float = snappedf((mb.verts[i] - p).dot(F.basis.y) / s, 0.001)
		if hy > 0.165 and hy < 0.775:
			hs[hy] = true
	var cuts: Array = hs.keys()
	cuts.sort()
	var bands := [[0.0, 0.165]]
	var prev := 0.16
	for hv in cuts:
		bands.append([prev, hv])
		prev = hv
	bands.append([prev, 0.772])   # halka sınırları: üst komşu parçanın geniş halkası kabuğa girmesin
	bands.append([0.776, 0.864])
	bands.append([0.87, 1.19])
	bands.append([1.195, 9.0])
	for bd in bands:
		var pts := PackedVector3Array()
		var cen := F * (c + Vector3(0, (float(bd[0]) + minf(float(bd[1]), 1.7)) * 0.5 * s, 0))
		for i in range(v0, mb.verts.size()):
			var w: Vector3 = mb.verts[i]
			var hy := (w - p).dot(F.basis.y) / s
			if hy >= float(bd[0]) - 0.002 and hy <= float(bd[1]) + 0.002:
				pts.append(w - cen)
		if float(bd[0]) > 0.865 and float(bd[1]) < 1.3:   # ışık kutusu (yanan kutu ayrı ağda)
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					for sz in [-1.0, 1.0]:
						pts.append(F * (c + Vector3(sx * 0.155 * s, (1.03 + sy * 0.15) * s, sz * 0.155 * s)) - cen)
		if pts.size() >= 4:
			b._collide_convex(cen, pts, 1.0 * s)


# ---------------------------------------------------------------- sur

static func _walls(b: Builder, T: Transform3D) -> void:
	# [merkez u, merkez v, açı, uzunluk] — dış yüz +z
	var segs := [[-41.4, 55.0, 0.0, 67.2], [41.4, 55.0, 0.0, 67.2], [0.0, -55.0, PI, 151.0],
		[-75.0, 0.0, -PI * 0.5, 109.0], [75.0, 0.0, PI * 0.5, 109.0]]
	for sg in segs:
		var G := T * Transform3D(Basis(Vector3.UP, float(sg[2])), Vector3(float(sg[0]), 0, float(sg[1])))
		_wall_seg(b, G, float(sg[3]))


static func _wall_seg(b: Builder, G: Transform3D, L: float) -> void:
	# kesme taş kaide (dış yüzde iki sıra taş blok) + beyaz sıva + koyu kiremit başlık (ref: Himawari_at_Hyuga_estate)
	_bc(b, G, Vector3(0, 0.6, 0), Vector3(L, 1.2, 1.1), 0.08, C_STONE)
	_bc(b, G, Vector3(0, 2.7, 0), Vector3(L, 3.0, 0.8), 0.06, C_PLASTER)
	var nb := int(L / 2.4)
	for row in 2:
		var off := 0.0 if row == 0 else 0.5
		for i in nb:
			var u := -L * 0.5 + (i + 0.5 + off * (1.0 if i < nb - 1 else 0.0)) * L / nb
			var c := C_STONE.darkened(0.04 * float((i * 7 + row * 3) % 4)).lightened(0.03 * float((i + row) % 2))
			_bx(b, G, Vector3(u * (L - 0.6) / L, 0.3 + row * 0.6, 0.555), Vector3((L - 0.6) / nb - 0.06, 0.54, 0.03), 0.0, c)
	_bx(b, G, Vector3(0, 4.12, 0), Vector3(L, 0.16, 0.9), 0.0, C_WOOD_D)   # başlık altı ahşap bant
	var sl := deg_to_rad(22.0)
	for s in [-1.0, 1.0]:
		# iç saçak 3 cm kısa: iki yüzün uçları simetrik olmasın (karşı surun ucu denetim ızgarasına teğet düşmesin)
		var o := 0.0 if s > 0.0 else 0.03
		_bx(b, G, Vector3(0, 4.5, s * (0.5 - o)), Vector3(L, 0.12, 1.2), 0.0, C_WALLCAP, Basis(Vector3.RIGHT, s * sl))
		var tp := G * Vector3(0, 4.22, s * (1.0 - o))   # saçak ucu: keskin (kabuk köşesiyle birebir)
		b._mb(tp, L).add_soft(tp, Vector3(L, 0.14, 0.14), 0.0, C_WALLCAP.darkened(0.2), G.basis, 1)   # saçak ucu
	_bx(b, G, Vector3(0, 4.82, 0), Vector3(L, 0.22, 0.3), 0.0, C_WALLCAP.darkened(0.12))   # mahya
	var pts := PackedVector3Array()
	for sx in [-1.0, 1.0]:
		for q in [Vector2(1.07, 4.15), Vector2(1.07, 4.29), Vector2(1.0788, 4.331), Vector2(0.15, 4.92), Vector2(-0.15, 4.92), Vector2(-1.0488, 4.331), Vector2(-1.04, 4.29), Vector2(-1.04, 4.15)]:
			pts.append(G.basis * Vector3(sx * L * 0.5, q.y - 4.5, q.x))
	b._collide_convex(G * Vector3(0, 4.5, 0), pts, L * 0.5)


# ---------------------------------------------------------------- kapı

static func _gate(b: Builder, T: Transform3D, x: float, n: float, dn: float, kyaw: float) -> void:
	var gv := 55.0
	for s in [-1.0, 1.0]:
		var K := T * Transform3D(Basis(), Vector3(s * 7.2, 0, gv))
		_bc(b, K, Vector3(0, 0.25, 0), Vector3(1.6, 0.5, 2.0), 0.06, C_STONE_D)   # taş ayak
		_bc(b, K, Vector3(0, 3.35, 0), Vector3(1.0, 5.7, 1.2), 0.06, C_WOOD_D)    # ana direk (eski 1.2 x 1.6)
		_bc(b, K, Vector3(0, 2.9, -2.6), Vector3(0.5, 5.8, 0.5), 0.04, C_WOOD)    # arka (iç) yardımcı direk
		_bx(b, K, Vector3(0, 5.0, -1.3), Vector3(0.3, 0.3, 2.6), 0.0, C_WOOD)
		for k in 3:   # direk demir bantları
			_bx(b, K, Vector3(0, 1.2 + k * 1.8, 0), Vector3(1.04, 0.12, 1.24), 0.0, Color(0.16, 0.16, 0.17))
	_bc(b, T, Vector3(0, 5.85, gv), Vector3(16.0, 0.6, 1.0), 0.06, C_WOOD_D)   # kabuki (üst kiriş)
	_bx(b, T, Vector3(0, 5.85, gv - 2.6), Vector3(15.0, 0.4, 0.4), 0.04, C_WOOD)
	# kapı levhası (日向) + kiremit kırma çatı
	_bx(b, T, Vector3(0, 6.55, gv + 0.42), Vector3(2.8, 0.9, 0.12), 0.0, C_WOOD.lightened(0.1))
	_bx(b, T, Vector3(0, 6.55, gv + 0.36), Vector3(3.0, 1.06, 0.06), 0.0, C_WOOD_D)
	b.kanji(Vector3(x, 6.55, n + dn * (gv + 0.5)), "日向", 0.72, Color(0.1, 0.07, 0.05), kyaw)
	_roof(b, T * Transform3D(Basis(), Vector3(0, 6.3, gv - 1.3)), 10.0, 3.4, 3.4, 2.2, 8.0, 1.5, C_WALLCAP, C_WALLCAP.darkened(0.15), 0.5)
	# kapının dışında iki taş fener (gece yanar)
	for s in [-1.0, 1.0]:
		_toro(b, T, Vector3(s * 10.0, 0, gv + 2.6), 1.6)


# ---------------------------------------------------------------- ana ev

static func _main(b: Builder, T: Transform3D) -> void:
	var cv := -15.0
	# taş temel + yükseltilmiş ahşap döşeme (engawa çepeçevre: önde 7, yanlarda 5, arkada 3)
	_bc(b, T, Vector3(0, 0.35, -13.0), Vector3(88.4, 0.7, 40.4), 0.08, C_STONE)
	_bc(b, T, Vector3(0, 0.95, -13.0), Vector3(88.0, 0.5, 40.0), 0.06, C_FLOOR)
	for k in 10:   # engawa tahta derzleri (ön)
		_bx(b, T, Vector3(0, 1.205, 0.6 + k * 0.65), Vector3(87.6, 0.01, 0.04), 0.0, C_FLOOR.darkened(0.18))
	for k in 4:   # arka
		_bx(b, T, Vector3(0, 1.205, -30.5 - k * 0.65), Vector3(87.6, 0.01, 0.04), 0.0, C_FLOOR.darkened(0.18))
	# gövde (iki kat): 78 x 30, y 1.2..10.6
	_bc(b, T, Vector3(0, 5.9, cv), Vector3(78.0, 9.4, 30.0), 0.08, C_PLASTER)
	var depths := [7.0, 5.0, 3.0, 5.0]   # ön, batı, arka, doğu engawa derinliği (k: yüz sırası, -90° adımlarla)
	for k in 4:
		var hl := 39.0 if k % 2 == 0 else 15.0
		var dp := 15.0 if k % 2 == 0 else 39.0
		var Fc := T * Transform3D(Basis(), Vector3(0, 0, cv)) * Transform3D(Basis(Vector3.UP, -PI * 0.5 * k), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, dp))
		var skips := []
		if k == 0:
			skips = [[0.0, 4.8]]
		elif k == 2:
			skips = [[6.0, 3.0], [-18.0, 3.0]]   # arka kapılar u -6 / 18 (arka yüzde yerel x = -u)
		_facade(b, Fc, hl * 2.0, 1.2, 6.2, 3.0, "shoji", skips)
		_facade(b, Fc, hl * 2.0, 6.9, 10.5, 2.6, "glass")
		# üst kat pencere önü tırabzan (ref)
		_bx(b, Fc, Vector3(0, 7.85, 0.2), Vector3(hl * 2.0 + 0.2, 0.1, 0.1), 0.0, C_WOOD_D)
		_bx(b, Fc, Vector3(0, 7.35, 0.2), Vector3(hl * 2.0 + 0.2, 0.08, 0.08), 0.0, C_WOOD_D)
		# katlar arası sundurma (köşeler gönye)
		var d: float = depths[k]
		var dl: float = depths[(k + 1) % 4]   # yerel -x komşusu (k+1), +x komşusu (k+3)
		var dr: float = depths[(k + 3) % 4]
		_pent(b, Fc, hl, d + 0.6, dl + 0.6, dr + 0.6, 6.6, 5.6)
		# engawa direkleri: sundurma alt yüzüne kadar
		var ypost := 6.6 - 1.0 * (d - 0.25) / (d + 0.6) - 0.2
		var np := int(round(hl * 2.0 / 9.0))
		var xs := []
		for i in np + 1:
			xs.append(-hl + i * hl * 2.0 / np)
		if k % 2 == 0:   # köşe direkleri ön / arka yüzün uçlarında
			xs.append(-hl - dl + 0.25)
			xs.append(hl + dr - 0.25)
		for px in xs:
			if absf(float(px)) < 3.0 and k == 0:
				continue   # giriş önü boş
			_bc(b, Fc, Vector3(float(px), 1.2 + (ypost - 1.2) * 0.5, d - 0.25), Vector3(0.34, ypost - 1.2, 0.34), 0.04, C_WOOD)
	_door(b, T * Transform3D(Basis(), Vector3(0, 0, 0)), 0.0, 4.8, 1.2, 4.4)
	var Fb := T * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -30.0))
	for u in [-6.0, 18.0]:
		_door(b, Fb, -u, 3.0, 1.2, 4.0)
	# giriş basamakları (eski: 8 x 0.6 x 2 taş, n-8.5)
	_bc(b, T, Vector3(0, 0.4, 7.5), Vector3(7.0, 0.8, 1.0), 0.06, C_STONE.lightened(0.05))
	_bc(b, T, Vector3(0, 0.2, 8.6), Vector3(8.0, 0.4, 1.4), 0.06, C_STONE)
	for u in [-6.0, 18.0]:   # arka engawadan bahçeye taş (kutsunugi-ishi)
		_bc(b, T, Vector3(u, 0.3, -34.0), Vector3(2.6, 0.6, 1.4), 0.06, C_STONE)
	# ana çatı
	_roof(b, T * Transform3D(Basis(), Vector3(0, 10.6, cv)), 41.0, 17.0, 17.0, 6.6, 39.0, 15.0)


# ---------------------------------------------------------------- yan ev (doğu, misafir kolu)

static func _annex(b: Builder, T: Transform3D) -> void:
	var A := T * Transform3D(Basis(), Vector3(48.0, 0, 22.0))
	_bc(b, A, Vector3(0, 0.25, 0.9), Vector3(30.0, 0.5, 23.8), 0.06, C_STONE)
	_bc(b, A, Vector3(0, 0.65, 0.9), Vector3(29.6, 0.3, 23.4), 0.04, C_FLOOR)
	_bc(b, A, Vector3(0, 3.2, 0), Vector3(28.0, 4.8, 20.0), 0.08, C_PLASTER)
	for k in 4:
		var hl := 14.0 if k % 2 == 0 else 10.0
		var dp := 10.0 if k % 2 == 0 else 14.0
		var Fc := A * Transform3D(Basis(Vector3.UP, -PI * 0.5 * k), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, dp))
		_facade(b, Fc, hl * 2.0, 0.8, 5.5, 2.8, "shoji", [[0.0, 2.8]] if k == 0 else [])
	_door(b, A * Transform3D(Basis(), Vector3(0, 0, 10.0)), 0.0, 2.8, 0.8, 3.6)
	for i in 6:   # ön engawa direkleri
		_bc(b, A, Vector3(-13.6 + i * 27.2 / 5.0, 0.8 + 2.4, 11.4), Vector3(0.3, 4.8, 0.3), 0.04, C_WOOD)
	_bc(b, A, Vector3(0, 0.2, 12.6), Vector3(4.0, 0.4, 1.0), 0.05, C_STONE)
	_roof(b, A * Transform3D(Basis(), Vector3(0, 5.6, 0.6)), 15.6, 11.6, 11.6, 4.6, 14.0, 10.0)


# ---------------------------------------------------------------- batı dōjō kanadı (avluyu saran iki katlı yapı)

static func _hall(b: Builder, T: Transform3D) -> void:
	var H := T * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-65.0, 0, 26.0))   # yerel x = -v (kuzey), z = +u (avluya / doğu)
	_bc(b, H, Vector3(0, 0.3, 0.6), Vector3(38.4, 0.6, 16.4), 0.06, C_STONE)
	_bc(b, H, Vector3(0, 0.8, 0.6), Vector3(38.0, 0.4, 16.0), 0.04, C_FLOOR)
	_bc(b, H, Vector3(0, 5.0, 0), Vector3(36.0, 8.0, 14.0), 0.08, C_PLASTER)
	var depths := [2.6, 1.2, 1.2, 1.2]   # doğu (avlu), güney, batı, kuzey
	for k in 4:
		var hl := 18.0 if k % 2 == 0 else 7.0
		var dp := 7.0 if k % 2 == 0 else 18.0
		var Fc := H * Transform3D(Basis(Vector3.UP, -PI * 0.5 * k), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, dp))
		_facade(b, Fc, hl * 2.0, 1.0, 5.2, 3.0, "shoji" if k == 0 else "glass", [[0.0, 3.0]] if k == 0 else [])
		_facade(b, Fc, hl * 2.0, 5.8, 8.9, 2.6, "glass")
		_pent(b, Fc, hl, depths[k] + 0.4, depths[(k + 1) % 4] + 0.4, depths[(k + 3) % 4] + 0.4, 5.6, 4.9)
	_door(b, H * Transform3D(Basis(), Vector3(0, 0, 7.0)), 0.0, 3.0, 1.0, 3.8)
	for i in 6:
		_bc(b, H, Vector3(-17.6 + i * 35.2 / 5.0, 1.0 + 1.9, 9.2), Vector3(0.3, 3.8, 0.3), 0.04, C_WOOD)
	_bc(b, H, Vector3(0, 0.2, 9.7), Vector3(3.6, 0.4, 1.0), 0.05, C_STONE)
	_roof(b, H * Transform3D(Basis(), Vector3(0, 9.0, 0)), 19.4, 8.4, 8.4, 3.8, 18.0, 7.0)


# ---------------------------------------------------------------- dōjō avlusu (kum zemin + büyük ağaç + vuruş kütükleri)

static func _court(b: Builder, T: Transform3D) -> void:
	_bx(b, T, Vector3(-28.5, 0.03, 30.0), Vector3(53.0, 0.06, 42.0), 0.0, C_SAND)
	for s in [-1.0, 1.0]:   # açık gri taş kenar (ref: avlu kenarında taş şerit)
		_bx(b, T, Vector3(-28.5, 0.05, 30.0 + s * 21.2), Vector3(53.8, 0.1, 0.5), 0.0, C_STONE.lightened(0.1))
	_bx(b, T, Vector3(-1.8, 0.05, 30.0), Vector3(0.5, 0.1, 42.0), 0.0, C_STONE.lightened(0.1))
	# büyük ağaç (ref: avlunun ortasında tek, yumurta biçimli koyu yeşil taç)
	var tc := Vector3(-50.0, 0, 16.0)
	_tube(b, T, [tc, tc + Vector3(0.3, 2.5, 0.2), tc + Vector3(-0.2, 5.0, 0.1), tc + Vector3(0.1, 7.0, 0)], 0.75, C_WOOD.darkened(0.1))
	for k in 4:   # kök yayılımı
		var a := TAU * k / 4.0 + 0.4
		_tube(b, T, [tc + Vector3(cos(a) * 0.3, 0.6, sin(a) * 0.3), tc + Vector3(cos(a) * 1.6, 0.05, sin(a) * 1.6)], 0.32, C_WOOD.darkened(0.15))
	b._collide_cyl(T * (tc + Vector3(0, 3.5, 0)), 0.8, 7.0)
	# ref: tek parça yumurta biçimli sık taç (alt geniş, tepe dar), yüzeyde yumru öbekler
	var blobs := [[Vector3(0, 11.0, 0), Vector3(9.6, 11.0, 9.2)], [Vector3(2.6, 8.6, 1.4), Vector3(5.6, 5.0, 5.4)], [Vector3(-2.8, 9.0, -1.0), Vector3(5.4, 5.4, 5.2)],
		[Vector3(0.6, 9.2, -3.0), Vector3(5.6, 5.0, 4.8)], [Vector3(-1.0, 8.4, 3.0), Vector3(5.0, 4.6, 5.0)], [Vector3(1.8, 13.6, 1.2), Vector3(5.0, 5.2, 4.8)],
		[Vector3(-1.6, 14.0, -1.2), Vector3(4.8, 5.0, 4.6)], [Vector3(0.2, 16.4, 0.2), Vector3(3.6, 3.4, 3.4)]]
	for i in blobs.size():
		_ell(b, T, tc + blobs[i][0], blobs[i][1], C_LEAF.darkened(0.06 * float(i % 3)).lightened(0.05 * float(i % 2)), 10)
	# vuruş kütükleri (eski yerleri; hposts önleri boş)
	for k in 4:
		var pc := Vector3(-46.0 + k * 4.0, 0, 45.5)
		_pr(b, T, "cyl", pc + Vector3(0, 1.2, 0), Vector3(1.2, 2.4, 1.2), C_WOOD.lightened(0.2), Vector3.ZERO, 12)
		_pr(b, T, "cyl", pc + Vector3(0, 1.75, 0), Vector3(1.32, 0.5, 1.32), Color(0.86, 0.8, 0.62), Vector3.ZERO, 12)
		_pr(b, T, "cyl", pc + Vector3(0, 2.42, 0), Vector3(1.0, 0.06, 1.0), C_WOOD.lightened(0.3), Vector3.ZERO, 12)
		b._collide_cyl(T * (pc + Vector3(0, 1.2, 0)), 0.6, 2.4)


# ---------------------------------------------------------------- bahçe (taş yol, fenerler, gölet)

static func _garden(b: Builder, T: Transform3D, x: float, n: float, dn: float) -> void:
	_bx(b, T, Vector3(0, 0.02, 31.8), Vector3(4.4, 0.04, 44.4), 0.0, Color(0.72, 0.71, 0.68))   # çakıl şerit
	for k in 20:   # basamak taşları
		var c := Color(0.64, 0.63, 0.6).darkened(0.05 * float(k % 3))
		_bx(b, T, Vector3(0.1 * float(k % 3 - 1), 0.07, 11.0 + k * 2.15), Vector3(3.4, 0.1, 1.7), 0.0, c)
	for k in 4:
		for s in [-1.0, 1.0]:
			_toro(b, T, Vector3(s * 4.0, 0, 14.0 + k * 10.0), 2.0)
	# gölet + kayalar (eski: KageHall su diski, çap 16)
	KageHall._water_disc(b, Vector3(x - dn * 22.0, 0.12, n + dn * 40.0), 16.0)
	for k in 7:
		var a := deg_to_rad(k * 51.0)
		var rc := Vector3(22.0 + cos(a) * 8.6, 0.5, 40.0 + sin(a) * 8.6)
		_ell(b, T, rc, Vector3(2.2 + (k % 3) * 0.7, 1.4 + (k % 2) * 0.5, 2.0), Color(0.5, 0.5, 0.48).darkened(0.04 * float(k % 2)), 8)
	# budanmış çalılar (karikomi): gölet arkası ve doğu sur boyunca
	var bushes := [Vector3(34.0, 0.8, 46.0), Vector3(36.5, 0.7, 42.0), Vector3(12.0, 0.7, 50.0), Vector3(66.0, 0.9, 48.0),
		Vector3(68.0, 0.8, 40.0), Vector3(10.0, 0.7, 30.0), Vector3(-6.0, 0.7, 50.0), Vector3(66.0, 0.8, 4.0)]
	for i in bushes.size():
		_ell(b, T, bushes[i], Vector3(3.0 + 0.4 * float(i % 3), 1.7, 2.6), C_LEAF.lightened(0.04 * float(i % 3)), 8)

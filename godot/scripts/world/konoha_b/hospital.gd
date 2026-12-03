extends RefCounted
## KONOHA HASTANESİ — elle 3B model (2026-12-03). Kaynak: refs/konoha/Konoha_Hospital.png (ana: Part I hastanesi) +
## _tmp/bld/hospital/ref/ (yeniden yapılan / yeni çağ hastanesi: pilastr ızgarası, cephe boruları, çatı tankları, cephe dibi saksılar).
## Açık leylak-beyaz üç katlı gövde, pilastrlarla bölmelere ayrılmış cephe, her bölmede nane yeşili çerçeveli pencere, orta katta
## kemerli pencere, üst iki katın altında turuncu balkon bantları, mavi kenetli sac kırma çatı, saçak altında sarkan mor kablolar,
## girişte iki ayak + üstte cam bant + yeşil tabela + kırmızı 医 diski + mavi saçak; çatıda turuncu külahlı kule (sarmal halat + top),
## soluk mavi kubbe, turuncu şapkalı iki silindir kule, su tankları; doğuda alçak mor kanat.
##
## Eksen: bina yereli (u, y, v): u = cepheye bakınca sağ (dn = -1 iken doğu), v = cepheden DIŞARI (dn = -1 iken güney), y yukarı.
## Yerel köy koordinatı: lx = x - dn * u, ln = n + dn * v.
##
## BAĞLANTI NOKTALARI (u, y, v; build(b, hx, hn, -1) için ln = hn - v):
##   ana gövde          : u -38..38, v -21..21, y 0..24 (eski 76x24x42 ile aynı), çatı saçağı y 24 (v ±23.4), çatı tepesi y 28
##   ön cephe yüzü      : v = 21 (= eski fn = hn - 21)
##   giriş bloğu        : u -10.3..10.3, v 21..27.4, y 0..22.2 ; kapı (cam çift kanat) merkezi (0, 2.6, 26.4) — eski _door hpn-27.5
##   giriş sahanlığı    : v 27..31 üst y 0.5, basamaklar v 31..33, düşük taş v 33..35 (eski basamak kutusu ile aynı yer)
##   kapı önü noktası   : (0, 0, 33) = eski hospital_door (hpn - 33) / site "door" (hfn - 12.5 = v 33.5)
##   mavi saçak         : u ±10.4, v 26.4..33, y 9.0 -> 8.0 ; iki ön direk u ±9.6, v 32.6
##   ön saksılar        : u ±(13..37), v 21.6..23.2 (cephe dibi, 0.8 yüksek, katı)
##   arka servis kapısı : (-3.1, 1.8, -21) dışa -v ; basamak v -21..-22.4
##   doğu kanat         : u 38..61, v -19..11, y 0..20 (eski hx+50, hn+4 kanadı), çatı tepesi y 22.4
##   çatı üstü          : külah kule (-31, v -4), kubbe (-10, v -4), kuleler (14, v -5) ve (29, v -6), tanklar
## Kapı etkileşimi / iç mekân / avlu süsleri bu dosyada YOK (SpecialBuildings.hospital + build_konoha'da kalır).

const W := 38.0
const D := 21.0
const H := 24.0

const C_WALL := Color(0.94, 0.85, 0.93)
const C_PIL := Color(0.98, 0.94, 0.97)
const C_FRAME := Color(0.42, 0.71, 0.6)
const C_ORANGE := Color(0.96, 0.64, 0.2)
const C_BLUE := Color(0.27, 0.57, 0.7)
const C_LILAC := Color(0.76, 0.69, 0.88)
const C_PIPE := Color(0.47, 0.4, 0.64)
const C_PLINTH := Color(0.68, 0.68, 0.75)
const C_TANK := Color(0.88, 0.91, 0.95)


static func build(b: Builder, x: float, n: float, dn: float) -> void:
	var T := Transform3D(Basis(Vector3.UP, 0.0 if dn < 0.0 else PI), b.w(Vector3(x, 0, n)))
	var kyaw := 0.0 if dn < 0.0 else 180.0
	# ---- ana gövde
	_bx(b, T, Vector3(0, H * 0.5, 0), Vector3(W * 2.0, H, D * 2.0), 0.12, C_WALL)
	_cl(b, T, Vector3(0, H * 0.5, 0), Vector3(W * 2.0, H, D * 2.0))
	var fl3 := [4.2, 11.6, 19.0]
	var bands3 := [9.4, 16.8]
	var wsz := Vector2(2.6, 3.0)
	# ön cephe: giriş iki yanında 4'er bölme
	var Ff := T * Transform3D(Basis(), Vector3(0, 0, D))
	_facade(b, Ff, W * 2.0, H, [-37.4, -31.2, -25.0, -18.8, -12.6, 12.6, 18.8, 25.0, 31.2, 37.4],
		[-34.3, -28.1, -21.9, -15.7, 15.7, 21.9, 28.1, 34.3], 6.2, fl3, wsz, bands3, 1, {"long": true, "vents": true})
	# arka cephe: 12 bölme, ortada servis kapısı
	var Fb := T * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -D))
	var bp := []
	var bb := []
	for i in 13:
		bp.append(-37.4 + i * 74.8 / 12.0)
	for i in 12:
		bb.append(-37.4 + (i + 0.5) * 74.8 / 12.0)
	_facade(b, Fb, W * 2.0, H, bp, bb, 74.8 / 12.0, fl3, wsz, bands3, 1, {"long": true, "vents": true, "door": bb[5]})
	# yanlar: batı 5 bölme; doğu yalnız kanadın önünde kalan bölme
	var Fl := T * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-W, 0, 0))
	_facade(b, Fl, D * 2.0, H, [-20.4, -12.24, -4.08, 4.08, 12.24, 20.4], [-16.32, -8.16, 0.0, 8.16, 16.32], 8.16, fl3, wsz, bands3, 1, {})
	var Fr := T * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(W, 0, 0))
	_facade(b, Fr, D * 2.0, H, [-20.4, -12.24, 20.4], [-16.32], 8.16, fl3, wsz, bands3, 1, {"plinth": false})
	# cephe dibi saksılar + budanmış çalılar (ref: cephe boyunca yeşil çit)
	for s in [-1.0, 1.0]:
		var pc := Vector3(s * 25.2, 0.4, D + 1.4)
		_bx(b, T, pc, Vector3(24.4, 0.8, 1.6), 0.08, C_PLINTH)
		_bx(b, T, pc + Vector3(0, 0.41, 0), Vector3(24.0, 0.04, 1.2), 0.0, Color(0.33, 0.24, 0.17))
		_bx(b, T, pc + Vector3(0, 0.9, 0), Vector3(24.0, 1.0, 1.4), 0.35, Color(0.29, 0.56, 0.28))   # sürekli budanmış çit gövdesi
		_cl(b, T, pc, Vector3(24.4, 0.8, 1.6), Vector3.ZERO, 0.08)   # saksı
		_cl(b, T, pc + Vector3(0, 0.9, 0), Vector3(24.0, 1.0, 1.4), Vector3.ZERO, 0.35)   # budanmış çit (görünenle birebir)
		for k in 12:
			var bu: float = s * (14.4 + k * 1.95)
			_pr(b, T, "sphere", Vector3(bu, 1.35 + 0.12 * float(k % 3), D + 1.4), Vector3(2.3, 1.5 + 0.2 * float(k % 2), 1.5), Color(0.3, 0.6, 0.3).darkened(0.05 * float(k % 3)), Vector3.ZERO, 8)
	# ---- giriş bloğu
	_entrance(b, T, Ff, kyaw, x, n, dn)
	# ---- ana çatı (kırma, kenetli sac) + çatı üstü
	var Froof := T * Transform3D(Basis(), Vector3(0, H, 0))
	_hip(b, Froof, W + 2.4, D + 2.4, 8.0, 4.0, W, D, 1.6)
	_roof_top(b, T)
	# ---- doğu kanat
	var Tw := T * Transform3D(Basis(), Vector3(49.5, 0, -4.0))
	var wh := 20.0
	_bx(b, Tw, Vector3(0, wh * 0.5, 0), Vector3(23.0, wh, 30.0), 0.1, C_LILAC)
	_cl(b, Tw, Vector3(0, wh * 0.5, 0), Vector3(23.0, wh, 30.0))
	var wf := [6.4, 14.4]
	var wb := [11.6]
	var wopt := {"wall": C_LILAC, "pil": C_LILAC.lightened(0.12), "long": true}
	_facade(b, Tw * Transform3D(Basis(), Vector3(0, 0, 15.0)), 23.0, wh, [-10.9, -3.63, 3.63, 10.9], [-7.27, 0.0, 7.27], 7.27, wf, Vector2(2.4, 2.8), wb, -1, wopt)
	_facade(b, Tw * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -15.0)), 23.0, wh, [-10.9, -3.63, 3.63, 10.9], [-7.27, 0.0, 7.27], 7.27, wf, Vector2(2.4, 2.8), wb, -1, wopt)
	var wo2 := wopt.duplicate()
	wo2.erase("long")
	_facade(b, Tw * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(11.5, 0, 0)), 30.0, wh, [-14.4, -7.2, 0.0, 7.2, 14.4], [-10.8, -3.6, 3.6, 10.8], 7.2, wf, Vector2(2.4, 2.8), wb, -1, wo2)
	_hip(b, Tw * Transform3D(Basis(), Vector3(0, wh, 0)), 11.5 + 1.8, 15.0 + 1.8, 5.0, 2.4, 11.5, 15.0, 1.6)
	for t in 2:
		_tank(b, Tw, Vector3(-4.0 + t * 8.0, wh + 2.4, -3.0), 2.6, 3.4)
	# kanat cephesinden inen mor boru
	_tube(b, Tw, [Vector3(11.0, 19.4, 15.5), Vector3(11.6, 19.0, 15.7), Vector3(11.6, 10.0, 15.7), Vector3(11.6, 0.6, 15.7)], 0.2, C_PIPE, Vector3(0, 0, 1))
	b._collide_cyl(Tw * Vector3(11.6, 9.8, 15.7), 0.19, 18.4)   # kanat köşesindeki inen boru (içinden geçiliyordu)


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
	if mn < 0.25:   # ince levha / çubuk / pencere kasası: ~120 pencere x 6 parça bütçeyi 128 bine çıkarıyordu (BRIEF: bütçe aşımında küçük süs düz)
		r = 0.0
	b._mb(p, mx).add_soft(p, s, r, col, F.basis * rb, seg)


static func _pr(b: Builder, F: Transform3D, kind: String, c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO, seg := 8) -> void:
	var p := F * c
	b._mb(p, maxf(s.x, maxf(s.y, s.z))).add(kind, p, s, col, rot + Vector3(0, _yaw(F), 0), seg)


static func _cl(b: Builder, F: Transform3D, c: Vector3, s: Vector3, rot := Vector3.ZERO, bev := 0.0) -> void:
	# görünen kutu _bx -> add_soft ile yuvarlak kenarlı: çarpışma aynı yarıçap / dilimle üretilen köşe noktalarının dışbükey
	# kabuğu (görünenle birebir; keskin kutu köşesi yalayan ışında / omuzda görünmez köşe kalıyordu). İnce parça: düz kutu.
	var mn := minf(s.x, minf(s.y, s.z))
	if rot != Vector3.ZERO or mn < 0.25:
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


static func _hull(b: Builder, F: Transform3D, c: Vector3, pts: Array, r: float) -> void:
	var wc := F * c
	var pp := PackedVector3Array()
	for p in pts:
		pp.append(F.basis * (p as Vector3))
	b._collide_convex(wc, pp, r)


static func _rev(b: Builder, F: Transform3D, c: Vector3, prof: Array, cols, seg: int, sz: float) -> void:
	var p := F * c
	LazyFx.g("Furni").revolve(b._mb(p, sz), Transform3D(F.basis, p), prof, cols, seg)


static func _tube(b: Builder, F: Transform3D, pts: Array, r: float, col: Color, up := Vector3.UP, seg := 6) -> void:
	var wp := []
	var rr := []
	for p in pts:
		wp.append(F * (p as Vector3))
		rr.append(r)
	var span := (wp[0] as Vector3).distance_to(wp[wp.size() - 1])
	LazyFx.g("Loft").tube(b._mb(wp[0], span), wp, rr, col, seg, 3, true, true, Callable(), F.basis * up)


## Dört köşe (dünya), istenen yön tarafına bakan tek yüzlü dörtgen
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


## İki nokta arası kiriş (pahsız kutu)
static func _beam(b: Builder, p0: Vector3, p1: Vector3, t: float, col: Color) -> void:
	var d := p1 - p0
	var up := Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT
	var mid := (p0 + p1) * 0.5
	b._mb(mid, d.length()).add_soft(mid, Vector3(t, t, d.length()), t * 0.2, col, Basis.looking_at(d, up), 1)


## Pencere: yüz yerel (x boyunca, y yukarı, z dışarı; duvar yüzü z = 0)
static func _window(b: Builder, F: Transform3D, x: float, y: float, w: float, h: float, arched: bool) -> void:
	var fr := C_FRAME
	var gl := MB.WIN_KEY
	_bx(b, F, Vector3(x, y, 0.03), Vector3(w - 0.2, h - 0.2, 0.06), 0.0, gl)
	for s in [-1.0, 1.0]:
		_bx(b, F, Vector3(x + s * (w * 0.5 - 0.11), y, 0.12), Vector3(0.22, h, 0.24), 0.0, fr)
	_bx(b, F, Vector3(x, y - h * 0.5 + 0.11, 0.12), Vector3(w, 0.22, 0.24), 0.0, fr)
	_bx(b, F, Vector3(x, y, 0.09), Vector3(0.12, h - 0.3, 0.16), 0.0, fr)
	_bx(b, F, Vector3(x, y + h * 0.2, 0.09), Vector3(w - 0.3, 0.12, 0.16), 0.0, fr)
	_bx(b, F, Vector3(x, y - h * 0.5 - 0.1, 0.22), Vector3(w + 0.5, 0.2, 0.44), 0.05, C_PIL.darkened(0.04))
	if not arched:
		_bx(b, F, Vector3(x, y + h * 0.5 - 0.11, 0.12), Vector3(w, 0.22, 0.24), 0.0, fr)
		_bx(b, F, Vector3(x, y + h * 0.5 + 0.16, 0.14), Vector3(w + 0.4, 0.3, 0.28), 0.05, C_PIL)
		return
	# kemer: halka çerçeve + turuncu cam kavsara (ref: orta kat pencerelerinin kemerli tepesi)
	var R := w * 0.5
	var ri := R - 0.22
	var Bs := F.basis * Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))
	var ring := PackedVector2Array()
	var disc := PackedVector2Array()
	for k in 11:
		var a := PI * k / 10.0
		ring.append(Vector2(R * sin(a), -R * cos(a)))
		disc.append(Vector2((ri + 0.02) * sin(a), -(ri + 0.02) * cos(a)))
	for k in 11:
		var a := PI * (10 - k) / 10.0
		ring.append(Vector2(ri * sin(a), -ri * cos(a)))
	var o1 := F * Vector3(x, y + h * 0.5, 0.12)
	b._mb(o1, w).add_slab(ring, 0.24, fr, Transform3D(Bs, o1))
	var o2 := F * Vector3(x, y + h * 0.5, 0.03)
	b._mb(o2, w).add_slab(disc, 0.06, C_ORANGE.lightened(0.1), Transform3D(Bs, o2))
	_bx(b, F, Vector3(x, y + h * 0.5 - 0.06, 0.1), Vector3(w - 0.3, 0.12, 0.18), 0.0, fr)


## Cephe: pilastrlar, bölme pencereleri, turuncu bantlar, saçak altı korniş, kaide, kablolar. F yüz yereli (duvar z = 0).
static func _facade(b: Builder, F: Transform3D, L: float, h: float, pil: Array, bays: Array, bw: float, floors: Array, wsz: Vector2,
		bands: Array, arch_fl: int, opt: Dictionary) -> void:
	var pcol: Color = opt.get("pil", C_PIL)
	var ext := 1.0 if opt.get("long", false) else 0.0   # köşe karesini uzun cephe örter (z-fight yok)
	# korniş (iki kademe) + kaide
	_bx(b, F, Vector3(0, h - 0.6, 0.45), Vector3(L + ext * 2.0, 0.7, 0.9), 0.1, pcol)
	_bx(b, F, Vector3(0, h - 1.15, 0.25), Vector3(L + ext * 1.0, 0.4, 0.5), 0.06, pcol.darkened(0.05))
	_cl(b, F, Vector3(0, h - 0.6, 0.45), Vector3(L + ext * 2.0, 0.7, 0.9))
	if opt.get("plinth", true):
		_bx(b, F, Vector3(0, 0.4, 0.22), Vector3(L + ext * 0.9, 0.8, 0.44), 0.06, C_PLINTH)
		_cl(b, F, Vector3(0, 0.4, 0.22), Vector3(L + ext * 0.9, 0.8, 0.44))
	# pilastrlar: gövde + başlık + taban
	for px in pil:
		_bx(b, F, Vector3(px, (h - 1.4 + 0.8) * 0.5, 0.3), Vector3(1.2, h - 2.2, 0.6), 0.08, pcol)
		_bx(b, F, Vector3(px, h - 1.55, 0.36), Vector3(1.5, 0.5, 0.72), 0.06, pcol.darkened(0.03))
		_bx(b, F, Vector3(px, 1.2, 0.36), Vector3(1.45, 0.8, 0.72), 0.06, pcol.darkened(0.06))
		_cl(b, F, Vector3(px, h * 0.5, 0.33), Vector3(1.4, h - 1.0, 0.66))
	# bölmeler
	var door = opt.get("door", null)
	var bi := 0
	for bx in bays:
		for fi in floors.size():
			if door != null and absf(float(door) - bx) < 0.1 and fi == 0:
				_service_door(b, F, bx, wsz)
				continue
			_window(b, F, bx, floors[fi], wsz.x, wsz.y, fi == arch_fl)
		for by in bands:   # turuncu balkon bandı: gövde + üst dudak + alt gölge çıtası
			_bx(b, F, Vector3(bx, by, 0.28), Vector3(bw - 1.2, 0.9, 0.56), 0.06, C_ORANGE)
			_bx(b, F, Vector3(bx, by + 0.5, 0.33), Vector3(bw - 1.2, 0.12, 0.66), 0.0, C_ORANGE.darkened(0.12))
			_bx(b, F, Vector3(bx, by - 0.5, 0.2), Vector3(bw - 1.2, 0.1, 0.4), 0.0, C_ORANGE.darkened(0.3))
		if opt.get("vents", false) and bi % 2 == 0:   # ref: üst kat pencerelerinin üstünde iki havalandırma deliği
			for s in [-1.0, 1.0]:
				_pr(b, F, "cyl", Vector3(bx + s * 0.6, float(floors[floors.size() - 1]) + wsz.y * 0.5 + 1.0, 0.02), Vector3(0.42, 0.1, 0.42), Color(0.25, 0.22, 0.3), Vector3(90, 0, 0), 8)
		bi += 1
	# bant çarpışması: ardışık bölme grupları boyunca tek kutu (pilastr derinliğiyle aynı)
	if not bands.is_empty() and not bays.is_empty():
		var g0: float = bays[0]
		var prev: float = bays[0]
		for i in range(1, bays.size() + 1):
			var cur: float = bays[i] if i < bays.size() else 1e9
			if cur - prev > bw * 1.5:
				for by in bands:
					_cl(b, F, Vector3((g0 + prev) * 0.5, by + 0.05, 0.33), Vector3(prev - g0 + bw, 1.0, 0.66))
				g0 = cur
			prev = cur
	# saçak altında sarkan mor kablolar (ref: kornişten pilastrdan pilastra sarkar)
	if opt.get("long", false) and pil.size() > 3:
		for i in range(0, pil.size() - 1, 2):
			var a: float = pil[i]
			var c2: float = pil[mini(i + 2, pil.size() - 1)]
			if c2 - a > bw * 2.6:
				c2 = pil[i + 1]
			if c2 - a < 1.0 or c2 - a > bw * 2.6:
				continue
			var sag := 0.6 + 0.15 * float(i % 3)
			_tube(b, F, [Vector3(a, h - 1.9, 0.78), Vector3(lerpf(a, c2, 0.3), h - 1.9 - sag * 0.8, 0.8), Vector3(lerpf(a, c2, 0.55), h - 1.9 - sag, 0.82),
				Vector3(c2, h - 1.9, 0.78)], 0.13, C_PIPE, Vector3(0, 0, 1))
		# bir pilastrın yanından inen yağmur / kablo borusu (kelepçeli)
		var px: float = pil[1] + 0.95
		_tube(b, F, [Vector3(px, h - 1.0, 1.0), Vector3(px, h - 1.6, 0.4), Vector3(px, h - 3.0, 0.3), Vector3(px, 0.9, 0.3), Vector3(px + 0.3, 0.3, 0.5)], 0.18, C_PIPE, Vector3(0, 0, 1))
		for k in 5:
			_bx(b, F, Vector3(px, 3.0 + k * 4.2, 0.17), Vector3(0.5, 0.12, 0.34), 0.0, C_PIPE.darkened(0.25))


static func _service_door(b: Builder, F: Transform3D, x: float, wsz: Vector2) -> void:
	_bx(b, F, Vector3(x, 1.95, 0.12), Vector3(3.4, 3.9, 0.24), 0.05, C_FRAME)
	_bx(b, F, Vector3(x, 1.85, 0.2), Vector3(2.8, 3.5, 0.12), 0.0, MB.WIN_KEY)
	_bx(b, F, Vector3(x, 1.85, 0.28), Vector3(0.1, 3.5, 0.08), 0.0, C_FRAME.darkened(0.2))
	_bx(b, F, Vector3(x, 4.5, 0.95), Vector3(4.6, 0.25, 1.9), 0.06, C_BLUE, Basis(Vector3.RIGHT, deg_to_rad(10.0)))
	for s in [-1.0, 1.0]:
		_bx(b, F, Vector3(x + s * 2.0, 4.1, 0.45), Vector3(0.14, 0.9, 0.9), 0.0, C_BLUE.darkened(0.3), Basis(Vector3.RIGHT, deg_to_rad(-40.0)))
	_bx(b, F, Vector3(x, 0.15, 0.75), Vector3(4.2, 0.3, 1.5), 0.05, C_PLINTH)
	_cl(b, F, Vector3(x, 0.15, 0.75), Vector3(4.2, 0.3, 1.5))


## Kırma çatı: F = çatı tabanı merkezi (saçak y = 0). ex, ez saçak yarı boyları, ins yatay içeri çekilme, rise yükseklik,
## wx, wz duvar yarı boyları (saçak altı), step sac dikişi aralığı
static func _hip(b: Builder, F: Transform3D, ex: float, ez: float, ins: float, rise: float, wx: float, wz: float, step: float) -> void:
	var tile := C_BLUE
	var rib := C_BLUE.darkened(0.18)
	var fascia := C_BLUE.darkened(0.32)
	var soffit := Color(0.82, 0.8, 0.88)
	var big := b._mb(F.origin, 1000.0)
	var th := atan2(rise, ins)
	for k in 4:
		var G := F * Transform3D(Basis(Vector3.UP, PI * 0.5 * k), Vector3.ZERO)
		var al := ex if k % 2 == 0 else ez
		var dp := ez if k % 2 == 0 else ex
		var wa := wx if k % 2 == 0 else wz
		var wd := wz if k % 2 == 0 else wx
		var out_up := G.basis * Vector3(0, ins, rise).normalized()
		_quad(big, [G * Vector3(-al, 0, dp), G * Vector3(al, 0, dp), G * Vector3(al - ins, rise, dp - ins), G * Vector3(-al + ins, rise, dp - ins)], tile, out_up)
		_quad(big, [G * Vector3(-al, -0.5, dp), G * Vector3(al, -0.5, dp), G * Vector3(wa, -0.5, wd), G * Vector3(-wa, -0.5, wd)], soffit, G.basis * Vector3.DOWN)
		_bx(b, G, Vector3(0, -0.24, dp + 0.12), Vector3(al * 2.0 + 0.24, 0.56, 0.24), 0.04, fascia)
		# kenetli sac dikişleri (eğim boyunca), kırma hattına kadar
		var cnt := int(floor(al * 2.0 / step))
		var ln := sqrt(ins * ins + rise * rise)
		for i in cnt:
			var u := -al + (i + 0.5) * al * 2.0 / cnt
			var tm := clampf((al - absf(u)) / ins, 0.0, 1.0)
			if tm * ln < 0.4:
				continue
			var c := Vector3(u, rise * tm * 0.5, dp - ins * tm * 0.5) + Vector3(0, ins, rise).normalized() * 0.06
			var p := G * c
			b._mb(p, ln * tm).add_bevel(p, Vector3(0.1, 0.1, ln * tm), 0.0, rib, G.basis * Basis(Vector3.RIGHT, th))
		# kırma mahyası + tepe kenar başlığı
		_beam(b, G * Vector3(al, 0.05, dp), G * Vector3(al - ins, rise + 0.05, dp - ins), 0.3, fascia)
		_bx(b, G, Vector3(0, rise + 0.08, dp - ins), Vector3((al - ins) * 2.0, 0.22, 0.4), 0.0, fascia)
	_quad(big, [F * Vector3(-ex + ins, rise, -ez + ins), F * Vector3(ex - ins, rise, -ez + ins), F * Vector3(ex - ins, rise, ez - ins), F * Vector3(-ex + ins, rise, ez - ins)],
		Color(0.62, 0.68, 0.74), F.basis * Vector3.UP)
	var pts := []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			pts.append(Vector3(sx * ex, -0.5, sz * ez))
			pts.append(Vector3(sx * ex, 0.0, sz * ez))
			pts.append(Vector3(sx * (ex - ins), rise, sz * (ez - ins)))
	_hull(b, F, Vector3.ZERO, pts, maxf(ex, ez))


static func _tank(b: Builder, F: Transform3D, c: Vector3, r: float, h: float) -> void:
	_pr(b, F, "cyl", c + Vector3(0, h * 0.5, 0), Vector3(r * 2.0, h, r * 2.0), C_TANK, Vector3.ZERO, 16)
	_rev(b, F, c + Vector3(0, h, 0), [Vector2(r, 0), Vector2(r * 0.8, r * 0.22), Vector2(r * 0.3, r * 0.3), Vector2(0, r * 0.31)], C_TANK.darkened(0.06), 16, r * 2.0)
	for k in 2:
		_pr(b, F, "cyl", c + Vector3(0, h * (0.28 + 0.44 * k), 0), Vector3(r * 2.0 + 0.16, 0.16, r * 2.0 + 0.16), C_TANK.darkened(0.2), Vector3.ZERO, 16)
	_bx(b, F, c + Vector3(r * 0.7, h + r * 0.3, 0), Vector3(0.3, 0.5, 0.3), 0.0, Color(0.5, 0.5, 0.55))
	b._collide_cyl(F * (c + Vector3(0, h * 0.5, 0)), r, h)
	b._collide_cyl(F * (c + Vector3(0, h + r * 0.16, 0)), r * 0.8, r * 0.32)   # kubbe kapak


static func _entrance(b: Builder, T: Transform3D, Ff: Transform3D, kyaw: float, x: float, n: float, dn: float) -> void:
	var pil := C_PIL
	# iki ayak (yukarı kadar), tepe kornişi
	for s in [-1.0, 1.0]:
		_bx(b, Ff, Vector3(s * 9.1, 10.75, 3.2), Vector3(2.4, 21.5, 6.4), 0.1, pil)
		_bx(b, Ff, Vector3(s * 9.1, 0.6, 3.25), Vector3(2.7, 1.2, 6.6), 0.06, C_PLINTH)
		_cl(b, Ff, Vector3(s * 9.1, 0.6, 3.25), Vector3(2.7, 1.2, 6.6), Vector3.ZERO, 0.06)   # ayak kaidesi (sahanlık yanında geçiliyordu)
		_cl(b, Ff, Vector3(s * 9.1, 10.75, 3.2), Vector3(2.4, 21.5, 6.4))
		for k in 4:   # ayak yüzünde gömme panel çıtaları
			_bx(b, Ff, Vector3(s * 9.1, 3.0 + k * 4.6, 6.42), Vector3(1.6, 0.14, 0.08), 0.0, pil.darkened(0.08))
	_bx(b, Ff, Vector3(0, 21.6, 3.3), Vector3(20.8, 1.2, 6.8), 0.1, pil)
	_bx(b, Ff, Vector3(0, 21.0, 3.2), Vector3(20.4, 0.3, 6.5), 0.0, pil.darkened(0.06))
	_cl(b, Ff, Vector3(0, 21.6, 3.3), Vector3(20.8, 1.2, 6.8))
	# alt kat dolgusu + tabela arkası
	_bx(b, Ff, Vector3(0, 6.8, 2.7), Vector3(15.8, 13.6, 5.4), 0.0, C_WALL.darkened(0.03))
	_cl(b, Ff, Vector3(0, 6.8, 2.7), Vector3(15.8, 13.6, 5.4))
	# üst cam bant (girintili) + kayıt ızgarası + döşeme sahanlığı
	_bx(b, Ff, Vector3(0, 17.4, 2.0), Vector3(15.8, 7.0, 4.0), 0.0, C_WALL.darkened(0.03))
	_cl(b, Ff, Vector3(0, 17.4, 2.0), Vector3(15.8, 7.0, 4.0))
	_bx(b, Ff, Vector3(0, 17.4, 4.04), Vector3(15.6, 6.8, 0.08), 0.0, MB.WIN_KEY)
	for k in 9:
		_bx(b, Ff, Vector3(-7.6 + k * 1.9, 17.4, 4.12), Vector3(0.16, 6.8, 0.16), 0.0, C_FRAME)
	for k in 3:
		_bx(b, Ff, Vector3(0, 14.2 + k * 3.2, 4.12), Vector3(15.6, 0.16, 0.16), 0.0, C_FRAME)
	_bx(b, Ff, Vector3(0, 13.75, 4.7), Vector3(15.8, 0.3, 1.4), 0.05, pil.darkened(0.04))
	# yeşil tabela: sarı çerçeve, basamaklı uçlar, ortada kırmızı 医 diski
	var yel := Color(0.93, 0.8, 0.32)
	var grn := Color(0.32, 0.66, 0.36)
	var red := Color(0.86, 0.3, 0.18)
	_bx(b, Ff, Vector3(0, 11.4, 5.65), Vector3(17.6, 3.4, 0.5), 0.1, yel)
	_bx(b, Ff, Vector3(0, 11.4, 5.95), Vector3(16.6, 2.6, 0.3), 0.08, grn)
	for s in [-1.0, 1.0]:
		_bx(b, Ff, Vector3(s * 8.4, 12.2, 5.7), Vector3(1.4, 4.4, 0.6), 0.1, yel)
		_bx(b, Ff, Vector3(s * 8.4, 12.2, 6.02), Vector3(0.9, 3.8, 0.1), 0.0, grn.darkened(0.1))
	_pr(b, Ff, "cyl", Vector3(0, 12.4, 6.15), Vector3(6.6, 0.4, 6.6), yel, Vector3(90, 0, 0), 24)
	_pr(b, Ff, "cyl", Vector3(0, 12.4, 6.35), Vector3(5.8, 0.2, 5.8), red, Vector3(90, 0, 0), 24)
	_cl(b, Ff, Vector3(0, 11.8, 6.0), Vector3(17.6, 4.6, 1.2))
	b.kanji(Vector3(x - dn * 0.0, 12.4, n + dn * (D + 6.5)), "医", 3.6, red.darkened(0.55), kyaw)
	# mavi saçak (eğimli, sac dikişli) + ön kenar + iki ön direk
	var sl := deg_to_rad(8.6)
	_bx(b, Ff, Vector3(0, 8.55, 9.1), Vector3(20.8, 0.3, 6.7), 0.06, C_BLUE, Basis(Vector3.RIGHT, sl))
	_cl(b, Ff, Vector3(0, 8.55, 9.1), Vector3(20.8, 0.3, 6.7), Vector3(rad_to_deg(sl), 0, 0))
	for k in 13:
		_bx(b, Ff, Vector3(-9.6 + k * 1.6, 8.75, 9.1), Vector3(0.1, 0.1, 6.6), 0.0, C_BLUE.darkened(0.18), Basis(Vector3.RIGHT, sl))
	_bx(b, Ff, Vector3(0, 7.85, 12.45), Vector3(21.0, 0.6, 0.25), 0.04, C_BLUE.darkened(0.32))
	for s in [-1.0, 1.0]:
		_pr(b, Ff, "cyl", Vector3(s * 9.6, 3.85, 11.6), Vector3(0.55, 7.5, 0.55), pil, Vector3.ZERO, 10)
		_bx(b, Ff, Vector3(s * 9.6, 0.75, 11.6), Vector3(0.85, 0.5, 0.85), 0.05, C_PLINTH)
		_bx(b, Ff, Vector3(s * 9.6, 7.55, 11.6), Vector3(0.8, 0.3, 0.8), 0.05, pil.darkened(0.05))
		b._collide_cyl(Ff * Vector3(s * 9.6, 3.85, 11.6), 0.26, 7.5)   # görünen 10 köşeli direğin içi
		_cl(b, Ff, Vector3(s * 9.6, 0.75, 11.6), Vector3(0.85, 0.5, 0.85), Vector3.ZERO, 0.05)
		_bx(b, Ff, Vector3(s * 10.35, 8.3, 8.6), Vector3(0.2, 1.0, 6.0), 0.0, C_BLUE.darkened(0.3), Basis(Vector3.RIGHT, sl))   # yan alın
	# saçak altında yazı levhası (木ノ葉病院)
	_bx(b, Ff, Vector3(0, 6.9, 5.5), Vector3(9.6, 1.7, 0.2), 0.05, Color(0.24, 0.5, 0.3))
	_bx(b, Ff, Vector3(0, 6.9, 5.42), Vector3(10.0, 2.0, 0.08), 0.0, yel.darkened(0.2))
	b.kanji(Vector3(x, 6.9, n + dn * (D + 5.62)), "木ノ葉病院", 1.3, Color(0.95, 0.92, 0.74), kyaw)
	# kapı: kasa, cam çift kanat, yan camlar, üst cam
	_bx(b, Ff, Vector3(0, 2.75, 5.5), Vector3(7.6, 5.5, 0.24), 0.05, C_FRAME.darkened(0.1))
	_bx(b, Ff, Vector3(0, 2.6, 5.66), Vector3(7.0, 5.0, 0.08), 0.0, Color(0.55, 0.76, 0.86))
	for dx in [-3.2, -1.6, 0.0, 1.6, 3.2]:
		_bx(b, Ff, Vector3(dx, 2.6, 5.74), Vector3(0.14 if dx != 0.0 else 0.2, 5.0, 0.12), 0.0, C_FRAME.darkened(0.25))
	_bx(b, Ff, Vector3(0, 4.3, 5.74), Vector3(7.0, 0.14, 0.12), 0.0, C_FRAME.darkened(0.25))
	for s in [-1.0, 1.0]:
		_bx(b, Ff, Vector3(s * 0.45, 2.2, 5.82), Vector3(0.08, 1.0, 0.08), 0.0, Color(0.75, 0.75, 0.78))   # kulplar
	# sahanlık + basamaklar + düşük taş eşik
	_bx(b, Ff, Vector3(0, 0.25, 8.0), Vector3(21.0, 0.5, 4.0), 0.06, C_PLINTH)
	_cl(b, Ff, Vector3(0, 0.25, 8.0), Vector3(21.0, 0.5, 4.0))
	_bx(b, Ff, Vector3(0, 0.165, 10.5), Vector3(21.8, 0.33, 1.0), 0.05, C_PLINTH.lightened(0.05))
	_cl(b, Ff, Vector3(0, 0.165, 10.5), Vector3(21.8, 0.33, 1.0))
	_bx(b, Ff, Vector3(0, 0.085, 11.5), Vector3(22.6, 0.17, 1.0), 0.04, C_PLINTH.lightened(0.1))
	_cl(b, Ff, Vector3(0, 0.085, 11.5), Vector3(22.6, 0.17, 1.0))
	_bx(b, Ff, Vector3(0, 0.04, 13.0), Vector3(14.0, 0.08, 2.0), 0.0, C_PLINTH.lightened(0.15))


static func _roof_top(b: Builder, T: Transform3D) -> void:
	var orange := C_ORANGE
	var base := H
	# --- batı ucunda turuncu külahlı kule: beyaz kasnak, basamaklı külah, sarmal halat, tepe topu
	var tc := Vector3(-31.0, base, -4.0)
	_rev(b, T, tc, [Vector2(6.6, 0.0), Vector2(6.6, 5.6), Vector2(7.0, 5.6), Vector2(7.0, 6.2), Vector2(6.4, 6.2), Vector2(0, 6.21)],
		[C_WALL, C_WALL, C_PIL, C_PIL, C_PIL, C_PIL], 32, 14.0)
	var cone := [Vector2(6.8, 6.0), Vector2(8.6, 6.0), Vector2(8.2, 6.6), Vector2(6.6, 8.6), Vector2(6.9, 9.0), Vector2(5.4, 11.0), Vector2(5.7, 11.4),
		Vector2(4.2, 13.2), Vector2(4.4, 13.6), Vector2(2.6, 15.6), Vector2(1.4, 16.8), Vector2(0.0, 17.0)]
	var cc := []
	for i in cone.size():
		cc.append(orange.darkened(0.12) if i % 2 == 1 else orange)
	_rev(b, T, tc, cone, cc, 32, 18.0)
	var sp := []
	for k in 31:
		var t := float(k) / 30.0
		var a := t * TAU * 2.25
		var yy := 7.0 + t * 8.6
		var rr := lerpf(8.0, 2.4, t) + 0.15
		sp.append(tc + Vector3(sin(a) * rr, yy, cos(a) * rr))
	_tube(b, T, sp, 0.32, orange.darkened(0.22), Vector3(1, 0, 0), 8)
	_pr(b, T, "sphere", tc + Vector3(0, 19.4, 0), Vector3(5.2, 5.0, 5.2), orange.lightened(0.06), Vector3.ZERO, 20)
	_pr(b, T, "cyl", tc + Vector3(0, 17.0, 0), Vector3(2.4, 0.6, 2.4), orange.darkened(0.25), Vector3.ZERO, 12)
	b._collide_cyl(T * (tc + Vector3(0, 3.1, 0)), 6.8, 6.2)
	# külah çarpışması: profilin her kademesi ayrı kesik koni (tek gövde içbükey basamakları dolduruyor, 1.3 m görünmez kabuktu)
	for i in range(1, cone.size() - 1):
		var p0: Vector2 = cone[i]
		var p1: Vector2 = cone[i + 1]
		var hp := []
		for k in 32:
			var a := TAU * k / 32.0
			hp.append(Vector3(sin(a) * p0.x, p0.y, cos(a) * p0.x))
			hp.append(Vector3(sin(a) * maxf(p1.x, 0.2), p1.y, cos(a) * maxf(p1.x, 0.2)))
		_hull(b, T, tc, hp, maxf(p0.x, 1.0))
	var sb := []
	for k in 20:
		var a := TAU * k / 20.0
		for j in 9:
			var e := PI * (float(j) / 8.0 - 0.5)
			sb.append(Vector3(sin(a) * cos(e) * 2.6, sin(e) * 2.5, cos(a) * cos(e) * 2.6))
	_hull(b, T, tc + Vector3(0, 19.4, 0), sb, 2.6)   # tepe topu: küre kabuğu (silindir köşeleri görünmez kabuktu)
	# --- soluk mavi kubbe: kasnak (nervürlü), korniş, kademeli kubbe, tepe feneri
	var dc := Vector3(-10.0, base, -4.0)
	var dblue := Color(0.74, 0.88, 0.93)
	_rev(b, T, dc, [Vector2(12.6, 0.0), Vector2(12.6, 6.4), Vector2(13.3, 6.4), Vector2(13.3, 7.2), Vector2(12.4, 7.2)],
		[C_WALL, C_WALL, C_PIL, C_PIL, C_PIL], 40, 26.0)
	for k in 32:
		var a := TAU * k / 32.0
		var Fk := T * Transform3D(Basis(Vector3.UP, a), dc + Vector3(sin(a) * 12.6, 0, cos(a) * 12.6))
		_bx(b, Fk, Vector3(0, 4.4, 0.12), Vector3(0.45, 4.0, 0.3), 0.0, Color(0.6, 0.76, 0.84))
	var dp := []
	var dcol := []
	for i in 13:
		var a := PI * 0.5 * float(i) / 12.0
		var rr := 12.4 * cos(a)
		var yy := 7.2 + 8.0 * sin(a)
		dp.append(Vector2(rr, yy))
		dcol.append(dblue.darkened(0.08) if i in [2, 4, 6] else dblue)
		if i in [1, 3, 5]:   # kubbe üstü kademe çizgileri
			dp.append(Vector2(rr - 0.25, yy))
			dcol.append(dblue.darkened(0.1))
	_rev(b, T, dc, dp, dcol, 40, 26.0)
	_rev(b, T, dc + Vector3(0, 15.1, 0), [Vector2(1.8, 0.0), Vector2(1.8, 1.4), Vector2(2.2, 1.4), Vector2(0.0, 2.2)], [C_PIL, C_PIL, dblue, dblue], 16, 4.0)
	b._collide_cyl(T * (dc + Vector3(0, 3.6, 0)), 13.3, 7.2)   # korniş dahil
	b._collide_cyl(T * (dc + Vector3(0, 16.2, 0)), 2.0, 2.2)   # tepe feneri
	var dh := []
	for k in 40:
		var a := TAU * k / 40.0
		for j in 6:
			var e := PI * 0.5 * float(j) / 6.0
			dh.append(Vector3(sin(a) * 12.4 * cos(e), 8.0 * sin(e), cos(a) * 12.4 * cos(e)))
	dh.append(Vector3(0, 8.0, 0))
	_hull(b, T, dc + Vector3(0, 7.2, 0), dh, 12.4)
	# --- iki silindir kule: leylak gövde, pencere halkaları, korniş, turuncu geniş şapka, beyaz tank başlık
	for t in 2:
		var kc := Vector3(14.0 + t * 15.0, base, -5.0 - t * 1.0)
		var kr := 4.8 + t * 0.4
		var kh := 11.0 + t * 6.0
		_rev(b, T, kc, [Vector2(kr, 0.0), Vector2(kr, kh), Vector2(kr + 0.5, kh), Vector2(kr + 0.5, kh + 0.6), Vector2(kr - 0.2, kh + 0.6)],
			[C_LILAC.lightened(0.15), C_LILAC.lightened(0.15), C_PIL, C_PIL, C_PIL], 24, kr * 2.0)
		var rings := [kh - 2.6] if t == 0 else [kh - 2.6, kh - 7.4]
		for ry in rings:
			for k in 8:
				var a := TAU * (k + 0.5 * t) / 8.0
				var Fk := T * Transform3D(Basis(Vector3.UP, a), kc + Vector3(sin(a) * kr, 0, cos(a) * kr))
				_bx(b, Fk, Vector3(0, ry, 0.06), Vector3(1.2, 1.7, 0.12), 0.0, MB.WIN_KEY)
				_bx(b, Fk, Vector3(0, ry, 0.08), Vector3(1.5, 2.0, 0.1), 0.0, C_FRAME.darkened(0.15))
				_bx(b, Fk, Vector3(0, ry, 0.14), Vector3(0.1, 1.7, 0.1), 0.0, C_FRAME.darkened(0.15))
				_bx(b, Fk, Vector3(0, ry - 1.1, 0.16), Vector3(1.7, 0.16, 0.32), 0.0, C_PIL)
		var hat := [Vector2(kr + 1.9, kh + 0.4), Vector2(kr + 1.7, kh + 0.75), Vector2(kr + 0.4, kh + 1.6), Vector2(kr - 0.6, kh + 2.6),
			Vector2(kr - 1.4, kh + 2.9), Vector2(0, kh + 2.95)]
		var hc := [orange.darkened(0.2), orange, orange, orange.darkened(0.08), orange, orange]
		_rev(b, T, kc, hat, hc, 24, kr * 2.0 + 4.0)
		_rev(b, T, kc, [Vector2(0, kh + 0.24), Vector2(kr + 0.5, kh + 0.25), Vector2(kr + 1.9, kh + 0.4)], orange.darkened(0.3), 24, kr * 2.0 + 4.0)   # şapka altı
		_tank(b, T, kc + Vector3(0, kh + 2.8, 0), kr - 1.9, 2.2)
		b._collide_cyl(T * (kc + Vector3(0, kh * 0.5, 0)), kr, kh)
		var hh := []
		for k in 24:
			var a := TAU * k / 24.0
			hh.append(Vector3(sin(a) * (kr + 1.9), 0.0, cos(a) * (kr + 1.9)))
			hh.append(Vector3(sin(a) * (kr - 1.4), 2.5, cos(a) * (kr - 1.4)))
		_hull(b, T, kc + Vector3(0, kh + 0.4, 0), hh, kr + 1.9)
	# kuleleri bağlayan beyaz yarım silindir hazne (ref: iki kule arasındaki beyaz kıvrık depo)
	_pr(b, T, "cyl", Vector3(21.5, base + 6.2, -9.5), Vector3(8.0, 4.4, 8.0), C_TANK, Vector3(0, 0, 90), 20)
	_pr(b, T, "cyl", Vector3(21.5, base + 6.2, -9.5), Vector3(8.4, 0.3, 8.4), C_TANK.darkened(0.2), Vector3(0, 0, 90), 20)
	var hz := []
	for k in 24:
		var a := TAU * k / 24.0
		for sx in [-2.2, 2.2]:
			hz.append(Vector3(sx, cos(a) * 4.0, sin(a) * 4.0))
	_hull(b, T, Vector3(21.5, base + 6.2, -9.5), hz, 4.0)   # yatık silindir: kutu köşeleri görünmez kabuktu
	# çatı terası: döşeme derzleri, merdiven kulübesi (kapılı), havalandırma bacaları, klima kutuları
	var dk := base + 4.0
	for k in 9:
		_bx(b, T, Vector3(-28.0 + k * 7.0, dk + 0.03, 0), Vector3(0.12, 0.06, 30.4), 0.0, Color(0.52, 0.58, 0.64))
	for k in 4:
		_bx(b, T, Vector3(0, dk + 0.03, -12.0 + k * 8.0), Vector3(64.4, 0.06, 0.12), 0.0, Color(0.52, 0.58, 0.64))
	var hc0 := Vector3(5.0, dk, 9.5)
	_bx(b, T, hc0 + Vector3(0, 1.6, 0), Vector3(4.4, 3.2, 3.6), 0.08, C_PIL)
	_bx(b, T, hc0 + Vector3(0, 3.35, 0), Vector3(5.0, 0.3, 4.2), 0.06, C_BLUE.darkened(0.2))
	_bx(b, T, hc0 + Vector3(0, 1.25, 1.82), Vector3(1.4, 2.4, 0.1), 0.0, C_FRAME.darkened(0.2))
	_cl(b, T, hc0 + Vector3(0, 1.7, 0), Vector3(5.0, 3.4, 4.2))
	for k in 3:
		var vp := Vector3(-30.0 + k * 3.0, dk, 13.0)
		_pr(b, T, "cyl", vp + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 0.6), Color(0.6, 0.62, 0.68), Vector3.ZERO, 8)
		_pr(b, T, "cone", vp + Vector3(0, 2.3, 0), Vector3(1.1, 0.6, 1.1), Color(0.45, 0.47, 0.52), Vector3.ZERO, 8)
	for k in 3:
		var ac := Vector3(9.0 + k * 3.2, dk, 13.0)
		_bx(b, T, ac + Vector3(0, 0.75, 0), Vector3(2.4, 1.5, 1.6), 0.08, Color(0.82, 0.83, 0.86))
		_pr(b, T, "cyl", ac + Vector3(0, 1.52, 0), Vector3(1.2, 0.06, 1.2), Color(0.3, 0.32, 0.36), Vector3.ZERO, 10)
	_cl(b, T, Vector3(12.2, dk + 0.75, 13.0), Vector3(8.8, 1.5, 1.6))
	# çatı tankları
	_tank(b, T, Vector3(24.0, base + 4.0, 9.0), 2.8, 3.6)
	_tank(b, T, Vector3(30.5, base + 4.0, 9.0), 2.8, 3.6)
	_tank(b, T, Vector3(-22.0, base + 4.0, 10.0), 2.2, 2.8)
	# çatı üstünde gelişigüzel uzanan mor kablolar (ref: kubbeden saçağa sarkan kalın borular)
	_tube(b, T, [Vector3(-14.0, base + 6.6, 7.0), Vector3(-17.0, base + 4.3, 13.0), Vector3(-22.0, base + 3.2, 16.5), Vector3(-26.0, base + 1.6, 20.0), Vector3(-30.0, base + 0.4, 23.6), Vector3(-30.5, base - 1.8, 23.9)], 0.3, C_PIPE, Vector3(1, 0, 0))
	_tube(b, T, [Vector3(-4.0, base + 6.6, 7.4), Vector3(0.0, base + 4.3, 14.0), Vector3(6.0, base + 2.8, 17.5), Vector3(12.0, base + 1.4, 20.6), Vector3(16.0, base + 0.3, 23.6), Vector3(16.3, base - 1.4, 23.9)], 0.26, C_PIPE.darkened(0.1), Vector3(1, 0, 0))
	_tube(b, T, [Vector3(14.0, base + 8.0, -0.2), Vector3(16.0, base + 4.3, 7.0), Vector3(24.0, base + 3.4, 15.0), Vector3(33.0, base + 1.6, 19.2), Vector3(38.5, base + 0.4, 23.0)], 0.24, C_PIPE, Vector3(1, 0, 0))


static func _shift(pts: Array, d: Vector3) -> Array:
	var o := []
	for p in pts:
		o.append((p as Vector3) + d)
	return o

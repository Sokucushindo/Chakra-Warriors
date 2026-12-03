extends RefCounted
## UCHİHA BÖLGESİ (うちは) — elle 3B model (2026-12-03): bölge suru + arma levhalı giriş kapısı + konut modülü + sokak dokusu.
## Kaynak (_tmp/bld/uchiha/ref/, refsheet.jpg — Narutopedia):
##   Uchiha_Clan.png: dükkân / ev cepheleri — gri oluklu kiremit çatı, beyaz-krem sıva, koyu ahşap çatkı, kafesli (koshi) pencere,
##     ahşap sürgü kapıda beyaz baklava dizisi, kapı üstünde iki yelpaze armalı lacivert noren;
##   Night_of_the_Tragedy.png / Uchiha_Clan_Downfall.png (katliam gecesi sokakları): geniş toprak cadde, sokak boyunca kiremit başlıklı
##     uzun sıvalı duvar, ahşap elektrik direkleri + teller, sıvalı yuvarlak köşeli evler;
##   Uchiha_Symbol.svg: arma = üstte kırmızı yelpaze dairesi, altında beyaz kesit, beyaz sap.
## Eski yerleşim (build_konoha "Uchiha Bölgesi (güneybatı)") korunur: halka sur r 125 (yükseklik 5), kapı boşluğu 45° (kuzeydoğu,
## polis binasına giden cadde), evler r 95 (22 ev) ve r 62 (14 ev), 11 x 9, kat 1 + (k % 2), yaw = açı + 180 (ön yüz DIŞA bakar).
## Ev yerleştirme b.house() ile aynı kurallarla (çakışma kaydırma, yol koruması, eğimde taş temel, _record_house kaydı) yapılır;
## yalnız gövde geometrisi bu dosyadan (HouseKit şablonu kullanılmaz).
##
## ÇAĞRI: build(b, ux, un, -1.0, rng)  — dn yalnız imza için (halka simetrik). Naka (naka.gd), polis (police_hq), _act / _site
##   ve occupied kayıtları build_konoha'da AYNEN kalır; eski wall_ring_at + ev döngüsü + arma diskleri kaldırılır.
## Eksen: köy yerel (x, n); açı a için konum (x + r sin a, n + r cos a).
##
## BAĞLANTI NOKTALARI (köy yerel)
##   sur              : r 125 (iç yüz 124.45, dış 125.55), y 0..5.0, 6°'lik dilimler (wall_ring_at ile aynı), dilim ortası 45° boş
##   bölge kapısı     : merkez (x + 88.4, n + 88.4) [r 125, a 45°]; direkler teğet ekseninde ±6.9, açıklık ±6.4, alt kiriş y 4.6 (geçiş
##                      yüksekliği), arma levhası y 4.8..7.4, çatı tepe ~10.3; içe / dışa 4 m boş
##   evler            : r 95 a = k * 16.36°, r 62 a = k * 25.71°; ayak izi 11 x 9 (+0.4 taş kaide), ön kapı yerel (±3.5, 0, 4.5) dışa
##   cadde dokusu     : halka r 78 (7 m) ve r 112 (7 m), kapıdan r 78'e radyal cadde (9 m) — yalnız görsel (yürünür zemin arazi)
##   arma fenerleri   : r 84, a = 30° adım (12 direk, gece yanar; ışık kutusu y 3.3)
##   elektrik direkleri: r 117, a = 20° adım (45° kapı hariç), teller direkten direğe
## Işık EKLENMEDİ (Lights.add ana oturumda): arma fenerleri (r 84, y 3.3), kapı fenerleri (kapı ±4.6 içe, y 3.1).

const C_PLASTER := Color(0.92, 0.9, 0.84)
const C_PLASTER2 := Color(0.88, 0.85, 0.77)
const C_STONE := Color(0.6, 0.6, 0.58)
const C_STONE_D := Color(0.48, 0.48, 0.47)
const C_WOOD := Color(0.36, 0.25, 0.17)
const C_WOOD_D := Color(0.22, 0.16, 0.12)
const C_TILE := Color(0.42, 0.45, 0.5)
const C_TILE2 := Color(0.36, 0.38, 0.43)
const C_RIB := Color(0.33, 0.35, 0.4)
const C_SOFFIT := Color(0.3, 0.21, 0.15)
const C_WALLCAP := Color(0.3, 0.31, 0.35)
const C_NAVY := Color(0.13, 0.16, 0.27)
const C_RED := Color(0.78, 0.13, 0.12)
const C_WHITE := Color(0.95, 0.94, 0.9)
const C_PATH := Color(0.6, 0.57, 0.5)


static func build(b: Builder, x: float, n: float, dn: float, rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = 6400
	_paths(b, x, n)
	_ring_wall(b, x, n)
	_gate(b, x, n)
	var hk := 0
	for ring in [[95.0, 22], [62.0, 14]]:
		for k in ring[1]:
			var a: float = k * 360.0 / ring[1]
			var rr: float = ring[0]
			_place_house(b, x + rr * sin(deg_to_rad(a)), n + rr * cos(deg_to_rad(a)), 11.0, 9.0, 1 + (k % 2), a + 180.0, hk)
			hk += 1
	_lamps(b, x, n)
	_poles(b, x, n)


# ---------------------------------------------------------------- yardımcılar


static func _yaw(F: Transform3D) -> float:
	return rad_to_deg(atan2(F.basis.z.x, F.basis.z.z))


## Köy yaw'ı (b.house / Builder.rot) ile yerel çerçeve: +z = ön (yaw = açı + 180 ise dışa), x = yerel lx
static func _frame(b: Builder, lx: float, ln: float, y: float, yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(-yaw)), b.w(Vector3(lx, y, ln)))


static func _gnd(b: Builder, lx: float, ln: float, r: float) -> Vector2:
	var g: Vector2 = b._ground_off(lx, ln, r)
	if absf(g.x) > 60.0 or absf(g.y) > 60.0:   # önizleme (yüksekte kurulum): arazi yok
		return Vector2.ZERO
	return g


static func _bx(b: Builder, F: Transform3D, c: Vector3, s: Vector3, bev: float, col: Color, rb := Basis()) -> void:
	# yumuşak kenar: r en ince kenarın ~%18'i; ana kütlede seg 2, ince parçada seg 1; < 13 cm düz kutu (bütçe)
	var p := F * c
	var mn := minf(s.x, minf(s.y, s.z))
	var mx := maxf(s.x, maxf(s.y, s.z))
	var r := clampf(maxf(mn * 0.18, bev), 0.02, 0.32)
	var seg := 2 if mn >= 1.5 and mn < 5.0 else 1   # büyük gövdede seg 1 (r 0.32 zaten görünür; bütçe)
	if mn < 0.13:
		r = 0.0
	b._mb(p, mx).add_soft(p, s, r, col, F.basis * rb, seg)


static func _flat(b: Builder, F: Transform3D, c: Vector3, s: Vector3, col: Color, rb := Basis()) -> void:
	var p := F * c
	b._mb(p, maxf(s.x, maxf(s.y, s.z))).add_soft(p, s, 0.0, col, F.basis * rb, 1)


static func _pr(b: Builder, F: Transform3D, kind: String, c: Vector3, s: Vector3, col: Color, seg := 8) -> void:
	var p := F * c
	b._mb(p, maxf(s.x, maxf(s.y, s.z))).add(kind, p, s, col, Vector3(0, _yaw(F), 0), seg)


static func _cl(b: Builder, F: Transform3D, c: Vector3, s: Vector3, bev := 0.0) -> void:
	# görünen _bx kutusuyla aynı yarıçap / dilimden dışbükey kabuk (yuvarlak köşede görünmez keskin köşe kalmasın)
	var mn := minf(s.x, minf(s.y, s.z))
	if mn < 0.13:
		b._collide(F * c, s, _yaw(F))
		return
	var h := s * 0.5
	var r := minf(clampf(maxf(mn * 0.18, bev), 0.02, 0.32), mn * 0.5 * 0.95)
	var seg := 2 if mn >= 1.5 and mn < 5.0 else 1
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
	_cl(b, F, c, s, bev)


static func _hull(b: Builder, F: Transform3D, local_pts: Array) -> void:
	var cen := Vector3.ZERO
	for p in local_pts:
		cen += p
	cen /= float(local_pts.size())
	var pts := PackedVector3Array()
	var r := 0.0
	for p in local_pts:
		pts.append(F.basis * ((p as Vector3) - cen))
		r = maxf(r, ((p as Vector3) - cen).length())
	b._collide_convex(F * cen, pts, r)


## Duvar yüzüne çizilen levha: F yüz çerçevesi (+z dışa), c merkez (yerel), outline (sağ +x, yukarı +y)
static func _plate(b: Builder, F: Transform3D, c: Vector3, outline: PackedVector2Array, th: float, col: Color, sz: float) -> void:
	# add_slab: profil (p.x -> yerel y, p.y -> yerel z), kalınlık yerel x → x = yüz normali, y = yukarı, z = -sağ
	var xf := F * Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), c)
	var o := PackedVector2Array()
	for p in outline:
		o.append(Vector2(p.y, -p.x))
	b._mb(F * c, sz).add_slab(o, th, col, xf)


## Uchiha arması (uchiwa yelpazesi): kırmızı üst daire, beyaz alt kesit, beyaz sap; arkada koyu çerçeve levha (back = true)
static func _uchiwa(b: Builder, F: Transform3D, c: Vector3, R: float, back := true) -> void:
	var a0 := asin(-0.45)
	var red := PackedVector2Array()
	var nr := 10
	for i in nr + 1:
		var t := a0 + (PI - 2.0 * a0) * float(i) / nr
		red.append(Vector2(cos(t) * R, sin(t) * R))
	var wh := PackedVector2Array()
	var nw := 6
	var g := 0.035 * R
	for i in nw + 1:
		var t := PI - a0 + (PI + 2.0 * a0) * float(i) / nw
		var p := Vector2(cos(t) * R, sin(t) * R)
		wh.append(Vector2(p.x, minf(p.y, -0.45 * R - g)))
	var hd := PackedVector2Array([Vector2(-0.1 * R, -0.99 * R), Vector2(0.1 * R, -0.99 * R), Vector2(0.1 * R, -1.75 * R), Vector2(-0.1 * R, -1.75 * R)])
	var z0 := 0.0
	if back:
		var bk := PackedVector2Array()
		var rb := R * 1.14
		var ah := asin(0.16 * R / rb)   # sap şeridinin daireye bağlandığı açı
		var nb := 12
		for i in nb + 1:
			var t := -PI * 0.5 + ah + (TAU - 2.0 * ah) * float(i) / nb
			bk.append(Vector2(cos(t) * rb, sin(t) * rb))
		bk.append(Vector2(-0.16 * R, -1.89 * R))
		bk.append(Vector2(0.16 * R, -1.89 * R))
		_plate(b, F, c + Vector3(0, 0, 0.02), bk, 0.04, C_WOOD_D, R * 2.0)
		z0 = 0.045
	_plate(b, F, c + Vector3(0, 0, z0 + 0.015), red, 0.03, C_RED, R * 2.0)
	_plate(b, F, c + Vector3(0, 0, z0 + 0.015), wh, 0.03, C_WHITE, R * 2.0)
	_plate(b, F, c + Vector3(0, 0, z0 + 0.015), hd, 0.03, C_WHITE, R * 2.0)


## Kırma değil BEŞİK (kirizuma) kiremit çatı: F = saçak hizasında ev merkezi; mahya x ekseninde. hw / hd duvar yarı boyları,
## ov ön-arka saçak taşması, og yan (alın) taşması, rise mahya yüksekliği. Eğim boyunca oluk kiremit sıraları, mahya + onigawara,
## alın tahtaları, iki yanda sıvalı üçgen alınlık. Çarpışma: prizma kabuk + mahya kutusu.
static func _gable(b: Builder, F: Transform3D, hw: float, hd: float, rise: float, ov: float, og: float, tile: Color, step := 1.6) -> void:
	var ez := hd + ov
	var ex := hw + og
	var th := atan2(rise, ez)
	var sl := sqrt(ez * ez + rise * rise)
	var nrm := Vector3(0, ez, rise).normalized()
	for s in [-1.0, 1.0]:
		var G := F * Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3.ZERO)
		# levha: üst yüzü (z=ez, y=0) -> (z=0, y=rise) doğrusu
		var mid := Vector3(0, rise * 0.5, ez * 0.5) - nrm * 0.11
		_bx(b, G, mid, Vector3(ex * 2.0, 0.22, sl + 0.1), 0.0, tile, Basis(Vector3.RIGHT, th))
		var cnt := int(floor(ex * 2.0 / step))
		for i in cnt:
			var u := -ex + (i + 0.5) * ex * 2.0 / cnt
			_flat(b, G, mid + nrm * 0.15 + Vector3(u, 0, 0), Vector3(0.14, 0.08, sl - 0.2), C_RIB, Basis(Vector3.RIGHT, th))
		_flat(b, G, Vector3(0, -0.12, ez + 0.02), Vector3(ex * 2.0 + 0.04, 0.24, 0.1), C_WOOD_D)   # saçak alnı
		_flat(b, G, Vector3(0, 0.04, ez + 0.06), Vector3(ex * 2.0 + 0.1, 0.12, 0.2), C_RIB)   # saçak ucu kiremit dizisi
		# alın tahtaları (yan uçlarda eğim boyunca)
		for sx in [-1.0, 1.0]:
			_flat(b, G, mid + Vector3(sx * (ex + 0.05), -0.08, 0), Vector3(0.1, 0.36, sl + 0.1), C_WOOD_D, Basis(Vector3.RIGHT, th))
	# alınlık üçgenleri (sıva): yan duvar üstünde, çatı altına kadar
	var yh := rise * (ov / ez) - 0.25
	for sx in [-1.0, 1.0]:
		var tri := PackedVector2Array([Vector2(0.0, -hd), Vector2(0.0, hd), Vector2(maxf(yh, 0.05), hd), Vector2(rise - 0.32, 0.0), Vector2(maxf(yh, 0.05), -hd)])
		var xf := F * Transform3D(Basis(), Vector3(sx * (hw - 0.1), 0, 0))
		b._mb(xf.origin, hd * 2.0).add_slab(tri, 0.2, C_PLASTER2, xf)
		# alınlık ahşap çatkısı: yatay kiriş + orta dikme
		_flat(b, F, Vector3(sx * (hw + 0.02), 0.06, 0), Vector3(0.06, 0.12, hd * 2.0), C_WOOD)
		_flat(b, F, Vector3(sx * (hw + 0.02), (rise - 0.3) * 0.5, 0), Vector3(0.06, rise - 0.3, 0.12), C_WOOD)
	_bc(b, F, Vector3(0, rise + 0.08, 0), Vector3(ex * 2.0 + 0.3, 0.34, 0.46), 0.05, C_RIB.darkened(0.1))   # mahya
	for sx in [-1.0, 1.0]:
		_bc(b, F, Vector3(sx * (ex + 0.12), rise + 0.3, 0), Vector3(0.3, 0.7, 0.56), 0.06, C_RIB.darkened(0.25))   # onigawara
	var pts := []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for e in [Vector2(0.1, 0.06), Vector2(0.05, 0.16)]:   # köşe pahlı: alın tahtası (ex+0.1) / saçak dizisi (ez+0.16) birleşimi
				pts.append(Vector3(sx * (ex + e.x), -0.24, sz * (ez + e.y)))
				pts.append(Vector3(sx * (ex + e.x), 0.1, sz * (ez + e.y)))
		pts.append(Vector3(sx * (ex + 0.1), rise, 0))   # alın tahtası dışı (ex + 0.1)
	_hull(b, F, pts)


## Sundurma (hisashi): F = duvar yüzü (+z dışa), yt duvara bağlandığı yükseklik, d taşma, drop eğim düşüşü, L genişlik
static func _pent(b: Builder, F: Transform3D, L: float, yt: float, d: float, drop: float) -> void:
	var th := atan2(drop, d)
	var sl := sqrt(d * d + drop * drop)
	var nrm := Vector3(0, d, drop).normalized()
	var mid := Vector3(0, yt - drop * 0.5, d * 0.5) - nrm * 0.07
	_bx(b, F, mid, Vector3(L, 0.14, sl), 0.0, C_TILE2, Basis(Vector3.RIGHT, th))
	var cnt := int(L / 1.8)
	for i in cnt:
		var u := -L * 0.5 + (i + 0.5) * L / cnt
		_flat(b, F, mid + nrm * 0.1 + Vector3(u, 0, 0), Vector3(0.12, 0.07, sl - 0.1), C_RIB, Basis(Vector3.RIGHT, th))
	_flat(b, F, Vector3(0, yt - drop - 0.08, d + 0.03), Vector3(L + 0.04, 0.2, 0.1), C_WOOD_D)
	_hull(b, F, [Vector3(-L * 0.5, yt + 0.06, 0), Vector3(L * 0.5, yt + 0.06, 0), Vector3(-L * 0.5, yt - drop + 0.06, d + 0.08), Vector3(L * 0.5, yt - drop + 0.06, d + 0.08),
		Vector3(-L * 0.5, yt - 0.2, 0), Vector3(L * 0.5, yt - 0.2, 0), Vector3(-L * 0.5, yt - drop - 0.18, d + 0.08), Vector3(L * 0.5, yt - drop - 0.18, d + 0.08)])


## Kafesli (koshi) pencere: F duvar yüzü, (cx, cy) merkez, w x h; kâğıt / cam pano gece yanar
static func _win(b: Builder, F: Transform3D, cx: float, cy: float, w: float, h: float, bars: int) -> void:
	_flat(b, F, Vector3(cx, cy, 0.02), Vector3(w - 0.1, h - 0.1, 0.04), MB.SHOJI_KEY)
	_flat(b, F, Vector3(cx, cy + h * 0.5, 0.07), Vector3(w + 0.16, 0.12, 0.12), C_WOOD_D)
	_flat(b, F, Vector3(cx, cy - h * 0.5, 0.07), Vector3(w + 0.16, 0.12, 0.12), C_WOOD_D)
	for sx in [-1.0, 1.0]:
		_flat(b, F, Vector3(cx + sx * w * 0.5, cy, 0.07), Vector3(0.12, h, 0.12), C_WOOD_D)
	for i in bars:
		_flat(b, F, Vector3(cx - w * 0.5 + (i + 1) * w / (bars + 1), cy, 0.06), Vector3(0.06, h - 0.1, 0.06), C_WOOD)


# ---------------------------------------------------------------- ev modülü

## b.house() ile aynı yerleştirme kuralları (çakışma kaydırma, yol koruması, eğim temeli, kayıt); gövde _house ile
static func _place_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, k: int) -> void:
	b.last_house = {}
	b.house_ok = false
	b.placed_xn = Vector2(x, n)
	if b.house_overlaps(x, n, wdt * 0.5, dep * 0.5, yaw):
		var moved := false
		for step in range(1, 7):
			for kk in 8:
				var dv := Vector2(cos(TAU * kk / 8.0), sin(TAU * kk / 8.0)) * 2.0 * step
				if b.house_overlaps(x + dv.x, n + dv.y, wdt * 0.5, dep * 0.5, yaw):
					continue
				if b.road_guard and b.footprint_on_road(x + dv.x, n + dv.y, wdt, dep, yaw):
					continue
				x += dv.x
				n += dv.y
				moved = true
				break
			if moved:
				break
		if not moved:
			b.overlap_skipped += 1
			return
		b.overlap_moved += 1
		b.placed_xn = Vector2(x, n)
	if b.road_guard and b.footprint_on_road(x, n, wdt, dep, yaw):
		if not b.shift_off_road:
			return
		var found := false
		for step in range(1, 13):
			var best := Vector2.ZERO
			var bd := -1.0
			for kk in 8:
				var dv := Vector2(cos(TAU * kk / 8.0), sin(TAU * kk / 8.0)) * 2.0 * step
				if b.footprint_on_road(x + dv.x, n + dv.y, wdt, dep, yaw):
					continue
				var wp := b.w(Vector3(x + dv.x, 0, n + dv.y))
				var rd: float = Game.road_dist(wp.x, wp.z)
				if rd > bd:
					bd = rd
					best = dv
			if bd >= 0.0:
				x += best.x
				n += best.y
				found = true
				break
		if not found:
			return
		b.placed_xn = Vector2(x, n)
	var g := _gnd(b, x, n, maxf(wdt, dep) * 0.6)
	var H := _frame(b, x, n, g.y, yaw)
	if g.y - g.x > 0.25:   # eğim: taş temel aşağı uzar
		var fh := g.y - g.x + 0.8
		_bc(b, H, Vector3(0, -fh * 0.5 + 0.2, 0), Vector3(wdt + 0.8, fh, dep + 0.8), 0.1, C_STONE_D)
	var top := _house(b, H, wdt, dep, floors, k)
	b.last_house = {"w": wdt, "d": dep, "h": top, "roof_top": top}
	b.house_ok = true
	b.last_floors = floors
	b._record_house(x, n, wdt, dep, yaw, g.y, "konoha")


## Ev gövdesi (yerel: zemin y 0, ön +z). Döner: çatı tepesi yüksekliği.
static func _house(b: Builder, H: Transform3D, W: float, D: float, f: int, k: int) -> float:
	var hw := W * 0.5
	var hd := D * 0.5
	var fh := 3.4
	var y1 := 0.5 + f * fh
	var ds := 1.0 if k % 2 == 0 else -1.0
	var shop := k % 3 == 0
	var wall := C_PLASTER if k % 4 < 2 else C_PLASTER2
	var tile := C_TILE if k % 5 < 3 else C_TILE2
	# taş kaide + gövde (çarpışma: kaide + gövde kabuğu)
	_bc(b, H, Vector3(0, 0.25, 0), Vector3(W + 0.4, 0.5, D + 0.4), 0.08, C_STONE)
	_bc(b, H, Vector3(0, 0.5 + f * fh * 0.5, 0), Vector3(W, f * fh, D), 0.12, wall)
	# alt ahşap kaplama (yakisugi tahta etek) + kat kirişleri
	_bx(b, H, Vector3(0, 1.0, 0), Vector3(W + 0.06, 1.0, D + 0.06), 0.0, C_WOOD_D)
	for i in f:
		_flat(b, H, Vector3(0, 0.5 + (i + 1) * fh - 0.08, 0), Vector3(W + 0.08, 0.12, D + 0.08), C_WOOD)
	# yüz çerçeveleri
	var Ff := H * Transform3D(Basis(), Vector3(0, 0, hd))
	var Fb := H * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, hd))
	var Fr := H * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, hw))
	var Fl := H * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, 0, hw))
	# köşe dikmeleri (ön)
	for sx in [-1.0, 1.0]:
		_bc(b, Ff, Vector3(sx * (hw - 0.1), 0.5 + f * fh * 0.5, -0.05), Vector3(0.24, f * fh, 0.24), 0.0, C_WOOD)   # yuvarlak gövde köşesinden taşar: kendi kabuğu
	# kapı: ahşap sürgü, beyaz baklava dizisi (ref Uchiha_Clan.png), eşik taşı
	var dx := ds * (hw - 2.2)
	_flat(b, Ff, Vector3(dx, 1.65, 0.05), Vector3(1.9, 2.3, 0.08), C_WOOD)
	_flat(b, Ff, Vector3(dx, 1.65, 0.1), Vector3(0.05, 2.3, 0.04), C_WOOD_D)
	for sx in [-1.0, 1.0]:
		_flat(b, Ff, Vector3(dx + sx * 1.02, 1.72, 0.08), Vector3(0.12, 2.45, 0.14), C_WOOD_D)
	_flat(b, Ff, Vector3(dx, 2.9, 0.08), Vector3(2.2, 0.14, 0.14), C_WOOD_D)
	for i in 2:
		for j in 3:
			_flat(b, Ff, Vector3(dx - 0.48 + i * 0.96, 1.2 + j * 0.42, 0.1), Vector3(0.15, 0.15, 0.03), C_WHITE, Basis(Vector3.BACK, PI * 0.25))
	_bc(b, H, Vector3(dx, 0.1, hd + 0.6), Vector3(1.8, 0.2, 0.8), 0.04, C_STONE.lightened(0.05))
	# pencere (kapının öbür yanı)
	_win(b, Ff, -ds * (hw - 3.0), 2.3, 2.6, 1.2, 6)
	if shop:   # lacivert noren: iki yarım, her birinde arma (ref)
		_flat(b, Ff, Vector3(dx, 3.0, 0.2), Vector3(2.3, 0.06, 0.06), C_WOOD_D)
		for sx in [-1.0, 1.0]:
			_flat(b, Ff, Vector3(dx + sx * 0.5, 2.45, 0.2), Vector3(0.94, 1.05, 0.03), C_NAVY)
			_uchiwa(b, Ff, Vector3(dx + sx * 0.5, 2.62, 0.2), 0.2, false)
	if f >= 2:
		_pent(b, Ff, W + 0.4, 0.5 + fh + 0.05, 1.3, 0.45)
		for sx in [-1.0, 1.0]:
			_win(b, Ff, sx * 3.3, 0.5 + fh + 1.75, 2.2, 1.3, 5)
		_uchiwa(b, Ff, Vector3(0, 0.5 + fh + 2.0, 0.0), 0.55)
		_win(b, Fb, 0.0, 0.5 + fh + 1.75, 3.0, 1.3, 4)
	else:
		_pent(b, Ff * Transform3D(Basis(), Vector3(dx, 0, 0)), 3.0, 3.35, 0.95, 0.32)   # kapı üstü küçük saçak
		if not shop:
			_uchiwa(b, Ff, Vector3(-ds * 0.3, 2.55, 0.0), 0.34)
	_win(b, Fb, 0.0, 2.3, 3.0, 1.2, 6)
	_win(b, Fr, 0.0, 2.3, 1.8, 1.1, 2)
	_win(b, Fl, 0.0, 2.3, 1.8, 1.1, 2)
	var rise := 2.3
	_gable(b, H * Transform3D(Basis(), Vector3(0, y1, 0)), hw, hd, rise, 0.9, 0.6, tile)
	return y1 + rise + 0.6


# ---------------------------------------------------------------- sur + kapı

static func _ring_wall(b: Builder, x: float, n: float) -> void:
	var r := 125.0
	var step := 6.0
	var a := 0.0
	var si := 0
	while a < 360.0:
		var mid := a + step * 0.5
		a += step
		si += 1
		if absf(fmod(mid - 45.0 + 540.0, 360.0) - 180.0) < 5.0:
			continue   # kapı boşluğu (eski wall_ring_at [[45, 10]])
		var L := 2.0 * PI * r * step / 360.0 + 0.3
		var lx := x + r * sin(deg_to_rad(mid))
		var ln := n + r * cos(deg_to_rad(mid))
		var g := _gnd(b, lx, ln, L * 0.5)
		var G := _frame(b, lx, ln, g.y, mid + 180.0)
		_wall_seg(b, G, L, minf(g.x - g.y, 0.0) - 0.6)
		if si % 5 == 2 or absf(mid - 45.0) < 8.0:   # dış yüzde arma (kapının iki yanı + her 5. dilim)
			_uchiwa(b, G, Vector3(0, 2.6, 0.4), 0.75)


static func _wall_seg(b: Builder, G: Transform3D, L: float, bot: float) -> void:
	# kesme taş kaide + beyaz sıva + koyu kiremit başlık (ref: sokak boyunca kiremit başlıklı sıvalı duvar)
	var bh := 1.05 - bot   # kaide üstü 1.05 / sıva altı 0.97: birleşim gövde ışını yüksekliğine (1.0) teğet düşmesin
	_bc(b, G, Vector3(0, bot + bh * 0.5, 0), Vector3(L, bh, 1.1), 0.08, C_STONE)
	_bc(b, G, Vector3(0, 2.535, 0), Vector3(L, 3.13, 0.8), 0.06, C_PLASTER)
	_flat(b, G, Vector3(0, 4.12, 0), Vector3(L, 0.16, 0.9), C_WOOD_D)
	var sl := deg_to_rad(22.0)
	for s in [-1.0, 1.0]:
		var o := 0.0 if s > 0.0 else 0.03   # iç saçak 3 cm kısa (karşı uç denetim ızgarasına teğet düşmesin)
		_flat(b, G, Vector3(0, 4.5, s * (0.5 - o)), Vector3(L, 0.12, 1.2), C_WALLCAP, Basis(Vector3.RIGHT, s * sl))
		_flat(b, G, Vector3(0, 4.22, s * (1.0 - o)), Vector3(L, 0.14, 0.14), C_WALLCAP.darkened(0.2))
	_flat(b, G, Vector3(0, 4.82, 0), Vector3(L, 0.22, 0.3), C_WALLCAP.darkened(0.12))
	var pts := []
	for sx in [-1.0, 1.0]:
		for q in [Vector2(1.07, 4.15), Vector2(1.07, 4.29), Vector2(1.0788, 4.331), Vector2(0.15, 4.92), Vector2(-0.15, 4.92), Vector2(-1.0488, 4.331), Vector2(-1.04, 4.29), Vector2(-1.04, 4.15)]:
			pts.append(Vector3(sx * L * 0.5, q.y, q.x))
	_hull(b, G, pts)


static func _gate(b: Builder, x: float, n: float) -> void:
	var a := 45.0
	var lx := x + 125.0 * sin(deg_to_rad(a))
	var ln := n + 125.0 * cos(deg_to_rad(a))
	var g := _gnd(b, lx, ln, 8.0)
	var G := _frame(b, lx, ln, g.y, a + 180.0)   # +z dışa (polis caddesine)
	for s in [-1.0, 1.0]:
		var K := G * Transform3D(Basis(), Vector3(s * 6.9, 0, 0))
		_bc(b, K, Vector3(0, 0.3, 0), Vector3(1.7, 0.6, 2.2), 0.08, C_STONE_D)
		_bc(b, K, Vector3(0, 4.3, 0), Vector3(1.0, 7.4, 1.3), 0.08, C_WOOD_D)
		for kk in 3:   # demir bantlar
			_flat(b, K, Vector3(0, 1.4 + kk * 2.2, 0), Vector3(1.05, 0.12, 1.35), Color(0.15, 0.15, 0.16))
		# kapı içi fenerler (direk dibinde, gece yanar)
		var Lp := G * Transform3D(Basis(), Vector3(s * 4.6, 0, -2.6))
		_lantern_post(b, Lp, 3.4)
	_bc(b, G, Vector3(0, 4.6, 0), Vector3(15.6, 0.45, 0.7), 0.06, C_WOOD)   # nuki (alt kiriş)
	_bc(b, G, Vector3(0, 7.75, 0), Vector3(17.6, 0.7, 1.2), 0.08, C_WOOD_D)   # kabuki (üst kiriş)
	# arma levhası (iki kiriş arası, iki yüzde)
	_bc(b, G, Vector3(0, 6.15, 0), Vector3(3.0, 2.5, 0.3), 0.05, C_WOOD)
	_flat(b, G, Vector3(0, 6.15, 0.0), Vector3(3.2, 2.7, 0.22), C_WOOD_D)
	_uchiwa(b, G, Vector3(0, 6.55, 0.15), 0.62, false)
	_uchiwa(b, G * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Vector3(0, 6.55, 0.15), 0.62, false)
	_gable(b, G * Transform3D(Basis(), Vector3(0, 8.1, 0)), 8.4, 0.7, 1.8, 0.9, 0.4, C_WALLCAP)


# ---------------------------------------------------------------- sokak, fenerler, direkler

static func _paths(b: Builder, x: float, n: float) -> void:
	for ring in [[78.0, 7.0], [112.0, 7.0]]:
		var r: float = ring[0]
		var wdt: float = ring[1]
		var step := 4.0
		var a := 0.0
		while a < 360.0:
			var mid := a + step * 0.5
			var L := 2.0 * PI * r * step / 360.0 + 0.4
			var lx := x + r * sin(deg_to_rad(mid))
			var ln := n + r * cos(deg_to_rad(mid))
			var g := _gnd(b, lx, ln, L * 0.5)
			var G := _frame(b, lx, ln, g.y, mid + 180.0)
			_flat(b, G, Vector3(0, 0.03, 0), Vector3(L, 0.06, wdt), C_PATH.darkened(0.03 * float(int(a / step) % 3)))
			_flat(b, G, Vector3(0, 0.04, wdt * 0.5 - 0.15), Vector3(L, 0.06, 0.3), C_STONE)   # kenar taşı
			_flat(b, G, Vector3(0, 0.04, -wdt * 0.5 + 0.15), Vector3(L, 0.06, 0.3), C_STONE)
			a += step
	# kapıdan iç halkaya radyal cadde
	var r0 := 81.0
	var r1 := 125.0
	var k := 0
	var rr := r0
	while rr < r1:
		var seg := minf(6.0, r1 - rr)
		var rc := rr + seg * 0.5
		var lx := x + rc * sin(deg_to_rad(45.0))
		var ln := n + rc * cos(deg_to_rad(45.0))
		var g := _gnd(b, lx, ln, seg * 0.5)
		var G := _frame(b, lx, ln, g.y, 45.0 + 180.0)
		_flat(b, G, Vector3(0, 0.035, 0), Vector3(9.0, 0.06, seg + 0.2), C_PATH.darkened(0.03 * float(k % 3)))
		for sx in [-1.0, 1.0]:
			_flat(b, G, Vector3(sx * 4.35, 0.045, 0), Vector3(0.3, 0.06, seg + 0.2), C_STONE)
		rr += seg
		k += 1


## Arma fenerli direk: kare ahşap direk, kol, asılı kâğıt fener (gece yanar) + fener yüzünde arma
static func _lantern_post(b: Builder, F: Transform3D, hgt: float) -> void:
	_bx(b, F, Vector3(0, hgt * 0.5, 0), Vector3(0.22, hgt, 0.22), 0.0, C_WOOD)
	b._collide_cyl(F * Vector3(0, hgt * 0.5, 0), 0.12, hgt)
	_bx(b, F, Vector3(0.4, hgt - 0.15, 0), Vector3(0.9, 0.14, 0.14), 0.0, C_WOOD_D)
	var c := Vector3(0.7, hgt - 0.75, 0)
	_flat(b, F, c + Vector3(0, 0.42, 0), Vector3(0.02, 0.3, 0.02), C_WOOD_D)
	_pr(b, F, "cyl", c, Vector3(0.46, 0.66, 0.46), MB.SHOJI_LIT, 8)
	_pr(b, F, "cyl", c + Vector3(0, 0.36, 0), Vector3(0.36, 0.07, 0.36), C_WOOD_D, 8)
	_pr(b, F, "cyl", c + Vector3(0, -0.36, 0), Vector3(0.36, 0.07, 0.36), C_WOOD_D, 8)
	_uchiwa(b, F, c + Vector3(0, 0.05, 0.23), 0.11, false)


static func _lamps(b: Builder, x: float, n: float) -> void:
	for i in 12:
		var a := i * 30.0
		var lx := x + 84.0 * sin(deg_to_rad(a))
		var ln := n + 84.0 * cos(deg_to_rad(a))
		var g := _gnd(b, lx, ln, 0.5)
		_lantern_post(b, _frame(b, lx, ln, g.y, a + 180.0), 3.9)


## Ahşap elektrik direkleri + sarkık teller (ref: katliam gecesi sokakları)
static func _poles(b: Builder, x: float, n: float) -> void:
	var tops := []
	var a := 10.0
	while a < 360.0:
		if absf(a - 45.0) < 12.0:
			tops.append(null)   # kapı ağzı: tel yok
			a += 20.0
			continue
		var lx := x + 117.0 * sin(deg_to_rad(a))
		var ln := n + 117.0 * cos(deg_to_rad(a))
		var g := _gnd(b, lx, ln, 0.5)
		var F := _frame(b, lx, ln, g.y, a + 180.0)
		_pr(b, F, "cyl", Vector3(0, 4.5, 0), Vector3(0.32, 9.0, 0.32), C_WOOD.darkened(0.1), 8)
		b._collide_cyl(F * Vector3(0, 4.5, 0), 0.16, 9.0)
		_flat(b, F, Vector3(0, 8.4, 0), Vector3(2.2, 0.14, 0.14), C_WOOD_D, Basis(Vector3.UP, PI * 0.5))   # travers (teğet)
		for s in [-1.0, 1.0]:
			_pr(b, F, "cyl", Vector3(0, 8.55, s * 0.9), Vector3(0.1, 0.16, 0.1), C_WHITE.darkened(0.1), 6)   # izolatör
		tops.append([F * Vector3(0, 8.6, -0.9), F * Vector3(0, 8.6, 0.9)])
		a += 20.0
	var Loft = LazyFx.g("Loft")
	for i in tops.size():
		var p0 = tops[i]
		var p1 = tops[(i + 1) % tops.size()]
		if p0 == null or p1 == null:
			continue
		for wi in 2:
			var w0: Vector3 = p0[wi]
			var w1: Vector3 = p1[wi]
			var pts := []
			var rr := []
			for k in 5:
				var t := k / 4.0
				pts.append(w0.lerp(w1, t) - Vector3(0, 0.9 * 4.0 * t * (1.0 - t), 0))
				rr.append(0.025)
			Loft.tube(b._mb(w0, 1.0), pts, rr, Color(0.08, 0.08, 0.08), 3, 1, false, false)

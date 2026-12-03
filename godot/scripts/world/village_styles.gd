class_name VillageStyles
extends RefCounted
## Köy mimarileri: her köyün kendine has ev tipleri (Builder ile, yerel uzay: x doğu, y yukarı, n kuzey; yaw 0 = ön güney).
## Builder.house() bu fonksiyonları stile göre çağırır; köyler (build_sites) ve mezralar (poi_builder/roadside) ortak kullanır.

const DARK := Color(0.12, 0.1, 0.09)
const WOOD := Color(0.42, 0.29, 0.18)


## ---------------------------------------------------------------- Suna (referans): kumtaşı rengi, şişkin "su kabağı" gövdeli evler; gövdeyi saran
## kalın bantlar ve bantlarda sıra sıra yuvarlak köşeli yarık pencereler; bir kısmı kat kat daralan bantlı kuleler; tepede küçük kubbe başlıklar.
static func suna_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c = Color(0.84, 0.68, 0.44).lerp(Color(0.78, 0.7, 0.5), rng.randf()).darkened(rng.randf_range(0.0, 0.1))
	var band = c.darkened(0.16)
	var d = minf(wdt, dep) * 0.95
	var gourd = rng.randf() < 0.55
	var top: float
	if gourd:
		# kısa taban + şişkin gövde (yassı küre) + gövdeyi saran bantlar ve yarık pencereler
		var hb = floors * 3.6 + 3.0
		b.cyl(Vector3(x, 1.2, n), d * 0.8, 2.4, c.darkened(0.06), true, 12)
		var cy = 2.2 + hb * 0.5
		b.sphere(Vector3(x, cy, n), Vector3(d, hb, d), c, 12, true)   # binlerce ev: düşük dilim (Suna 14M üçgendi)
		for k in 3:
			var t = -0.32 + k * 0.32
			var y = cy + t * hb
			var rr = d * 0.5 * sqrt(maxf(0.05, 1.0 - 4.0 * t * t)) + 0.15
			_band(b, x, n, y, rr, band, yaw, rng, k == 1)
		top = cy + hb * 0.5
		b.dome(Vector3(x, top - 0.6, n), d * 0.38, 1.4, c.lightened(0.05), 10)
	else:
		# kat kat daralan bantlı kule (her kademe silindir + bant + yarıklar)
		var tiers = clampi(floors, 2, 4)
		var y = 0.0
		var dd = d
		for t in tiers:
			var th = 4.2
			b.cyl(Vector3(x, y + th * 0.5, n), dd, th, c.lightened(0.02 * (t % 2)), true, 14)
			_band(b, x, n, y + th * 0.62, dd * 0.5 + 0.12, band, yaw, rng, true)
			b.cyl(Vector3(x, y + th, n), dd + 0.5, 0.35, band, false, 14)
			y += th
			dd *= 0.84
		top = y
		b.dome(Vector3(x, top, n), dd * 1.05, dd * 0.42, c.lightened(0.05), 12)
	# kapı (kemerli), kumaş tente, çatıda su deposu / anten
	# kapı tabanın yüzeyinde: su kabağı evde taban gövdeden dar (çap d*0.8), kule ilk kademesi tam çap
	var fo = Builder.rot(0, -(d * 0.4 if gourd else d * 0.5) + 0.02, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.0, yaw, "suna", rng)
	if rng.randf() < 0.45:
		var aw = [Color(0.75, 0.25, 0.2), Color(0.25, 0.45, 0.6), Color(0.85, 0.65, 0.25), Color(0.55, 0.35, 0.55)][rng.randi() % 4]
		var ao = Builder.rot(0, -d * 0.5 - 1.3, yaw)
		b.box(Vector3(x + ao.x, 3.4, n + ao.y), Vector3(4.2, 0.12, 2.4), aw, yaw, false, Vector3(-14, 0, 0))
	if rng.randf() < 0.4:
		b.cyl(Vector3(x, top + 1.0, n), 0.25, 2.0, DARK, false, 6)


## Suna bandı: gövdeyi saran kalın kuşak + üstünde yuvarlak köşeli yarık pencere sırası
static func _band(b: Builder, x: float, n: float, y: float, r: float, col: Color, yaw: float, rng: RandomNumberGenerator, windows: bool) -> void:
	b.cyl(Vector3(x, y, n), r * 2.0 + 0.3, 1.1, col, false, 14)
	if not windows:
		return
	var cnt = maxi(6, int(TAU * r / 2.2))
	for k in cnt:
		var a = yaw + 360.0 * k / cnt
		var o = Builder.rot(0, r + 0.18, a)
		b.box(Vector3(x + o.x, y, n + o.y), Vector3(0.95, 0.6, 0.2), DARK, a, false)


## ---------------------------------------------------------------- Kiri (referans): yüksek, pembe-gri tuğla tonlu silindir kuleler; dikey sıralı koyu yarık
## pencereler; üstte renkli (mavi / mor / pembe) geniş başlık bandı, çoğunun tepesinde yeşillik (çatı bahçesi); alçak geniş yuvarlak yapılar da var.
static func kiri_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c = Color(0.74, 0.64, 0.62).lerp(Color(0.68, 0.66, 0.68), rng.randf()).darkened(rng.randf_range(0.0, 0.12))
	# ref (anime/manga Kiri): soluk gri-pembe gövdeler, başlıklar kırık tonlu (gri-mavi / kızıl-kahve), çoğunun tepesi bahçe
	var cap = [Color(0.42, 0.46, 0.56), Color(0.5, 0.32, 0.32), Color(0.56, 0.5, 0.52), Color(0.4, 0.5, 0.54)][rng.randi() % 4]
	var roll = rng.randf()
	if roll < 0.2:
		_kiri_block(b, x, n, wdt, dep, floors, yaw, rng, c)
		return
	if roll < 0.32:
		_kiri_hut(b, x, n, minf(wdt, dep), yaw, rng, c)
		return
	var low = roll < 0.42
	var d = minf(wdt, dep) * (1.0 if low else rng.randf_range(0.78, 0.95))   # kısa kenar: kule yuvasından taşıp komşusunun içine geçmesin
	var hgt = 5.0 if low else (floors + rng.randi_range(2, 5)) * 4.0
	b.cyl(Vector3(x, hgt * 0.5, n), d, hgt, c, true, 18)
	# tuğla dokusu izi: ince koyu yatay derzler
	var y = 1.6
	while y < hgt - 0.5:
		b.cyl(Vector3(x, y, n), d + 0.06, 0.06, c.darkened(0.14), false, 18)
		y += 1.6
	# dikey sıralı yarık pencereler
	if not low:
		var cols_n = maxi(3, int(d * 0.5))
		for k in cols_n:
			var a = yaw + 360.0 * k / cols_n + rng.randf_range(-6, 6)
			var o = Builder.rot(0, d * 0.5 + 0.05, a)
			var fy = 3.0
			while fy < hgt - 2.0:
				b.box(Vector3(x + o.x, fy, n + o.y), Vector3(1.3, 0.42, 0.2), Color(0.18, 0.16, 0.18), a, false)
				fy += 2.0
	# başlık: geniş renkli bant + üstünde yeşillik ya da kubbe
	b.cyl(Vector3(x, hgt + 0.7, n), d + 1.0, 1.4, cap, true, 18)   # katı: tepeye çıkan başlığın içine gömülmesin
	b.cyl(Vector3(x, hgt + 1.45, n), d + 1.2, 0.2, cap.darkened(0.2), true, 18)
	if low:
		b.cyl(Vector3(x, hgt + 1.3, n), d * 0.9, 0.2, Color(0.82, 0.84, 0.86), false, 18)
	elif rng.randf() < 0.85:
		for k in 5:   # çatı bahçesi: çalı kümeleri
			var a = rng.randf() * TAU
			var rr = rng.randf_range(0.0, d * 0.3)
			b.sphere(Vector3(x + cos(a) * rr, hgt + 2.2 + rng.randf_range(0, 0.6), n + sin(a) * rr), Vector3(d * 0.45, d * 0.3, d * 0.45), Color(0.24, 0.44, 0.24).lightened(rng.randf_range(0, 0.1)), 8)
	else:
		b.dome(Vector3(x, hgt + 1.5, n), d + 0.4, d * 0.3, cap.lightened(0.08), 16)
	var fo = Builder.rot(0, -d * 0.5 - 0.05, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.0, yaw, "kiri", rng)


## Kiri apartman bloğu (ref: yüksek dikdörtgen kule, yatay pencere şeritleri, düz bahçe çatı)
static func _kiri_block(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator, c: Color) -> void:
	var w0 = minf(wdt, 18.0) * 0.9
	var d0 = minf(dep, 14.0) * 0.9
	var hgt = (floors + rng.randi_range(3, 6)) * 3.6
	b.box(Vector3(x, hgt * 0.5, n), Vector3(w0, hgt, d0), c, yaw)
	var y = 3.0
	while y < hgt - 1.5:
		for side in [-1.0, 1.0]:   # ön ve arka yüzde yatay pencere şeridi
			var o = Builder.rot(0, side * (d0 * 0.5 + 0.06), yaw)
			b.box(Vector3(x + o.x, y, n + o.y), Vector3(w0 * 0.86, 1.1, 0.15), Color(0.2, 0.19, 0.22), yaw, false)
		for side in [-1.0, 1.0]:
			var o2 = Builder.rot(side * (w0 * 0.5 + 0.06), 0, yaw)
			b.box(Vector3(x + o2.x, y, n + o2.y), Vector3(0.15, 1.1, d0 * 0.8), Color(0.2, 0.19, 0.22), yaw, false)
		y += 3.6
	b.box(Vector3(x, hgt + 0.4, n), Vector3(w0 + 0.6, 0.8, d0 + 0.6), c.darkened(0.15), yaw)
	for k in 4:
		var o3 = Builder.rot(rng.randf_range(-w0, w0) * 0.3, rng.randf_range(-d0, d0) * 0.3, yaw)
		b.sphere(Vector3(x + o3.x, hgt + 1.6, n + o3.y), Vector3(w0 * 0.4, 2.6, d0 * 0.4), Color(0.26, 0.44, 0.25).lightened(rng.randf() * 0.1), 8)
	var fo = Builder.rot(0, -d0 * 0.5 - 0.05, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.0, yaw, "kiri", rng)


## Kiri yuvarlak kulübe (ref: alçak iki kademeli beyaz yuvarlak yapı, koyu bant, basık kubbe)
static func _kiri_hut(b: Builder, x: float, n: float, d: float, yaw: float, rng: RandomNumberGenerator, c: Color) -> void:
	var w = Color(0.86, 0.85, 0.82)
	b.cyl(Vector3(x, 2.4, n), d, 4.8, w, true, 18)
	b.cyl(Vector3(x, 4.6, n), d + 0.4, 0.8, Color(0.3, 0.28, 0.3), false, 18)
	b.cyl(Vector3(x, 6.6, n), d * 0.7, 3.6, w.darkened(0.04), true, 18)
	b.cyl(Vector3(x, 8.3, n), d * 0.7 + 0.3, 0.5, Color(0.3, 0.28, 0.3), false, 18)
	b.dome(Vector3(x, 8.4, n), d * 0.66, d * 0.16, w.lightened(0.04), 16)
	var cnt = maxi(4, int(d * 0.6))
	for k in cnt:
		var a = yaw + 360.0 * k / cnt
		var o = Builder.rot(0, d * 0.5 + 0.05, a)
		b.box(Vector3(x + o.x, 2.8, n + o.y), Vector3(1.2, 1.0, 0.2), Color(0.2, 0.2, 0.24), a, false)
	var fo = Builder.rot(0, -d * 0.5 - 0.05, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.0, yaw, "kiri", rng)


## ---------------------------------------------------------------- Iwa (referans): gri taştan kovan / basamaklı koni evler; silindir gövde, üstünde
## kademe kademe daralan halkalardan koni çatı, tepede küçük renkli başlık; bir kısmı yarık pencereli dar taş kule; evler arası teller.
static func iwa_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c = Color(0.56, 0.55, 0.52).lerp(Color(0.6, 0.55, 0.48), rng.randf()).darkened(rng.randf_range(0.0, 0.14))
	var capc = [Color(0.45, 0.32, 0.55), Color(0.6, 0.3, 0.22), Color(0.4, 0.42, 0.48)][rng.randi() % 3]
	var tower = rng.randf() < 0.3
	var d = maxf(wdt, dep) * (0.6 if tower else 0.95)
	var hgt = (floors + (3 if tower else 0)) * 3.8
	b.cyl(Vector3(x, hgt * 0.5, n), d, hgt, c, true, 16)
	for f in int(hgt / 3.8):
		b.cyl(Vector3(x, f * 3.8 + 3.8, n), d + 0.5, 0.3, c.darkened(0.18), false, 16)   # kat bandı
		var cnt = maxi(3, int(d * 0.45))
		for k in cnt:
			var a = yaw + 360.0 * k / cnt + f * 25.0
			var o = Builder.rot(0, d * 0.5 + 0.05, a)
			b.box(Vector3(x + o.x, f * 3.8 + 2.0, n + o.y), Vector3(0.9, 1.0, 0.2), DARK, a, false)
	# basamaklı koni çatı: daralan taş halkalar
	var rings = 5 if not tower else 3
	var y = hgt
	for k in rings:
		var rd = (d + 1.2) * (1.0 - float(k) / rings * 0.85)
		b.cyl(Vector3(x, y + 0.45, n), rd, 0.9, c.lightened(0.04 * (k % 2)) if k < rings - 1 else c, true, 16)   # tüm kademeler katı (çatının içine geçiliyordu)
		y += 0.9
	b.cone(Vector3(x, y + 0.7, n), d * 0.3, 1.4, capc, 10)
	var fo = Builder.rot(0, -d * 0.5 - 0.05, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.0, yaw, "iwa", rng)


## ---------------------------------------------------------------- Ame: koyu sanayi blokları, borular, ışıklı pencere ızgarası, anten
static func ame_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c = Color(0.36, 0.38, 0.41).darkened(rng.randf_range(0.0, 0.12))
	var fl = floors + rng.randi_range(1, 4)
	var hgt = fl * 4.0
	b.box(Vector3(x, hgt * 0.5, n), Vector3(wdt, hgt, dep), c, yaw)
	for f in fl:
		b.box(Vector3(x, f * 4.0 + 4.0, n), Vector3(wdt + 0.3, 0.25, dep + 0.3), c.darkened(0.2), yaw, false)
		var cnt = maxi(2, int(wdt / 2.4))
		for k in cnt:
			var lx = -wdt * 0.5 + (k + 0.5) * wdt / cnt
			var lit = rng.randf() < 0.3
			var o = Builder.rot(lx, -dep * 0.5 - 0.04, yaw)
			b.box(Vector3(x + o.x, f * 4.0 + 2.2, n + o.y), Vector3(0.9, 1.3, 0.15), Color(0.95, 0.8, 0.45) if lit else Color(0.14, 0.16, 0.2), yaw, false)
	for k in 2:
		var o = Builder.rot((wdt * 0.5 + 0.5) * (1 if k == 0 else -1), rng.randf_range(-dep * 0.3, dep * 0.3), yaw)
		b.cyl(Vector3(x + o.x, hgt * 0.5, n + o.y), 0.8, hgt + 2.0, Color(0.32, 0.33, 0.35), false, 8)
	b.cyl(Vector3(x, hgt + 3.0, n), 0.2, 6.0, Color(0.25, 0.25, 0.27), false, 6)
	b.box(Vector3(x, hgt + 0.6, n), Vector3(wdt * 0.5, 1.2, dep * 0.5), c.darkened(0.1), yaw, false)
	var fo = Builder.rot(0, -dep * 0.5 - 0.04, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.0, yaw, "ame", rng)


## ---------------------------------------------------------------- Kusa (ref refs/kusa/Kusagakure.png — anime Kusa hastanesi): yıpranmış bej-gri beton,
## alçak (1-3 kat) bloklar, kat bantları, açık çerçeveli bölmeli pencereler, kiremit kırmızısı saçaklı çatılar ya da düz çatı + korkuluk;
## bir kısmında dar kule ve yuvarlak "草" armalı levha. Konoha'nın ahşap kasaba evleri / tuğla kuleleri Kusa'da yok.
const KUSA_WALL := [Color(0.62, 0.58, 0.5), Color(0.58, 0.55, 0.49), Color(0.66, 0.6, 0.5), Color(0.55, 0.52, 0.47), Color(0.6, 0.54, 0.45)]
const KUSA_ROOF := [Color(0.5, 0.26, 0.21), Color(0.45, 0.24, 0.2), Color(0.55, 0.3, 0.22), Color(0.4, 0.25, 0.22)]
static func kusa_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c: Color = KUSA_WALL[rng.randi() % KUSA_WALL.size()].darkened(rng.randf_range(0.0, 0.06))
	var rc: Color = KUSA_ROOF[rng.randi() % KUSA_ROOF.size()]
	var fl := clampi(floors - 1, 1, 3)
	var FH := 3.8
	var hgt := fl * FH + 0.6
	var bw := wdt * 0.92
	var bd := dep * 0.9
	b.box(Vector3(x, 0.3, n), Vector3(bw + 0.4, 0.6, bd + 0.4), c.darkened(0.25), yaw)                 # taş kaide
	b.box(Vector3(x, hgt * 0.5 + 0.3, n), Vector3(bw, hgt, bd), c, yaw)
	var frame := c.lightened(0.32)
	var glass := Color(0.22, 0.28, 0.33)
	for f in fl:
		var fy := 0.6 + f * FH
		if f > 0:
			b.box(Vector3(x, fy, n), Vector3(bw + 0.25, 0.3, bd + 0.25), c.darkened(0.14), yaw, false)   # kat bandı
		# ön ve arka yüz pencereleri (kapı ortada, zemin katta kapı yanları)
		var cnt := maxi(2, int(bw / 3.6))
		for side in [-1.0, 1.0]:
			for k in cnt:
				var lx := -bw * 0.5 + (k + 0.5) * bw / cnt
				if f == 0 and side < 0.0 and absf(lx) < 1.8:
					continue
				var o := Builder.rot(lx, side * (bd * 0.5 + 0.05), yaw)
				var wy := fy + 2.0
				b.box(Vector3(x + o.x, wy, n + o.y), Vector3(2.0, 1.7, 0.16), frame, yaw, false)
				var o2 := Builder.rot(lx, side * (bd * 0.5 + 0.12), yaw)
				b.box(Vector3(x + o2.x, wy, n + o2.y), Vector3(1.6, 1.32, 0.08), glass, yaw, false)
				b.box(Vector3(x + o2.x, wy, n + o2.y), Vector3(0.1, 1.32, 0.12), frame, yaw, false)      # bölme kayıtları
				b.box(Vector3(x + o2.x, wy, n + o2.y), Vector3(1.6, 0.1, 0.12), frame, yaw, false)
		# yan yüzde tek dar pencere
		for side in [-1.0, 1.0]:
			var o := Builder.rot(side * (bw * 0.5 + 0.05), 0.0, yaw)
			b.box(Vector3(x + o.x, fy + 2.0, n + o.y), Vector3(0.16, 1.5, 1.1), frame, yaw, false)
	var top := hgt + 0.3
	if rng.randf() < 0.3:
		# düz çatı: kalın başlık + alçak korkuluk + su deposu
		b.box(Vector3(x, top + 0.25, n), Vector3(bw + 0.5, 0.5, bd + 0.5), c.darkened(0.2), yaw, false)
		for side in [-1.0, 1.0]:
			var o := Builder.rot(0, side * (bd * 0.5 + 0.1), yaw)
			b.box(Vector3(x + o.x, top + 0.9, n + o.y), Vector3(bw + 0.4, 0.8, 0.25), c.darkened(0.1), yaw, false)
		var tk := Builder.rot(bw * 0.25, 0, yaw)
		b.cyl(Vector3(x + tk.x, top + 1.6, n + tk.y), 1.8, 2.2, Color(0.5, 0.48, 0.44), false, 10)
	else:
		# saçaklı kırma çatı: çatı mertekleri boyunca saçak kalınlığı, mahya
		var rh := minf(bw, bd) * 0.32 + 0.8
		b.box(Vector3(x, top + 0.12, n), Vector3(bw + 1.6, 0.24, bd + 1.6), rc.darkened(0.25), yaw, false)   # saçak altı
		b.roof(Vector3(x, top + 0.2, n), Vector3(bw + 1.4, rh, bd + 1.4), rc, yaw)
	# YIPRANMIŞLIK (ref ep 431: lekeli, çatlak sıvalı eski beton; 医 kulesi yalnız hastanede -> evlerden kaldırıldı 2026-12-02):
	# pencere altlarından inen kir izleri, saçak altı koyu şerit, duvar dibinde yosun kuşağı, çatlaklar
	var stain := c.darkened(0.2).lerp(Color(0.3, 0.32, 0.26), 0.25)
	var moss := Color(0.3, 0.38, 0.22)
	for side in [-1.0, 1.0]:
		var cnt2 := maxi(2, int(bw / 3.6))
		for f in fl:
			for k in cnt2:
				if rng.randf() < 0.45:
					continue
				var lx := -bw * 0.5 + (k + 0.5) * bw / cnt2 + rng.randf_range(-0.5, 0.5)
				var sh := rng.randf_range(0.8, 2.2)
				var o := Builder.rot(lx, side * (bd * 0.5 + 0.02), yaw)
				b.box(Vector3(x + o.x, 0.6 + f * FH + 1.15 - sh * 0.5, n + o.y), Vector3(rng.randf_range(0.5, 1.2), sh, 0.03), stain.darkened(rng.randf() * 0.1), yaw, false)
		var oe := Builder.rot(0, side * (bd * 0.5 + 0.025), yaw)
		b.box(Vector3(x + oe.x, top - 0.35, n + oe.y), Vector3(bw, 0.5, 0.03), stain.darkened(0.08), yaw, false)   # saçak altı kiri
		b.box(Vector3(x + oe.x, 0.85, n + oe.y), Vector3(bw + 0.1, rng.randf_range(0.35, 0.7), 0.03), moss.darkened(rng.randf() * 0.15), yaw, false)   # yosun
		if rng.randf() < 0.6:   # çatlak: kırık çizgi (iki parça)
			var cx := rng.randf_range(-bw * 0.35, bw * 0.35)
			var cy := rng.randf_range(1.5, hgt - 0.5)
			var oc := Builder.rot(cx, side * (bd * 0.5 + 0.035), yaw)
			b.box(Vector3(x + oc.x, cy, n + oc.y), Vector3(0.06, 1.1, 0.02), c.darkened(0.45), yaw, false, Vector3(0, 0, rng.randf_range(-35, 35)))
			var oc2 := Builder.rot(cx + 0.25, side * (bd * 0.5 + 0.035), yaw)
			b.box(Vector3(x + oc2.x, cy - 0.8, n + oc2.y), Vector3(0.05, 0.7, 0.02), c.darkened(0.45), yaw, false, Vector3(0, 0, rng.randf_range(-40, 40)))
	for side in [-1.0, 1.0]:   # yan duvarların yosunu
		var os := Builder.rot(side * (bw * 0.5 + 0.025), 0, yaw)
		b.box(Vector3(x + os.x, 0.85, n + os.y), Vector3(0.03, rng.randf_range(0.35, 0.7), bd + 0.1), moss.darkened(rng.randf() * 0.15), yaw, false)
	# AVLU (ref ep 431: ev önünde iki direk arası çamaşır ipi + asılı çamaşır, köşelerde çalı)
	if rng.randf() < 0.4:
		var ly := -bd * 0.5 - rng.randf_range(3.0, 4.5)
		var lw := minf(bw, 7.0)
		for sx in [-1.0, 1.0]:
			var op := Builder.rot(sx * lw * 0.5, ly, yaw)
			b.box(Vector3(x + op.x, 1.15, n + op.y), Vector3(0.12, 2.3, 0.12), Color(0.36, 0.28, 0.2), yaw)
		var orp := Builder.rot(0, ly, yaw)
		b.box(Vector3(x + orp.x, 2.2, n + orp.y), Vector3(lw, 0.03, 0.03), Color(0.25, 0.22, 0.2), yaw, false)
		var cols := [Color(0.85, 0.84, 0.8), Color(0.5, 0.55, 0.62), Color(0.62, 0.5, 0.4), Color(0.4, 0.45, 0.36)]
		var u := -lw * 0.5 + 0.5
		while u < lw * 0.5 - 0.5:
			var cw := rng.randf_range(0.5, 0.9)
			var oc3 := Builder.rot(u + cw * 0.5, ly, yaw)
			b.box(Vector3(x + oc3.x, 2.2 - 0.4, n + oc3.y), Vector3(cw, rng.randf_range(0.55, 0.9), 0.03), cols[rng.randi() % cols.size()], yaw, false)
			u += cw + rng.randf_range(0.15, 0.6)
	for k in rng.randi_range(1, 3):   # köşe çalıları
		var sxk := -1.0 if rng.randf() < 0.5 else 1.0
		var snk := -1.0 if rng.randf() < 0.6 else 1.0
		var ob := Builder.rot(sxk * (bw * 0.5 + rng.randf_range(0.6, 1.4)), snk * (bd * 0.5 + rng.randf_range(0.2, 1.2)), yaw)
		var bsz := rng.randf_range(1.0, 1.8)
		var bcol := Color(0.24, 0.34, 0.17).darkened(rng.randf() * 0.15)
		b.sphere(Vector3(x + ob.x, bsz * 0.35, n + ob.y), Vector3(bsz * 1.3, bsz * 0.9, bsz * 1.2), bcol, 8)
		b.sphere(Vector3(x + ob.x + 0.4, bsz * 0.5, n + ob.y + 0.3), Vector3(bsz * 0.9, bsz * 0.7, bsz * 0.9), bcol.lightened(0.06), 8)
	var fo := Builder.rot(0, -bd * 0.5 - 0.04, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.6, yaw, "kusa", rng)


## ---------------------------------------------------------------- Taki (ref refs/taki/Takigakure_Head_Residence.png + anime ep 54-56,
## Shippuden 'Fū' sahneleri): sıcak kahve ahşap tahta duvarlar (yatay tahta + koyu dikmeler), alçak taş/ahşap ayaklar üstünde
## yükseltilmiş taban, önde boydan boya korkuluklu veranda ve basamak, dikey çıtalı koyu pencereler; pembe-kızıl kiremit
## kırma çatı, kenarı geniş saçaklı; bazı evlerde köşede sivri dört yüzlü küçük kule çatısı (lider evindeki gibi), mahyada
## yosun; nemli orman köyü: duvar dibinde yosun, saçaktan sarkan sarmaşık, köşede eğrelti/çalı.
const TAKI_WOOD := [Color(0.55, 0.38, 0.25), Color(0.5, 0.35, 0.23), Color(0.6, 0.43, 0.29), Color(0.46, 0.33, 0.22)]
const TAKI_ROOF := [Color(0.74, 0.4, 0.38), Color(0.7, 0.36, 0.36), Color(0.78, 0.45, 0.42), Color(0.62, 0.32, 0.32)]
static func taki_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c: Color = TAKI_WOOD[rng.randi() % TAKI_WOOD.size()].darkened(rng.randf_range(0.0, 0.06))
	var rc: Color = TAKI_ROOF[rng.randi() % TAKI_ROOF.size()].darkened(rng.randf_range(0.0, 0.05))
	var post := c.darkened(0.35)
	var fl := clampi(floors - 2, 1, 2)
	var FH := 3.6
	var bw := minf(wdt * 0.82, 14.0)
	var bd := minf(dep * 0.7, 10.0)
	var lift := 0.9   # yükseltilmiş taban
	var hgt := fl * FH
	var P := func(lx: float, ln: float, y: float) -> Vector3:
		var o := Builder.rot(lx, ln, yaw)
		return Vector3(x + o.x, y, n + o.y)
	# ayaklar + taban
	for sx in [-0.45, 0.0, 0.45]:
		for sn in [-0.45, 0.45]:
			b.box(P.call(sx * bw, sn * bd, lift * 0.5), Vector3(0.5, lift, 0.5), Color(0.45, 0.43, 0.4), yaw, false)
	b.box(P.call(0, -1.0, lift - 0.1), Vector3(bw + 0.6, 0.2, bd + 2.6), post, yaw)   # taban + veranda tahtası (önde 2 m)
	b.box(P.call(0, 0, lift + hgt * 0.5), Vector3(bw, hgt, bd), c, yaw)
	# yatay tahta çizgileri + köşe/ara dikmeler
	for side in [-1.0, 1.0]:
		var yy := lift + 0.45
		while yy < lift + hgt - 0.2:
			b.box(P.call(0, side * (bd * 0.5 + 0.02), yy), Vector3(bw, 0.05, 0.03), c.darkened(0.22), yaw, false)
			yy += 0.45
		var cnt := maxi(2, int(bw / 3.4))
		for k in cnt + 1:
			var lx := -bw * 0.5 + k * bw / cnt
			b.box(P.call(lx, side * (bd * 0.5 + 0.06), lift + hgt * 0.5), Vector3(0.28, hgt, 0.14), post, yaw, false)
		for f in fl:
			var fy := lift + f * FH
			if f > 0:
				b.box(P.call(0, side * (bd * 0.5 + 0.1), fy), Vector3(bw + 0.3, 0.22, 0.16), post, yaw, false)
			for k in cnt:
				var lx := -bw * 0.5 + (k + 0.5) * bw / cnt
				if f == 0 and side < 0.0 and absf(lx) < 1.6:
					continue   # kapı
				var wy := fy + 1.95
				b.box(P.call(lx, side * (bd * 0.5 + 0.08), wy), Vector3(1.7, 1.25, 0.06), Color(0.16, 0.13, 0.11), yaw, false)
				for q in 6:   # dikey çıtalar
					b.box(P.call(lx - 0.7 + q * 0.28, side * (bd * 0.5 + 0.12), wy), Vector3(0.06, 1.25, 0.05), post.lightened(0.1), yaw, false)
				b.box(P.call(lx, side * (bd * 0.5 + 0.14), wy - 0.68), Vector3(1.9, 0.1, 0.14), post, yaw, false)
	for side in [-1.0, 1.0]:   # yan duvarlar: dikmeler + tahta çizgileri
		var yy2 := lift + 0.45
		while yy2 < lift + hgt - 0.2:
			b.box(P.call(side * (bw * 0.5 + 0.02), 0, yy2), Vector3(0.03, 0.05, bd), c.darkened(0.22), yaw, false)
			yy2 += 0.45
	# veranda: önde boydan boya, dikmeli + korkuluk, ortada basamak
	var vn := -bd * 0.5 - 1.1
	for k in 6:
		var lx := -bw * 0.5 + 0.3 + k * (bw - 0.6) / 5.0
		b.box(P.call(lx, vn - 0.8, lift + 1.6), Vector3(0.22, 3.2, 0.22), post, yaw, false)
	for sx in [-1.0, 1.0]:
		b.box(P.call(sx * (bw * 0.25 + 0.9), vn - 0.8, lift + 0.85), Vector3(bw * 0.5 - 1.8, 0.1, 0.1), post.lightened(0.05), yaw, false)
		b.box(P.call(sx * (bw * 0.25 + 0.9), vn - 0.8, lift + 0.45), Vector3(bw * 0.5 - 1.8, 0.06, 0.06), post, yaw, false)
		var k2 := 0.0
		while k2 < bw * 0.5 - 1.9:
			b.box(P.call(sx * (1.8 + k2), vn - 0.8, lift + 0.42), Vector3(0.06, 0.85, 0.06), post, yaw, false)
			k2 += 0.45
	for st in 2:   # basamak
		b.box(P.call(0, vn - 1.25 - st * 0.4, lift - 0.35 - st * 0.3), Vector3(2.0, 0.22, 0.42), post.lightened(0.08), yaw)
	b.box(P.call(0, vn - 0.6, lift + 3.3), Vector3(bw + 0.8, 0.14, 2.6), rc.darkened(0.15), yaw, false)   # veranda saçağı
	# çatı: geniş saçaklı kırma çatı + mahya yosunu
	var rh := minf(bw, bd) * 0.45 + 1.2
	var top := lift + hgt
	b.box(P.call(0, 0, top + 0.1), Vector3(bw + 2.2, 0.2, bd + 2.2), rc.darkened(0.3), yaw, false)
	b.roof(P.call(0, 0, top + 0.18), Vector3(bw + 2.0, rh, bd + 2.0), rc, yaw)
	b.box(P.call(0, 0, top + 0.18 + rh), Vector3(bw * 0.6, 0.22, 0.4), Color(0.3, 0.4, 0.22), yaw, false)
	if rng.randf() < 0.45:   # sivri köşe kulesi
		var sx2 := -1.0 if rng.randf() < 0.5 else 1.0
		var tp: Vector3 = P.call(sx2 * (bw * 0.5 - 1.6), -bd * 0.5 + 1.6, 0.0)
		b.box(Vector3(tp.x, top + 1.6, tp.z), Vector3(3.2, 3.2, 3.2), c.lightened(0.04), yaw)
		for q in 3:
			b.box(P.call(sx2 * (bw * 0.5 - 1.6) - 0.8 + q * 0.8, -bd * 0.5 - 0.02, top + 1.7), Vector3(0.08, 1.4, 0.05), post, yaw, false)
		var cp := b.w(Vector3(tp.x, top + 3.2 + 2.6, tp.z))
		b._mb(cp).add("cone", cp, Vector3(5.0, 5.2, 5.0), rc.lightened(0.04), Vector3(0, 45 - yaw, 0), 4)
	# nem: duvar dibi yosun, saçaktan sarmaşık, eğrelti öbekleri
	var moss := Color(0.28, 0.4, 0.22)
	for side in [-1.0, 1.0]:
		b.box(P.call(0, side * (bd * 0.5 + 0.04), lift + 0.25), Vector3(bw, rng.randf_range(0.3, 0.6), 0.03), moss.darkened(rng.randf() * 0.15), yaw, false)
		for q in rng.randi_range(1, 3):
			var lx := rng.randf_range(-bw * 0.45, bw * 0.45)
			var ln := rng.randf_range(1.0, 2.6)
			b.box(P.call(lx, side * (bd * 0.5 + 1.08), top - ln * 0.5), Vector3(rng.randf_range(0.3, 0.6), ln, 0.04), moss.lightened(0.05), yaw, false)
	for k in rng.randi_range(2, 4):
		var sxk := rng.randf_range(-1.0, 1.0)
		var o2: Vector3 = P.call(sxk * (bw * 0.5 + 1.0), rng.randf_range(-bd * 0.5, bd * 0.5 + 1.0), 0.0)
		var bs := rng.randf_range(0.9, 1.6)
		b.sphere(Vector3(o2.x, bs * 0.3, o2.z), Vector3(bs * 1.4, bs * 0.7, bs * 1.4), Color(0.2, 0.36, 0.18).darkened(rng.randf() * 0.15), 8)
	var fo := Builder.rot(0, -bd * 0.5 - 0.04, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, lift, yaw, "kusa", rng)


## ---------------------------------------------------------------- Oto (ref refs/oto/Otogakure.png: kayalık sivri tepelerin
## arasındaki tapınak yapısı — koyu kahve ahşap iskelet, krem sıva paneller, kızıl kafesli balkon bandı, koyu arduvaz kıvrık
## saçaklı çatı; köy aslında sığınaklar ağı: evler alçak, sıkışık, taş kaideli, kapalı). Yer yer mor bez perde + 音 levhası.
const OTO_WALL := [Color(0.84, 0.8, 0.7), Color(0.8, 0.76, 0.66), Color(0.76, 0.72, 0.64)]
static func oto_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c: Color = OTO_WALL[rng.randi() % OTO_WALL.size()].darkened(rng.randf_range(0.0, 0.08))
	var tim := Color(0.36, 0.22, 0.13).darkened(rng.randf_range(0.0, 0.1))
	var rail := Color(0.62, 0.24, 0.16)
	var slate := Color(0.26, 0.26, 0.3).lightened(rng.randf_range(0.0, 0.06))
	var fl := clampi(floors - 2, 1, 2)
	var FH := 3.8
	var bw := minf(wdt * 0.85, 15.0)
	var bd := minf(dep * 0.75, 11.0)
	var hgt := fl * FH
	var P := func(lx: float, ln: float, y: float) -> Vector3:
		var o := Builder.rot(lx, ln, yaw)
		return Vector3(x + o.x, y, n + o.y)
	b.box(P.call(0, 0, 0.45), Vector3(bw + 0.6, 0.9, bd + 0.6), Color(0.42, 0.4, 0.38), yaw)   # taş kaide
	b.box(P.call(0, 0, 0.9 + hgt * 0.5), Vector3(bw, hgt, bd), c, yaw)
	for side in [-1.0, 1.0]:   # ahşap iskelet: dikmeler + kat kirişleri + çaprazsız paneller
		var cnt := maxi(2, int(bw / 3.0))
		for k in cnt + 1:
			var lx := -bw * 0.5 + k * bw / cnt
			b.box(P.call(lx, side * (bd * 0.5 + 0.05), 0.9 + hgt * 0.5), Vector3(0.26, hgt, 0.12), tim, yaw, false)
		for f in fl + 1:
			b.box(P.call(0, side * (bd * 0.5 + 0.06), 0.9 + f * FH), Vector3(bw + 0.2, 0.24, 0.14), tim, yaw, false)
		for f in fl:
			var fy := 0.9 + f * FH
			for k in cnt:
				var lx := -bw * 0.5 + (k + 0.5) * bw / cnt
				if f == 0 and side < 0.0 and absf(lx) < 1.6:
					continue
				if (k + f) % 2 == 0:   # kafesli pencere
					b.box(P.call(lx, side * (bd * 0.5 + 0.07), fy + 2.0), Vector3(1.5, 1.2, 0.05), Color(0.2, 0.16, 0.14), yaw, false)
					for q in 4:
						b.box(P.call(lx - 0.6 + q * 0.4, side * (bd * 0.5 + 0.1), fy + 2.0), Vector3(0.05, 1.2, 0.04), tim.lightened(0.15), yaw, false)
					for q in 3:
						b.box(P.call(lx, side * (bd * 0.5 + 0.1), fy + 1.6 + q * 0.4), Vector3(1.5, 0.05, 0.04), tim.lightened(0.15), yaw, false)
	for side in [-1.0, 1.0]:
		var o2: float = side * (bw * 0.5 + 0.05)
		for k in 3:
			b.box(P.call(o2, -bd * 0.5 + k * bd * 0.5, 0.9 + hgt * 0.5), Vector3(0.12, hgt, 0.26), tim, yaw, false)
	if fl >= 2:   # üst katta kızıl kafesli balkon bandı (ref)
		var by := 0.9 + FH
		b.box(P.call(0, -bd * 0.5 - 0.9, by), Vector3(bw, 0.2, 1.8), tim, yaw)
		b.box(P.call(0, -bd * 0.5 - 1.75, by + 0.55), Vector3(bw, 0.1, 0.1), rail, yaw, false)
		var k2 := -bw * 0.5 + 0.3
		while k2 < bw * 0.5:
			b.box(P.call(k2, -bd * 0.5 - 1.75, by + 0.3), Vector3(0.06, 0.5, 0.06), rail.darkened(0.15), yaw, false)
			k2 += 0.35
	# kıvrık saçaklı koyu arduvaz çatı (iki katmanlı saçak)
	var top := 0.9 + hgt
	var rh := minf(bw, bd) * 0.38 + 1.0
	b.box(P.call(0, 0, top + 0.12), Vector3(bw + 2.6, 0.24, bd + 2.6), slate.darkened(0.25), yaw, false)
	b.roof(P.call(0, 0, top + 0.24), Vector3(bw + 2.2, rh, bd + 2.2), slate, yaw)
	for sx in [-1.0, 1.0]:   # saçak ucunda yukarı kıvrılan köşeler
		for sn in [-1.0, 1.0]:
			b.box(P.call(sx * (bw * 0.5 + 1.2), sn * (bd * 0.5 + 1.2), top + 0.4), Vector3(0.7, 0.2, 0.7), slate.darkened(0.15), yaw, false, Vector3(sn * 14.0, 0, -sx * 14.0))
	b.box(P.call(0, 0, top + 0.24 + rh), Vector3(bw * 0.7, 0.3, 0.45), slate.darkened(0.3), yaw, false)
	if rng.randf() < 0.35:   # mor bez perde (noren) + 音
		b.box(P.call(0, -bd * 0.5 - 0.2, 2.6), Vector3(2.0, 0.9, 0.04), Color(0.38, 0.26, 0.5), yaw, false)
		b.kanji(P.call(0, -bd * 0.5 - 0.24, 2.6), "音", 0.5, Color(0.92, 0.9, 0.95), yaw)
	var fo := Builder.rot(0, -bd * 0.5 - 0.04, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.9, yaw, "kusa", rng)


## ---------------------------------------------------------------- Yu (ref refs/yu/Yugakure.PNG + Narutopedia: "köyün her yanında
## kaplıca oteli"; hediyelik dükkânı pas kahve oluklu çatılı, kırmızı bez afişli): ryokan tarzı 2-3 katlı ev — koyu kahve ahşap
## iskelet + krem sıva, her katın önünde korkuluklu ahşap balkon ve katlar arasında kiremit saçak, kırma çatı (koyu yeşil-gri ya da
## pas kahve), kapıda ♨/湯 yazılı lacivert noren ve iki kırmızı fener; bazılarında hamam bacası.
static func yu_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c := Color(0.88, 0.84, 0.74).darkened(rng.randf_range(0.0, 0.08))
	var tim := Color(0.34, 0.22, 0.14).darkened(rng.randf_range(0.0, 0.1))
	var rcs := [Color(0.3, 0.36, 0.32), Color(0.5, 0.3, 0.2), Color(0.28, 0.3, 0.34)]
	var rc: Color = rcs[rng.randi() % rcs.size()]
	var fl := clampi(floors - 1, 2, 3)
	var FH := 3.4
	var bw := minf(wdt * 0.85, 16.0)
	var bd := minf(dep * 0.75, 11.0)
	var hgt := fl * FH
	var P := func(lx: float, ln: float, y: float) -> Vector3:
		var o := Builder.rot(lx, ln, yaw)
		return Vector3(x + o.x, y, n + o.y)
	b.box(P.call(0, 0, 0.3), Vector3(bw + 0.4, 0.6, bd + 0.4), Color(0.5, 0.48, 0.45), yaw)
	b.box(P.call(0, 0, 0.6 + hgt * 0.5), Vector3(bw, hgt, bd), c, yaw)
	var cnt := maxi(2, int(bw / 3.2))
	for side in [-1.0, 1.0]:
		for k in cnt + 1:
			b.box(P.call(-bw * 0.5 + k * bw / cnt, side * (bd * 0.5 + 0.05), 0.6 + hgt * 0.5), Vector3(0.24, hgt, 0.12), tim, yaw, false)
		for f in fl:
			var fy := 0.6 + f * FH
			b.box(P.call(0, side * (bd * 0.5 + 0.06), fy + 0.1), Vector3(bw + 0.2, 0.22, 0.14), tim, yaw, false)
			for k in cnt:
				var lx := -bw * 0.5 + (k + 0.5) * bw / cnt
				if f == 0 and side < 0.0 and absf(lx) < 1.6:
					continue
				b.box(P.call(lx, side * (bd * 0.5 + 0.07), fy + 1.9), Vector3(1.8, 1.4, 0.05), Color(0.95, 0.9, 0.72), yaw, false)   # shoji (gece içeriden yanar)
				for q in 3:
					b.box(P.call(lx - 0.6 + q * 0.6, side * (bd * 0.5 + 0.1), fy + 1.9), Vector3(0.04, 1.4, 0.04), tim, yaw, false)
	# ön yüz: üst katlarda balkon + korkuluk, katlar arası kiremit saçak
	for f in range(1, fl):
		var fy := 0.6 + f * FH
		b.box(P.call(0, -bd * 0.5 - 0.7, fy), Vector3(bw, 0.18, 1.4), tim, yaw)
		b.box(P.call(0, -bd * 0.5 - 1.35, fy + 0.6), Vector3(bw, 0.08, 0.08), tim.lightened(0.1), yaw, false)
		var k2 := -bw * 0.5 + 0.2
		while k2 < bw * 0.5:
			b.box(P.call(k2, -bd * 0.5 - 1.35, fy + 0.3), Vector3(0.05, 0.6, 0.05), tim, yaw, false)
			k2 += 0.4
		b.box(P.call(0, -bd * 0.5 - 0.6, fy - 0.35), Vector3(bw + 0.6, 0.14, 1.6), rc.darkened(0.1), yaw, false, Vector3(-14, 0, 0))   # saçak
	var top := 0.6 + hgt
	var rh := minf(bw, bd) * 0.36 + 1.0
	b.box(P.call(0, 0, top + 0.12), Vector3(bw + 2.0, 0.24, bd + 2.0), rc.darkened(0.25), yaw, false)
	b.roof(P.call(0, 0, top + 0.24), Vector3(bw + 1.8, rh, bd + 1.8), rc, yaw)
	# kapı: lacivert noren (湯) + iki kırmızı fener
	b.box(P.call(0, -bd * 0.5 - 0.12, 2.3), Vector3(2.4, 1.0, 0.04), Color(0.16, 0.2, 0.36), yaw, false)
	b.kanji(P.call(0, -bd * 0.5 - 0.16, 2.3), "湯" if rng.randf() < 0.6 else "♨", 0.55, Color(0.95, 0.95, 0.92), yaw)
	for sx in [-1.0, 1.0]:
		var lp: Vector3 = P.call(sx * 1.8, -bd * 0.5 - 0.35, 2.4)
		b.box(lp + Vector3(0, 0.55, 0), Vector3(0.04, 0.3, 0.04), Color(0.15, 0.12, 0.1), yaw, false)
		b.sphere(lp, Vector3(0.5, 0.7, 0.5), Color(0.996, 0.302, 0.302), 8)
	if rng.randf() < 0.22:   # hamam bacası
		var cp: Vector3 = P.call(bw * 0.3, bd * 0.2, top + rh * 0.5 + 3.5)
		b.cyl(cp, 1.4, 7.0 + rh, Color(0.55, 0.32, 0.24), false, 10)
		b.cyl(cp + Vector3(0, 3.6 + rh * 0.5, 0), 1.7, 0.4, Color(0.3, 0.2, 0.16), false, 10)
	var fo := Builder.rot(0, -bd * 0.5 - 0.04, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.6, yaw, "kusa", rng)


## ---------------------------------------------------------------- Shimo (kaynak yok — Narutopedia: Ayaz Ülkesi, Sıcak Su ile Yıldırım
## arasında soğuk ülke; köyün adı "kırağıda gizlenen", tekniği Shimogakure no Jutsu = havayı dondurup kırağı sisi): alt kat kaba gri
## taş, üst kat koyu katranlı ahşap; dik çatı, üstünde ince mavi-beyaz kırağı katmanı, saçaktan buz sarkıtları; taş baca; sıcak
## sarı yanan küçük pencereler (soğukta içerisi sıcak); yan duvarda odun yığını, köşede kırağılı kar öbeği.
static func shimo_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var stone := Color(0.5, 0.52, 0.55).darkened(rng.randf_range(0.0, 0.1))
	var tar := Color(0.24, 0.2, 0.18).lightened(rng.randf_range(0.0, 0.06))
	var slate := Color(0.22, 0.24, 0.28)
	var frost := Color(0.86, 0.92, 0.98)
	var bw := minf(wdt * 0.85, 14.0)
	var bd := minf(dep * 0.75, 10.0)
	var two := floors >= 3
	var P := func(lx: float, ln: float, y: float) -> Vector3:
		var o := Builder.rot(lx, ln, yaw)
		return Vector3(x + o.x, y, n + o.y)
	b.box(P.call(0, 0, 1.8), Vector3(bw, 3.6, bd), stone, yaw)
	for side in [-1.0, 1.0]:   # taş sıra çizgileri
		for q in 5:
			b.box(P.call(0, side * (bd * 0.5 + 0.02), 0.5 + q * 0.7), Vector3(bw, 0.05, 0.03), stone.darkened(0.25), yaw, false)
	var top := 3.6
	if two:
		b.box(P.call(0, 0, 3.6 + 1.7), Vector3(bw, 3.4, bd), tar, yaw)
		for side in [-1.0, 1.0]:
			var k := -bw * 0.5
			while k <= bw * 0.5:
				b.box(P.call(k, side * (bd * 0.5 + 0.04), 5.3), Vector3(0.18, 3.4, 0.08), tar.darkened(0.3), yaw, false)
				k += 1.6
		top = 7.0
	var warm := Color(0.996, 0.749, 0.502)
	var cnt := maxi(2, int(bw / 3.4))
	for side in [-1.0, 1.0]:
		for k in cnt:
			var lx := -bw * 0.5 + (k + 0.5) * bw / cnt
			if side < 0.0 and absf(lx) < 1.5:
				continue
			for fy in ([2.0, 5.4] if two else [2.0]):
				b.box(P.call(lx, side * (bd * 0.5 + 0.06), fy), Vector3(1.0, 0.9, 0.05), warm if rng.randf() < 0.6 else Color(0.18, 0.2, 0.24), yaw, false)
				b.box(P.call(lx, side * (bd * 0.5 + 0.09), fy), Vector3(0.06, 0.9, 0.05), tar, yaw, false)
				b.box(P.call(lx, side * (bd * 0.5 + 0.1), fy - 0.5), Vector3(1.2, 0.08, 0.14), frost, yaw, false)   # pencere altı kırağı
	var rh := minf(bw, bd) * 0.55 + 1.2
	b.roof(P.call(0, 0, top), Vector3(bw + 1.6, rh, bd + 1.4), slate, yaw)
	b.roof(P.call(0, 0, top + 0.18), Vector3(bw + 1.7, rh, bd + 1.5), frost, yaw)
	for side in [-1.0, 1.0]:   # buz sarkıtları
		for k in int(bw / 0.9):
			var lx := -bw * 0.5 + 0.4 + k * 0.9
			var ln := rng.randf_range(0.4, 1.2)
			var wi := b.w(P.call(lx, side * (bd * 0.5 + 0.75), top - ln * 0.5 + 0.1))
			b._mb(wi).add("cone", wi, Vector3(0.18, ln, 0.18), Color(0.8, 0.9, 1.0), Vector3(180, 0, 0), 5)
	var cp: Vector3 = P.call(bw * 0.3, bd * 0.15, top + rh * 0.6)
	b.box(cp, Vector3(1.2, rh + 2.0, 1.2), stone.darkened(0.1), yaw, false)
	b.box(cp + Vector3(0, rh * 0.5 + 1.05, 0), Vector3(1.4, 0.15, 1.4), frost, yaw, false)
	var wo: Vector3 = P.call(bw * 0.5 + 0.8, 0, 0.8)   # odun yığını
	b.box(wo, Vector3(1.2, 1.6, bd * 0.6), Color(0.45, 0.32, 0.2), yaw, false)
	b.box(wo + Vector3(0, 0.85, 0), Vector3(1.3, 0.1, bd * 0.62), frost, yaw, false)
	var so: Vector3 = P.call(-bw * 0.5 - 1.4, -bd * 0.3, 0)
	b.dome(so, rng.randf_range(2.0, 3.4), rng.randf_range(0.5, 1.0), Color(0.92, 0.95, 1.0), 10)
	var fo := Builder.rot(0, -bd * 0.5 - 0.04, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.0, yaw, "snow", rng)


## ---------------------------------------------------------------- Tani (kaynak yok — Narutopedia: Nehirler Ülkesi'nin vadi köyü):
## kanyon tabanının toprak renkli evleri — kaba taş kaide, oker-toprak sıva, koyu ahşap dikme ve kirişler, alçak geniş saçaklı
## kahve ahşap pul (shingle) çatı, üstünde taş ağırlıklar (vadi rüzgârı); kapı önünde hasır gölgelik, duvar dibinde testi ve sepet.
static func tani_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c := Color(0.72, 0.58, 0.42).lerp(Color(0.62, 0.5, 0.38), rng.randf()).darkened(rng.randf_range(0.0, 0.08))
	var tim := Color(0.3, 0.2, 0.13)
	var sh := Color(0.42, 0.3, 0.2).darkened(rng.randf_range(0.0, 0.12))
	var fl := clampi(floors - 1, 1, 2)
	var bw := minf(wdt * 0.88, 14.0)
	var bd := minf(dep * 0.8, 10.0)
	var hgt := fl * 3.4
	var P := func(lx: float, ln: float, y: float) -> Vector3:
		var o := Builder.rot(lx, ln, yaw)
		return Vector3(x + o.x, y, n + o.y)
	b.box(P.call(0, 0, 0.35), Vector3(bw + 0.5, 0.7, bd + 0.5), Color(0.5, 0.46, 0.4), yaw)
	b.box(P.call(0, 0, 0.7 + hgt * 0.5), Vector3(bw, hgt, bd), c, yaw)
	for side in [-1.0, 1.0]:
		for k in 3:
			b.box(P.call(-bw * 0.5 + k * bw * 0.5, side * (bd * 0.5 + 0.05), 0.7 + hgt * 0.5), Vector3(0.3, hgt, 0.12), tim, yaw, false)
		b.box(P.call(0, side * (bd * 0.5 + 0.06), 0.7 + hgt - 0.2), Vector3(bw + 0.2, 0.28, 0.14), tim, yaw, false)
		if fl > 1:
			b.box(P.call(0, side * (bd * 0.5 + 0.06), 0.7 + 3.4), Vector3(bw + 0.2, 0.22, 0.14), tim, yaw, false)
		var cnt := maxi(2, int(bw / 3.5))
		for f in fl:
			for k in cnt:
				var lx := -bw * 0.5 + (k + 0.5) * bw / cnt
				if f == 0 and side < 0.0 and absf(lx) < 1.5:
					continue
				b.box(P.call(lx, side * (bd * 0.5 + 0.07), 0.7 + f * 3.4 + 1.8), Vector3(1.1, 0.9, 0.05), Color(0.16, 0.13, 0.1), yaw, false)
				for q in 3:
					b.box(P.call(lx - 0.35 + q * 0.35, side * (bd * 0.5 + 0.1), 0.7 + f * 3.4 + 1.8), Vector3(0.05, 0.9, 0.04), tim, yaw, false)
	var top := 0.7 + hgt
	var rh := minf(bw, bd) * 0.28 + 0.8
	b.box(P.call(0, 0, top + 0.1), Vector3(bw + 3.0, 0.2, bd + 3.0), sh.darkened(0.25), yaw, false)
	b.roof(P.call(0, 0, top + 0.2), Vector3(bw + 2.8, rh, bd + 2.8), sh, yaw)
	for side in [-1.0, 1.0]:   # pul sıraları + taş ağırlıklar
		for q in 3:
			b.box(P.call(0, side * (bd * 0.5 + 1.2 - q * (bd * 0.5 + 1.2) / 3.0), top + 0.35 + q * rh / 3.2), Vector3(bw + 2.8, 0.06, 0.1), sh.darkened(0.3), yaw, false)
		for q in 3:
			b.sphere(P.call(-bw * 0.3 + q * bw * 0.3, side * (bd * 0.25), top + 0.3 + rh * 0.55), Vector3(0.6, 0.45, 0.6), Color(0.5, 0.48, 0.44), 6)
	var ao: Vector3 = P.call(0, -bd * 0.5 - 1.3, 2.5)   # hasır gölgelik
	b.box(ao, Vector3(3.2, 0.1, 2.4), Color(0.72, 0.62, 0.38), yaw, false, Vector3(12, 0, 0))
	for sx in [-1.0, 1.0]:
		b.box(P.call(sx * 1.5, -bd * 0.5 - 2.4, 1.25), Vector3(0.14, 2.5, 0.14), tim, yaw, false)
	for q in rng.randi_range(1, 3):   # testi / sepet
		var po: Vector3 = P.call(rng.randf_range(-bw * 0.45, bw * 0.45), -bd * 0.5 - 0.5, 0.0)
		if absf(po.distance_to(P.call(0, -bd * 0.5, 0.0))) < 1.4:
			continue
		if q % 2 == 0:
			b.cyl(po + Vector3(0, 0.35, 0), 0.6, 0.7, Color(0.62, 0.38, 0.24), false, 8)
		else:
			b.cyl(po + Vector3(0, 0.25, 0), 0.7, 0.5, Color(0.66, 0.54, 0.32), false, 8)
	var fo := Builder.rot(0, -bd * 0.5 - 0.04, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.7, yaw, "kusa", rng)


## ---------------------------------------------------------------- Nami (ref refs/nami/Land_of_Waves.png: kıyı kasabası — sık, pas kırmızısı
## kiremit çatılar; ilk bölümlerde Gatō'nun baskısıyla yoksullaşmış balıkçı kasabası): rüzgâr ve tuzla grileşmiş tahta duvarlar
## (yatay kaplama), pas kırmızısı kiremit çatı, kapı önünde balık ağı / sepet, yer yer yamalı tahta, saçak altında kuruyan balık.
static func nami_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c := Color(0.56, 0.5, 0.44).lerp(Color(0.48, 0.42, 0.36), rng.randf()).darkened(rng.randf_range(0.0, 0.08))
	var tim := Color(0.3, 0.24, 0.2)
	var rc := Color(0.66, 0.3, 0.2).lerp(Color(0.56, 0.28, 0.22), rng.randf())
	var fl := clampi(floors - 1, 1, 2)
	var bw := minf(wdt * 0.88, 13.0)
	var bd := minf(dep * 0.8, 10.0)
	var hgt := fl * 3.3
	var P := func(lx: float, ln: float, y: float) -> Vector3:
		var o := Builder.rot(lx, ln, yaw)
		return Vector3(x + o.x, y, n + o.y)
	b.box(P.call(0, 0, 0.25), Vector3(bw + 0.3, 0.5, bd + 0.3), Color(0.42, 0.4, 0.38), yaw)
	b.box(P.call(0, 0, 0.5 + hgt * 0.5), Vector3(bw, hgt, bd), c, yaw)
	for side in [-1.0, 1.0]:
		var yy := 0.8
		while yy < 0.5 + hgt:
			b.box(P.call(0, side * (bd * 0.5 + 0.02), yy), Vector3(bw, 0.05, 0.03), c.darkened(0.22), yaw, false)
			yy += 0.38
		for k in 3:
			b.box(P.call(-bw * 0.5 + k * bw * 0.5, side * (bd * 0.5 + 0.05), 0.5 + hgt * 0.5), Vector3(0.22, hgt, 0.1), tim, yaw, false)
		for q in rng.randi_range(0, 2):   # yamalı tahta
			b.box(P.call(rng.randf_range(-bw * 0.4, bw * 0.4), side * (bd * 0.5 + 0.06), rng.randf_range(1.0, hgt)), Vector3(rng.randf_range(0.8, 1.6), 0.5, 0.04), c.lightened(0.12), yaw, false, Vector3(0, 0, rng.randf_range(-8, 8)))
		var cnt := maxi(2, int(bw / 3.6))
		for f in fl:
			for k in cnt:
				var lx := -bw * 0.5 + (k + 0.5) * bw / cnt
				if f == 0 and side < 0.0 and absf(lx) < 1.4:
					continue
				b.box(P.call(lx, side * (bd * 0.5 + 0.06), 0.5 + f * 3.3 + 1.8), Vector3(1.1, 0.9, 0.05), Color(0.18, 0.16, 0.14), yaw, false)
				b.box(P.call(lx, side * (bd * 0.5 + 0.09), 0.5 + f * 3.3 + 1.8), Vector3(0.05, 0.9, 0.05), tim, yaw, false)
	var top := 0.5 + hgt
	var rh := minf(bw, bd) * 0.36 + 0.9
	b.box(P.call(0, 0, top + 0.1), Vector3(bw + 1.8, 0.2, bd + 1.8), rc.darkened(0.3), yaw, false)
	b.roof(P.call(0, 0, top + 0.2), Vector3(bw + 1.6, rh, bd + 1.6), rc, yaw)
	for side in [-1.0, 1.0]:   # kiremit sıraları
		for q in 4:
			b.box(P.call(0, side * (bd * 0.5 + 0.8 - q * (bd * 0.5 + 0.8) / 4.0), top + 0.3 + q * rh / 4.2), Vector3(bw + 1.6, 0.07, 0.12), rc.darkened(0.25), yaw, false)
	if rng.randf() < 0.5:   # saçak altında kuruyan balıklar
		b.box(P.call(0, -bd * 0.5 - 0.7, top - 0.4), Vector3(bw * 0.6, 0.04, 0.04), tim, yaw, false)
		var k2 := -bw * 0.28
		while k2 < bw * 0.28:
			b.box(P.call(k2, -bd * 0.5 - 0.7, top - 0.75), Vector3(0.12, 0.6, 0.05), Color(0.66, 0.62, 0.55), yaw, false)
			k2 += 0.35
	if rng.randf() < 0.5:   # duvara asılı balık ağı
		b.box(P.call(bw * 0.25, -bd * 0.5 - 0.07, 1.6), Vector3(2.2, 1.8, 0.02), Color(0.42, 0.44, 0.36), yaw, false)
	for q in rng.randi_range(1, 2):
		b.cyl(P.call(rng.randf_range(-bw * 0.4, bw * 0.4), -bd * 0.5 - 0.6, 0.3), 0.7, 0.6, Color(0.6, 0.5, 0.3), false, 8)
	var fo := Builder.rot(0, -bd * 0.5 - 0.04, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.5, yaw, "kusa", rng)


## ---------------------------------------------------------------- Kumo (referans): kaya sütunları arasında yukarı doğru genişleyen kase biçimli,
## yeşilimsi beyaz katlı yapılar (ters kesik koni kademeleri, kenarda korkuluk), bir kısmı mavi kubbeli yuvarlak kule.
static func kumo_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var c = Color(0.66, 0.72, 0.62).lerp(Color(0.86, 0.87, 0.84), rng.randf()).darkened(rng.randf_range(0.0, 0.08))
	var blue = Color(0.22, 0.45, 0.72).lightened(rng.randf_range(-0.06, 0.08))
	var d = maxf(wdt, dep) * 0.9
	if rng.randf() < 0.55:
		# kase kademeleri: her kademe aşağıda dar, yukarıda geniş (ters kesik koni) + kenar bandı + korkuluk
		var tiers = clampi(floors, 2, 4)
		var y = 0.0
		var dd = d * 0.6
		b.cyl(Vector3(x, 1.5, n), dd, 3.0, c.darkened(0.1), true, 18)
		y = 3.0
		for t in tiers:
			var th = 3.6
			var wp = b.w(Vector3(x, y + th * 0.5, n))
			b._mb(wp).add("frustum", wp, Vector3(dd + t * 2.4 + 2.4, th, dd + t * 2.4 + 2.4), c.lightened(0.03 * (t % 2)), Vector3(180, 0, 0), 20)
			b.frustum_shape(wp, (dd + t * 2.4 + 2.4) * 0.36, (dd + t * 2.4 + 2.4) * 0.5, th)   # ters kesik koni: altta dar
			b.cyl(Vector3(x, y + th, n), dd + t * 2.4 + 2.8, 0.35, c.darkened(0.2), false, 20)
			for k in 10:
				var a = yaw + k * 36.0
				var o = Builder.rot(0, (dd + t * 2.4 + 2.6) * 0.5, a)
				b.box(Vector3(x + o.x, y + th + 0.6, n + o.y), Vector3(0.12, 1.0, 0.12), Color(0.4, 0.42, 0.4), 0, false)
			var cnt = maxi(4, int(dd * 0.6))
			for k in cnt:
				var a = yaw + 360.0 * k / cnt
				var o = Builder.rot(0, (dd + t * 2.4 + 1.6) * 0.5, a)
				b.box(Vector3(x + o.x, y + th * 0.45, n + o.y), Vector3(1.2, 0.8, 0.2), Color(0.16, 0.22, 0.28), a, false)
			y += th
	else:
		var hgt = floors * 4.0 + 1.0
		b.frustum(Vector3(x, hgt * 0.5, n), d, hgt, c, true, 16)
		b.cyl(Vector3(x, hgt * 0.62, n), d * 0.95, 0.5, blue, false, 16)
		b.cyl(Vector3(x, hgt + 0.25, n), d * 0.85, 0.5, blue.darkened(0.15), true, 16)
		b.dome(Vector3(x, hgt + 0.5, n), d * 0.8, d * 0.35, blue, 16)
		for f in floors:
			var cnt = maxi(3, int(d * 0.5))
			for k in cnt:
				var a = yaw + 360.0 * k / cnt
				var o = Builder.rot(0, d * 0.42 * (1.0 - 0.14 * (f * 4.0 + 2.2) / hgt) + 0.1, a)
				b.disc(Vector3(x + o.x, f * 4.0 + 2.2, n + o.y), 1.2, 0.2, Color(0.16, 0.24, 0.35), a + 180.0, 10)
	var fo = Builder.rot(0, -d * 0.3 - 0.05, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.0, yaw, "kumo", rng)


## ---------------------------------------------------------------- Kar: ahşap ev, kalın karlı çatı, saçak buzları, odun yığını
static func snow_house(b: Builder, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> void:
	var wood = Color(0.48, 0.34, 0.22).darkened(rng.randf_range(0.0, 0.2))
	var snow = Color(0.95, 0.97, 1.0)
	floors = mini(floors, 2)
	var hgt = floors * 3.8
	b.box(Vector3(x, 0.4, n), Vector3(wdt + 0.4, 0.8, dep + 0.4), Color(0.5, 0.5, 0.52), yaw)
	b.box(Vector3(x, hgt * 0.5 + 0.8, n), Vector3(wdt, hgt, dep), wood, yaw)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var o = Builder.rot(sx * wdt * 0.5, sz * dep * 0.5, yaw)
			b.box(Vector3(x + o.x, hgt * 0.5 + 0.8, n + o.y), Vector3(0.4, hgt, 0.4), wood.darkened(0.3), yaw, false)
	var cnt = maxi(1, int(wdt / 3.0))
	for f in floors:
		for k in cnt:
			var lx = -wdt * 0.5 + (k + 0.5) * wdt / cnt
			var o = Builder.rot(lx, -dep * 0.5 - 0.05, yaw)
			b.box(Vector3(x + o.x, f * 3.8 + 2.6, n + o.y), Vector3(1.2, 1.2, 0.2), Color(0.95, 0.82, 0.5) if rng.randf() < 0.4 else Color(0.2, 0.25, 0.32), yaw, false)
	# dik çatı + üstünde kalın kar + saçak
	b.roof(Vector3(x, hgt + 0.8, n), Vector3(wdt + 2.2, 4.2, dep + 1.6), Color(0.3, 0.25, 0.22), yaw)
	b.roof(Vector3(x, hgt + 1.15, n), Vector3(wdt + 2.4, 4.0, dep + 1.8), snow, yaw)
	for k in 6:
		var lx = -wdt * 0.5 + k * wdt / 5.0
		var o = Builder.rot(lx, -dep * 0.5 - 0.9, yaw)
		var wi = b.w(Vector3(x + o.x, hgt + 0.45, n + o.y))
		b._mb(wi).add("cone", wi, Vector3(0.25, 0.8, 0.25), Color(0.85, 0.92, 1.0), Vector3(180, 0, 0), 5)
	var fo = Builder.rot(0, -dep * 0.5 - 0.05, yaw)
	DoorKit.door(b, x + fo.x, n + fo.y, 0.8, yaw, "snow", rng)
	# yan duvara dayalı odun yığını + kar yığını
	var wo = Builder.rot(wdt * 0.5 + 0.8, 0, yaw)
	b.box(Vector3(x + wo.x, 0.8, n + wo.y), Vector3(1.2, 1.6, dep * 0.6), Color(0.45, 0.32, 0.2), yaw, false)
	b.dome(Vector3(x - wo.x * 1.2, 0, n - wo.y * 1.2), 3.0, 0.8, snow, 10)


## ---------------------------------------------------------------- uçuşan sis / bulut kartları (Kiri sisi, Kumo bulutları)
static var _mist_mat: StandardMaterial3D
static func _mist_material() -> void:
	if _mist_mat == null:
		_mist_mat = StandardMaterial3D.new()
		_mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mist_mat.albedo_texture = FX.tex_soft
		_mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_mist_mat.billboard_keep_scale = true
		_mist_mat.vertex_color_use_as_albedo = true
		_mist_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		_mist_mat.distance_fade_min_distance = 10.0
		_mist_mat.distance_fade_max_distance = 60.0
		_mist_mat.disable_receive_shadows = true


static func mist(b: Builder, count: int, rmin: float, rmax: float, ymin: float, ymax: float, size: float, rng: RandomNumberGenerator, alpha := 0.32, col := Color(0.92, 0.95, 1.0)) -> void:
	if not is_instance_valid(b.root):
		return
	_mist_material()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q = QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = _mist_mat
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		var a = rng.randf() * TAU
		var r = rng.randf_range(rmin, rmax)
		var s = size * rng.randf_range(0.6, 1.4)
		var p = b.w(Vector3(r * sin(a), rng.randf_range(ymin, ymax), r * cos(a))) - b.root.global_position
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s * 1.8, s, s)), p))
		mm.set_instance_color(i, Color(col.r, col.g, col.b, alpha * rng.randf_range(0.6, 1.0)))
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = b.view_dist
	b.root.add_child(mi)


## Belirli noktalara sis kartları (Kumo: kaya iğnelerinin belini saran bulut kuşakları). pts: yerel Vector3 listesi
static func mist_points(b: Builder, pts: Array, size: float, rng: RandomNumberGenerator, alpha := 0.4, col := Color(0.95, 0.97, 1.0)) -> void:
	if not is_instance_valid(b.root) or pts.is_empty():
		return
	_mist_material()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q = QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = _mist_mat
	mm.mesh = q
	mm.instance_count = pts.size()
	for i in pts.size():
		var s = size * rng.randf_range(0.7, 1.3)
		var p = b.w(pts[i]) - b.root.global_position
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s * 2.2, s, s)), p))
		mm.set_instance_color(i, Color(col.r, col.g, col.b, alpha * rng.randf_range(0.7, 1.0)))
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = b.view_dist
	b.root.add_child(mi)


## Işık huzmeleri (Taki ref: dev ağacın tacından göle inen soluk ışık şeritleri): çapraz iki yumuşak kart, eğik
static var _shaft_mat: StandardMaterial3D
static func light_shafts(b: Builder, pts: Array, length: float, width: float, rng: RandomNumberGenerator, col := Color(0.85, 1.0, 0.95, 0.16)) -> void:
	if not is_instance_valid(b.root):
		return
	if _shaft_mat == null:
		_shaft_mat = StandardMaterial3D.new()
		_shaft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shaft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shaft_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_shaft_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shaft_mat.albedo_texture = FX.tex_soft
		_shaft_mat.vertex_color_use_as_albedo = true
		_shaft_mat.disable_receive_shadows = true
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q = QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = _shaft_mat
	mm.mesh = q
	mm.instance_count = pts.size() * 2
	for i in pts.size():
		var yaw = rng.randf() * TAU
		var tilt = deg_to_rad(rng.randf_range(12, 22))
		var L = length * rng.randf_range(0.7, 1.15)
		var base = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
		var p = b.w(pts[i]) - b.root.global_position
		for k in 2:
			var bb = base * Basis(Vector3.UP, PI * 0.5 * k) * Basis.from_scale(Vector3(width, L, 1.0))
			mm.set_instance_transform(i * 2 + k, Transform3D(bb, p))
			mm.set_instance_color(i * 2 + k, Color(col.r, col.g, col.b, col.a * rng.randf_range(0.6, 1.0)))
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = b.view_dist
	b.root.add_child(mi)


## ---------------------------------------------------------------- basit su yüzeyi (göl/kanal), yarı saydam
static var _water_mat: Material
static var _water_mats := {}
static func water(b: Builder, p: Vector3, size: Vector2, yaw := 0.0, tint := Color(0, 0, 0, 0)) -> void:
	if not is_instance_valid(b.root):
		return
	if _water_mat == null:
		_water_mat = WaterWaves.flat_water_mat(Color(0.22, 0.5, 0.62, 0.82))   # jutsu / adım dalgaları derede de görünür
	var mat = _water_mat
	if tint.a > 0.0:   # köye özel su rengi (Ame: koyu, ıslak sokak suyu)
		if not _water_mats.has(tint):
			var wm = WaterWaves.flat_water_mat(tint)
			wm.set_shader_parameter("spec", 0.35)   # ıslak sokak: gökyüzünü ayna gibi yansıtmaz (buz gibi beyaz görünüyordu)
			wm.set_shader_parameter("rough", 0.3)
			_water_mats[tint] = wm
		mat = _water_mats[tint]
	var mi = MeshInstance3D.new()
	var pm = PlaneMesh.new()
	pm.size = size
	pm.material = mat
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = b.view_dist
	b.root.add_child(mi)
	mi.global_position = b.w(p)
	mi.rotation.y = deg_to_rad(-yaw)
	Game.add_water_mesh(mi, size)


## ---------------------------------------------------------------- asma köprü: tahta + iki ip korkuluk (a -> b, yerel)
static func rope_bridge(b: Builder, a: Vector3, c: Vector3, width := 3.0, sag := 3.0) -> void:
	var seg = maxi(4, int(a.distance_to(c) / 3.0))
	var dir = c - a
	var yaw = rad_to_deg(atan2(dir.x, dir.z))
	for i in seg:
		var t0 = float(i) / seg
		var t1 = float(i + 1) / seg
		var p0 = a.lerp(c, t0) - Vector3(0, sin(t0 * PI) * sag, 0)
		var p1 = a.lerp(c, t1) - Vector3(0, sin(t1 * PI) * sag, 0)
		var m = (p0 + p1) * 0.5
		var L = p0.distance_to(p1)
		var pitch = rad_to_deg(atan2(p1.y - p0.y, Vector2(p1.x - p0.x, p1.z - p0.z).length()))
		b.box(m, Vector3(width, 0.18, L * 0.92), WOOD.lightened(0.05 * (i % 2)), yaw, true, Vector3(pitch, 0, 0))
		for sx in [-1.0, 1.0]:
			var off = Builder.rot(width * 0.5 * sx, 0, yaw)
			b.box(m + Vector3(off.x, 1.0, off.y), Vector3(0.08, 0.08, L), Color(0.6, 0.5, 0.35), yaw, false, Vector3(pitch, 0, 0))
			if i % 2 == 0:
				b.box(p0 + Vector3(off.x, 0.5, off.y), Vector3(0.06, 1.0, 0.06), Color(0.6, 0.5, 0.35), yaw, false)

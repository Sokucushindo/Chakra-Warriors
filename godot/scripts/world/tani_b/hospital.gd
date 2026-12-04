extends RefCounted
## TANI HASTANESİ — elle 3B (2026-12-05, kullanıcı buneyy.png: "Tani için hastane modelle"). build_site(b, v, 0.0) kendi
## "enter" etkileşimini kurar (kapı güneyde, n-). Kaynak görsel yok (Narutopedia Tanigakure); köyün ev diliyle (tani_b/houses.gd):
## sıkıştırılmış toprak duvar + katman çizgileri, taş temel, TAŞLARLA BASTIRILMIŞ alçak tahta çatı (sivri yok).
## Plan: uzun ana koğuş (20 x 12) + doğuda alçak şifa kanadı + önde direkli sundurma (engawa), kapı üstünde 医 levhası, beyaz noren;
## önde şifalı ot kurutma rafları (vadi otları), su fıçıları, taş fenerler; batıda kapalı ilaç ocağı (tüten baca yok, kapalı fırın).

const WALL := Color(0.8, 0.66, 0.48)
const WALL_D := Color(0.62, 0.5, 0.36)
const ROCK := Color(0.5, 0.47, 0.42)
const ROCK_D := Color(0.38, 0.35, 0.31)
const BOARD := Color(0.46, 0.43, 0.39)
const WOOD := Color(0.48, 0.34, 0.22)
const WOOD_D := Color(0.3, 0.21, 0.14)
const DARK := Color(0.07, 0.06, 0.05)
const GLOW := Color(0.98, 0.78, 0.5)
const CLOTH := Color(0.93, 0.92, 0.88)
const RED := Color(0.72, 0.2, 0.16)
const HERB := [Color(0.38, 0.5, 0.26), Color(0.52, 0.56, 0.3), Color(0.46, 0.4, 0.24)]
const DOOR_N := -8.6


static func build_site(b, v: Dictionary, _a: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	# ana koğuş
	_earth(b, 0.0, 0.0, 0.0, 20.0, 12.0, 6.2)
	_stone_roof(b, 0.0, 0.0, 6.2, 20.0, 12.0, 1.0, rng)
	# doğu şifa kanadı (alçak, geri çekik)
	_earth(b, 14.0, 1.5, 0.0, 8.0, 9.0, 4.4)
	_stone_roof(b, 14.0, 1.5, 4.4, 8.0, 9.0, 0.7, rng)
	# batı ilaç ocağı: alçak kubbe fırın (toprak), önünde odun yığını
	b.cyl(Vector3(-13.2, 1.1, 2.0), 4.6, 2.2, WALL_D, true, 14)
	b.sphere(Vector3(-13.2, 2.2, 2.0), Vector3(4.6, 2.6, 4.6), WALL_D, 14)
	b.box(Vector3(-13.2, 0.9, -0.2), Vector3(1.2, 1.1, 0.3), DARK, 0.0, false)
	for k in 5:
		b.cyl(Vector3(-15.6 + (k % 3) * 0.5, 0.25 + float(k / 3) * 0.45, -1.4), 0.4, 1.4, WOOD.darkened(0.1 * (k % 2)), false, 6)
	# pencereler: ön (kapı ekseni dışı), arka, yanlar; kanatta ön iki pencere
	for x in [-7.2, -3.8, 3.8, 7.2]:
		_win(b, Vector3(x, 3.4, -6.02), 1.6, 1.3, -1.0)
		_win(b, Vector3(x, 3.4, 6.02), 1.6, 1.3, 1.0)
	for x in [11.8, 16.2]:
		_win(b, Vector3(x, 2.6, -3.02), 1.4, 1.1, -1.0)
	for n in [-2.6, 2.6]:
		b.box(Vector3(-10.02, 3.4, n), Vector3(0.05, 1.3, 1.6), DARK, 0.0, false)
	# sundurma: önde direkler, hafif eğimli taş bastırmalı saçak, tahta döşeme
	b.box(Vector3(0, 0.25, -7.4), Vector3(14.0, 0.5, 2.8), WOOD_D)
	for k in 5:
		var px := -6.6 + k * 3.3
		b.box(Vector3(px, 2.1, -8.6), Vector3(0.3, 3.7, 0.3), WOOD, 0.0, true)
		b.box(Vector3(px, 0.15, -8.6), Vector3(0.6, 0.3, 0.6), ROCK_D, 0.0, false)
	b.box(Vector3(0, 4.05, -7.7), Vector3(14.6, 0.24, 3.4), BOARD, 0.0, false, Vector3(-10.0, 0, 0))
	b.box(Vector3(0, 4.25, -8.9), Vector3(14.6, 0.14, 0.2), WOOD_D, 0.0, false)
	for k in 12:
		b.sphere(Vector3(-6.6 + k * 1.2 + rng.randf_range(-0.12, 0.12), 4.38, -8.1), Vector3(0.5, 0.3, 0.42) * rng.randf_range(0.85, 1.1), ROCK.darkened(rng.randf() * 0.15), 5)
	# kapı: koyu açıklık, iki kanat açık, üstte beyaz noren (kırmızı 医), lento + levha
	b.box(Vector3(0, 1.7, -6.04), Vector3(2.8, 3.0, 0.08), DARK, 0.0, false)
	for s in [-1.0, 1.0]:
		b.box(Vector3(s * 2.0, 1.7, -6.1), Vector3(1.2, 3.0, 0.08), WOOD, 0.0, false)
	b.box(Vector3(0, 3.35, -6.14), Vector3(3.6, 0.3, 0.2), WOOD_D, 0.0, false)
	for k in 3:
		b.box(Vector3(-0.95 + k * 0.95, 2.7, -6.2), Vector3(0.9, 0.95, 0.03), CLOTH, 0.0, false)
	b.kanji(Vector3(0, 2.72, -6.24), "医", 0.6, RED, 0.0)
	b.box(Vector3(0, 5.2, -6.12), Vector3(2.4, 1.3, 0.14), Color(0.92, 0.88, 0.76), 0.0, false)
	b.box(Vector3(0, 5.2, -6.05), Vector3(2.7, 1.6, 0.06), WOOD_D, 0.0, false)
	b.kanji(Vector3(0, 5.2, -6.22), "医", 1.0, RED, 0.0)
	# basamak (taş)
	b.box(Vector3(0, 0.12, -9.4), Vector3(4.0, 0.24, 1.2), ROCK)
	# önde şifalı ot kurutma rafları: iki direk + üç sıra çıta, sarkan demetler
	for rx in [-10.5, 9.5]:
		for s in [-1.0, 1.0]:
			b.box(Vector3(rx + s * 2.2, 1.2, -12.5), Vector3(0.18, 2.4, 0.18), WOOD_D, 0.0, false)
		for r in 3:
			var ry := 0.9 + r * 0.6
			b.box(Vector3(rx, ry, -12.5), Vector3(4.6, 0.07, 0.07), WOOD, 0.0, false)
			for q in 6:
				var hc: Color = HERB[rng.randi() % HERB.size()]
				b.box(Vector3(rx - 1.8 + q * 0.72, ry - 0.22, -12.5), Vector3(0.22, 0.4, 0.16), hc.darkened(rng.randf() * 0.15), 0.0, false, Vector3(0, 0, rng.randf_range(-6.0, 6.0)))
		b.add_solid(b.w(Vector3(rx, 0, -12.5)), 2.4, 0.3, 0.0)
	# su fıçıları + sargı bezi sepeti (sundurma yanında)
	for q in [[7.8, -7.8], [8.6, -7.2], [-8.2, -7.6]]:
		b.cyl(Vector3(q[0], 0.55, q[1]), 0.9, 1.1, WOOD, true, 10)
		b.cyl(Vector3(q[0], 0.3, q[1]), 0.94, 0.08, WOOD_D, false, 10)
		b.cyl(Vector3(q[0], 0.85, q[1]), 0.94, 0.08, WOOD_D, false, 10)
	b.cyl(Vector3(-8.2, 1.15, -7.6), 0.7, 0.1, CLOTH, false, 10)
	# taş fenerler (yol iki yanı)
	for s in [-1.0, 1.0]:
		b.lantern(s * 3.6, -11.8)
	b.interact(Vector3(0, 0, DOOR_N), 4, "enter", "[F] Gir: %s Hastanesi" % v["name"], {"room": "hospital", "vid": v["id"], "out": b.w(Vector3(0, 0, DOOR_N - 2.4))})


## Sıkıştırılmış toprak gövde (tani_b/houses._earth ile aynı dil): taş temel + gövde + 0.6 m'de bir koyu katman çizgisi
static func _earth(b, cx: float, cz: float, y0: float, w: float, d: float, h: float) -> void:
	b.box(Vector3(cx, y0 + 0.3, cz), Vector3(w + 0.3, 0.6, d + 0.3), ROCK)
	b.box(Vector3(cx, y0 + 0.6 + (h - 0.6) * 0.5, cz), Vector3(w, h - 0.6, d), WALL)
	var y := y0 + 1.2
	while y < y0 + h - 0.2:
		for s in [-1.0, 1.0]:
			b.box(Vector3(cx, y, cz + s * (d * 0.5 + 0.02)), Vector3(w + 0.02, 0.06, 0.03), WALL.darkened(0.28), 0.0, false)
			b.box(Vector3(cx + s * (w * 0.5 + 0.02), y, cz), Vector3(0.03, 0.06, d + 0.02), WALL.darkened(0.28), 0.0, false)
		y += 0.6


## Taşlarla bastırılmış alçak beşik çatı (16°): iki levha, iki sıra bastırma çıtası, çıtalarda taşlar, alınlık üçgenleri, mahya
static func _stone_roof(b, cx: float, cz: float, y: float, w: float, d: float, over: float, rng: RandomNumberGenerator) -> void:
	var ang := 16.0
	var half := (d + over * 2.0) * 0.5
	var L := half / cos(deg_to_rad(ang))
	var h := half * tan(deg_to_rad(ang))
	var ww := w + over * 2.0
	for s in [-1.0, 1.0]:
		var c := Vector3(cx, y + h * 0.5, cz + s * half * 0.5)
		b.box(c, Vector3(ww, 0.22, L), BOARD, 0.0, true, Vector3(s * ang, 0, 0))
		var rot := Basis.from_euler(Vector3(deg_to_rad(s * ang), 0, 0))
		for k in 2:
			var off: Vector3 = rot * Vector3(0, 0.16, (k - 0.5) * L * 0.5)
			b.box(c + off, Vector3(ww, 0.12, 0.18), WOOD_D, 0.0, false, Vector3(s * ang, 0, 0))
			var nst := int(ww / 1.1)
			for q in nst:
				var x := cx - ww * 0.5 + (q + 0.5) * ww / nst + rng.randf_range(-0.15, 0.15)
				var sp: Vector3 = Vector3(x, c.y, c.z) + rot * Vector3(0, 0.3, (k - 0.5) * L * 0.5)
				b.sphere(sp, Vector3(0.55, 0.32, 0.45) * rng.randf_range(0.8, 1.15), ROCK.darkened(rng.randf() * 0.15), 5)
	for s in [-1.0, 1.0]:   # alınlık: üçgen yerine basamaklı toprak dolgu (üç ince kat)
		for t in 3:
			var hh := h * (1.0 - float(t) / 3.0)
			b.box(Vector3(cx + s * (w * 0.5 - 0.12), y + h * float(t) / 3.0 + h / 6.0, cz), Vector3(0.24, h / 3.0 + 0.02, d * hh / h), WALL, 0.0, false)
	b.box(Vector3(cx, y + h + 0.08, cz), Vector3(ww, 0.16, 0.5), WOOD_D, 0.0, false)


static func _win(b, p: Vector3, w: float, h: float, f: float) -> void:
	b.box(p, Vector3(w, h, 0.05), GLOW if absi(int(p.x * 7.0)) % 3 == 0 else DARK, 0.0, false)
	for i in 3:
		b.box(Vector3(p.x - w * 0.33 + i * w * 0.33, p.y, p.z + f * 0.05), Vector3(0.06, h, 0.05), WOOD, 0.0, false)
	b.box(Vector3(p.x, p.y + h * 0.5 + 0.08, p.z + f * 0.06), Vector3(w + 0.4, 0.16, 0.14), WOOD_D, 0.0, false)

extends RefCounted
## Kiri Ninja Akademisi — elle 3B (2026-12-05). Köyün yapı dili (köyler/Current_Kirigakure.webp): pembe-leylak tuğla gövde,
## iki ucunda tuğla silindir kule (mavi taşkın bilezik + çatı bahçesi), mor kiremit saçak kuşağı, düz teras çatı + su depoları,
## iki sıra çerçeveli cam pencere, kapı üstünde mavi daire içinde 霧 arması, taş kemerli giriş.
## Ayak izi 30 x 15 (merkez 0), kapı güneyde (Builder (0, ay, -8) = yerel f +8). build_site(b, v, ay): ay zemin farkı.

const K = preload("res://scripts/world/kiri_b/kit.gd")

const BRICK := Color(0.78, 0.69, 0.68)
const BRICK_D := Color(0.64, 0.56, 0.56)
const STONE := Color(0.68, 0.68, 0.68)
const PURPLE := Color(0.46, 0.33, 0.47)
const PURPLE_D := Color(0.32, 0.23, 0.34)
const BLUE := Color(0.36, 0.44, 0.72)
const BLUE_D := Color(0.24, 0.3, 0.5)
const GLASS := Color(0.55, 0.72, 0.85)
const FRAME := Color(0.86, 0.86, 0.84)
const DARK := Color(0.12, 0.11, 0.12)
const METAL := Color(0.62, 0.65, 0.68)


static func build_site(b, v: Dictionary, ay) -> void:
	var y0 := float(ay)
	var c := K.ctx(b, 0.0, 0.0, 0.0, y0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(v.get("id", "kiri")) + "_akademi_el")
	var HW := 10.5     # gövde yarı genişlik (kuleler ±11.5)
	var F := 6.0       # ön / arka yüz (f ±6)
	var H := 9.0
	# taş kaide (tüm ayak izi, 0.5 m, katı; kapı önünde basamak)
	K.box(c, Vector3(0, 0.25, 0), Vector3(30.0, 0.5, 14.0), STONE, 0.0, true, 0.0, 0.05)
	K.box(c, Vector3(0, 0.12, F + 1.4), Vector3(6.0, 0.24, 1.2), STONE.lightened(0.05), 0.0, true, 0.0, 0.0)
	# tuğla gövde (katı) + derzler
	K.box(c, Vector3(0, 0.5 + H * 0.5, 0), Vector3(HW * 2.0, H, F * 2.0), BRICK, 0.0, true, 0.0, 0.15)
	var y := 2.0
	while y < H:
		for s in [-1.0, 1.0]:
			K.prim(c, "box", Vector3(0, y, s * (F + 0.02)), Vector3(HW * 2.0, 0.07, 0.04), BRICK_D)
		y += 1.5
	# kat kuşağı (mavi) + mor kiremit saçak + teras korkuluğu
	for s in [-1.0, 1.0]:
		K.prim(c, "box", Vector3(0, 5.0, s * (F + 0.08)), Vector3(HW * 2.0, 0.35, 0.16), BLUE)
	K.box(c, Vector3(0, H + 0.75, 0), Vector3(HW * 2.0 + 1.6, 0.5, F * 2.0 + 1.6), PURPLE, 0.0, true, 0.0, 0.1)
	K.box(c, Vector3(0, H + 0.42, 0), Vector3(HW * 2.0 + 1.2, 0.2, F * 2.0 + 1.2), PURPLE_D, 0.0, false)
	for s in [-1.0, 1.0]:
		K.box(c, Vector3(0, H + 1.45, s * (F + 0.55)), Vector3(HW * 2.0 + 1.2, 0.9, 0.3), BRICK.lightened(0.06), 0.0, true)
		K.box(c, Vector3(s * (HW + 0.55), H + 1.45, 0), Vector3(0.3, 0.9, F * 2.0 + 1.2), BRICK.lightened(0.06), 0.0, true)
	# teras: su depoları + boru + saksı çalıları
	for k in 2:
		var tp := Vector3(-6.0 + k * 3.2, H + 1.0, -3.0)
		K.cyl(c, tp + Vector3(0, 1.3, 0), 2.2, 2.4, METAL, 12, true)
		K.prim(c, "cyl", tp + Vector3(0, 2.6, 0), Vector3(2.4, 0.15, 2.4), METAL.darkened(0.15), Vector3.ZERO, 12)
		K.rod(c, tp + Vector3(1.0, 0.4, 0), Vector3(HW + 0.3, H + 1.0, -3.0 + k * 0.6), 0.12, METAL.darkened(0.1), 6)
	for k in 4:
		K.shrubs(c, Vector3(-8.0 + k * 5.4, H + 1.0, 4.4), 1.3, 3, rng)
	# pencereler: iki kat, ön + arka (kapı aralığı boş)
	for s in [-1.0, 1.0]:
		for row in 2:
			var wy := 2.9 + row * 3.9
			var u := -HW + 1.8
			while u < HW - 1.0:
				if s > 0.0 and absf(u) < 3.0 and row == 0:
					u += 3.1
					continue
				K.prim(c, "box", Vector3(u, wy, s * (F + 0.03)), Vector3(2.1, 1.9, 0.06), FRAME)
				K.prim(c, "box", Vector3(u, wy, s * (F + 0.06)), Vector3(1.8, 1.6, 0.04), MB.WIN_KEY if (row + int(u)) % 3 == 0 else GLASS)
				K.prim(c, "box", Vector3(u, wy, s * (F + 0.08)), Vector3(0.08, 1.6, 0.03), FRAME)
				u += 3.1
	# yan yüzlerde dairesel lombozlar
	for s in [-1.0, 1.0]:
		for k in 3:
			K.prim(c, "cyl", Vector3(s * (HW + 0.03), 3.0 + k * 2.6, -2.0 + (k % 2) * 4.0), Vector3(1.1, 0.06, 1.1), DARK, Vector3(0, 0, 90), 12)
	# giriş: koyu kemerli açıklık + taş kemer taşları + sundurma
	K.prim(c, "box", Vector3(0, 0.5 + 1.6, F + 0.05), Vector3(3.4, 3.2, 0.06), DARK)
	K.prim(c, "cyl", Vector3(0, 3.7, F + 0.05), Vector3(3.4, 0.06, 3.4), DARK, Vector3(90, 0, 0), 16)
	for k in 9:
		var t := PI * (k + 0.5) / 9.0
		K.prim(c, "box", Vector3(-cos(t) * 2.2, 3.7 + sin(t) * 2.2, F + 0.2), Vector3(0.7, 0.8, 0.4), STONE.lightened(0.06), Vector3(0, 0, rad_to_deg(t) - 90.0))
	for s in [-1.0, 1.0]:
		K.box(c, Vector3(s * 2.2, 0.5 + 1.6, F + 0.2), Vector3(0.7, 3.2, 0.4), STONE, 0.0, false)
	# arma: mavi halka + 霧
	K.prim(c, "cyl", Vector3(0, 7.6, F + 0.06), Vector3(3.2, 0.06, 3.2), BLUE_D, Vector3(90, 0, 0), 24)
	K.prim(c, "cyl", Vector3(0, 7.6, F + 0.1), Vector3(2.6, 0.06, 2.6), FRAME, Vector3(90, 0, 0), 24)
	b.kanji(K.bl(c, Vector3(0, 7.6, F + 0.2)), "霧", 1.4, BLUE_D, 0.0)
	# iki uç kule: tuğla silindir + mavi taşkın bilezik + çatı bahçesi + lomboz sırası
	for s in [-1.0, 1.0]:
		var tp := Vector3(s * 11.5, 0.5, 0.0)
		var bp: Array = K.brick_prof(3.5, 3.3, 0.0, 13.5, 1.5, BRICK, BRICK_D, false)
		K.lathe(c, tp, bp[0], BRICK, 18, true, bp[1])
		K.lathe(c, tp + Vector3(0, 13.5, 0), [Vector2(3.3, 0.0), Vector2(4.3, 0.4), Vector2(4.4, 1.0), Vector2(4.2, 1.2), Vector2(0.0, 1.2)], BLUE, 18, true,
			[BLUE_D, BLUE, BLUE, BLUE.darkened(0.1), BLUE.darkened(0.1)])
		K.shrubs(c, tp + Vector3(0, 14.7, 0), 3.0, 5, rng)
		for k in 6:
			var a := 60.0 * k + 30.0
			K.prim(c, "cyl", tp + K.P(a, 3.42, 10.5), Vector3(0.9, 0.06, 0.9), DARK, Vector3(90, -a, 0), 10)
		K.prim(c, "box", tp + Vector3(0, 6.0, 3.48), Vector3(1.0, 1.6, 0.06), GLASS)
	# kapı önü fenerleri (taş kaideli)
	for s in [-1.0, 1.0]:
		var lp := Vector3(s * 4.2, 0.0, F + 2.2)
		K.box(c, lp + Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.6), STONE, 0.0, true)
		K.prim(c, "sphere", lp + Vector3(0, 1.55, 0), Vector3(0.7, 0.8, 0.7), Color(0.95, 0.88, 0.7), Vector3.ZERO, 8)
		K.prim(c, "cone", lp + Vector3(0, 2.1, 0), Vector3(1.0, 0.4, 1.0), PURPLE_D, Vector3.ZERO, 8)


## Akademi avlusunun Kiri kapısı (AcademyGrounds.dress kancası — ortak dosyada opts "gate_fn" ile çağrılır; bkz. ihtiyaç notu):
## ahşap 忍 köşkü yerine iki tuğla silindir kule (mavi taşkın bilezik + çatı bahçesi), aralarında mavi kemer kirişi, 霧 levhası.
## b: avlu Builder'ı, cx: kapı ortası x, n0: avlu güney kenarı (n), gy: zemin, hw: kapı yarı genişliği (direkler ±hw)
static func academy_gate(b, cx: float, n0: float, gy: float, hw: float) -> void:
	var c := K.ctx(b, cx, n0, 0.0, gy)
	var rng := RandomNumberGenerator.new()
	rng.seed = 905
	for sx in [-1.0, 1.0]:
		var p := Vector3(sx * (hw + 0.6), 0.0, 0.0)
		var bp: Array = K.brick_prof(1.5, 1.35, 0.0, 6.2, 1.1, BRICK, BRICK_D)
		K.lathe(c, p, bp[0], BRICK, 16, true, bp[1])
		K.lathe(c, p + Vector3(0, 4.3, 0), [Vector2(1.62, 0.0), Vector2(1.62, 0.45), Vector2(0.0, 0.45)], BLUE, 16, false)
		K.lathe(c, p + Vector3(0, 6.2, 0), [Vector2(1.8, 0.0), Vector2(1.7, 0.35), Vector2(1.2, 0.5), Vector2(0.0, 0.5)], PURPLE, 16, false)
		K.shrubs(c, p + Vector3(0, 6.7, 0), 1.0, 5, rng)
		K.box(c, p + Vector3(0, 0.2, 0), Vector3(3.4, 0.4, 3.4), STONE, 0.0, true)
		K.prim(c, "box", p + Vector3(0, 2.6, 1.52), Vector3(0.6, 0.8, 0.06), GLASS)
	# kemer kirişi (mavi, derzli) + 霧 levhası
	K.box(c, Vector3(0, 5.3, 0), Vector3(hw * 2.0 + 1.2, 0.8, 1.2), BLUE_D, 0.0, true)
	K.box(c, Vector3(0, 5.85, 0), Vector3(hw * 2.0 + 1.6, 0.3, 1.5), PURPLE, 0.0, false)
	K.prim(c, "cyl", Vector3(0, 5.3, 0.64), Vector3(1.9, 0.08, 1.9), FRAME, Vector3(90, 0, 0), 20)
	b.kanji(K.bl(c, Vector3(0, 5.3, 0.72)), "霧", 1.2, BLUE_D)
	# kapı içinde iki taş fener
	for sx in [-1.0, 1.0]:
		var q := Vector3(sx * (hw - 1.2), 0.0, -2.0)
		K.box(c, q + Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.5), STONE, 0.0, true)
		K.box(c, q + Vector3(0, 1.2, 0), Vector3(0.7, 0.45, 0.7), Color(0.95, 0.88, 0.6), 0.0, false)
		K.prim(c, "cone", q + Vector3(0, 1.65, 0), Vector3(1.0, 0.45, 1.0), BLUE_D, Vector3.ZERO, 6)

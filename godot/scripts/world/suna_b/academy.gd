extends RefCounted
## Suna Ninja Akademisi — elle 3B (2026-12-04). Eski ortak kutu akademinin yerine (build_village_story _site_hook "academy").
## Ayak izi aynı: 30 x 15, kapı (0, ay, -8) güneyde. Suna tarzı: elips (yassı) iki katlı davul gövde, katlar arasında kapsül pencere
## şeritleri, önde sütunlu revak + yeşil perde + 砂 levhası, çatıda alçak kubbe + iki topuz, yanlarda kısa yuvarlak kanat kuleleri.

const K = preload("res://scripts/world/suna_b/kit.gd")
const SAND := Color(0.86, 0.72, 0.5)
const SAND_L := Color(0.92, 0.82, 0.62)
const BAND := Color(0.76, 0.61, 0.42)
const GREEN := Color(0.16, 0.45, 0.38)


static func build(b, x: float, n: float, dn: float) -> void:   # önizleme
	build_site(b, {"id": "suna", "name": "Sunagakure"}, 0.0)


static func build_site(b, v: Dictionary, ay: float) -> void:
	var c := K.ctx(b, 0.0, 0.0, -1.0, ay)
	# gövde: yassı davul (yarı genişlik 12.5, yarı derinlik 6.6), iki kat
	var prof := [Vector2(6.6, 0.0), Vector2(6.9, 4.0), Vector2(6.6, 5.0), Vector2(6.9, 9.0), Vector2(6.4, 10.0)]
	K.lathe(c, Vector3.ZERO, prof, SAND, 32, true, 1.9, 1.0)
	K.prim(c, "cyl", Vector3(0, 0.4, 0), Vector3(26.4, 0.8, 14.4), BAND.darkened(0.08), Vector3.ZERO, 32)
	K.prim(c, "cyl", Vector3(0, 5.0, 0), Vector3(26.8, 0.7, 14.6), BAND, Vector3.ZERO, 32)
	K.prim(c, "cyl", Vector3(0, 10.1, 0), Vector3(25.4, 0.6, 13.6), BAND, Vector3.ZERO, 32)
	# kapsül pencere şeritleri: ön ve arka yüzde, her katta ikişer (kapı üstü boş)
	for fl in [2.6, 7.4]:
		for side in [-1.0, 1.0]:   # -1 ön, +1 arka
			for s in [-1.0, 1.0]:
				for k in 4:
					var x: float = s * (3.2 + k * 1.75)
					if side < 0.0 and fl < 4.0 and absf(x) < 4.6:
						continue   # revak arkası
					var hd := 6.9 * sqrt(maxf(0.0, 1.0 - pow(x / 13.1, 2.0)))
					var sl := -6.9 * x / (13.1 * 13.1) / maxf(0.05, sqrt(maxf(0.0001, 1.0 - pow(x / 13.1, 2.0)))) * (6.9 / 6.9)
					var ang: float = rad_to_deg(atan(sl * 6.9 / 6.9)) * -side
					var z: float = side * (hd + 0.15)
					K.box(c, Vector3(x, fl, z), Vector3(1.85, 1.6, 0.5), BAND, ang)
					K.box(c, Vector3(x, fl, z + side * 0.27), Vector3(0.8, 0.9, 0.1), K.DARK, ang)
	for s in [-1.0, 1.0]:   # yan yuvarlak lomboz
		for fl in [2.6, 7.4]:
			K.prim(c, "cyl", Vector3(s * 12.9, fl, 0), Vector3(1.2, 0.3, 1.2), K.DARK, Vector3(0, 0, 90), 12)
	# çatı: alçak kubbe + topuzlar + kenar korkuluğu
	K.lathe(c, Vector3(0, 10.3, 0), [Vector2(6.0, 0.0), Vector2(5.4, 1.6), Vector2(3.4, 3.0), Vector2(0.0, 3.6)], SAND_L, 28, true, 1.6, 1.0)
	for s in [-1.0, 1.0]:
		K.knob(c, Vector3(s * 4.0, 13.0, 0.0), 0.7, SAND_L)
	# yan kanat kuleleri (kısa yuvarlak, kubbeli)
	for s in [-1.0, 1.0]:
		var tp := Vector3(s * 12.6, 0, 1.2)
		K.lathe(c, tp, [Vector2(3.0, 0.0), Vector2(3.2, 6.0), Vector2(2.8, 12.0)], SAND_L, 18)
		K.band(c, tp, 6.5, 3.2, 1.2, BAND, 6)
		K.lathe(c, tp + Vector3(0, 12.0, 0), [Vector2(3.3, 0.0), Vector2(2.8, 1.6), Vector2(1.4, 2.8), Vector2(0.0, 3.2)], SAND, 18)
	# revak: dört sütun + kiriş + yarım kubbe saçak + yeşil perde + levha; kapı (0, -8)
	for s in [-3.6, -1.4, 1.4, 3.6]:
		K.lathe(c, Vector3(s, 0, -9.4), [Vector2(0.4, 0.0), Vector2(0.34, 4.2), Vector2(0.6, 4.4), Vector2(0.6, 4.7)], SAND_L, 10)
	K.box(c, Vector3(0, 5.0, -8.6), Vector3(8.6, 0.7, 2.6), BAND, 0.0, true)
	K.door(c, Vector3(0, 0, -6.6), 0.0, 2.4, 3.6, BAND, GREEN)
	K.box(c, Vector3(0, 6.3, -7.15), Vector3(4.4, 1.6, 0.2), GREEN)
	b.kanji(K.loc(c, Vector3(0, 6.3, -7.3)), "砂", 1.2, Color(0.96, 0.93, 0.84), 0)
	for k in 3:
		K.box(c, Vector3(0, 0.15 + k * 0.3, -10.6 + k * 0.6), Vector3(8.0 - k, 0.3, 1.0), SAND.darkened(0.1), 0.0, true)
	K.jar(c, Vector3(-5.6, 0, -8.4), 0.9)
	K.jar(c, Vector3(5.8, 0, -8.2), 1.1)


## okul avlusu kapısı (academy_grounds.dress gate_fn): iki yuvarlak kum taşı ayak + kubbe başlık, kemerli lento, yeşil 砂 levhası
static func academy_gate(b, cx: float, n0: float, gy: float, hw: float) -> void:
	for sx in [-1.0, 1.0]:
		var x: float = cx + sx * hw
		b.cyl(Vector3(x, gy + 2.4, n0), 1.5, 4.8, SAND, true, 14)
		b.cyl(Vector3(x, gy + 2.9, n0), 1.7, 0.35, BAND, false, 14)
		b.cyl(Vector3(x, gy + 4.95, n0), 1.9, 0.3, BAND, false, 14)
		b.dome(Vector3(x, gy + 5.1, n0), 1.9, 0.8, SAND_L, 12)
	b.box(Vector3(cx, gy + 4.4, n0), Vector3(hw * 2.0, 0.9, 0.9), SAND_L, 0, false)
	b.box(Vector3(cx, gy + 4.95, n0), Vector3(hw * 2.0 + 0.4, 0.2, 1.1), BAND, 0, false)
	b.box(Vector3(cx, gy + 4.4, n0 - 0.5), Vector3(2.8, 0.75, 0.08), GREEN, 0, false)
	b.kanji(Vector3(cx, gy + 4.4, n0 - 0.56), "砂", 0.6, Color(0.96, 0.93, 0.84))

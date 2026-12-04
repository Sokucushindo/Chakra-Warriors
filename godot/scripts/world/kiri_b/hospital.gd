extends RefCounted
## Kiri hastanesi — elle 3B (2026-12-05). Köyün yapı dili: açık renk (beyaz-pembe) tuğla silindir ana gövde (3 kat, r 8),
## iki mor kiremit etek (Mizukage binasının küçüğü) + aralarında cam şerit, ön yüzde beyaz daire üstünde kırmızı artı ve 医 levhası,
## sağda alçak yuvarlak bekleme salonu (yeşil kiremit külah, lombozlu), solda boru + su depolu ek, taş merdivenli giriş sundurması.
## Kapı güneyde: etkileşim (0, 0, -9.5), çıkış (0, 0, -11.5). Ana gövde ayak izi r 8 + yan ekler (r < 15).

const K = preload("res://scripts/world/kiri_b/kit.gd")

const WALL := Color(0.88, 0.84, 0.84)
const WALL_D := Color(0.74, 0.7, 0.71)
const BRICK := Color(0.78, 0.69, 0.68)
const BRICK_D := Color(0.64, 0.56, 0.56)
const STONE := Color(0.68, 0.68, 0.68)
const PURPLE := Color(0.46, 0.33, 0.47)
const PURPLE_D := Color(0.32, 0.23, 0.34)
const GREEN := Color(0.3, 0.52, 0.46)
const GREEN_D := Color(0.2, 0.36, 0.32)
const RED := Color(0.78, 0.16, 0.16)
const GLASS := Color(0.55, 0.72, 0.85)
const DARK := Color(0.12, 0.11, 0.12)
const METAL := Color(0.62, 0.65, 0.68)


static func build_site(b, v: Dictionary, _arg) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(v.get("id", "kiri")) + "_hastane_el")
	var c := K.ctx(b, 0.0, 0.0, 0.0, 0.0)
	var R := 8.0
	var H1 := 10.5
	# ana gövde: açık tuğla silindir
	var bp: Array = K.brick_prof(R, R, 0.0, H1, 1.5, WALL, WALL_D, false)
	K.lathe(c, Vector3.ZERO, bp[0], WALL, 28, true, bp[1])
	# alt etek (mor) + cam şerit + üst etek + teras
	K.lathe(c, Vector3(0, H1, 0), [Vector2(R, 0.0), Vector2(R + 2.2, 0.5), Vector2(R + 2.3, 0.9), Vector2(R - 0.4, 1.3), Vector2(0.0, 1.3)], PURPLE, 28, true,
		[PURPLE_D, PURPLE, PURPLE, PURPLE, PURPLE])
	K.lathe(c, Vector3(0, H1 + 1.3, 0), [Vector2(R - 0.6, 0.0), Vector2(R - 0.6, 2.6), Vector2(0.0, 2.6)], GLASS, 28, true, [GLASS, GLASS, GLASS])
	for k in 24:
		var a := 15.0 * k
		K.prim(c, "box", K.P(a, R - 0.55, H1 + 2.6), Vector3(0.12, 2.6, 0.06), WALL, Vector3(0, -a, 0))
	K.lathe(c, Vector3(0, H1 + 3.9, 0), [Vector2(R - 0.6, 0.0), Vector2(R + 1.6, 0.45), Vector2(R + 1.7, 0.85), Vector2(R - 0.2, 1.1), Vector2(0.0, 1.1)], PURPLE, 28, true,
		[PURPLE_D, PURPLE, PURPLE, PURPLE, PURPLE])
	K.arc(c, 0.0, 360.0, R - 0.9, R - 0.4, H1 + 5.0, H1 + 5.9, WALL, 15.0, true, WALL.lightened(0.05), WALL_D)
	K.shrubs(c, Vector3(-2.0, H1 + 5.0, 1.0), 2.6, 5, rng)
	K.cyl(c, Vector3(2.5, H1 + 6.2, -2.0), 2.2, 2.4, METAL, 12, true)
	# pencereler (2 sıra, kapı aralığı hariç) + kapı
	for row in 2:
		var y := 2.6 + row * 3.9
		for k in 12:
			var a := 15.0 + 30.0 * k
			if row == 0 and absf(a - 180.0) < 20.0:
				continue
			K.prim(c, "box", K.P(a, R + 0.02, y), Vector3(1.5, 1.7, 0.06), MB.WIN_KEY if (k + row) % 4 == 0 else GLASS, Vector3(0, -a, 0))
			K.prim(c, "box", K.P(a, R + 0.04, y - 0.95), Vector3(1.8, 0.14, 0.2), WALL_D, Vector3(0, -a, 0))
	# ön: beyaz daire + kırmızı artı (2. kat hizası), 医 levhası (kapı üstü)
	K.prim(c, "cyl", K.P(180.0, R + 0.05, 7.4), Vector3(3.4, 0.06, 3.4), Color(0.97, 0.97, 0.96), Vector3(90, -180.0, 0), 24)
	K.prim(c, "box", K.P(180.0, R + 0.1, 7.4), Vector3(2.3, 0.7, 0.06), RED, Vector3(0, -180.0, 0))
	K.prim(c, "box", K.P(180.0, R + 0.1, 7.4), Vector3(0.7, 2.3, 0.06), RED, Vector3(0, -180.0, 0))
	# giriş sundurması: iki taş ayak + mor saçak + basamak
	K.prim(c, "box", Vector3(0, 1.5, R + 0.04), Vector3(2.6, 3.0, 0.06), DARK)
	for s in [-1.0, 1.0]:
		K.box(c, Vector3(s * 2.4, 1.7, R + 1.4), Vector3(0.6, 3.4, 0.6), STONE, 0.0, true)
	K.box(c, Vector3(0, 3.6, R + 1.0), Vector3(6.0, 0.4, 2.8), PURPLE, 0.0, true, 0.0, 0.08)
	K.box(c, Vector3(0, 4.25, R + 0.4), Vector3(3.4, 0.9, 0.2), RED.darkened(0.25), 0.0, false)
	b.kanji(K.bl(c, Vector3(0, 4.25, R + 0.55)), "医", 0.75, Color(0.97, 0.96, 0.92), 0.0)
	K.box(c, Vector3(0, 0.1, R + 1.6), Vector3(4.2, 0.2, 2.0), STONE.lightened(0.05), 0.0, true, 0.0, 0.0)
	# sağ ek: alçak yuvarlak bekleme salonu (r 4.5) + yeşil külah
	var ep := Vector3(10.5, 0, 1.0)
	var bp2: Array = K.brick_prof(4.5, 4.5, 0.0, 5.0, 1.25, BRICK, BRICK_D, false)
	K.lathe(c, ep, bp2[0], BRICK, 20, true, bp2[1])
	K.lathe(c, ep + Vector3(0, 5.0, 0), [Vector2(4.5, 0.0), Vector2(5.4, 0.3), Vector2(5.3, 0.7), Vector2(1.2, 2.6), Vector2(0.0, 2.7)], GREEN, 20, true,
		[GREEN_D, GREEN, GREEN, GREEN, GREEN])
	for k in 6:
		var a := 60.0 * k + 10.0
		K.prim(c, "cyl", ep + K.P(a, 4.52, 2.8), Vector3(1.1, 0.06, 1.1), GLASS, Vector3(90, -a, 0), 12)
	# sol ek: boru + su depolu küçük kule
	var tp := Vector3(-10.0, 0, -1.0)
	var bp3: Array = K.brick_prof(2.8, 2.6, 0.0, 8.0, 1.6, BRICK, BRICK_D, false)
	K.lathe(c, tp, bp3[0], BRICK, 16, true, bp3[1])
	K.lathe(c, tp + Vector3(0, 8.0, 0), [Vector2(2.6, 0.0), Vector2(3.4, 0.35), Vector2(3.4, 0.8), Vector2(0.0, 0.8)], Color(0.36, 0.44, 0.72), 16, true)
	K.cyl(c, tp + Vector3(0, 9.9, 0), 2.6, 2.2, METAL, 12, true)
	K.rod(c, tp + Vector3(1.2, 10.0, 0), K.P(270.0, R, H1 - 1.0), 0.16, METAL.darkened(0.1), 6)
	K.rod(c, tp + Vector3(0.8, 0.0, 2.2), tp + Vector3(0.8, 9.0, 2.2), 0.12, METAL, 6)
	# önde fenerler + sedye bankı
	for s in [-1.0, 1.0]:
		b.lantern(s * 6.0, -13.0)
	K.box(c, Vector3(5.5, 0.45, R + 3.5), Vector3(2.4, 0.12, 0.8), Color(0.46, 0.34, 0.24), 0.0, true, 0.0, 0.0)
	# giriş etkileşimi (ortak oda sistemi)
	var door_n := -(R + 1.5)
	b.interact(Vector3(0, 0, door_n), 4, "enter", "[F] Gir: %s Hastanesi" % v["name"], {"room": "hospital", "vid": v["id"], "out": b.w(Vector3(0, 0, door_n - 2.0))})

extends RefCounted
## Kiri gözetleme kulesi — elle 3B (2026-12-05). Köyün kule dili: hafif daralan pembe tuğla silindir (r 6 -> 5.5, 39.4 m),
## dikey yarık pencereler + lombozlar + yağmur borusu, tepede mavi taşkın bilezik gibi taşan seyir platformu (r 8, üst yüz y 41.0),
## aralıklı tuğla korkuluk (tırmanan oyuncu boşluklardan geçer), ortada mor külahlı direkli seyir köşkü, saksı çalıları.
## Etkileşim ortak koddan: (0, 41.3, 0) r 8. Duvar koşusuyla tırmanılır (dik tuğla gövde, 2 m taşkın).

const K = preload("res://scripts/world/kiri_b/kit.gd")

const BRICK := Color(0.78, 0.69, 0.68)
const BRICK_D := Color(0.64, 0.56, 0.56)
const STONE := Color(0.66, 0.66, 0.66)
const BLUE := Color(0.36, 0.44, 0.72)
const BLUE_D := Color(0.24, 0.3, 0.5)
const PURPLE := Color(0.46, 0.33, 0.47)
const PURPLE_D := Color(0.32, 0.23, 0.34)
const DARK := Color(0.12, 0.11, 0.12)
const GLASS := Color(0.55, 0.72, 0.85)
const METAL := Color(0.6, 0.62, 0.66)
const WOOD_D := Color(0.3, 0.22, 0.16)


static func build_site(b, v: Dictionary, _arg) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(v.get("id", "kiri")) + "_kule_el")
	var c := K.ctx(b, 0.0, 0.0, 0.0, 0.0)
	var TOP := 39.4
	# taş kaide halkası + gövde
	K.lathe(c, Vector3.ZERO, [Vector2(7.4, -0.5), Vector2(7.4, 0.6), Vector2(7.0, 0.9), Vector2(0.0, 0.9)], STONE, 24, true,
		[STONE.darkened(0.1), STONE, STONE.lightened(0.05), STONE.lightened(0.05)])
	var bp: Array = K.brick_prof(6.0, 5.5, 0.9, TOP, 1.6, BRICK, BRICK_D, false)
	K.lathe(c, Vector3.ZERO, bp[0], BRICK, 24, true, bp[1])
	# yarık pencereler (4 yön, 5 kat) + lombozlar
	for k in 4:
		var a := 90.0 * k + 45.0
		for j in 5:
			var y := 5.0 + j * 6.8
			var r := lerpf(6.0, 5.5, y / TOP) + 0.03
			K.prim(c, "box", K.P(a, r, y), Vector3(0.7, 2.2, 0.06), GLASS if j % 2 == 0 else DARK, Vector3(0, -a, 0))
		var a2 := a + 45.0
		for j in 3:
			var y2 := 9.0 + j * 10.0
			K.prim(c, "cyl", K.P(a2, lerpf(6.0, 5.5, y2 / TOP) + 0.03, y2), Vector3(1.0, 0.06, 1.0), DARK, Vector3(90, -a2, 0), 10)
	# giriş kapısı (güney) + yağmur borusu
	K.prim(c, "box", K.P(180.0, 6.03, 1.9 + 0.9), Vector3(2.0, 3.0, 0.06), DARK, Vector3(0, -180.0, 0))
	K.prim(c, "box", K.P(180.0, 6.15, 4.6), Vector3(2.8, 0.25, 0.4), STONE, Vector3(0, -180.0, 0))
	K.rod(c, K.P(250.0, 6.05, 0.9), K.P(250.0, 5.6, TOP), 0.14, METAL, 6)
	# seyir platformu: mavi taşkın bilezik (r 8), üst yüz y 41.0
	K.lathe(c, Vector3(0, TOP, 0), [Vector2(5.5, -0.2), Vector2(7.6, 0.5), Vector2(8.0, 1.0), Vector2(7.9, 1.6), Vector2(0.0, 1.6)], BLUE, 28, true,
		[BLUE_D, BLUE, BLUE, BLUE.darkened(0.08), STONE.lightened(0.04)])
	K.prim(c, "cyl", Vector3(0, TOP + 1.62, 0), Vector3(14.4, 0.04, 14.4), STONE.lightened(0.04), Vector3.ZERO, 28)
	# aralıklı korkuluk (8 parça, aralarında 12° boşluk)
	for k in 8:
		var a0 := 45.0 * k + 6.0
		K.arc(c, a0, a0 + 33.0, 7.3, 7.8, TOP + 1.6, TOP + 2.6, BRICK, 11.0, true, BRICK.lightened(0.06), BRICK_D)
	# seyir köşkü: 4 direk + mor külah (direkler ince, çarpışmalı)
	for k in 4:
		var a := 90.0 * k + 45.0
		K.rod(c, K.P(a, 2.4, TOP + 1.6), K.P(a, 2.4, TOP + 4.6), 0.12, WOOD_D, 6, true)
	K.lathe(c, Vector3(0, TOP + 4.6, 0), [Vector2(3.6, 0.0), Vector2(3.4, 0.25), Vector2(0.4, 2.0), Vector2(0.0, 2.1)], PURPLE, 20, true,
		[PURPLE_D, PURPLE, PURPLE, PURPLE])
	K.prim(c, "sphere", Vector3(0, TOP + 6.75, 0), Vector3(0.4, 0.4, 0.4), BLUE, Vector3.ZERO, 8)
	# korkuluk üstü saksılar
	for k in 4:
		var a := 90.0 * k + 22.5
		K.shrubs(c, K.P(a, 7.55, TOP + 2.6), 0.9, 2, rng)

extends RefCounted
## Kumogakure Ninja Akademisi — elle 3B (2026-12-05). BuildVillageStory._compound çağırır: build_site(b, v, ay).
## Kumo tarzı (köyler/Kumogakure.webp): iki uçta beyaz silindir kule + aradaki gövde, mavi kubbe / düz mavi çatı, sarı kuşak,
## pencere bantları; ön (güney, n-) ortada mavi saçaklı giriş, üstünde 雲 arması. Ayak izi ~31 x 13 (kapı (0, ay, -8)).

const KIT = preload("res://scripts/world/kumo_b/kit.gd")
const WHITE := Color(0.93, 0.93, 0.91)
const BLUE := Color(0.24, 0.45, 0.72)
const YEL := Color(0.92, 0.75, 0.2)
const GLASS := Color(0.55, 0.72, 0.85)
const DARK := Color(0.13, 0.15, 0.2)
const STONE := Color(0.72, 0.7, 0.66)


static func build_site(b, v: Dictionary, ay) -> void:
	var y0 := float(ay)
	# taş kaide
	KIT.sbox(b, Vector3(0, y0 + 0.5, 0), Vector3(31.0, 1.0, 13.6), STONE, 0.0, true, Vector3.ZERO, 0.2)
	# orta gövde (iki kat)
	KIT.sbox(b, Vector3(0, y0 + 5.5, 0), Vector3(18.0, 9.0, 12.0), WHITE, 0.0, true, Vector3.ZERO, 0.4)
	KIT.sbox(b, Vector3(0, y0 + 10.3, 0), Vector3(19.0, 0.6, 13.0), BLUE)
	KIT.sbox(b, Vector3(0, y0 + 5.6, -6.05), Vector3(18.2, 0.5, 0.3), BLUE, 0.0, false)
	for fl in 2:
		for i in 6:
			var wx := -7.5 + i * 3.0
			if absf(wx) < 2.0 and fl == 0:
				continue
			KIT.sbox(b, Vector3(wx, y0 + 3.4 + fl * 4.2, -6.08), Vector3(1.6, 1.8, 0.2), GLASS, 0.0, false, Vector3.ZERO, 0.08)
			KIT.sbox(b, Vector3(wx, y0 + 3.4 + fl * 4.2, 6.08), Vector3(1.6, 1.8, 0.2), GLASS, 0.0, false, Vector3.ZERO, 0.08)
	# iki uç kule: beyaz silindir + sarı kuşak + mavi kubbe
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * 9.0, y0 + 1.0, 0)
		KIT.lathe(b, c, [Vector2(6.5, 0.0), Vector2(6.5, 11.0), Vector2(7.0, 11.6), Vector2(7.0, 12.2)], WHITE, 32, true)
		KIT.lathe(b, c + Vector3(0, 12.2, 0), [Vector2(6.8, 0.0), Vector2(6.0, 2.4), Vector2(3.8, 4.4), Vector2(0.0, 5.2)], BLUE, 32, true)
		KIT.ring(b, c + Vector3(0, 12.4, 0), 7.0, 0.22, YEL, 40, 4)
		KIT.lathe(b, c + Vector3(0, 4.4, 0), [Vector2(6.6, 0.0), Vector2(6.6, 0.5)], BLUE, 32, false)
		for k in 7:
			var a: float = 90.0 + sx * 90.0 - 75.0 + k * 25.0
			var u := KIT.dirv(a)
			for fl in 2:
				KIT.sbox(b, c + Vector3(u.x * 6.52, 3.0 + fl * 4.4, u.y * 6.52), Vector3(1.3, 1.7, 0.2), GLASS, a, false, Vector3.ZERO, 0.08)
		b.sphere(c + Vector3(0, 17.6, 0), Vector3(0.9, 0.9, 0.9), YEL, 8)
	# giriş: koyu kapı + mavi saçak + sarı lento + iki beyaz sütun
	KIT.sbox(b, Vector3(0, y0 + 2.6, -6.1), Vector3(3.2, 3.2, 0.3), DARK, 0.0, false)
	KIT.sbox(b, Vector3(0, y0 + 4.5, -6.3), Vector3(4.2, 0.4, 0.4), YEL, 0.0, false)
	KIT.sbox(b, Vector3(0, y0 + 5.0, -7.4), Vector3(6.4, 0.3, 2.8), BLUE, 0.0, false, Vector3(-10, 0, 0))
	for sx in [-1.0, 1.0]:
		KIT.lathe(b, Vector3(sx * 2.8, y0 + 1.0, -8.4), [Vector2(0.35, 0.0), Vector2(0.3, 3.8)], WHITE, 10, true)
	# arma
	b.disc(Vector3(0, y0 + 8.2, -6.15), 3.4, 0.3, YEL, 0.0, 24)
	b.disc(Vector3(0, y0 + 8.2, -6.3), 2.8, 0.3, WHITE, 0.0, 24)
	b.kanji(Vector3(0, y0 + 8.2, -6.5), "雲", 2.0, Color(0.15, 0.25, 0.45), 0.0)
	# giriş basamakları
	for i in 2:
		KIT.sbox(b, Vector3(0, y0 + 0.25 + i * 0.5, -7.4 + i * 0.6), Vector3(5.0, 0.5, 1.2), STONE, 0.0)

extends RefCounted
## Kumogakure hastanesi — elle 3B (2026-12-05). build_site(b, v, 0): kendi "enter" etkileşimini kurar (kapı güneyde).
## Kumo tarzı: iki katlı beyaz yuvarlak köşeli gövde, bir yanda beyaz silindir kule (mavi kubbe), mavi düz çatı + sarı kuşak,
## girişte mavi saçak, üstünde beyaz diskte kırmızı 医; yan cephelerde pencere bantları.

const KIT = preload("res://scripts/world/kumo_b/kit.gd")
const WHITE := Color(0.94, 0.94, 0.92)
const BLUE := Color(0.24, 0.45, 0.72)
const YEL := Color(0.92, 0.75, 0.2)
const GLASS := Color(0.62, 0.8, 0.86)
const RED := Color(0.78, 0.18, 0.16)
const STONE := Color(0.72, 0.7, 0.66)


static func build_site(b, v: Dictionary, _a) -> void:
	KIT.sbox(b, Vector3(0, 0.4, 0.5), Vector3(22.0, 0.8, 12.6), STONE, 0.0, true, Vector3.ZERO, 0.2)
	KIT.sbox(b, Vector3(-1.5, 5.0, 0.5), Vector3(17.0, 8.4, 11.0), WHITE, 0.0, true, Vector3.ZERO, 1.2)
	KIT.sbox(b, Vector3(-1.5, 9.5, 0.5), Vector3(17.8, 0.6, 11.8), BLUE)
	KIT.sbox(b, Vector3(-1.5, 5.0, -5.05), Vector3(16.0, 0.4, 0.3), BLUE, 0.0, false)
	for fl in 2:
		for i in 5:
			var wx := -8.0 + i * 3.25
			if absf(wx + 1.5) < 2.2 and fl == 0:
				continue
			KIT.sbox(b, Vector3(wx, 3.0 + fl * 4.0, -5.05), Vector3(1.8, 1.6, 0.2), GLASS, 0.0, false, Vector3.ZERO, 0.08)
			KIT.sbox(b, Vector3(wx, 3.0 + fl * 4.0, 6.05), Vector3(1.8, 1.6, 0.2), GLASS, 0.0, false, Vector3.ZERO, 0.08)
	# yan kule (doğu)
	var c := Vector3(8.0, 0.8, 1.0)
	KIT.lathe(b, c, [Vector2(4.2, 0.0), Vector2(4.2, 12.0), Vector2(4.6, 12.5)], WHITE, 28, true)
	KIT.lathe(b, c + Vector3(0, 12.5, 0), [Vector2(4.5, 0.0), Vector2(3.8, 1.8), Vector2(0.0, 3.2)], BLUE, 28, true)
	KIT.ring(b, c + Vector3(0, 12.6, 0), 4.6, 0.18, YEL, 32, 4)
	for y in [4.0, 8.0]:
		KIT.lathe(b, c + Vector3(0, y, 0), [Vector2(4.3, 0.0), Vector2(4.3, 0.4)], BLUE, 28, false)
	# giriş (kapı güneyde, x = -1.5)
	KIT.sbox(b, Vector3(-1.5, 2.4, -5.1), Vector3(3.0, 3.2, 0.3), Color(0.85, 0.88, 0.9), 0.0, false)
	KIT.sbox(b, Vector3(-1.5, 4.6, -6.4), Vector3(6.0, 0.3, 2.8), BLUE, 0.0, false, Vector3(-10, 0, 0))
	for sx in [-1.0, 1.0]:
		KIT.lathe(b, Vector3(-1.5 + sx * 2.6, 0.8, -7.4), [Vector2(0.3, 0.0), Vector2(0.26, 3.4)], WHITE, 10, true)
	b.disc(Vector3(-1.5, 7.2, -5.15), 2.6, 0.3, WHITE.darkened(0.05), 0.0, 20)
	b.kanji(Vector3(-1.5, 7.2, -5.35), "医", 1.8, RED, 0.0)
	b.interact(Vector3(-1.5, 0, -7.0), 4, "enter", "[F] Gir: %s Hastanesi" % v["name"], {"room": "hospital", "vid": v["id"], "out": b.w(Vector3(-1.5, 0, -9.0))})
	for i in 3:
		b.lantern(-7.5 + i * 6.0, -10.0)

extends RefCounted
## Kumogakure gözetleme kulesi — elle 3B (2026-12-05). build_site(b, v, 0): tepe platformu y ~41.3 (etkileşim (0, 41.3, 0) r 8);
## duvar koşusuyla tırmanılır. Kumo tarzı: kaya kaide üstünde beyaz silindir gövde, mavi kuşaklar, dar pencereler, tepede taşan
## yuvarlak beyaz gözetleme balkonu (sarı korkuluk), dört dikme üstünde mavi kubbe gölgelik, 雲 levhası.

const KIT = preload("res://scripts/world/kumo_b/kit.gd")
const WHITE := Color(0.93, 0.93, 0.91)
const BLUE := Color(0.24, 0.45, 0.72)
const YEL := Color(0.92, 0.75, 0.2)
const GLASS := Color(0.55, 0.72, 0.85)
const ROCK := Color(0.6, 0.57, 0.52)


static func build_site(b, v: Dictionary, _a) -> void:
	b.crag(Vector3(0, -3, 0), 16.0, 9.0, ROCK, 104, true, 30.0)
	KIT.lathe(b, Vector3(0, 4.0, 0), [Vector2(5.2, 0.0), Vector2(4.6, 20.0), Vector2(4.4, 36.0), Vector2(5.4, 39.6)], WHITE, 28, true)
	for y in [10.0, 20.0, 30.0]:
		KIT.lathe(b, Vector3(0, y, 0), [Vector2(KIT.r_at([Vector2(5.2, 4.0), Vector2(4.6, 24.0), Vector2(4.4, 40.0)], y) + 0.12, 0.0), Vector2(KIT.r_at([Vector2(5.2, 4.0), Vector2(4.6, 24.0), Vector2(4.4, 40.0)], y) + 0.12, 0.6)], BLUE, 28, false)
		for k in 4:
			var a := 90.0 * k + 45.0
			var u := KIT.dirv(a)
			KIT.sbox(b, Vector3(u.x * 4.7, y + 3.5, u.y * 4.7), Vector3(0.8, 2.2, 0.25), GLASS, a, false, Vector3.ZERO, 0.08)
	# balkon platformu (yürünür, r 7.5)
	KIT.lathe(b, Vector3(0, 39.4, 0), [Vector2(5.0, -1.0), Vector2(7.6, 0.6), Vector2(7.6, 1.9), Vector2(0.0, 1.9)], WHITE, 36, true)
	KIT.lathe(b, Vector3(0, 40.4, 0), [Vector2(7.7, 0.0), Vector2(7.7, 0.5)], BLUE, 36, false)
	KIT.rail_ring(b, Vector3(0, 41.3, 0), 7.3, 1.1, 1.8, YEL)
	# gölgelik: dört dikme + mavi kubbe
	for k in 4:
		var u2 := KIT.dirv(90.0 * k)
		KIT.rod(b, Vector3(u2.x * 6.2, 41.3, u2.y * 6.2), Vector3(u2.x * 6.2, 46.5, u2.y * 6.2), 0.4, WHITE, 8, true)
	KIT.lathe(b, Vector3(0, 46.5, 0), [Vector2(8.0, 0.0), Vector2(7.2, 1.6), Vector2(4.6, 3.2), Vector2(0.0, 3.8)], BLUE, 32, true)
	KIT.ring(b, Vector3(0, 46.6, 0), 8.05, 0.2, YEL, 36, 4)
	b.sphere(Vector3(0, 50.6, 0), Vector3(0.8, 0.8, 0.8), YEL, 8)
	# kaide kapısı + levha (güney)
	KIT.sbox(b, Vector3(0, 5.6, -5.3), Vector3(2.0, 3.0, 0.3), Color(0.13, 0.15, 0.2), 0.0, false)
	b.disc(Vector3(0, 36.0, -4.6), 2.4, 0.25, YEL, 0.0, 20)
	b.kanji(Vector3(0, 36.0, -4.8), "雲", 1.6, Color(0.15, 0.25, 0.45), 0.0)

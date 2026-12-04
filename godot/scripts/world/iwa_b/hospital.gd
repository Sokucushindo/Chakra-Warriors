extends RefCounted
## IWA HASTANESİ — elle 3B (2026-12-05). build_site(b, v, 0.0) kendi "enter" etkileşimini kurar (kapı güneyde, n-).
## Iwa tarzı: geniş taş tambur (iki kat, sık pencere yarıkları, kat kuşakları), üstte geri çekilmiş açık renkli tambur + kırmızı
## kuşak, kademeli taş çatı + küt başlık; yanda küçük şifa kulesi (mor başlık); girişte taş portal, 医 levhası, kırmızı perde.

const K = preload("res://scripts/world/iwa_b/kit.gd")
const ST := Color(0.62, 0.6, 0.57)
const ST_D := Color(0.47, 0.45, 0.42)
const PALE := Color(0.84, 0.82, 0.78)
const RED := Color(0.72, 0.2, 0.16)
const DOOR_N := -11.4


static func build_site(b, v: Dictionary, _a: float) -> void:
	b.cyl(Vector3(0, 0.4, 0), 23.0, 0.8, ST_D, true, 28)
	b.cyl(Vector3(0, 5.6, 0), 20.0, 9.6, ST, true, 28)
	for y in [3.6, 7.2]:
		b.cyl(Vector3(0, y + 1.9, 0), 20.6, 0.4, ST_D, false, 28)
	b.cyl(Vector3(0, 10.6, 0), 21.0, 0.6, RED, false, 28)
	b.cyl(Vector3(0, 13.0, 0), 14.0, 4.4, PALE, true, 24)
	for t in 3:
		b.cyl(Vector3(0, 15.5 + t * 0.8, 0), 14.6 - t * 3.6, 0.8, ST_D if t % 2 == 0 else ST, true, 22)
	K.cap(b, 0.0, 17.6, 0.0, 2.4, K.CAP_ORANGE, 2.4)
	# pencere yarıkları (iki kat, giriş dilimi atlanır) + üst tambur pencereleri
	for r in 2:
		for k in 20:
			var a := TAU * (k + 0.5) / 20.0
			if absf(wrapf(a - PI, -PI, PI)) < 0.32:
				continue
			b.box(Vector3(sin(a) * 10.05, 2.8 + r * 3.7, cos(a) * 10.05), Vector3(0.9, 1.4, 0.3), K.DARK, rad_to_deg(a), false)
	for k in 14:
		var a := TAU * (k + 0.5) / 14.0
		b.box(Vector3(sin(a) * 7.05, 13.2, cos(a) * 7.05), Vector3(1.0, 1.3, 0.3), Color(0.35, 0.42, 0.46), rad_to_deg(a), false)
	# yan şifa kulesi (doğu)
	b.cyl(Vector3(10.5, 7.5, 3.0), 5.4, 15.0, ST.darkened(0.05), true, 14)
	b.cyl(Vector3(10.5, 12.0, 3.0), 5.9, 0.4, RED, false, 14)
	K.cap(b, 10.5, 15.0, 3.0, 3.2, K.CAP_PURPLE, 3.2)
	for r in 3:
		b.box(Vector3(10.5 + 2.75, 3.5 + r * 3.6, 3.0), Vector3(0.3, 1.2, 0.8), K.DARK, 0.0, false)
	# giriş portalı: iki taş ayak, lento, saçak, levha, perde, basamak
	b.box(Vector3(0, 2.0, -10.0), Vector3(3.0, 3.8, 0.4), K.DARK, 0.0, false)
	for s in [-1.0, 1.0]:
		b.box(Vector3(s * 2.3, 2.3, -10.4), Vector3(1.2, 4.6, 1.8), ST_D)
	b.box(Vector3(0, 5.0, -10.5), Vector3(6.2, 0.9, 2.2), ST_D)
	b.box(Vector3(0, 5.65, -11.0), Vector3(6.8, 0.25, 3.0), RED, 0.0, false)
	b.box(Vector3(0, 3.5, -10.28), Vector3(2.8, 1.0, 0.08), RED, 0.0, false)
	b.box(Vector3(0, 7.2, -10.3), Vector3(2.4, 2.4, 0.2), Color(0.95, 0.93, 0.88), 0.0, false)
	b.kanji(Vector3(0, 7.2, -10.45), "医", 1.8, RED, 0.0)
	b.box(Vector3(0, 0.15, -11.6), Vector3(5.0, 0.3, 1.8), ST_D)
	for s in [-1.0, 1.0]:
		K.lantern(b, s * 4.6, -12.6)
	b.interact(Vector3(0, 0, DOOR_N), 4, "enter", "[F] Gir: %s Hastanesi" % v["name"], {"room": "hospital", "vid": v["id"], "out": b.w(Vector3(0, 0, DOOR_N - 2.0))})

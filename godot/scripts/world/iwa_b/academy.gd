extends RefCounted
## IWA NİNJA AKADEMİSİ — elle 3B (2026-12-05). BuildVillageStory akademi yerinde build_site(b, v, ay) çağırır.
## Kaynak tarzı: köyler/Iwagakure_no_Sato.webp — kaba kesme gri taş, sıra sıra küçük koyu pencere yarıkları, kademeli taş çatı,
## iki yanda renkli küt başlıklı yuvarlak kuleler. Ayak izi 30 x 15 (merkez 0), kapı (0, ay, -8) güneyde (n-).

const K = preload("res://scripts/world/iwa_b/kit.gd")
const ST := Color(0.58, 0.56, 0.52)
const ST_D := Color(0.45, 0.43, 0.4)
const ST_L := Color(0.66, 0.63, 0.58)


static func build_site(b, v: Dictionary, ay: float) -> void:
	# kaide (iki basamak) + ana blok (yuvarlatılmış köşe hissi: köşelerde yarı gömülü silindirler)
	b.box(Vector3(0, ay + 0.5, 0), Vector3(30.0, 1.4, 15.0), ST_D)
	b.box(Vector3(0, ay + 1.4, -7.0), Vector3(8.0, 0.4, 1.6), ST_D)
	b.box(Vector3(0, ay + 5.9, 0.5), Vector3(20.0, 9.6, 12.4), ST)
	for s in [-1.0, 1.0]:
		# yan kuleler: alt tambur + bant + üst tambur + renkli kademeli başlık
		var x: float = s * 10.6
		b.cyl(Vector3(x, ay + 6.6, 0.0), 8.4, 11.2, ST.darkened(0.04), true, 18)
		b.cyl(Vector3(x, ay + 8.0, 0.0), 8.9, 0.5, ST_D, false, 18)
		b.cyl(Vector3(x, ay + 13.6, 0.0), 6.6, 3.0, ST_L, true, 16)
		K.cap(b, x, ay + 15.1, 0.0, 3.9, K.CAP_PURPLE if s < 0.0 else K.CAP_ORANGE, 3.6)
		for r in 2:   # kule pencere yarıkları (sahaya ve yanlara)
			for k in 5:
				var a := deg_to_rad(120.0 + k * 30.0) * (1.0 if s > 0.0 else -1.0)
				var p := Vector2(x + sin(a) * 4.22, cos(a) * 4.22)
				b.box(Vector3(p.x, ay + 4.4 + r * 4.2, p.y), Vector3(0.8, 1.3, 0.3), K.DARK, rad_to_deg(a) + 180.0, false)
	# kademeli taş çatı (üç basamak, kenar taç taşları) + tepe fener odası
	for t in 3:
		b.box(Vector3(0, ay + 11.0 + t * 1.1, 0.5), Vector3(21.0 - t * 4.2, 1.1, 13.2 - t * 3.0), ST_D if t % 2 == 0 else ST)
	b.cyl(Vector3(0, ay + 15.2, 0.5), 4.4, 2.6, ST_L, true, 14)
	K.cap(b, 0, ay + 16.5, 0.5, 2.8, K.CAP_ORANGE, 2.6)
	# ön cephe: iki sıra pencere yarığı, kapı portalı, levha, bayrak
	for r in 2:
		for k in 6:
			var x := -8.0 + k * 3.2
			if absf(x) < 2.5 and r == 0:
				continue
			b.box(Vector3(x, ay + 4.0 + r * 3.6, -5.75), Vector3(0.9, 1.4, 0.3), K.DARK, 0.0, false)
			b.box(Vector3(x, ay + 3.2 + r * 3.6, -5.85), Vector3(1.3, 0.2, 0.4), ST_L, 0.0, false)
	b.box(Vector3(0, ay + 3.0, -5.8), Vector3(2.8, 3.6, 0.3), K.DARK, 0.0, false)
	for s in [-1.0, 1.0]:
		b.box(Vector3(s * 2.0, ay + 2.9, -6.3), Vector3(0.9, 4.2, 1.2), ST_D)
	b.box(Vector3(0, ay + 5.3, -6.3), Vector3(5.2, 0.8, 1.4), ST_D)
	b.box(Vector3(0, ay + 7.0, -5.9), Vector3(4.4, 1.6, 0.2), Color(0.9, 0.86, 0.76), 0.0, false)
	b.kanji(Vector3(0, ay + 7.0, -6.05), "忍者学校", 0.85, Color(0.3, 0.16, 0.1), 0.0)
	b.box(Vector3(0, ay + 9.2, -5.85), Vector3(1.6, 1.6, 0.2), Color(0.72, 0.3, 0.18), 0.0, false)
	b.kanji(Vector3(0, ay + 9.2, -5.98), "岩", 1.2, Color(0.95, 0.9, 0.8), 0.0)
	# arka ve yan yüzlerde de yarıklar (düz duvar kalmasın)
	for r in 2:
		for k in 6:
			b.box(Vector3(-8.0 + k * 3.2, ay + 4.0 + r * 3.6, 6.75), Vector3(0.9, 1.4, 0.3), K.DARK, 0.0, false)
	# çatılar arası tel (kuleden kuleye) + kapı önü fenerleri
	K.wire(b, Vector3(-10.6, ay + 12.2, -3.4), Vector3(10.6, ay + 12.2, -3.4), 0.8)
	for s in [-1.0, 1.0]:
		K.lantern(b, s * 4.5, -9.0, ay)

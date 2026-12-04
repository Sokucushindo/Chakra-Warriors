extends RefCounted
## Suna gözetleme kulesi — elle 3B (2026-12-04). Tepe platformu y 41 (etkileşim (0, 41.3, 0)); duvar koşusuyla tırmanılır.
## Suna tarzı: yukarı daralan şişkin katlı kule, kat kuşaklarında yarık pencereler, tepede taşkın yuvarlak seyir terası (korkuluk
## aralıklı), ortada kubbeli küçük gölgelik (sütunlu), bez sancak.

const K = preload("res://scripts/world/suna_b/kit.gd")
const SAND := Color(0.84, 0.7, 0.48)
const SAND_L := Color(0.92, 0.82, 0.62)
const BAND := Color(0.74, 0.59, 0.4)


static func build(b, x: float, n: float, dn: float) -> void:
	build_site(b, {"id": "suna"}, 0.0)


static func build_site(b, v: Dictionary, _y: float) -> void:
	var c := K.ctx(b, 0.0, 0.0, -1.0)
	var y := 0.0
	var r := 5.2
	for t in 4:
		var th := 10.0
		var prof := [Vector2(r, y), Vector2(r * 1.05, y + th * 0.45), Vector2(r * 0.92, y + th)]
		K.lathe(c, Vector3.ZERO, prof, SAND if t % 2 == 0 else SAND_L, 22)
		K.band(c, Vector3.ZERO, y + th * 0.55, K.r_at(prof, y + th * 0.55), 1.4, BAND, 8, t == 0)
		y += th
		r *= 0.92
	# seyir terası: taşkın tabla (y 40..41), parçalı korkuluk, altında payanda halkası
	K.lathe(c, Vector3(0, 38.6, 0), [Vector2(r, 0.0), Vector2(7.6, 1.6), Vector2(7.6, 2.4), Vector2(0.0, 2.4)], SAND_L, 28)
	for k in 14:
		var a := TAU * (k + 0.5) / 14.0
		if k % 4 == 0:
			continue
		K.box(c, K.dir(a) * 7.3 + Vector3(0, 41.5, 0), Vector3(3.2, 1.0, 0.5), BAND, rad_to_deg(-a), true)
	for k in 4:   # gölgelik sütunları + kubbe (ortadaki etkileşim noktasının üstü açık kalır: sütunlar r 3.6)
		var a := TAU * (k + 0.5) / 4.0
		K.lathe(c, K.dir(a) * 3.6 + Vector3(0, 41.0, 0), [Vector2(0.3, 0.0), Vector2(0.26, 3.4), Vector2(0.45, 3.6)], SAND_L, 8)
	K.lathe(c, Vector3(0, 44.6, 0), [Vector2(4.6, 0.0), Vector2(4.0, 1.2), Vector2(2.4, 2.4), Vector2(0.0, 2.9)], SAND, 20, false)
	K.knob(c, Vector3(0, 47.4, 0), 0.5, SAND_L)
	K.rod(c, Vector3(0, 48.0, 0), Vector3(0, 51.0, 0), 0.07, K.WOOD, 5)
	K.box(c, Vector3(0.7, 50.2, 0), Vector3(1.4, 0.9, 0.04), Color(0.16, 0.45, 0.38))
	K.door(c, Vector3(0, 0, -5.2), 0.0, 1.8, 2.8, BAND, Color(0.16, 0.45, 0.38))

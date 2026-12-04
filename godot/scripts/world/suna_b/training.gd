extends RefCounted
## Suna antrenman alanı — elle 3B (2026-12-04): eski düz direk halkasının yerine alçak kum taşı halka duvar (dört geçitli),
## içinde tahta hedef direkleri (kollu), kum torbaları, kenarda gölgelik + su küpleri. Kuklalar / etkileşim noktası paylaşılan kodda.

const K = preload("res://scripts/world/suna_b/kit.gd")
const SAND := Color(0.82, 0.68, 0.46)


static func build_site(b, v: Dictionary, g: Callable) -> void:
	var c := K.ctx(b, 0.0, 0.0, -1.0)
	var gy := func(x: float, n: float) -> Vector3: return Vector3(x, float(g.call(x, n)), n)
	for k in 20:
		var a := TAU * (k + 0.5) / 20.0
		if k % 5 == 0:
			continue   # geçit
		var p: Vector3 = gy.call(sin(a) * 15.0, -cos(a) * 15.0)
		K.box(c, p + Vector3(0, 0.6, 0), Vector3(4.6, 1.2, 0.8), SAND, rad_to_deg(-a), true)
		K.box(c, p + Vector3(0, 1.28, 0), Vector3(4.8, 0.18, 1.1), SAND.lightened(0.1), rad_to_deg(-a))
	for k in 6:   # hedef direkleri (kollu), halkanın içinde
		var a := TAU * k / 6.0 + 0.3
		var p: Vector3 = gy.call(sin(a) * 10.5, -cos(a) * 10.5)
		K.rod(c, p, p + Vector3(0, 2.4, 0), 0.2, K.WOOD, 8)
		K.rod(c, p + Vector3(-0.7, 1.6, 0), p + Vector3(0.7, 1.6, 0), 0.08, K.WOOD_D, 5)
		K.prim(c, "cyl", p + Vector3(0, 1.9, 0) + K.dir(a + PI) * 0.22, Vector3(0.7, 0.06, 0.7), Color(0.75, 0.2, 0.15), Vector3(90, rad_to_deg(-a), 0), 12)
		(c.b as Builder)._collide(K.wp(c, p + Vector3(0, 1.2, 0)), Vector3(0.4, 2.4, 0.4), 0.0)
	for k in 5:   # kum torbaları
		var p: Vector3 = gy.call(12.0 + (k % 3) * 0.9, 4.0 + (k / 3) * 0.8)
		K.prim(c, "sphere", p + Vector3(0, 0.3 + (k / 3) * 0.5, 0), Vector3(1.1, 0.55, 0.7), Color(0.76, 0.68, 0.5), Vector3(0, k * 20, 0), 8)
	var sp: Vector3 = gy.call(-11.0, 6.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			K.rod(c, sp + Vector3(sx * 2.2, 0, sz * 1.6), sp + Vector3(sx * 2.2, 2.8, sz * 1.6), 0.08, K.WOOD, 6)
	K.box(c, sp + Vector3(0, 2.8, 0), Vector3(4.8, 0.05, 3.6), K.CLOTH[0], 0.0, false, 6.0)
	for k in 3:
		K.jar(c, sp + Vector3(-1.2 + k * 1.1, 0, 0.6), 0.8)

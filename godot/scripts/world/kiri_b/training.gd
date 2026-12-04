extends RefCounted
## Kiri antrenman alanı — elle 3B (2026-12-05). Eski direk halkası yerine: r 13 halkada 10 tuğla direk (mavi taşkın başlık + çalı),
## halka boyunca yassı taş döşeme (yürünür, çarpışmasız), dışta tahta hedef tahtaları (kunai izli), su fıçıları, tahta sıra.
## Kuklalar (x -5..5, n 0) ve etkileşim noktası (0, -12) ortak koddan; burada boş bırakılır. build_site(b, v, g): g.call(x, n) zemin.

const K = preload("res://scripts/world/kiri_b/kit.gd")

const BRICK := Color(0.78, 0.69, 0.68)
const BRICK_D := Color(0.64, 0.56, 0.56)
const STONE := Color(0.64, 0.64, 0.63)
const BLUE := Color(0.36, 0.44, 0.72)
const BLUE_D := Color(0.24, 0.3, 0.5)
const WOOD := Color(0.46, 0.34, 0.24)
const WOOD_D := Color(0.3, 0.22, 0.16)
const TARGET := Color(0.86, 0.84, 0.78)
const RED := Color(0.66, 0.22, 0.22)
const METAL := Color(0.6, 0.62, 0.66)


static func build_site(b, v: Dictionary, g) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(v.get("id", "kiri")) + "_antrenman_el")
	var gy := func(p: Vector3) -> float:
		return float(g.call(p.x, -p.z))   # yerel (u, f) -> Builder (x, n = -f)
	var c := K.ctx(b, 0.0, 0.0, 0.0, 0.0)
	# yassı taş döşeme halkası (r 11.5..14.5)
	for k in 30:
		var a := 12.0 * k + rng.randf_range(-2.0, 2.0)
		var p := K.P(a, rng.randf_range(12.0, 14.0), 0.0)
		var s := rng.randf_range(1.3, 2.0)
		K.prim(c, "cyl", p + Vector3(0, gy.call(p) + 0.04, 0), Vector3(s, 0.08, s * 0.8), STONE.darkened(rng.randf() * 0.12), Vector3(0, rng.randf() * 180.0, 0), 7)
	# 10 tuğla direk (etkileşim noktasının (f +12) önü açık: açılar 18 + 36k)
	for k in 10:
		var a := 18.0 + 36.0 * k
		var p := K.P(a, 13.0, 0.0)
		p.y = gy.call(p)
		var h := 5.0 if k % 2 == 0 else 3.6
		var bp: Array = K.brick_prof(0.75, 0.7, 0.0, h, 0.9, BRICK, BRICK_D, false)
		K.lathe(c, p + Vector3(0, -0.4, 0), bp[0], BRICK, 10, true, bp[1])
		K.lathe(c, p + Vector3(0, h - 0.4, 0), [Vector2(0.7, 0.0), Vector2(1.05, 0.2), Vector2(1.1, 0.45), Vector2(0.0, 0.45)], BLUE, 10, true,
			[BLUE_D, BLUE, BLUE, BLUE])
		K.shrubs(c, p + Vector3(0, h + 0.05, 0), 0.8, 2, rng)
		# direkler arası ip (kâğıt bantlı)
		var q := K.P(a + 36.0, 13.0, 0.0)
		q.y = gy.call(q)
		var hq := 5.0 if (k + 1) % 2 == 0 else 3.6
		if k != 4:   # (0, -12) etkileşim tarafında ip yok
			K.rod(c, p + Vector3(0, h - 0.7, 0), q + Vector3(0, hq - 0.7, 0), 0.025, Color(0.82, 0.76, 0.6), 4)
	# hedef tahtaları (halkanın dışında kuzeyde, sahaya bakar)
	for k in 4:
		var a := -40.0 + k * 26.0
		var p := K.P(a, 17.5, 0.0)
		p.y = gy.call(p)
		var yaw := a
		var bas := Basis(Vector3.UP, deg_to_rad(-yaw))
		for s in [-1.0, 1.0]:
			K.rod(c, p + bas * Vector3(s * 0.9, 0.0, 0.0), p + bas * Vector3(s * 0.9, 2.6, 0.0), 0.07, WOOD_D, 5, true)
		K.box(c, p + Vector3(0, 1.9, 0), Vector3(1.8, 1.8, 0.16), TARGET, -yaw, true, 0.0, 0.0)
		for r in [0.75, 0.48, 0.2]:
			K.prim(c, "cyl", p + Vector3(0, 1.9, 0) + bas * Vector3(0, 0, 0.09), Vector3(r * 2.0, 0.02, r * 2.0), RED if r != 0.48 else TARGET, Vector3(90, -yaw, 0), 16)
		for j in 3:   # saplanmış kunailer
			var kp := p + Vector3(0, 1.9, 0) + bas * Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6), 0.25)
			K.prim(c, "box", kp, Vector3(0.05, 0.05, 0.35), METAL.darkened(0.3), Vector3(0, -yaw, 0))
	# su fıçıları + tahta sıra (güneybatı köşesi)
	for k in 3:
		var p := K.P(225.0 + k * 6.0, 16.5, 0.0)
		p.y = gy.call(p)
		K.cyl(c, p + Vector3(0, 0.55, 0), 1.0, 1.1, WOOD, 10, true)
		K.prim(c, "cyl", p + Vector3(0, 1.08, 0), Vector3(0.86, 0.03, 0.86), Color(0.36, 0.56, 0.64), Vector3.ZERO, 10)
		K.prim(c, "cyl", p + Vector3(0, 0.8, 0), Vector3(1.04, 0.08, 1.04), WOOD_D, Vector3.ZERO, 10)
	var bp2 := K.P(140.0, 17.0, 0.0)
	bp2.y = gy.call(bp2)
	K.box(c, bp2 + Vector3(0, 0.45, 0), Vector3(3.6, 0.14, 0.7), WOOD, 50.0, true, 0.0, 0.0)
	for s in [-1.0, 1.0]:
		var lp := bp2 + Basis(Vector3.UP, deg_to_rad(-50.0)) * Vector3(s * 1.5, 0.2, 0)
		K.box(c, lp, Vector3(0.18, 0.4, 0.6), WOOD_D, 50.0, false)

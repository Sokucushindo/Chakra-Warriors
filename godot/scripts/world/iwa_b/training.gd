extends RefCounted
## IWA ANTRENMAN ALANI — elle 3B (2026-12-05). build_site(b, v, g): g.call(x, n) -> zemin y. Kuklalar (x -5..5, n 0) ve
## etkileşim (0, -12) paylaşılan kodda kalır; burada yalnız çevre: aşınmış kaya sütun halkası (Iwa kaya ormanı küçük ölçekte),
## sütunlara gerili halat, tırmanma izleri, dağınık kaya blokları, ortada sıkıştırılmış toprak, taş levha.

const K = preload("res://scripts/world/iwa_b/kit.gd")


static func build_site(b, v: Dictionary, g: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(v["id"]) + "_iwa_antrenman")
	b.cyl(Vector3(0, float(g.call(0.0, 0.0)) + 0.03, 0), 24.0, 0.06, Color(0.6, 0.52, 0.42), false, 28)
	var tops: Array = []
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.35:
			tops.append(Vector3.INF)
			continue   # güney ağzı: etkileşim noktasına giriş açık
		var r := 13.5 + rng.randf_range(-0.8, 0.8)
		var x := sin(a) * r
		var n := cos(a) * r
		var gy: float = g.call(x, n)
		var h := rng.randf_range(4.5, 9.0)
		var info := K.rock(b, x, gy - 0.3, n, rng.randf_range(1.2, 1.8), h, 900 + i, Color(0.55, 0.52, 0.48).darkened(rng.randf_range(0.0, 0.1)), 0.62, true)
		tops.append(Vector3(x, float(info["top"]) - 0.6, n))
		for k in 3:   # tırmanma izi: sütun yüzünde ayak çentikleri
			var p := Vector2(x, n) - Vector2(x, n).normalized() * (float(info["R"]) * 0.9)
			b.box(Vector3(p.x, gy + 1.2 + k * 1.4, p.y), Vector3(0.5, 0.12, 0.3), K.DARK, rad_to_deg(a), false)
	for i in tops.size():
		var p0: Vector3 = tops[i]
		var p1: Vector3 = tops[(i + 1) % tops.size()]
		if p0 != Vector3.INF and p1 != Vector3.INF:
			K.wire(b, p0, p1, 0.9)
	for i in 7:   # dağınık bloklar (kaldırma / tekme taşı)
		var a := rng.randf() * TAU
		var r := rng.randf_range(16.5, 21.0)
		var x := sin(a) * r
		var n := cos(a) * r
		var s := rng.randf_range(0.8, 1.6)
		b.box(Vector3(x, float(g.call(x, n)) + s * 0.45, n), Vector3(s * 1.3, s * 0.9, s), Color(0.52, 0.5, 0.46), rng.randf() * 90.0, true)
	var gy0: float = g.call(-7.0, -15.0)
	b.box(Vector3(-7.0, gy0 + 1.2, -15.0), Vector3(2.2, 2.4, 0.5), Color(0.5, 0.48, 0.45), 0.0, true)
	b.kanji(Vector3(-7.0, gy0 + 1.4, -15.27), "修行", 0.8, Color(0.25, 0.15, 0.1), 0.0)
	K.lantern(b, 6.0, -16.0, float(g.call(6.0, -16.0)))

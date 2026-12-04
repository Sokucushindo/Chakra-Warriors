extends RefCounted
## Kumogakure antrenman alanı — elle 3B (2026-12-05). build_site(b, v, g): g.call(x, n) -> zemin y. Yalnız çevre halkası (kuklalar
## x -5..5, n 0 ve etkileşim (0, -12) ortak kodda kalır). Kumo tarzı: kaya dikmeler (mavi şerit bağlı), aralarında yıldırım
## izi kararmış kırık kaya; zeminde yuvarlak taş saha kenarı.

const KIT = preload("res://scripts/world/kumo_b/kit.gd")
const ROCK := Color(0.6, 0.57, 0.52)
const BLUE := Color(0.24, 0.45, 0.72)
const STONE := Color(0.72, 0.7, 0.66)


static func build_site(b, v: Dictionary, g) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(v["id"]) + "_antrenman_k")
	for k in 40:   # saha kenarı taş halka (alçak, üstünden geçilir)
		var a := 360.0 * (k + 0.5) / 40.0
		var u := KIT.dirv(a)
		var gy: float = g.call(u.x * 16.0, u.y * 16.0)
		KIT.sbox(b, Vector3(u.x * 16.0, gy + 0.15, u.y * 16.0), Vector3(2.6, 0.3, 0.8), STONE, a + 90.0, false)
	for i in 10:
		var a2 := 36.0 * i + 18.0
		var u2 := KIT.dirv(a2)
		var p := Vector3(u2.x * 13.0, 0, u2.y * 13.0)
		p.y = float(g.call(p.x, p.z)) - 0.5
		var h := rng.randf_range(4.5, 6.5)
		# kaya dikme: hafif eğik, kesik uçlu (kendi şekliyle katı)
		b.crag(p, 1.6, h, ROCK.darkened(rng.randf() * 0.1), 216 + i % 4, true, rng.randf() * 360.0)
		KIT.lathe(b, p + Vector3(0, h * 0.55, 0), [Vector2(0.62, 0.0), Vector2(0.58, 0.45)], BLUE, 12, false)
		if i % 3 == 0:
			b.boulder(p + Vector3(u2.x * 2.0, 0.5, u2.y * 2.0), Vector3(1.6, 1.0, 1.3), Color(0.22, 0.2, 0.19), i, true, rng.randf() * 360.0)

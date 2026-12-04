extends RefCounted
## Suna büyük kule halkası + yüksek geçitler — elle 3B (2026-12-04). Eski: düz silindir + kubbe + daire pencere, kutu köprü.
## Kaynak refs/suna/Kazekage_Residence.jpg (arkadaki kuleler): üst üste şişkin katlar, her kat kesiminde taşkın kuşak ve içinde
## yuvarlak köşeli koyu pencere sırası, katlar yukarı daralır, tepede basık kubbe + kısa topuz. Yerleşim aynı: 10 kule r 210,
## yükseklik rng 34-52 (eski rng sırası korunur), geçitler iki kule arasında h*0.6 yüksekliğinde (en alçağa göre).
## Geçit: kemerli alt taşıyıcı + korkuluklu yürüyüş yolu (yürünür, iki yanı duvar) + uçlarda kulede kemerli kapı.

const K = preload("res://scripts/world/suna_b/kit.gd")
const SAND := Color(0.85, 0.71, 0.5)
const SAND_L := Color(0.91, 0.8, 0.6)
const BAND := Color(0.76, 0.61, 0.42)
const DECK := Color(0.8, 0.66, 0.46)


static func build(b, x: float, n: float, dn: float) -> void:   # önizleme
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	ring(b, rng, 1)


## rng: köy rng'si (eski sırayla: her kule için bir randf_range(34, 52)); count: önizlemede az kule
static func ring(b, rng: RandomNumberGenerator, count := 10) -> Array:
	var c := K.ctx(b, 0.0, 0.0, -1.0)
	var tops: Array = []
	for k in 10:
		var a := TAU * k / 10
		var o := Vector2(sin(a), cos(a)) * 210.0
		var h := rng.randf_range(34, 52)
		if k >= count:
			continue
		_tower(c, Vector3(o.x, 0, o.y), h, k)
		tops.append(Vector3(o.x, h * 0.6, o.y))
	if count < 10:
		return tops
	for k in 10:
		_bridge(c, tops[k], tops[(k + 1) % 10])
	return tops


static func _tower(c: Dictionary, cen: Vector3, h: float, k: int) -> void:
	# katlar: alt kat geniş (r 19), her kat ~0.9 daralır, kat boyu toplam h'yi doldurur
	var tiers := 4 if h > 42.0 else 3
	var th := h / tiers
	var r := 19.0
	var y := 0.0
	for t in tiers:
		var r1 := r * 0.9
		var prof := [Vector2(r, y), Vector2(r * 1.05, y + th * 0.42), Vector2(r1 * 1.02, y + th)]
		K.lathe(c, cen, prof, SAND if t % 2 == 0 else SAND_L, 32)
		# kat kuşağı (kat birleşiminde) + pencere sırası
		var by := y + th * 0.55
		K.band(c, cen, by, K.r_at(prof, by), 2.6, BAND, -1, t == 0)
		K.prim(c, "cyl", cen + Vector3(0, y + th, 0), Vector3(r1 * 2.0 + 1.6, 0.8, r1 * 2.0 + 1.6), BAND.darkened(0.05), Vector3.ZERO, 32)
		y += th
		r = r1
	K.lathe(c, cen + Vector3(0, h + 0.4, 0), [Vector2(r + 0.6, 0.0), Vector2(r * 0.94, 3.2), Vector2(r * 0.66, 6.8), Vector2(0.0, 8.6)], SAND_L, 32)
	K.knob(c, cen + Vector3(0, h + 8.4, 0), 1.6, SAND_L)
	# zemin kapısı (merkeze bakan yüz) + tente
	var inward := atan2(-cen.x, cen.z)   # yerel açı: a=0 ön (f-) -> dir(a) = (sin, -cos)
	var d := K.dir(inward)
	K.door(c, cen + d * 18.9, inward, 3.2, 4.4, BAND, K.CLOTH[k % K.CLOTH.size()])
	K.awning(c, cen + d * 19.0, inward, 6.0, 2.6, 4.9, K.CLOTH[(k + 2) % K.CLOTH.size()])
	K.jar(c, cen + d * 20.5 + Vector3(cos(inward), 0, sin(inward)) * 3.6, 1.2)


static func _bridge(c: Dictionary, p0: Vector3, p1: Vector3) -> void:
	var y := minf(p0.y, p1.y)
	var a := Vector3(p0.x, y, p0.z)
	var e := Vector3(p1.x, y, p1.z)
	var dv := e - a
	var L := dv.length()
	var u := dv / L
	var ry := rad_to_deg(atan2(u.x, u.z))
	var s0 := a + u * 17.0   # kule yüzeyinden başla (r ~17-19 bu yükseklikte)
	var s1 := e - u * 17.0
	var span := s0.distance_to(s1)
	var mid := (s0 + s1) * 0.5
	var side := Vector3(u.z, 0, -u.x)
	# yürüyüş tabliyesi + iki yanda alçak duvar (kenar başlığı taşkın)
	K.box(c, mid + Vector3(0, -0.6, 0), Vector3(5.2, 1.2, span + 2.0), DECK, ry, true)
	for s in [-1.0, 1.0]:
		K.box(c, mid + side * s * 2.45 + Vector3(0, 0.55, 0), Vector3(0.45, 1.1, span + 1.0), SAND_L, ry, true)
		K.box(c, mid + side * s * 2.45 + Vector3(0, 1.15, 0), Vector3(0.7, 0.18, span + 1.2), BAND, ry)
	# alt taşıyıcı kemer: tabliye altında kavisli kiriş dilimleri (yarım elips sarkıt)
	var segs := 10
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var d0 := 1.2 + sin(t0 * PI) * 3.4
		var d1 := 1.2 + sin(t1 * PI) * 3.4
		var q0 := s0.lerp(s1, t0) - Vector3(0, d0, 0)
		var q1 := s0.lerp(s1, t1) - Vector3(0, d1, 0)
		K.rod(c, q0, q1, 0.9, BAND, 8)
	# askı çubukları (kemer -> tabliye)
	for i in range(1, segs):
		var t := float(i) / segs
		var q := s0.lerp(s1, t)
		K.rod(c, q - Vector3(0, 1.2 + sin(t * PI) * 3.4, 0), q - Vector3(0, 1.1, 0), 0.22, BAND.darkened(0.1), 6)
	# uçlarda kemerli kapı (kule yüzeyine)
	for s in [[s0, 1.0], [s1, -1.0]]:
		var p: Vector3 = s[0]
		var ang := atan2(u.x * s[1], -u.z * s[1])
		K.door(c, p - u * s[1] * 0.6, ang, 3.0, 3.6, BAND, K.CLOTH[1])

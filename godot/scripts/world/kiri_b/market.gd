extends RefCounted
## Kiri çarşısı — elle 3B (2026-12-05). Kage meydanının güneydoğusunda taş döşeli çarşı meydanı:
##  - ortada açık revaklı yuvarlak ÇARŞI SALONU (tuğla ayaklar arası kemerler, mor kiremit külah, tepede çalı bahçesi): [F] Kiri Pazarı
##  - meydanı çevreleyen tezgâh sıraları: tuğla tezgâh gövdesi, dikmeli kumaş tente, ürünler (balık tepsisi, deniz yosunu demeti,
##    tuz çuvalı, testiler), asılı kâğıt fenerler; aralarında fener dizileri
##  - su köyü dokusu: meydanın köşesinde taş havuzlu çeşme (su yüzü), fıçılar, el arabası
## build(b, x, n): meydan merkezi (köy yerel), meydan 76 x 96 m, kuzey kenarı n + 48.

const K = preload("res://scripts/world/kiri_b/kit.gd")
const STALLS = preload("res://scripts/world/street_stalls.gd")

const PAVE := Color(0.66, 0.66, 0.66)
const PAVE_D := Color(0.56, 0.56, 0.57)
const BRICK := Color(0.76, 0.68, 0.67)
const BRICK_D := Color(0.62, 0.55, 0.54)
const STONE := Color(0.7, 0.7, 0.7)
const PURPLE := Color(0.46, 0.33, 0.47)
const PURPLE_D := Color(0.32, 0.23, 0.34)
const WOOD := Color(0.44, 0.32, 0.22)
const WOOD_D := Color(0.3, 0.22, 0.16)
const CLOTH := [Color(0.22, 0.4, 0.6), Color(0.88, 0.88, 0.84), Color(0.26, 0.5, 0.48), Color(0.36, 0.3, 0.52), Color(0.56, 0.3, 0.4)]
const GOODS := [Color(0.66, 0.68, 0.7), Color(0.2, 0.32, 0.22), Color(0.92, 0.92, 0.88), Color(0.74, 0.42, 0.3), Color(0.82, 0.7, 0.38), Color(0.5, 0.36, 0.6)]
const LAMP := Color(0.95, 0.88, 0.7)
const W := 76.0
const D := 96.0


static func build(b, x: float, n: float, rng: RandomNumberGenerator) -> void:
	var c := K.ctx(b, x, n, 0.0)
	# döşeme (ince plaka; çimen temizliği b.box ile) + derz ızgarası
	b.box(Vector3(x, -0.15, n), Vector3(W, 0.4, D), PAVE, 0.0, false)
	for k in int(W / 4.0) + 1:
		K.prim(c, "box", Vector3(-W * 0.5 + k * 4.0, 0.055, 0), Vector3(0.08, 0.02, D), PAVE_D)
	for k in int(D / 4.0) + 1:
		K.prim(c, "box", Vector3(0, 0.055, -D * 0.5 + k * 4.0), Vector3(W, 0.02, 0.08), PAVE_D)
	K.prim(c, "box", Vector3(0, 0.03, 0), Vector3(W + 1.0, 0.06, D + 1.0), PAVE_D.darkened(0.1))
	_hall(c, Vector3(0, 0, 0), rng)
	b.interact(Vector3(x, 0, n - 13.0), 6, "shop_items", "[F] Kiri Pazarı")
	# tezgâh sıraları: doğu ve batı kenarı (içe bakar), güney kenarı
	var cnt := 0
	for s in [-1.0, 1.0]:
		var f := -D * 0.5 + 9.0
		while f < D * 0.5 - 8.0:
			_stall(c, Vector3(s * (W * 0.5 - 5.0), 0, f), 90.0 * s, rng, cnt)
			cnt += 1
			f += 8.5
	var u := -W * 0.5 + 12.0
	while u < W * 0.5 - 11.0:
		if absf(u) > 6.0:
			_stall(c, Vector3(u, 0, D * 0.5 - 5.0), 180.0, rng, cnt)
			cnt += 1
		u += 8.5
	# fener dizileri (salondan tezgâh sıralarına)
	for s in [-1.0, 1.0]:
		for f in [-24.0, 0.0, 24.0]:
			_lanterns(c, Vector3(s * 11.0, 5.4, f), Vector3(s * (W * 0.5 - 7.5), 4.4, f), rng)
	# çeşme (kuzeydoğu köşesi) + fıçılar + el arabası
	_fountain(c, Vector3(W * 0.5 - 14.0, 0, -D * 0.5 + 14.0))
	for k in 4:
		var p := Vector3(-W * 0.5 + 12.0 + k * 1.1, 0, -D * 0.5 + 10.0 + (k % 2) * 0.9)
		K.cyl(c, p + Vector3(0, 0.55, 0), 0.9, 1.1, WOOD, 8, true)
		K.prim(c, "cyl", p + Vector3(0, 0.8, 0), Vector3(0.95, 0.08, 0.95), WOOD_D, Vector3.ZERO, 8)
	_cart(c, Vector3(-W * 0.5 + 16.0, 0, -D * 0.5 + 16.0), 30.0)


# ------------------------------------------------------------------ yuvarlak çarşı salonu
static func _hall(c: Dictionary, p: Vector3, rng: RandomNumberGenerator) -> void:
	var R := 11.0
	var H := 6.0
	var n := 10
	for k in n:   # tuğla ayaklar
		var a := 360.0 * k / n
		var q := p + K.P(a, R, 0.0)
		K.box(c, q + Vector3(0, H * 0.5, 0), Vector3(2.0, H, 2.0), BRICK, -a, true, 0.0, 0.2)
		K.box(c, q + Vector3(0, 0.25, 0), Vector3(2.5, 0.5, 2.5), STONE, -a, false)
	# kemer kuşağı (ayakların üstünde halka kiriş) + üst duvar bandı
	K.arc(c, 0.0, 360.0, R - 1.0, R + 1.0, H, H + 1.8, BRICK, 12.0, true, BRICK_D, BRICK_D)
	for k in n:   # kemer süsü: ayaklar arası yarım daire taş
		var a := 360.0 * (k + 0.5) / n
		var q := p + K.P(a, R + 1.02, H - 0.2)
		K.prim(c, "cyl", q, Vector3(4.6, 0.1, 2.4), STONE, Vector3(90, -a, 0), 14)
	# mor kiremit külah + bahçe
	K.lathe(c, p, [Vector2(R - 0.8, H + 1.6), Vector2(R + 2.4, H + 1.4), Vector2(R + 2.2, H + 2.0), Vector2(R * 0.45, H + 6.2), Vector2(R * 0.4, H + 6.4), Vector2(0.0, H + 6.4)],
		PURPLE, 32, true, [PURPLE_D, PURPLE_D, PURPLE, PURPLE, PURPLE, PURPLE])
	for f in [0.3, 0.6]:
		var rr: float = lerpf(R + 2.2, R * 0.45, f)
		K.prim(c, "cyl", p + Vector3(0, lerpf(H + 2.0, H + 6.2, f) + 0.05, 0), Vector3(rr * 2.0, 0.08, rr * 2.0), PURPLE_D, Vector3.ZERO, 32)
	K.shrubs(c, p + Vector3(0, H + 6.4, 0), 3.4, 5, rng)
	# içeride dairesel tezgâh + ortada su testileri
	K.arc(c, 0.0, 360.0, 4.0, 5.2, 0.0, 1.0, WOOD, 20.0, true, WOOD.lightened(0.1))
	for k in 8:
		var a := 45.0 * k
		K.prim(c, "sphere", p + K.P(a, 4.6, 1.25), Vector3(0.6, 0.5, 0.6), GOODS[k % GOODS.size()], Vector3.ZERO, 8)
	# asma tabela: 市 (ön, güney)
	K.box(c, p + K.P(180.0, R + 1.1, H + 0.9), Vector3(3.4, 1.4, 0.3), PURPLE_D, 0.0, false)
	(c.b).kanji(K.bl(c, p + K.P(180.0, R + 1.3, H + 0.9)), "市場", 0.9, Color(0.96, 0.95, 0.9), float(c.yaw))


# ------------------------------------------------------------------ tezgâh (2026-12-05): köyün yemek / ağ tezgâhı (StreetStalls, Kiri tarzı: tuğla, noren); ön yerel +z
static func _stall(c: Dictionary, p: Vector3, yaw: float, rng: RandomNumberGenerator, idx: int) -> void:
	var bas := Basis(Vector3.UP, deg_to_rad(-yaw))
	var o: Vector3 = K.wp(c, p)
	var fw: Vector3 = K.wp(c, p + bas * Vector3(0, 0, 1)) - o
	STALLS.stall(c.b, STALLS.frame(o, fw), "kiri", idx, rng)

static func _lanterns(c: Dictionary, a: Vector3, e: Vector3, rng: RandomNumberGenerator) -> void:
	K.rod(c, a, e, 0.03, WOOD_D, 4)
	var n := int(a.distance_to(e) / 2.4)
	for k in n:
		var t := (k + 0.5) / n
		var q := a.lerp(e, t) - Vector3(0, sin(t * PI) * 0.6 + 0.35, 0)
		K.prim(c, "sphere", q, Vector3(0.42, 0.55, 0.42), LAMP if k % 3 != 1 else Color(0.62, 0.78, 0.9), Vector3.ZERO, 8)


static func _fountain(c: Dictionary, p: Vector3) -> void:
	K.arc(c, 0.0, 360.0, 3.6, 4.2, 0.0, 0.8, STONE, 30.0, true, STONE.lightened(0.08), null, p)
	K.lathe(c, p + Vector3(0, 0.62, 0), [Vector2(3.6, 0.0), Vector2(0.0, 0.0)], Color(0.32, 0.52, 0.6), 18, false)
	K.cyl(c, p + Vector3(0, 1.0, 0), 1.0, 2.0, STONE, 10, true)
	K.lathe(c, p + Vector3(0, 2.0, 0), [Vector2(1.6, 0.0), Vector2(1.7, 0.3), Vector2(0.0, 0.3)], STONE.lightened(0.05), 14, false)
	K.prim(c, "cyl", p + Vector3(0, 2.35, 0), Vector3(2.8, 0.04, 2.8), Color(0.4, 0.6, 0.68), Vector3.ZERO, 14)


static func _cart(c: Dictionary, p: Vector3, yaw: float) -> void:
	var bas := Basis(Vector3.UP, deg_to_rad(-yaw))
	K.box(c, p + bas * Vector3(0, 0.9, 0), Vector3(1.6, 0.5, 2.6), WOOD, -yaw, true)
	for s in [-1.0, 1.0]:
		K.prim(c, "cyl", p + bas * Vector3(s * 0.95, 0.55, 0.2), Vector3(1.1, 0.12, 1.1), WOOD_D, Vector3(0, -yaw, 90), 12)
	K.rod(c, p + bas * Vector3(-0.5, 0.9, -1.3), p + bas * Vector3(-0.5, 0.4, -3.2), 0.06, WOOD_D)
	K.rod(c, p + bas * Vector3(0.5, 0.9, -1.3), p + bas * Vector3(0.5, 0.4, -3.2), 0.06, WOOD_D)
	for k in 3:
		K.prim(c, "sphere", p + bas * Vector3(-0.4 + k * 0.4, 1.35, 0.3), Vector3(0.6, 0.45, 0.5), GOODS[2], Vector3.ZERO, 7)

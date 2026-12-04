extends RefCounted
## Yugakure evleri — elle 3B ev seti (2026-12-05 gece). Builder._house_body kancası: b.house(..., "yu", ...) buraya gelir.
## Kaynak refs/yu/yu_sheet.jpg: kaplıca kasabası; kızıl-kahve oluklu tek eğimli çatılı "おみやげ" dükkânı (kırmızı tabela,
## sarkan bayrak afişler), kırmızı kâğıt fenerler, ahşap korkuluklar, taş döşeme. Türler: kat kat ahşap han (ryokan), hamam
## (sentō: tuğla baca), açık hava kaplıcası (rotenburo: çit + taş havuz), hediyelik dükkânı, çay evi, kasaba evi, ambar (kura).
## Çatılar ALÇAK eğimli (sivri yok). Altyapı: kiri_b/houses (_new_t, _conv, SPlacer) + konoha_b _hip.
const KI = preload("res://scripts/world/kiri_b/houses.gd")
const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.07, 0.06, 0.06)
const GLOW := Color(0.98, 0.78, 0.45)
const WOOD := Color(0.5, 0.34, 0.22)
const WOOD_D := Color(0.32, 0.22, 0.15)
const WOOD_L := Color(0.66, 0.5, 0.34)
const PLASTER := Color(0.92, 0.89, 0.82)
const LANTERN := Color(0.86, 0.2, 0.14)
const STONE := Color(0.6, 0.58, 0.54)
const STONE_D := Color(0.42, 0.41, 0.4)
const WATER := Color(0.42, 0.66, 0.68)
const BRICK := Color(0.55, 0.3, 0.22)
const SIGN := Color(0.82, 0.14, 0.14)
const W := Color(0.95, 0.95, 0.95)
const R := Color(1, 1, 1)

## Duvar: sıcak ahşap / koyu ahşap / krem sıva / bal rengi / gri ahşap; çatı: koyu kiremit gri, kızıl-kahve (ref), koyu yeşil, kahve
const PAL_W := [
	[Color(0.66, 0.5, 0.34), Color(0.62, 0.47, 0.32), Color(0.7, 0.53, 0.37)],
	[Color(0.5, 0.37, 0.26), Color(0.46, 0.34, 0.24), Color(0.54, 0.4, 0.28)],
	[Color(0.9, 0.86, 0.78), Color(0.86, 0.82, 0.74), Color(0.93, 0.9, 0.83)],
	[Color(0.74, 0.58, 0.38), Color(0.7, 0.55, 0.36), Color(0.78, 0.62, 0.42)],
	[Color(0.58, 0.54, 0.48), Color(0.54, 0.5, 0.45), Color(0.62, 0.58, 0.52)],
]
const PAL_R := [
	[Color(0.26, 0.27, 0.3), Color(0.3, 0.31, 0.34)],
	[Color(0.56, 0.3, 0.2), Color(0.52, 0.28, 0.19)],
	[Color(0.22, 0.32, 0.26), Color(0.2, 0.29, 0.24)],
	[Color(0.4, 0.28, 0.2), Color(0.36, 0.25, 0.18)],
	[Color(0.32, 0.3, 0.32), Color(0.28, 0.27, 0.29)],
]
const TYPES := [
	["ryokan", ["core", "res"], 2], ["kucuk_han", ["res", "core"], 1], ["sento", ["core", "res"], 1], ["omiyage", ["core"], 0],
	["rotenburo", ["res", "edge"], 0], ["machiya", ["res", "core"], 1], ["chaya", ["core", "edge"], 0], ["kura", ["edge", "res"], 1],
	["minka", ["edge"], 0], ["izakaya", ["core"], 0],
]

static var templates: Array = []
static var _mx := Mutex.new()


static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var rr := Vector2(x, n).length()
	var zone := "core" if rr < 170.0 else ("res" if rr < 360.0 else "edge")
	if String(b.key) != "yu":
		zone = "res"
	var sector := absi(hash(Vector2i(floori(x / 130.0), floori(n / 130.0)))) % 5
	var ti := _pick(zone, wdt + 1.5, dep + 1.5, rng, 0.5 if floors >= 3 else 0.0)
	var pw: Array = PAL_W[sector]
	var pr: Array = PAL_R[sector]
	var t: Dictionary = templates[ti]
	_placer(b).sadd(b.w(Vector3(x, 0, n)), yaw, (pw[rng.randi() % pw.size()] as Color).darkened(rng.randf_range(0.0, 0.05)), pr[rng.randi() % pr.size()], ti, int(t["dti"]))
	b.last_house = {"w": t["w"], "d": t["d"], "h": t["h"], "cols": []}
	return true


static func _pick(zone: String, maxw: float, maxd: float, rng: RandomNumberGenerator, tall := 0.0) -> int:
	var cand: Array = []
	var wsum := 0.0
	for i in templates.size():
		var t: Dictionary = templates[i]
		if float(t["w"]) > maxw or float(t["d"]) > maxd:
			continue
		var zl: Array = TYPES[i][1]
		var wgt := 0.1
		if zone in zl:
			wgt = 3.0 if zl[0] == zone else 1.5
		if int(TYPES[i][2]) == 2:
			wgt *= 1.0 + tall
		cand.append([i, wgt])
		wsum += wgt
	if cand.is_empty():
		return 6
	var r := rng.randf() * wsum
	for c in cand:
		r -= float(c[1])
		if r <= 0.0:
			return int(c[0])
	return int(cand[cand.size() - 1][0])


static func _placer(b):
	if b.placer != null and b.placer.has_method("sadd") and is_same(b.placer.tpl, templates):
		return b.placer
	var kp = KI.SPlacer.new(b.root, b.key)
	kp.view = b.view_dist
	kp.pack_chance = 0.0
	kp.tpl = templates
	if b.placer != null:
		kp.inner = b.placer
	b.placer = kp
	return kp


static func ensure() -> void:
	if not templates.is_empty():
		return
	_mx.lock()
	if templates.is_empty():
		HouseKit.ensure()
		var out: Array = []
		for i in TYPES.size():
			var rng := RandomNumberGenerator.new()
			rng.seed = 9700 + i * 23
			var T: Dictionary = KI._new_t(rng)
			out.append(KI._conv(T, _call(i, T)))
		templates = out
	_mx.unlock()


static func build(b, x: float, n: float, dn: float) -> void:
	templates.clear()
	ensure()
	var kp = KI.SPlacer.new(b.root, b.key)
	kp.tpl = templates
	for k in templates.size():
		var s := k % 5
		kp.sadd(b.w(Vector3(x + (k % 5 - 2.0) * 24.0, 0, n + (k / 5) * 28.0 * -dn)), 0.0 if dn < 0.0 else 180.0, PAL_W[s][0], PAL_R[s][0], k, int(templates[k]["dti"]))
		print("YH tur %d %s w %.1f d %.1f h %.1f ucgen %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"]])
	kp.preview_meshes()


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_ryokan(T)
		1: return _t_kucuk_han(T)
		2: return _t_sento(T)
		3: return _t_omiyage(T)
		4: return _t_rotenburo(T)
		5: return _t_machiya(T)
		6: return _t_chaya(T)
		7: return _t_kura(T)
		8: return _t_minka(T)
		9: return _t_izakaya(T)
	return _t_chaya(T)


# ------------------------------------------------------------------ ortak parçalar (ön -Z, zemin y 0)
static func _blk(T: Dictionary, p: Vector3, s: Vector3, col := W) -> void:
	T["w"].add("box", p, s, col)


static func _det(T: Dictionary, p: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	T["d"].add("box", p, s, col, rot)


## Alçak kiremit kırma çatı (eğim ~22°) + koyu mahya
static func _roof(T: Dictionary, cx: float, cz: float, y: float, w: float, d: float, over := 0.9) -> float:
	var h: float = minf(w, d) * 0.2 + 0.3
	var rf = T["r"]
	var st: int = rf.verts.size()
	KH._hip(rf, Vector3(cx, y, cz), w + over * 2.0, d + over * 2.0, h, R)
	rf.parts.append([st, rf.verts.size()])
	_det(T, Vector3(cx, y - 0.1, cz), Vector3(w + over * 2.0, 0.2, d + over * 2.0), WOOD_D)
	var rl: float = absf(w - d) + 0.6
	_det(T, Vector3(cx, y + h + 0.1, cz), Vector3(rl, 0.25, 0.35) if w >= d else Vector3(0.35, 0.25, rl), R.darkened(0.4))
	return y + h + 0.2


## Kat arası saçak (pent): duvardan dışa eğik kiremit şerit, dört yan
static func _pent(T: Dictionary, cx: float, cz: float, y: float, w: float, d: float, out := 1.2) -> void:
	for s in [-1.0, 1.0]:
		T["r"].add("box", Vector3(cx, y, cz + s * (d * 0.5 + out * 0.45)), Vector3(w + out * 2.0, 0.18, out), R, Vector3(s * 18.0, 0, 0))
		T["r"].add("box", Vector3(cx + s * (w * 0.5 + out * 0.45), y, cz), Vector3(out, 0.18, d), R, Vector3(0, 0, -s * 18.0))


## Kırmızı kâğıt fener (chōchin): kırmızı gövde, koyu kapaklar
static func _lantern(T: Dictionary, p: Vector3, s := 1.0) -> void:
	T["d"].add("sphere", p, Vector3(0.55, 0.75, 0.55) * s, LANTERN, Vector3.ZERO, 8)
	T["d"].add("cyl", p + Vector3(0, 0.38 * s, 0), Vector3(0.36 * s, 0.08, 0.36 * s), DARK, Vector3.ZERO, 8)
	T["d"].add("cyl", p - Vector3(0, 0.38 * s, 0), Vector3(0.36 * s, 0.08, 0.36 * s), DARK, Vector3.ZERO, 8)
	_det(T, p + Vector3(0, 0.55 * s, 0), Vector3(0.04, 0.3, 0.04), DARK)


## Kafes pencere (koyu sık çubuk) / ışıklı şoji
static func _win(T: Dictionary, p: Vector3, w: float, h: float, f := -1.0, shoji := false) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	_det(T, p, Vector3(w, h, 0.05), (GLOW if rng.randf() < 0.35 else PLASTER) if shoji else (GLOW if rng.randf() < 0.2 else DARK))
	var k := maxi(3, int(w / (0.45 if shoji else 0.2)))
	for i in k + 1:
		_det(T, Vector3(p.x - w * 0.5 + i * w / k, p.y, p.z + f * 0.05), Vector3(0.05, h, 0.05), WOOD_D)
	if shoji:
		for j in 3:
			_det(T, Vector3(p.x, p.y - h * 0.5 + (j + 1) * h / 4.0, p.z + f * 0.05), Vector3(w, 0.05, 0.05), WOOD_D)


## Noren perdeli giriş
static func _door(T: Dictionary, p: Vector3, w := 1.8, h := 2.3, noren_col := Color(0.2, 0.25, 0.45)) -> void:
	_det(T, p + Vector3(0, h * 0.5, -0.04), Vector3(w, h, 0.08), DARK)
	_det(T, p + Vector3(0, h + 0.12, -0.08), Vector3(w + 0.4, 0.24, 0.16), WOOD_D)
	for q in 3:
		_det(T, p + Vector3((q - 1) * w / 3.0, h - 0.5, -0.2), Vector3(w / 3.0 - 0.05, 0.95, 0.03), noren_col)
	_det(T, p + Vector3(0, h - 0.5, -0.22), Vector3(0.4, 0.4, 0.02), PLASTER)   # perde ortasında 湯 armasının yeri (beyaz daire yerine kare leke)


## Balkon korkuluğu (önde, belli yükseklikte)
static func _rail(T: Dictionary, cx: float, w: float, y: float, z: float) -> void:
	_det(T, Vector3(cx, y + 0.9, z), Vector3(w, 0.1, 0.12), WOOD_L)
	_det(T, Vector3(cx, y + 0.05, z), Vector3(w, 0.12, 0.6), WOOD_D)
	var k := int(w / 0.35)
	for i in k:
		_det(T, Vector3(cx - w * 0.5 + (i + 0.5) * w / k, y + 0.47, z), Vector3(0.05, 0.8, 0.05), WOOD_L)


# ------------------------------------------------------------------ türler
## 0) Ryokan: üç katlı ahşap han, kat aralarında saçak, üst katlarda balkon + şoji, girişte iki fener ve büyük noren
static func _t_ryokan(T: Dictionary) -> Array:
	var w := 13.0
	var d := 9.0
	var fh := 3.3
	_blk(T, Vector3(0, 0.3, 0), Vector3(w + 0.4, 0.6, d + 0.4), STONE_D)
	_blk(T, Vector3(0, 0.6 + fh * 1.5, 0), Vector3(w, fh * 3.0, d))
	for f in 3:
		var y0 := 0.6 + f * fh
		if f > 0:
			_pent(T, 0.0, 0.0, y0 - 0.05, w, d, 1.0)
			_rail(T, 0.0, w - 0.6, y0, -d * 0.5 - 0.45)
		for i in 4:
			var x := -w * 0.5 + (i + 0.5) * w / 4.0
			if f == 0 and absf(x) < 2.0:
				continue
			_win(T, Vector3(x, y0 + 1.6, -d * 0.5 - 0.03), 2.4, 1.5, -1.0, f > 0)
			_win(T, Vector3(x, y0 + 1.6, d * 0.5 + 0.03), 2.4, 1.5, 1.0, true)
	_door(T, Vector3(0, 0.6, -d * 0.5), 2.4, 2.4, Color(0.18, 0.22, 0.42))
	for s in [-1.0, 1.0]:
		_lantern(T, Vector3(s * 1.8, 2.6, -d * 0.5 - 0.5), 1.2)
	# ön tabela levhası (koyu ahşap, açık kenar)
	_det(T, Vector3(0, 0.6 + fh - 0.35, -d * 0.5 - 0.15), Vector3(3.6, 0.7, 0.12), WOOD_D)
	_det(T, Vector3(0, 0.6 + fh - 0.35, -d * 0.5 - 0.22), Vector3(3.2, 0.5, 0.04), PLASTER.darkened(0.1))
	var top := _roof(T, 0.0, 0.0, 0.6 + fh * 3.0, w, d)
	return [w + 2.8, d + 3.0, 0.6 + fh * 3.0, top]


## 1) Küçük han: iki katlı, üst balkon + şoji, saçak, fener sırası
static func _t_kucuk_han(T: Dictionary) -> Array:
	var w := 10.0
	var d := 7.5
	var fh := 3.2
	_blk(T, Vector3(0, 0.25, 0), Vector3(w + 0.4, 0.5, d + 0.4), STONE_D)
	_blk(T, Vector3(0, 0.5 + fh, 0), Vector3(w, fh * 2.0, d))
	_pent(T, 0.0, 0.0, 0.5 + fh - 0.05, w, d, 1.0)
	_rail(T, 0.0, w - 0.6, 0.5 + fh, -d * 0.5 - 0.45)
	for x: float in [-3.2, 0.0, 3.2]:
		_win(T, Vector3(x, 0.5 + fh + 1.6, -d * 0.5 - 0.03), 2.2, 1.4, -1.0, true)
		if absf(x) > 1.0:
			_win(T, Vector3(x, 2.1, -d * 0.5 - 0.03), 2.2, 1.2)
	_door(T, Vector3(0, 0.5, -d * 0.5), 2.0, 2.3)
	for i in 4:
		_lantern(T, Vector3(-3.6 + i * 2.4, 0.5 + fh - 0.7, -d * 0.5 - 1.4), 0.8)
	var top := _roof(T, 0.0, 0.0, 0.5 + fh * 2.0, w, d)
	return [w + 2.8, d + 3.4, 0.5 + fh * 2.0, top]


## 2) Hamam (sentō): yüksek tavanlı tek gövde, giriş üstünde yayvan saçaklı tabela, arkada kare tuğla baca (düz ağızlı)
static func _t_sento(T: Dictionary) -> Array:
	var w := 11.0
	var d := 9.0
	_blk(T, Vector3(0, 0.3, 0), Vector3(w + 0.4, 0.6, d + 0.4), STONE_D)
	_blk(T, Vector3(0, 0.6 + 2.6, 0), Vector3(w, 5.2, d))
	for s in [-1.0, 1.0]:   # erkek / kadın girişleri (mavi / kırmızı noren)
		_door(T, Vector3(s * 2.4, 0.6, -d * 0.5), 1.8, 2.3, Color(0.2, 0.25, 0.5) if s < 0.0 else Color(0.7, 0.18, 0.18))
	for x: float in [-3.6, 0.0, 3.6]:   # yüksek pencere şeridi
		_win(T, Vector3(x, 4.6, -d * 0.5 - 0.03), 2.0, 0.9, -1.0, true)
	_det(T, Vector3(0, 3.6, -d * 0.5 - 0.6), Vector3(w * 0.7, 0.16, 1.2), R.darkened(0.3), Vector3(-15, 0, 0))   # giriş saçağı
	_det(T, Vector3(0, 4.15, -d * 0.5 - 0.2), Vector3(2.0, 0.9, 0.12), WOOD_D)
	_det(T, Vector3(0, 4.15, -d * 0.5 - 0.27), Vector3(1.6, 0.6, 0.04), PLASTER.darkened(0.08))
	# tuğla baca: kare gövde, kuşaklar, düz ağız
	var cp := Vector3(w * 0.5 - 1.4, 0, d * 0.5 - 1.4)
	T["w"].add("box", cp + Vector3(0, 6.5, 0), Vector3(1.6, 13.0, 1.6), BRICK)
	for y: float in [6.0, 9.5, 12.6]:
		_det(T, cp + Vector3(0, y, 0), Vector3(1.8, 0.2, 1.8), BRICK.darkened(0.25))
	_det(T, cp + Vector3(0, 13.05, 0), Vector3(1.2, 0.1, 1.2), DARK)
	var top := _roof(T, 0.0, 0.0, 5.8, w, d)
	return [w + 2.8, d + 3.4, 5.8, maxf(top, 13.1)]


## 3) Hediyelik dükkânı (ref "おみやげ"): tek katlı, önü açık raf tezgâhı, kırmızı tabela bandı, yanlarda dikey bayrak afişler,
## kızıl-kahve TEK eğimli oluklu çatı (ref)
static func _t_omiyage(T: Dictionary) -> Array:
	var w := 9.0
	var d := 6.5
	_blk(T, Vector3(0, 1.75, 0.6), Vector3(w, 3.5, d - 1.2))
	_blk(T, Vector3(0, 0.45, -d * 0.5 + 0.6), Vector3(w - 0.6, 0.9, 1.0), WOOD)   # sergi tezgâhı
	_det(T, Vector3(0, 1.75, -d * 0.5 + 1.22), Vector3(w - 0.6, 2.0, 0.05), DARK)
	var rng: RandomNumberGenerator = T["rng"]
	for q in 3:   # raflardaki kutular (renkli)
		_det(T, Vector3(0, 1.2 + q * 0.6, -d * 0.5 + 1.35), Vector3(w - 0.8, 0.05, 0.3), WOOD_L)
		for k in 8:
			_det(T, Vector3(-w * 0.5 + 0.8 + k * (w - 1.6) / 7.0, 1.38 + q * 0.6, -d * 0.5 + 1.38), Vector3(0.5, 0.32, 0.22), Color.from_hsv(rng.randf(), 0.5, 0.85))
	_det(T, Vector3(0, 3.0, -d * 0.5 + 0.55), Vector3(w - 0.2, 0.8, 0.12), SIGN)   # kırmızı tabela bandı
	_det(T, Vector3(0, 3.0, -d * 0.5 + 0.48), Vector3(w * 0.5, 0.5, 0.04), PLASTER)
	for s in [-1.0, 1.0]:   # dikey bayrak afişler (nobori)
		_det(T, Vector3(s * (w * 0.5 + 0.5), 1.6, -d * 0.5 + 0.2), Vector3(0.06, 3.2, 0.06), WOOD_D)
		_det(T, Vector3(s * (w * 0.5 + 0.5) + s * 0.3, 1.9, -d * 0.5 + 0.2), Vector3(0.55, 2.2, 0.03), SIGN if s < 0.0 else Color(0.2, 0.3, 0.6))
	# tek eğimli oluklu çatı: önden arkaya yükselir (ref)
	var ang := rad_to_deg(atan2(1.0, d + 1.6))
	T["r"].add("box", Vector3(0, 4.0, 0), Vector3(w + 1.2, 0.2, d + 1.8), R, Vector3(-ang, 0, 0))
	for i in int(w / 0.6):
		_det(T, Vector3(-w * 0.5 - 0.3 + (i + 0.5) * 0.6, 4.13, 0), Vector3(0.12, 0.08, d + 1.75), Color(0.4, 0.24, 0.16), Vector3(-ang, 0, 0))
	T["w"].add("box", Vector3(0, 3.75, 1.2), Vector3(w, 0.5, d - 2.4), W)   # çatı altı dolgu
	return [w + 2.4, d + 2.2, 3.5, 4.8]


## 4) Açık hava kaplıcası (rotenburo): yüksek bambu çit, içinde taş kenarlı havuz (su), kenarda küçük soyunma kulübesi
static func _t_rotenburo(T: Dictionary) -> Array:
	var w := 12.0
	var d := 10.0
	# çit: dört yan (önde kapı boşluğu), dikey bambu çıtaları
	for s in [-1.0, 1.0]:
		T["w"].add("box", Vector3(s * w * 0.5, 1.2, 0), Vector3(0.2, 2.4, d), WOOD_L)
		T["w"].add("box", Vector3(s * (w * 0.25 + 1.2), 1.2, -d * 0.5), Vector3(w * 0.5 - 2.4, 2.4, 0.2), WOOD_L)
	for i in 24:
		var x := -w * 0.5 + (i + 0.5) * w / 24.0
		if absf(x) < 1.2:
			continue
		_det(T, Vector3(x, 1.2, -d * 0.5 - 0.12), Vector3(0.12, 2.5, 0.06), Color(0.55, 0.6, 0.38))
	for yy: float in [0.6, 1.9]:
		_det(T, Vector3(0, yy, -d * 0.5 - 0.17), Vector3(w, 0.08, 0.06), WOOD_D)
	T["w"].add("box", Vector3(0, 1.2, d * 0.5), Vector3(w, 2.4, 0.2), WOOD_L)   # arka çit
	# taş havuz
	for k in 14:
		var a := TAU * k / 14.0
		T["d"].add("sphere", Vector3(sin(a) * 3.4 + 0.8, 0.35, cos(a) * 2.6 + 1.0), Vector3(1.4, 0.8, 1.1), STONE.darkened(float(k % 3) * 0.06), Vector3(0, k * 40.0, 0), 6)
	T["d"].add("cyl", Vector3(0.8, 0.3, 1.0), Vector3(6.4, 0.1, 5.0), WATER, Vector3.ZERO, 16)
	T["d"].add("sphere", Vector3(3.6, 0.9, 3.2), Vector3(1.8, 1.8, 1.6), STONE_D, Vector3.ZERO, 6)
	# soyunma kulübesi (sol arka köşe)
	_blk(T, Vector3(-w * 0.5 + 2.0, 1.4, d * 0.5 - 1.8), Vector3(3.6, 2.8, 3.2))
	_win(T, Vector3(-w * 0.5 + 2.0, 1.6, d * 0.5 - 3.43), 1.6, 1.4, -1.0, true)
	var top := _roof(T, -w * 0.5 + 2.0, d * 0.5 - 1.8, 2.8, 3.6, 3.2, 0.5)
	_lantern(T, Vector3(1.6, 2.6, -d * 0.5 - 0.4), 0.8)
	return [w + 0.6, d + 1.0, 2.4, top]


## 5) Kasaba evi (machiya): dar iki katlı, alt kat sık kafes cephe, üst kat alçak mushiko pencere, kat saçağı
static func _t_machiya(T: Dictionary) -> Array:
	var w := 7.0
	var d := 9.0
	_blk(T, Vector3(0, 3.0, 0), Vector3(w, 6.0, d))
	_pent(T, 0.0, 0.0, 3.1, w, d, 0.9)
	_win(T, Vector3(1.0, 1.5, -d * 0.5 - 0.03), 3.6, 2.2)
	_door(T, Vector3(-2.2, 0, -d * 0.5), 1.4, 2.2)
	_det(T, Vector3(0, 4.6, -d * 0.5 - 0.04), Vector3(w - 1.0, 1.0, 0.06), PLASTER)
	for i in 6:   # mushiko pencere: sıva bant içinde dikey yarıklar
		_det(T, Vector3(-2.2 + i * 0.9, 4.6, -d * 0.5 - 0.08), Vector3(0.3, 0.7, 0.05), DARK)
	_lantern(T, Vector3(-3.0, 2.6, -d * 0.5 - 0.4), 0.8)
	var top := _roof(T, 0.0, 0.0, 6.0, w, d, 0.7)
	return [w + 2.0, d + 2.6, 6.0, top]


## 6) Çay evi (chaya): açık önlü tek kat, önde kırmızı örtülü bank + yayvan kırmızı şemsiye (basık, sivri değil), fener
static func _t_chaya(T: Dictionary) -> Array:
	var w := 7.0
	var d := 6.0
	_blk(T, Vector3(0, 1.5, 0.8), Vector3(w, 3.0, d - 1.6))
	_det(T, Vector3(0, 1.4, -d * 0.5 + 0.78), Vector3(w - 0.6, 2.2, 0.05), DARK)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(s * (w * 0.5 - 0.15), 1.5, -d * 0.5 + 0.1), Vector3(0.2, 3.0, 0.2), WOOD_D)
	T["w"].add("box", Vector3(-1.2, 0.45, -d * 0.5 - 1.2), Vector3(2.4, 0.15, 0.8), WOOD)   # bank
	_det(T, Vector3(-1.2, 0.54, -d * 0.5 - 1.2), Vector3(2.4, 0.04, 0.84), Color(0.8, 0.12, 0.1))   # kırmızı örtü
	for s in [-1.0, 1.0]:
		_det(T, Vector3(-1.2 + s * 1.0, 0.2, -d * 0.5 - 1.2), Vector3(0.12, 0.4, 0.6), WOOD_D)
	# şemsiye: ince sap + basık geniş disk + kaburga
	_det(T, Vector3(1.4, 1.3, -d * 0.5 - 1.3), Vector3(0.08, 2.6, 0.08), WOOD_D)
	T["d"].add("cyl", Vector3(1.4, 2.65, -d * 0.5 - 1.3), Vector3(3.2, 0.12, 3.2), Color(0.82, 0.16, 0.12), Vector3.ZERO, 16)
	T["d"].add("cone", Vector3(1.4, 2.85, -d * 0.5 - 1.3), Vector3(3.1, 0.3, 3.1), Color(0.82, 0.16, 0.12), Vector3.ZERO, 16)
	_lantern(T, Vector3(w * 0.5 - 0.6, 2.4, -d * 0.5 - 0.1), 0.8)
	var top := _roof(T, 0.0, 0.0, 3.0, w, d, 0.6)
	return [w + 2.0, d + 3.4, 3.0, top]


## 7) Ambar (kura): kalın beyaz sıva duvar, koyu siding alt etek (namako kafesi), küçük demir kapaklı pencere, kalın çatı
static func _t_kura(T: Dictionary) -> Array:
	var w := 6.5
	var d := 5.5
	_blk(T, Vector3(0, 2.6, 0), Vector3(w, 5.2, d), PLASTER)
	_det(T, Vector3(0, 0.7, 0), Vector3(w + 0.08, 1.4, d + 0.08), Color(0.18, 0.18, 0.2))
	for i in 7:   # namako: çapraz beyaz çizgi kafes
		for f in [-1.0, 1.0]:
			_det(T, Vector3(-w * 0.5 + 0.4 + i * (w - 0.8) / 6.0, 0.7, f * (d * 0.5 + 0.06)), Vector3(0.06, 1.6, 0.04), PLASTER, Vector3(0, 0, 45))
	_det(T, Vector3(0, 1.4, -d * 0.5 - 0.06), Vector3(1.6, 2.6, 0.1), Color(0.18, 0.18, 0.2))
	_det(T, Vector3(0, 3.9, -d * 0.5 - 0.06), Vector3(1.0, 0.9, 0.1), Color(0.18, 0.18, 0.2))
	var top := _roof(T, 0.0, 0.0, 5.2, w, d, 0.6)
	return [w + 1.8, d + 1.8, 5.2, top]


## 8) Kırsal ev (minka): taş kaide, ahşap tek kat, geniş çatı, yanda odun yığını ve su fıçısı
static func _t_minka(T: Dictionary) -> Array:
	var w := 10.0
	var d := 7.0
	_blk(T, Vector3(0, 0.3, 0), Vector3(w + 0.4, 0.6, d + 0.4), STONE_D)
	_blk(T, Vector3(0, 0.6 + 1.5, 0), Vector3(w, 3.0, d))
	_door(T, Vector3(-2.4, 0.6, -d * 0.5), 1.6, 2.2, Color(0.4, 0.3, 0.2))
	_win(T, Vector3(2.0, 2.2, -d * 0.5 - 0.03), 3.0, 1.2, -1.0, true)
	for q in 3:
		T["d"].add("cyl", Vector3(w * 0.5 + 0.7, 0.25 + q * 0.4, 0.5), Vector3(0.4, 2.6, 0.4), WOOD, Vector3(90, 0, 0), 6)
	T["d"].add("cyl", Vector3(-w * 0.5 - 0.7, 0.5, -1.5), Vector3(0.9, 1.0, 0.9), WOOD, Vector3.ZERO, 8)
	var top := _roof(T, 0.0, 0.0, 3.6, w, d, 1.2)
	return [w + 3.2, d + 3.0, 3.6, top]


## 9) Meyhane (izakaya): tek kat, önde akasha fener sırası (kırmızı fenerler), kısa noren, yanında içki fıçıları
static func _t_izakaya(T: Dictionary) -> Array:
	var w := 9.0
	var d := 7.0
	_blk(T, Vector3(0, 1.8, 0), Vector3(w, 3.6, d))
	_door(T, Vector3(-1.5, 0, -d * 0.5), 2.0, 2.3, Color(0.12, 0.12, 0.14))
	_win(T, Vector3(2.4, 1.7, -d * 0.5 - 0.03), 2.6, 1.4)
	_det(T, Vector3(0, 3.0, -d * 0.5 - 0.5), Vector3(w + 0.4, 0.08, 0.08), DARK)
	for i in 6:
		_lantern(T, Vector3(-w * 0.5 + 0.8 + i * (w - 1.6) / 5.0, 2.55, -d * 0.5 - 0.5), 0.75)
	for q in 3:   # sake fıçıları
		T["d"].add("cyl", Vector3(-w * 0.5 - 0.7, 0.45 + (0.9 if q == 2 else 0.0), -1.0 + (q % 2) * 1.0 + (0.5 if q == 2 else 0.0)), Vector3(0.9, 0.9, 0.9), Color(0.85, 0.8, 0.7), Vector3.ZERO, 10)
	var top := _roof(T, 0.0, 0.0, 3.6, w, d)
	return [w + 3.2, d + 2.8, 3.6, top]

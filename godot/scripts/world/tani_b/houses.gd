extends RefCounted
## Tanigakure evleri — elle 3B ev seti (2026-12-05 gece). Builder._house_body kancası: b.house(..., "tani", ...) buraya gelir.
## Kaynak: Narutopedia Tanigakure (Nehirler Ülkesi'nin vadilerde gizlenen köyü; görsel yok) + köyün 2026-12-02 tasarımı
## (kumtaşı kanyon, vadi tabanında nehir, toprak renkli evler). Vadiye özgü yapı dili: sıkıştırılmış toprak duvar (katman
## çizgileri), TAŞLARLA BASTIRILMIŞ alçak tahta çatı (sivri yok), yamaca basamaklı ev, çömlekçi tünel fırını, kazıklı tahıl
## ambarı, nehir balık kurutma çıtası, düz damlı korkuluklu gözcü kulesi (pusu köyü).
const KI = preload("res://scripts/world/kiri_b/houses.gd")
const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.07, 0.06, 0.05)
const GLOW := Color(0.98, 0.74, 0.4)
const WOOD := Color(0.48, 0.34, 0.22)
const WOOD_D := Color(0.3, 0.21, 0.14)
const ROCK := Color(0.5, 0.47, 0.42)
const ROCK_D := Color(0.38, 0.35, 0.31)
const CLAY := Color(0.62, 0.38, 0.24)
const FISH := Color(0.72, 0.7, 0.62)
const W := Color(0.95, 0.95, 0.95)
const R := Color(1, 1, 1)

## Duvar: kumtaşı / kızıl toprak / soluk kil / koyu toprak / okra; çatı: gri tahta / koyu tahta / kahve
const PAL_W := [
	[Color(0.78, 0.64, 0.46), Color(0.74, 0.6, 0.43), Color(0.82, 0.68, 0.5)],
	[Color(0.7, 0.5, 0.36), Color(0.66, 0.47, 0.34), Color(0.74, 0.53, 0.38)],
	[Color(0.82, 0.76, 0.64), Color(0.78, 0.72, 0.6), Color(0.86, 0.8, 0.68)],
	[Color(0.6, 0.48, 0.36), Color(0.56, 0.45, 0.34), Color(0.64, 0.51, 0.38)],
	[Color(0.8, 0.62, 0.38), Color(0.76, 0.58, 0.35), Color(0.84, 0.66, 0.42)],
]
const PAL_R := [
	[Color(0.5, 0.47, 0.42), Color(0.46, 0.43, 0.39)],
	[Color(0.36, 0.28, 0.22), Color(0.32, 0.25, 0.2)],
	[Color(0.46, 0.36, 0.26), Color(0.42, 0.33, 0.24)],
	[Color(0.4, 0.38, 0.36), Color(0.36, 0.34, 0.32)],
	[Color(0.44, 0.32, 0.24), Color(0.4, 0.3, 0.22)],
]
const TYPES := [
	["toprak_ev", ["res", "core"], 0], ["basamakli_ev", ["res", "core"], 1], ["comlekci", ["res"], 0], ["tahil_ambari", ["res", "core"], 0],
	["avlulu_ev", ["core"], 0], ["kulube", ["res"], 0], ["balikci", ["res"], 0], ["gozcu_kulesi", ["core", "res"], 2],
]

static var templates: Array = []
static var _mx := Mutex.new()


static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var zone := "core" if absf(n) < 140.0 else "res"
	if String(b.key) != "tani":
		zone = "res"
	var sector := absi(hash(Vector2i(floori(x / 110.0), floori(n / 110.0)))) % 5
	var ti := _pick(zone, wdt + 1.5, dep + 1.5, rng, 0.4 if floors >= 3 else 0.0)
	var pw: Array = PAL_W[sector]
	var pr: Array = PAL_R[sector]
	var shop: bool = String(b.key) == "tani" and b.has_meta("shops") and b.shift_off_road
	if shop:   # dükkân / oyuncu evi: tente, noren, levha ön duvara oturur → kapalı önlü toprak ev (avlulu evde havada kalıyordu, ucuyor.png)
		ti = 0
	var t: Dictionary = templates[ti]
	_placer(b).sadd(b.w(Vector3(x, 0, n)), yaw, (pw[rng.randi() % pw.size()] as Color).darkened(rng.randf_range(0.0, 0.05)), pr[rng.randi() % pr.size()], ti, int(t["dti"]))
	b.last_house = {"w": t["w"], "d": 6.5 if shop else t["d"], "h": t["h"], "cols": []}   # dükkânda gerçek ön duvar (sundurma hariç)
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
			wgt *= 0.1 + tall * 0.25
		cand.append([i, wgt])
		wsum += wgt
	if cand.is_empty():
		return 5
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
			rng.seed = 10300 + i * 17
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
		kp.sadd(b.w(Vector3(x + (k % 4 - 1.5) * 24.0, 0, n + (k / 4) * 28.0 * -dn)), 0.0 if dn < 0.0 else 180.0, PAL_W[s][0], PAL_R[s][0], k, int(templates[k]["dti"]))
		print("NH tur %d %s w %.1f d %.1f h %.1f ucgen %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"]])
	kp.preview_meshes()


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_toprak(T)
		1: return _t_basamakli(T)
		2: return _t_comlekci(T)
		3: return _t_ambar(T)
		4: return _t_avlulu(T)
		5: return _t_kulube(T)
		6: return _t_balikci(T)
		7: return _t_gozcu(T)
	return _t_kulube(T)


# ------------------------------------------------------------------ ortak parçalar (ön -Z, zemin y 0)
static func _det(T: Dictionary, p: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	T["d"].add("box", p, s, col, rot)


## Sıkıştırılmış toprak gövde: katı kutu + yüzlerde ince koyu katman çizgileri (her 0.6 m) + taş temel
static func _earth(T: Dictionary, cx: float, cz: float, y0: float, w: float, d: float, h: float) -> void:
	T["w"].add("box", Vector3(cx, y0 + 0.3, cz), Vector3(w + 0.3, 0.6, d + 0.3), ROCK)
	T["w"].add("box", Vector3(cx, y0 + 0.6 + (h - 0.6) * 0.5, cz), Vector3(w, h - 0.6, d), W)
	var y := y0 + 1.2
	while y < y0 + h - 0.2:
		for s in [-1.0, 1.0]:
			_det(T, Vector3(cx, y, cz + s * (d * 0.5 + 0.02)), Vector3(w + 0.02, 0.06, 0.03), W.darkened(0.28))
			_det(T, Vector3(cx + s * (w * 0.5 + 0.02), y, cz), Vector3(0.03, 0.06, d + 0.02), W.darkened(0.28))
		y += 0.6


## Taşlarla bastırılmış alçak beşik tahta çatı: iki eğik levha, enine bastırma çıtaları, çıtalar üstünde sıra sıra taşlar
static func _stone_roof(T: Dictionary, cx: float, cz: float, y: float, w: float, d: float, over := 0.8) -> float:
	var ang := 16.0
	var half := (d + over * 2.0) * 0.5
	var L := half / cos(deg_to_rad(ang))
	var h := half * tan(deg_to_rad(ang))
	var rng: RandomNumberGenerator = T["rng"]
	for s in [-1.0, 1.0]:
		var c := Vector3(cx, y + h * 0.5, cz + s * half * 0.5)
		T["r"].add("box", c, Vector3(w + over * 2.0, 0.22, L), R, Vector3(s * ang, 0, 0))
		var rot := Basis.from_euler(Vector3(deg_to_rad(s * ang), 0, 0))
		for k in 2:   # bastırma çıtaları (çatı eğimi boyunca iki sıra)
			var off: Vector3 = rot * Vector3(0, 0.16, (k - 0.5) * L * 0.5)
			_det(T, c + off, Vector3(w + over * 2.0, 0.12, 0.18), WOOD_D, Vector3(s * ang, 0, 0))
			var nst := int((w + over * 2.0) / 1.1)
			for q in nst:   # çıtanın üstünde taşlar
				var x := cx - (w + over * 2.0) * 0.5 + (q + 0.5) * (w + over * 2.0) / nst
				T["d"].add("sphere", Vector3(x, 0, 0) + Vector3(0, c.y, c.z) + rot * Vector3(0, 0.3, (k - 0.5) * L * 0.5) + Vector3(rng.randf_range(-0.15, 0.15), 0, 0), Vector3(0.55, 0.32, 0.45) * rng.randf_range(0.8, 1.15), ROCK.darkened(rng.randf() * 0.15), Vector3(0, rng.randf() * 90.0, 0), 5)
	for s in [-1.0, 1.0]:   # alınlık üçgen (gövde rengi)
		T["w"].add("prism", Vector3(cx + s * w * 0.5, y + h * 0.5, cz), Vector3(d, h, 0.25), W, Vector3(0, 90, 0))
	_det(T, Vector3(cx, y + h + 0.08, cz), Vector3(w + over * 2.0, 0.16, 0.5), WOOD_D)
	return y + h + 0.5


static func _win(T: Dictionary, p: Vector3, w: float, h: float, f := -1.0) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	_det(T, p, Vector3(w, h, 0.05), GLOW if rng.randf() < 0.25 else DARK)
	for i in 3:
		_det(T, Vector3(p.x - w * 0.33 + i * w * 0.33, p.y, p.z + f * 0.05), Vector3(0.06, h, 0.05), WOOD)
	_det(T, Vector3(p.x, p.y + h * 0.5 + 0.08, p.z + f * 0.06), Vector3(w + 0.4, 0.16, 0.14), WOOD_D)   # lento


static func _door(T: Dictionary, p: Vector3, w := 1.3, h := 2.2) -> void:
	_det(T, p + Vector3(0, h * 0.5, -0.04), Vector3(w, h, 0.08), DARK)
	_det(T, p + Vector3(0, h * 0.5, -0.08), Vector3(w * 0.9, h * 0.95, 0.04), WOOD)
	_det(T, p + Vector3(0, h + 0.12, -0.1), Vector3(w + 0.5, 0.24, 0.2), WOOD_D)
	var c: Color = T["cloth"]
	_det(T, p + Vector3(0, h - 0.4, -0.16), Vector3(w, 0.7, 0.03), c)


# ------------------------------------------------------------------ türler
## 0) Toprak ev: tek kat sıkıştırılmış toprak, taş bastırmalı çatı, önde küçük sundurma
static func _t_toprak(T: Dictionary) -> Array:
	var w := 9.0
	var d := 6.5
	_earth(T, 0.0, 0.0, 0.0, w, d, 3.4)
	_door(T, Vector3(-1.8, 0.3, -d * 0.5))
	_win(T, Vector3(1.8, 1.9, -d * 0.5 - 0.03), 1.6, 0.9)
	_win(T, Vector3(0.0, 1.9, d * 0.5 + 0.03), 1.6, 0.9, 1.0)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(-1.8 + s * 1.1, 1.3, -d * 0.5 - 1.3), Vector3(0.18, 2.6, 0.18), WOOD)
	T["r"].add("box", Vector3(-1.8, 2.75, -d * 0.5 - 0.7), Vector3(2.8, 0.14, 1.6), R, Vector3(-12, 0, 0))
	var top := _stone_roof(T, 0.0, 0.0, 3.4, w, d)
	return [w + 2.0, d + 3.4, 3.4, top]


## 1) Basamaklı ev (yamaç evi): arkada yüksek taş set üstünde ikinci gövde, önde alçak gövde; dış merdiven
static func _t_basamakli(T: Dictionary) -> Array:
	var w := 10.0
	T["w"].add("box", Vector3(0, 1.4, 2.6), Vector3(w, 2.8, 5.0), ROCK)   # taş set
	for i in 5:
		_det(T, Vector3(0, 0.4 + i * 0.5, 0.08), Vector3(w, 0.05, 0.04), ROCK_D)
	_earth(T, 0.0, -2.2, 0.0, w, 4.6, 3.0)
	_earth(T, 0.0, 2.6, 2.8, w - 1.0, 5.0, 3.2)
	_door(T, Vector3(-2.4, 0.3, -4.5))
	_win(T, Vector3(2.0, 1.8, -4.53), 1.6, 0.9)
	_win(T, Vector3(1.4, 4.6, 0.07), 2.0, 1.0)
	_stone_roof(T, 0.0, -2.2, 3.0, w, 4.6, 0.6)
	var top := _stone_roof(T, 0.0, 2.6, 6.0, w - 1.0, 5.0, 0.7)
	for q in 9:   # sağdan dış merdiven (alt gövdenin damına)
		T["w"].add("box", Vector3(w * 0.5 + 0.7, (q + 1) * 0.32 - 0.16, -3.6 + q * 0.42), Vector3(1.2, 0.32, 0.42), ROCK_D)
	return [w + 3.2, 12.2, 6.0, top]


## 2) Çömlekçi: küçük toprak atölye + yanında yamaç tünel fırını (yayvan uzun höyük, ağız + düz ağızlı kısa baca), dizili çömlekler
static func _t_comlekci(T: Dictionary) -> Array:
	_earth(T, -2.5, 0.0, 0.0, 6.0, 6.0, 3.0)
	_door(T, Vector3(-2.5, 0.3, -3.0))
	var st_top := _stone_roof(T, -2.5, 0.0, 3.0, 6.0, 6.0, 0.6)
	# tünel fırın: yarım silindir benzeri basık uzun gövde (kerpiç)
	T["w"].add("sphere", Vector3(3.6, 0.2, 0.5), Vector3(3.4, 3.2, 7.4), CLAY, Vector3.ZERO, 10)
	_det(T, Vector3(3.6, 0.6, -3.18), Vector3(1.0, 0.9, 0.1), DARK)
	_det(T, Vector3(3.6, 0.55, -3.24), Vector3(0.9, 0.5, 0.05), Color(0.95, 0.5, 0.16))   # ateş ağzı kızıllığı
	T["w"].add("box", Vector3(3.6, 2.2, 3.8), Vector3(1.0, 2.0, 1.0), CLAY.darkened(0.1))
	_det(T, Vector3(3.6, 3.22, 3.8), Vector3(0.6, 0.04, 0.6), DARK)
	var rng: RandomNumberGenerator = T["rng"]
	for k in 7:   # çömlekler
		var p := Vector3(-5.6 + (k % 4) * 0.8, 0.0, -3.8 - (k / 4) * 0.8)
		var s := rng.randf_range(0.6, 0.9)
		T["d"].add("sphere", p + Vector3(0, 0.35 * s, 0), Vector3(0.6, 0.7, 0.6) * s, CLAY.lightened(rng.randf() * 0.15), Vector3.ZERO, 8)
		T["d"].add("cyl", p + Vector3(0, 0.72 * s, 0), Vector3(0.32, 0.12, 0.32) * s, CLAY.darkened(0.1), Vector3.ZERO, 8)
	return [12.0, 9.0, 3.0, maxf(st_top, 3.3)]


## 3) Tahıl ambarı: kazıklar üstünde (fare yassı taş başlıklı), tahta gövde, taş bastırmalı çatı, kenarda kısa merdiven
static func _t_ambar(T: Dictionary) -> Array:
	var w := 6.0
	var d := 5.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			T["w"].add("cyl", Vector3(sx * (w * 0.5 - 0.5), 0.8, sz * (d * 0.5 - 0.5)), Vector3(0.4, 1.6, 0.4), ROCK, Vector3.ZERO, 6)
			T["d"].add("cyl", Vector3(sx * (w * 0.5 - 0.5), 1.65, sz * (d * 0.5 - 0.5)), Vector3(1.0, 0.12, 1.0), ROCK_D, Vector3.ZERO, 8)
	T["w"].add("box", Vector3(0, 1.85, 0), Vector3(w + 0.2, 0.3, d + 0.2), WOOD_D)
	T["w"].add("box", Vector3(0, 3.2, 0), Vector3(w, 2.4, d), W)
	for i in 10:   # dikey tahta
		for f in [-1.0, 1.0]:
			_det(T, Vector3(-w * 0.5 + 0.3 + i * (w - 0.6) / 9.0, 3.2, f * (d * 0.5 + 0.03)), Vector3(0.08, 2.4, 0.04), WOOD_D)
	_det(T, Vector3(0, 2.9, -d * 0.5 - 0.06), Vector3(1.2, 1.6, 0.06), DARK)
	for q in 5:
		_det(T, Vector3(0, 0.3 + q * 0.35, -d * 0.5 - 0.7), Vector3(0.9, 0.07, 0.07), WOOD)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(s * 0.45, 1.0, -d * 0.5 - 0.7), Vector3(0.08, 2.0, 0.08), WOOD, Vector3(-10, 0, 0))
	var top := _stone_roof(T, 0.0, 0.0, 4.4, w, d, 0.6)
	return [w + 1.6, d + 2.4, 4.4, top]


## 4) Avlulu ev: alçak toprak avlu duvarı (önde kapı aralığı), içinde L biçimli iki gövde, avluda kuyu
static func _t_avlulu(T: Dictionary) -> Array:
	var w := 13.0
	var d := 11.0
	for s in [-1.0, 1.0]:   # avlu duvarı (yan + arka + ön iki parça)
		T["w"].add("box", Vector3(s * w * 0.5, 0.9, 0), Vector3(0.5, 1.8, d), W)
		T["w"].add("box", Vector3(s * (w * 0.25 + 0.9), 0.9, -d * 0.5), Vector3(w * 0.5 - 1.8, 1.8, 0.5), W)
		_det(T, Vector3(s * w * 0.5, 1.85, 0), Vector3(0.7, 0.12, d + 0.2), WOOD_D)
		_det(T, Vector3(s * (w * 0.25 + 0.9), 1.85, -d * 0.5), Vector3(w * 0.5 - 1.6, 0.12, 0.7), WOOD_D)
	T["w"].add("box", Vector3(0, 0.9, d * 0.5), Vector3(w, 1.8, 0.5), W)
	_earth(T, 0.0, d * 0.5 - 2.4, 0.0, w - 1.2, 4.2, 3.2)
	_earth(T, -w * 0.5 + 2.3, -0.2, 0.0, 3.6, 4.8, 3.0)
	_door(T, Vector3(1.5, 0.3, d * 0.5 - 4.5))
	_win(T, Vector3(-1.8, 1.9, d * 0.5 - 4.53), 1.6, 0.9)
	_stone_roof(T, 0.0, d * 0.5 - 2.4, 3.2, w - 1.2, 4.2, 0.5)
	_stone_roof(T, -w * 0.5 + 2.3, -0.2, 3.0, 3.6, 4.8, 0.5)
	# kuyu
	T["w"].add("cyl", Vector3(2.4, 0.45, -1.4), Vector3(1.6, 0.9, 1.6), ROCK, Vector3.ZERO, 10)
	T["d"].add("cyl", Vector3(2.4, 0.91, -1.4), Vector3(1.2, 0.04, 1.2), DARK, Vector3.ZERO, 10)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(2.4 + s * 0.8, 1.4, -1.4), Vector3(0.12, 1.8, 0.12), WOOD)
	_det(T, Vector3(2.4, 2.3, -1.4), Vector3(1.9, 0.12, 0.12), WOOD)
	return [w + 0.6, d + 0.6, 3.2, 5.0]


## 5) Kulübe: tek oda toprak, taş bastırmalı çatı, yanda su küpü
static func _t_kulube(T: Dictionary) -> Array:
	var w := 5.6
	var d := 4.6
	_earth(T, 0.0, 0.0, 0.0, w, d, 2.8)
	_door(T, Vector3(-0.9, 0.3, -d * 0.5), 1.1, 2.0)
	_win(T, Vector3(1.4, 1.6, -d * 0.5 - 0.03), 1.0, 0.7)
	T["d"].add("sphere", Vector3(w * 0.5 + 0.6, 0.45, -0.8), Vector3(0.9, 0.95, 0.9), CLAY, Vector3.ZERO, 8)
	var top := _stone_roof(T, 0.0, 0.0, 2.8, w, d, 0.6)
	return [w + 2.2, d + 2.2, 2.8, top]


## 6) Balıkçı (nehir kıyısı): alçak toprak ev + önde balık kurutma çıtaları (asılı balıklar), sepetler, kürek
static func _t_balikci(T: Dictionary) -> Array:
	var w := 7.0
	var d := 5.0
	_earth(T, 0.0, 1.0, 0.0, w, d, 2.8)
	_door(T, Vector3(-1.6, 0.3, 1.0 - d * 0.5), 1.1, 2.0)
	var top := _stone_roof(T, 0.0, 1.0, 2.8, w, d, 0.6)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(s * 2.6, 1.0, -3.0), Vector3(0.12, 2.0, 0.12), WOOD)
	for yy: float in [1.4, 1.95]:
		_det(T, Vector3(0, yy, -3.0), Vector3(5.4, 0.06, 0.06), WOOD_D)
		for k in 9:
			T["d"].add("sphere", Vector3(-2.2 + k * 0.55, yy - 0.28, -3.0), Vector3(0.14, 0.5, 0.06), FISH.darkened(float(k % 3) * 0.08), Vector3.ZERO, 5)
	for q in 2:
		T["d"].add("cyl", Vector3(w * 0.5 + 0.6, 0.3, -1.0 + q * 0.9), Vector3(0.7, 0.6, 0.7), Color(0.62, 0.52, 0.34), Vector3.ZERO, 8)
	_det(T, Vector3(-w * 0.5 - 0.5, 1.0, -0.5), Vector3(0.08, 2.4, 0.2), WOOD.lightened(0.2), Vector3(0, 0, 15))
	return [w + 2.4, d + 4.6, 2.8, top]



## 7) Gözcü kulesi (pusu köyü): kare taş gövde, dar ok yarıkları, DÜZ dam + mazgallı korkuluk, damda gözcü kulübesi, dış merdiven
static func _t_gozcu(T: Dictionary) -> Array:
	var s := 5.0
	var H := 10.0
	T["w"].add("box", Vector3(0, H * 0.5, 0), Vector3(s, H, s), ROCK)
	for i in 8:
		_det(T, Vector3(0, 1.0 + i * 1.2, -s * 0.5 - 0.03), Vector3(s, 0.05, 0.04), ROCK_D)
	for y: float in [3.5, 6.5, 9.0]:
		for f in [-1.0, 1.0]:
			_det(T, Vector3(0, y, f * (s * 0.5 + 0.03)), Vector3(0.25, 1.1, 0.05), DARK)
			_det(T, Vector3(f * (s * 0.5 + 0.03), y, 0), Vector3(0.05, 1.1, 0.25), DARK)
	T["w"].add("box", Vector3(0, H + 0.15, 0), Vector3(s + 0.8, 0.3, s + 0.8), ROCK_D)
	for f in [-1.0, 1.0]:   # mazgallı korkuluk
		for k in 4:
			var o := -s * 0.5 + 0.4 + k * (s - 0.8) / 3.0
			T["w"].add("box", Vector3(o, H + 0.75, f * (s * 0.5 + 0.25)), Vector3(0.7, 0.9, 0.3), ROCK)
			T["w"].add("box", Vector3(f * (s * 0.5 + 0.25), H + 0.75, o), Vector3(0.3, 0.9, 0.7), ROCK)
	T["w"].add("box", Vector3(0.8, H + 1.3, 0.8), Vector3(2.4, 2.0, 2.4), W)   # gözcü kulübesi
	T["r"].add("box", Vector3(0.8, H + 2.4, 0.8), Vector3(3.0, 0.2, 3.0), R)   # düz kulübe damı
	_det(T, Vector3(0.8, H + 1.4, -0.43), Vector3(1.4, 0.6, 0.05), DARK)
	_door(T, Vector3(0, 0, -s * 0.5), 1.2, 2.1)
	for q in int(H / 0.4):   # sağ yüzde dama çıkan merdiven (basamak çubukları + iki dikme)
		_det(T, Vector3(s * 0.5 + 0.12, 0.3 + q * 0.4, 0), Vector3(0.08, 0.06, 0.9), WOOD_D)
	for f in [-1.0, 1.0]:
		_det(T, Vector3(s * 0.5 + 0.12, H * 0.5 + 0.4, f * 0.45), Vector3(0.1, H + 0.8, 0.1), WOOD)
	return [s + 2.6, s + 1.6, H, H + 2.6]

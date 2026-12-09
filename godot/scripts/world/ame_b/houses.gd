extends RefCounted
## Amegakure evleri — elle 3B ev seti (2026-12-05 gece). Builder._house_body kancası: b.house(..., "ame", ...) buraya gelir.
## Kaynak (_tmp/ameref): yağmurlu sanayi şehri; ıslak beton + yeşil pas metal, her yapıda dikey borular / oluklar, dar yarık
## pencereler, düz damlarda su depoları, oluklu sac eğik çatılar, yetimlerin derme çatma barakaları.
## Şablon altyapısı Kiri ev setinin ortak yardımcıları (kiri_b/houses.gd: _lathe, _blk, _tank, _door, _conv...).
const KI = preload("res://scripts/world/kiri_b/houses.gd")
const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.07, 0.08, 0.09)
const GLASS := Color(0.95, 0.78, 0.45)       # gece yanan sıcak ışık (MB.WIN_KEY'e yakın)
const PIPE := Color(0.4, 0.5, 0.46)
const PIPE_L := Color(0.5, 0.6, 0.55)
const RUST := Color(0.45, 0.32, 0.24)
const METAL_D := Color(0.24, 0.26, 0.28)
const W := Color(0.95, 0.95, 0.95)           # duvar (örnek rengiyle çarpılır)
const WD := Color(0.78, 0.78, 0.8)
const R := Color(1, 1, 1)                    # çatı (örnek çatı rengiyle)
const RD := Color(0.72, 0.72, 0.74)

## Mahalle paletleri: duvar (ıslak beton / yeşil pas / koyu sac / pas kahve), çatı (koyu sac / pas / yeşil bakır)
const PAL_W := [
	[Color(0.5, 0.52, 0.53), Color(0.44, 0.46, 0.47), Color(0.56, 0.57, 0.56)],
	[Color(0.42, 0.5, 0.47), Color(0.38, 0.45, 0.43), Color(0.47, 0.54, 0.5)],
	[Color(0.36, 0.37, 0.4), Color(0.4, 0.4, 0.44), Color(0.32, 0.33, 0.36)],
	[Color(0.5, 0.45, 0.4), Color(0.45, 0.4, 0.36), Color(0.52, 0.48, 0.44)],
	[Color(0.46, 0.48, 0.52), Color(0.4, 0.44, 0.5), Color(0.5, 0.5, 0.54)],
]
const PAL_R := [
	[Color(0.26, 0.28, 0.3), Color(0.3, 0.32, 0.33)],
	[Color(0.3, 0.42, 0.38), Color(0.26, 0.37, 0.34)],
	[Color(0.42, 0.3, 0.24), Color(0.38, 0.28, 0.22)],
	[Color(0.22, 0.23, 0.26), Color(0.28, 0.3, 0.34)],
	[Color(0.34, 0.36, 0.42), Color(0.3, 0.33, 0.38)],
]
## [ad, bölgeler, boy sınıfı 0 alçak / 1 orta / 2 yüksek]
const TYPES := [
	["nagaya", ["res", "slum"], 0], ["sac_ev", ["res", "slum"], 0], ["baraka", ["slum"], 0], ["depolu_blok", ["res", "core"], 1],
	["boru_blok", ["core", "res"], 1], ["basamak_blok", ["core"], 2], ["dukkan", ["core", "res"], 1], ["su_kulesi", ["res", "work"], 1],
	["testere_atolye", ["work"], 0], ["tonoz_depo", ["work"], 0], ["koridor_apartman", ["res", "core"], 2], ["ince_kule", ["core"], 2],
]

static var templates: Array = []
static var _mx := Mutex.new()


static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var rr := Vector2(x, n).length()
	var zone := "core" if rr < 300.0 else ("res" if rr < 620.0 else "slum")
	if String(b.key) != "ame":
		zone = "res"
	elif absi(hash(Vector2i(floori(x / 160.0), floori(n / 160.0)))) % 5 == 0:
		zone = "work"   # sanayi cepleri: atölye / depo / su kulesi
	var sector := absi(hash(Vector2i(floori(x / 140.0), floori(n / 140.0)))) % 5
	var ti := _pick(zone, wdt + 1.5, dep + 1.5, rng, 0.6 if floors >= 4 else 0.0)
	var t: Dictionary = _place(b, ti, x, n, yaw, sector, rng)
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
		return 2
	var r := rng.randf() * wsum
	for c in cand:
		r -= float(c[1])
		if r <= 0.0:
			return int(c[0])
	return int(cand[cand.size() - 1][0])


static func _place(b, ti: int, x: float, n: float, yaw: float, sector: int, rng: RandomNumberGenerator) -> Dictionary:
	var pw: Array = PAL_W[sector % 5]
	var pr: Array = PAL_R[sector % 5]
	var wcol: Color = pw[rng.randi() % pw.size()].darkened(rng.randf_range(0.0, 0.06))
	var rcol: Color = pr[rng.randi() % pr.size()]
	var kp = _placer(b)
	var t: Dictionary = templates[ti]
	kp.sadd(b.w(Vector3(x, 0, n)), yaw, wcol, rcol, ti, int(t["dti"]))
	return t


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
			rng.seed = 7300 + i * 41
			var T: Dictionary = KI._new_t(rng)
			var dims: Array = _call(i, T)
			var c: Dictionary = KI._conv(T, dims)
			_det_solid(T, c)
			out.append(c)
		templates = out
	_mx.unlock()


## Ayrıntı katmanındaki basılabilir parçalar (saçak, tente, sundurma, damdaki depo, köprü tahtası) katı: kendi köşelerinden dışbükey
## çarpışma. Ölçüm (tests/dbg_ame_roofs, 2026-12-06): görünen yüzeyin %1-12'si çarpışmasızdı — üstüne inen oyuncu içinden düşüyordu
## (Discord: "Ame çatılarından içeri düşülüyor"). İnce boru / tabela / tel (yatay ölçüsü 0,5 m altı) ve yere değen süs hariç.
static func _det_solid(T: Dictionary, c: Dictionary) -> void:
	var det = T["d"]
	for rg in det.parts:
		if int(rg[1]) - int(rg[0]) < 4:
			continue
		var ab := AABB(det.verts[int(rg[0])], Vector3.ZERO)
		for k in range(int(rg[0]) + 1, int(rg[1])):
			ab = ab.expand(det.verts[k])
		var hx := ab.size.x
		var hz := ab.size.z
		if maxf(hx, hz) < 1.0 or minf(hx, hz) < (0.5 if maxf(hx, hz) < 2.0 else 0.25) or ab.position.y + ab.size.y < 1.2:
			continue
		(c["shapes"] as Array).append([det.hull(rg), Transform3D.IDENTITY])


## Önizleme (tests/dbg_bld_preview benzeri): bütün türler sıra sıra
static func build(b, x: float, n: float, dn: float) -> void:
	templates.clear()
	ensure()
	var kp = KI.SPlacer.new(b.root, b.key)
	kp.tpl = templates
	for k in templates.size():
		var s := k % 5
		kp.sadd(b.w(Vector3(x + (k % 6 - 2.5) * 22.0, 0, n + (k / 6) * 26.0 * -dn)), 0.0 if dn < 0.0 else 180.0, PAL_W[s][0], PAL_R[s][0], k, int(templates[k]["dti"]))
		print("AH tur %d %s w %.1f d %.1f h %.1f ucgen %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"]])
	kp.preview_meshes()


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_nagaya(T)
		1: return _t_sac_ev(T)
		2: return _t_baraka(T)
		3: return _t_depolu_blok(T)
		4: return _t_boru_blok(T, 9.0, 13.0)
		5: return _t_basamak_blok(T)
		6: return _t_dukkan(T)
		7: return _t_su_kulesi(T)
		8: return _t_testere(T)
		9: return _t_tonoz(T)
		10: return _t_koridor(T)
		11: return _t_ince_kule(T)
	return _t_sac_ev(T)


# ------------------------------------------------------------------ ortak parçalar (şablon uzayı: ön -Z)
static func _blk(T: Dictionary, p: Vector3, s: Vector3, col := W, rot := Vector3.ZERO) -> void:
	T["w"].add("box", p, s, col, rot)


## Duvar boyu dikey oluk borusu: alttan üste, kelepçeli, altta dışa dirsek (yağmur suyu)
static func _drain(T: Dictionary, p: Vector3, h: float, out: Vector3, dia := 0.3) -> void:
	var col := PIPE if T["rng"].randf() < 0.6 else PIPE_L
	T["d"].add("cyl", p + Vector3(0, h * 0.5 + 0.4, 0), Vector3(dia, h - 0.8, dia), col, Vector3.ZERO, 6)
	T["d"].add("cyl", p + Vector3(0, 0.3, 0) + out * 0.3, Vector3(dia, 0.7, dia), col, Vector3(90, rad_to_deg(atan2(out.x, out.z)), 0), 6)
	var y := 1.8
	while y < h - 0.6:
		T["d"].add("cyl", p + Vector3(0, y, 0), Vector3(dia * 1.35, 0.12, dia * 1.35), METAL_D, Vector3.ZERO, 6)
		y += 2.2


## Cephe yarık pencereleri: x listesi, kat yükseklikleri; bazıları yanan
static func _slits(T: Dictionary, z: float, xs: Array, ys: Array, w := 0.55, h := 1.5) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	for y in ys:
		for x in xs:
			T["d"].add("box", Vector3(float(x), float(y), z), Vector3(w, h, 0.08), GLASS if rng.randf() < 0.22 else DARK)
			T["d"].add("box", Vector3(float(x), float(y) + h * 0.5 + 0.12, z - 0.12 * signf(z)), Vector3(w + 0.3, 0.12, 0.3), METAL_D)   # damlalık


## Yan cephe yarıkları (x sabit)
static func _slits_x(T: Dictionary, x: float, zs: Array, ys: Array, w := 0.55, h := 1.5) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	for y in ys:
		for z in zs:
			T["d"].add("box", Vector3(x, float(y), float(z)), Vector3(0.08, h, w), GLASS if rng.randf() < 0.2 else DARK)


## Oluklu sac eğik çatı: dalgalı şeritler (her şerit ince kutu, sırt-vadi renk) + saçak olukları
static func _corr_roof(T: Dictionary, c: Vector3, w: float, d: float, rise: float, ribs := 0) -> void:
	var ang := rad_to_deg(atan2(rise, d))
	var L := sqrt(d * d + rise * rise)
	T["r"].add("box", c + Vector3(0, rise * 0.5, 0), Vector3(w + 0.6, 0.18, L + 0.5), R, Vector3(-ang, 0, 0))
	var k := ribs if ribs > 0 else int(w / 0.7)
	for i in k:
		var x := -w * 0.5 + (i + 0.5) * w / k
		T["d"].add("box", c + Vector3(x, rise * 0.5 + 0.12, 0), Vector3(0.16, 0.1, L + 0.45), RD.darkened(0.1), Vector3(-ang, 0, 0))
	# alt saçak oluğu (ön, alçak kenar)
	T["d"].add("cyl", c + Vector3(0, -0.05, -d * 0.5 - 0.3), Vector3(0.3, w + 0.6, 0.3), PIPE, Vector3(0, 0, 90), 6)


## Düz damda korkuluk (dört kenar)
static func _parapet(T: Dictionary, y: float, w: float, d: float, h := 0.8) -> void:
	for s in [-1.0, 1.0]:
		_blk(T, Vector3(0, y + h * 0.5, s * d * 0.5), Vector3(w, h, 0.25), WD)
		_blk(T, Vector3(s * w * 0.5, y + h * 0.5, 0), Vector3(0.25, h, d), WD)


static func _door(T: Dictionary, p: Vector3, w := 1.4, h := 2.3) -> void:
	T["d"].add("box", p + Vector3(0, h * 0.5, -0.05), Vector3(w, h, 0.1), DARK)
	T["d"].add("box", p + Vector3(0, h + 0.35, -0.5), Vector3(w + 1.2, 0.12, 1.1), METAL_D, Vector3(10, 0, 0))   # sac saçak
	T["d"].add("box", p + Vector3(0, h * 0.5, -0.1), Vector3(w * 0.92, h * 0.94, 0.06), Color(0.3, 0.3, 0.32))   # sac kapı
	for q in 3:
		T["d"].add("box", p + Vector3(0, 0.5 + q * 0.75, -0.14), Vector3(w * 0.9, 0.06, 0.05), METAL_D)


## Su deposu: dört ayaklı silindir + koni kapak (düz damlarda)
static func _tank(T: Dictionary, p: Vector3, r := 1.4, h := 2.2, legs := 1.2) -> void:
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		T["d"].add("box", p + Vector3(sin(a) * r * 0.7, legs * 0.5, cos(a) * r * 0.7), Vector3(0.22, legs, 0.22), METAL_D)
	T["w"].add("cyl", p + Vector3(0, legs + h * 0.5, 0), Vector3(r * 2.0, h, r * 2.0), PIPE, Vector3.ZERO, 12)
	T["r"].add("cone", p + Vector3(0, legs + h + 0.35, 0), Vector3(r * 2.1, 0.7, r * 2.1), R, Vector3.ZERO, 12)
	for y: float in [0.35, 0.7]:
		T["d"].add("cyl", p + Vector3(0, legs + h * y, 0), Vector3(r * 2.06, 0.1, r * 2.06), METAL_D, Vector3.ZERO, 12)


## Yağmur fıçısı (oluk altında)
static func _barrel(T: Dictionary, p: Vector3) -> void:
	T["d"].add("cyl", p + Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9), RUST, Vector3.ZERO, 8)
	T["d"].add("cyl", p + Vector3(0, 1.02, 0), Vector3(0.84, 0.04, 0.84), Color(0.1, 0.13, 0.14), Vector3.ZERO, 8)


# ------------------------------------------------------------------ türler
## 0) Nagaya: iki katlı sıra ev, ön cephe tek eğimli oluklu sac çatı, kapı + yarık pencereler, iki oluk borusu, yağmur fıçısı
static func _t_nagaya(T: Dictionary) -> Array:
	var w := 11.0
	var d := 7.0
	_blk(T, Vector3(0, 3.0, 0), Vector3(w, 6.0, d))
	_blk(T, Vector3(0, 3.05, 0), Vector3(w + 0.1, 0.15, d + 0.1), WD)
	_corr_roof(T, Vector3(0, 6.1, 0), w, d, 1.6)
	_door(T, Vector3(-2.8, 0, -d * 0.5))
	_door(T, Vector3(2.8, 0, -d * 0.5))
	_slits(T, -d * 0.5 - 0.02, [-4.4, -1.2, 1.2, 4.4], [4.4])
	_slits(T, -d * 0.5 - 0.02, [-4.4, 4.4], [1.6])
	_slits(T, d * 0.5 + 0.02, [-3.0, 0.0, 3.0], [1.6, 4.4])
	_drain(T, Vector3(-w * 0.5 + 0.2, 0, -d * 0.5 - 0.25), 6.0, Vector3(0, 0, -1))
	_drain(T, Vector3(w * 0.5 - 0.2, 0, -d * 0.5 - 0.25), 6.0, Vector3(0, 0, -1))
	_barrel(T, Vector3(w * 0.5 - 0.7, 0, -d * 0.5 - 0.9))
	return [w + 0.8, d + 1.8, 6.0, 7.8]


## 1) Sac ev: tek katlı + çatı katı, beşik oluklu çatı, yan duvarda dış merdiven, baca
static func _t_sac_ev(T: Dictionary) -> Array:
	var w := 8.0
	var d := 7.0
	_blk(T, Vector3(0, 2.2, 0), Vector3(w, 4.4, d))
	for s in [-1.0, 1.0]:   # beşik çatı iki yarısı
		var ang := 24.0
		T["r"].add("box", Vector3(0, 5.3, s * d * 0.25), Vector3(w + 0.7, 0.16, d * 0.56), R, Vector3(s * ang, 0, 0))
		for i in 10:
			T["d"].add("box", Vector3(-w * 0.5 + (i + 0.5) * w / 10.0, 5.42, s * d * 0.25), Vector3(0.14, 0.08, d * 0.55), RD.darkened(0.1), Vector3(s * ang, 0, 0))
	_blk(T, Vector3(0, 5.2, 0), Vector3(w, 1.6, 0.2), W, Vector3.ZERO)
	_door(T, Vector3(1.6, 0, -d * 0.5))
	_slits(T, -d * 0.5 - 0.02, [-2.2, -1.2], [2.0])
	_slits_x(T, -w * 0.5 - 0.02, [-1.5, 1.5], [2.0])
	# dış merdiven (yan duvar boyunca) + sahanlık
	for st in 8:
		T["d"].add("box", Vector3(w * 0.5 + 0.6, 0.25 + st * 0.5, -2.5 + st * 0.6), Vector3(1.0, 0.1, 0.5), METAL_D)
	T["d"].add("box", Vector3(w * 0.5 + 0.6, 4.2, 2.6), Vector3(1.0, 0.12, 1.4), METAL_D)
	T["d"].add("box", Vector3(w * 0.5 + 1.08, 2.4, 0.0), Vector3(0.06, 0.06, 6.0), METAL_D, Vector3(-25, 0, 0))
	T["w"].add("box", Vector3(-2.2, 6.6, 1.4), Vector3(0.8, 2.6, 0.8), RUST)   # baca
	T["d"].add("box", Vector3(-2.2, 8.0, 1.4), Vector3(1.1, 0.12, 1.1), METAL_D)
	_drain(T, Vector3(-w * 0.5 - 0.2, 0, -d * 0.5 + 0.3), 4.4, Vector3(-1, 0, 0))
	_barrel(T, Vector3(-w * 0.5 - 0.6, 0, -d * 0.5 - 0.5))
	return [w + 2.4, d + 1.0, 4.4, 8.2]


## 2) Baraka (yetimlerin derme çatma evi): yamalı tahta + sac duvarlar, eğri tek eğimli çatı, sacla yamanmış delikler, çadır bezi saçak
static func _t_baraka(T: Dictionary) -> Array:
	var rng: RandomNumberGenerator = T["rng"]
	var w := 5.6
	var d := 4.8
	_blk(T, Vector3(0, 1.4, 0), Vector3(w, 2.8, d), RUST.lightened(0.15))
	for i in 7:   # dikey tahta / sac levhalar (farklı boy, renk)
		var x := -w * 0.5 + (i + 0.5) * w / 7.0
		var c: Color = [RUST, Color(0.42, 0.36, 0.3), Color(0.38, 0.42, 0.42), Color(0.5, 0.44, 0.36)][rng.randi() % 4]
		T["d"].add("box", Vector3(x, 1.4 + rng.randf_range(-0.1, 0.1), -d * 0.5 - 0.04), Vector3(w / 7.0 - 0.06, 2.7, 0.06), c)
	T["d"].add("box", Vector3(1.3, 1.9, -d * 0.5 - 0.1), Vector3(1.2, 0.9, 0.05), Color(0.5, 0.52, 0.52), Vector3(0, 0, 8))   # yama
	_corr_roof(T, Vector3(0.2, 2.85, 0), w + 0.4, d + 0.2, 0.9, 7)
	T["d"].add("box", Vector3(-0.8, 2.2, -d * 0.5 - 0.9), Vector3(2.6, 0.05, 1.8), Color(0.55, 0.5, 0.36), Vector3(-14, 0, 3))   # bez saçak
	for s in [-1.0, 1.0]:
		T["d"].add("cyl", Vector3(-0.8 + s * 1.2, 1.0, -d * 0.5 - 1.7), Vector3(0.1, 2.0, 0.1), Color(0.35, 0.28, 0.2), Vector3.ZERO, 5)
	T["d"].add("box", Vector3(-0.8, 1.0, -d * 0.5 - 0.03), Vector3(1.1, 2.0, 0.06), DARK)
	_slits(T, -d * 0.5 - 0.06, [1.6], [1.6], 0.8, 0.7)
	return [w + 0.8, d + 2.2, 2.8, 4.0]


## 3) Depolu blok: üç katlı düz damlı beton blok, damda büyük su deposu, köşe oluk boruları, kat kuşakları
static func _t_depolu_blok(T: Dictionary) -> Array:
	var w := 10.0
	var d := 9.0
	_blk(T, Vector3(0, 5.25, 0), Vector3(w, 10.5, d))
	for y: float in [3.5, 7.0]:
		_blk(T, Vector3(0, y, 0), Vector3(w + 0.2, 0.18, d + 0.2), WD)
	T["r"].add("box", Vector3(0, 10.6, 0), Vector3(w + 0.3, 0.3, d + 0.3), R)
	_parapet(T, 10.7, w, d)
	_tank(T, Vector3(1.6, 10.75, 1.0), 1.9, 2.8, 1.5)
	_slits(T, -d * 0.5 - 0.02, [-3.5, -2.0, 2.0, 3.5], [1.8, 5.3, 8.8])
	_slits(T, d * 0.5 + 0.02, [-3.0, -1.0, 1.0, 3.0], [5.3, 8.8])
	_slits_x(T, w * 0.5 + 0.02, [-2.5, 2.5], [5.3, 8.8])
	_door(T, Vector3(0, 0, -d * 0.5))
	for s in [-1.0, 1.0]:
		_drain(T, Vector3(s * (w * 0.5 + 0.2), 0, -d * 0.5 + 0.3), 10.6, Vector3(s, 0, 0))
	return [w + 1.0, d + 1.0, 10.5, 16.0]


## 4) Boru blok: dar yüksek blok, ön cephe boyunca kalın dikey boru demeti (org borusu gibi farklı boyda biter), üstte dirsekler
static func _t_boru_blok(T: Dictionary, w: float, H: float) -> Array:
	var d := w * 0.85
	_blk(T, Vector3(0, H * 0.5, 0), Vector3(w, H, d))
	_blk(T, Vector3(0, H + 0.2, 0), Vector3(w + 0.6, 0.4, d + 0.6), WD)
	var rng: RandomNumberGenerator = T["rng"]
	for i in 6:
		var x := -w * 0.36 + i * w * 0.144
		if absf(x) < 1.0:
			continue
		var ph := H * rng.randf_range(0.55, 1.0)
		var dia := rng.randf_range(0.55, 0.85)
		var col := PIPE if i % 2 == 0 else PIPE_L
		T["d"].add("cyl", Vector3(x, ph * 0.5, -d * 0.5 - dia * 0.5), Vector3(dia, ph, dia), col, Vector3.ZERO, 8)
		T["d"].add("sphere", Vector3(x, ph, -d * 0.5 - dia * 0.5), Vector3(dia, dia, dia) * 1.1, col, Vector3.ZERO, 6)
		T["d"].add("box", Vector3(x, ph, -d * 0.5 - dia * 0.25), Vector3(dia * 0.85, dia * 0.85, dia), col.darkened(0.1))
		var y := 2.5
		while y < ph - 1.0:
			T["d"].add("cyl", Vector3(x, y, -d * 0.5 - dia * 0.5), Vector3(dia * 1.3, 0.14, dia * 1.3), METAL_D, Vector3.ZERO, 6)
			y += 3.0
	_door(T, Vector3(0, 0, -d * 0.5))
	_slits_x(T, w * 0.5 + 0.02, [-1.5, 1.5], range(2, int(H) - 1, 3))
	_slits_x(T, -w * 0.5 - 0.02, [0.0], range(2, int(H) - 1, 3))
	_slits(T, d * 0.5 + 0.02, [-2.0, 0.0, 2.0], range(2, int(H) - 1, 3))
	_tank(T, Vector3(0, H + 0.4, 1.0), 1.3, 2.0, 0.8)
	T["d"].add("cyl", Vector3(-w * 0.3, H + 3.5, -0.8), Vector3(0.2, 6.0, 0.2), METAL_D, Vector3.ZERO, 5)   # anten
	return [w + 2.0, d + 2.0, H, H + 6.0]


## 5) Basamaklı blok: üç kat geri çekilen kütle (Ame kulelerinin küçüğü), her kat saçaklı, köşelerde boru, tepede iğne
static func _t_basamak_blok(T: Dictionary) -> Array:
	var dims := [[12.0, 10.0, 9.0], [9.0, 7.6, 7.0], [6.2, 5.2, 6.0]]
	var y := 0.0
	for k in dims.size():
		var e: Array = dims[k]
		var w: float = e[0]
		var d: float = e[1]
		var h: float = e[2]
		_blk(T, Vector3(0, y + h * 0.5, 0), Vector3(w, h, d))
		_blk(T, Vector3(0, y + h + 0.2, 0), Vector3(w + 0.8, 0.4, d + 0.8), WD)
		_slits(T, -d * 0.5 - 0.02, [-w * 0.32, -w * 0.12, w * 0.12, w * 0.32], range(int(y) + 2 + (2 if k == 0 else 0), int(y + h) - 1, 3))
		_slits_x(T, w * 0.5 + 0.02, [-d * 0.25, d * 0.25], range(int(y) + 2, int(y + h) - 1, 3))
		_slits_x(T, -w * 0.5 - 0.02, [0.0], range(int(y) + 2, int(y + h) - 1, 3))
		for s in [-1.0, 1.0]:
			T["d"].add("cyl", Vector3(s * (w * 0.5 + 0.3), y + h * 0.5, -d * 0.5 - 0.3), Vector3(0.6, h, 0.6), PIPE, Vector3.ZERO, 8)
		y += h + 0.4
	_parapet(T, y, 6.2, 5.2, 0.7)   # düz dam (sivri külah kaldırıldı 2026-12-05)
	for s in [-1.0, 1.0]:
		T["d"].add("cyl", Vector3(s * 1.6, y + 1.2, 1.0), Vector3(0.7, 2.4, 0.7), PIPE, Vector3.ZERO, 8)
		T["d"].add("cyl", Vector3(s * 1.6, y + 2.5, 1.0), Vector3(0.9, 0.2, 0.9), METAL_D, Vector3.ZERO, 8)
	_door(T, Vector3(0, 0, -5.0))
	return [13.0, 11.0, y, y + 2.8]


## 6) Dükkân: iki katlı, zemin katta geniş sıcak vitrin + kanji tabelalı bez saçak, üst katta yarıklar, yan duvarda dikey tabela
static func _t_dukkan(T: Dictionary) -> Array:
	var w := 9.0
	var d := 8.0
	_blk(T, Vector3(0, 3.5, 0), Vector3(w, 7.0, d))
	T["d"].add("box", Vector3(0, 1.4, -d * 0.5 - 0.03), Vector3(w * 0.7, 2.0, 0.08), GLASS)
	for i in 4:
		T["d"].add("box", Vector3(-w * 0.35 + i * w * 0.7 / 3.0, 1.4, -d * 0.5 - 0.08), Vector3(0.1, 2.0, 0.06), METAL_D)
	var cl: Color = T["cloth"]
	T["d"].add("box", Vector3(0, 3.0, -d * 0.5 - 0.9), Vector3(w + 0.4, 0.08, 1.9), cl.darkened(0.3), Vector3(14, 0, 0))
	for i in 5:
		T["d"].add("box", Vector3(-w * 0.4 + i * w * 0.2, 2.6, -d * 0.5 - 1.8), Vector3(w * 0.18, 0.7, 0.04), cl.darkened(0.15 + 0.1 * (i % 2)))
	_slits(T, -d * 0.5 - 0.02, [-3.0, -1.0, 1.0, 3.0], [5.2])
	T["d"].add("box", Vector3(w * 0.5 + 0.5, 4.8, -d * 0.5 + 1.0), Vector3(0.12, 3.2, 1.0), Color(0.1, 0.1, 0.12))   # dikey tabela
	T["d"].add("box", Vector3(w * 0.5 + 0.5, 4.8, -d * 0.5 + 1.0), Vector3(0.08, 3.36, 1.12), [Color(0.996, 0.302, 0.702), Color(0.302, 0.898, 0.996), Color(0.996, 0.898, 0.302)][T["rng"].randi() % 3])
	T["r"].add("box", Vector3(0, 7.1, 0), Vector3(w + 0.3, 0.3, d + 0.3), R)
	_parapet(T, 7.2, w, d, 0.6)
	_drain(T, Vector3(-w * 0.5 - 0.2, 0, -d * 0.5 + 0.4), 7.0, Vector3(-1, 0, 0))
	return [w + 1.4, d + 2.2, 7.0, 8.0]


## 7) Su kulesi ev: alçak beton taban (pompa odası) + dört kafes ayak üstünde büyük silindir depo, koni sac kapak, merdiven
static func _t_su_kulesi(T: Dictionary) -> Array:
	_blk(T, Vector3(0, 2.0, 0), Vector3(9.0, 4.0, 8.0))
	T["r"].add("box", Vector3(0, 4.1, 0), Vector3(9.3, 0.25, 8.3), R)
	_door(T, Vector3(0, 0, -4.0))
	_slits(T, -4.02, [-2.8, 2.8], [2.0], 1.0, 0.8)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var p := Vector3(sin(a) * 3.0, 0, cos(a) * 3.0)
		T["w"].add("box", p + Vector3(0, 8.0, 0), Vector3(0.5, 8.0, 0.5), METAL_D)
	for y: float in [6.5, 9.5]:   # çapraz kuşaklar
		for k in 4:
			var a := TAU * k / 4.0
			T["d"].add("box", Vector3(sin(a) * 2.1, y, cos(a) * 2.1), Vector3(4.3 if k % 2 == 0 else 0.15, 0.15, 0.15 if k % 2 == 0 else 4.3), METAL_D)
	T["w"].add("cyl", Vector3(0, 14.5, 0), Vector3(7.6, 5.0, 7.6), PIPE, Vector3.ZERO, 16)
	for y: float in [12.8, 14.5, 16.2]:
		T["d"].add("cyl", Vector3(0, y, 0), Vector3(7.72, 0.14, 7.72), METAL_D, Vector3.ZERO, 16)
	T["r"].add("cone", Vector3(0, 17.8, 0), Vector3(8.2, 1.6, 8.2), R, Vector3.ZERO, 16)
	T["d"].add("cyl", Vector3(1.6, 8.5, 0), Vector3(0.7, 9.0, 0.7), PIPE_L, Vector3.ZERO, 8)   # dolum borusu
	for st in 20:   # dikey merdiven
		T["d"].add("box", Vector3(-3.9, 4.6 + st * 0.5, 0), Vector3(0.06, 0.06, 0.6), METAL_D)
	for s in [-1.0, 1.0]:
		T["d"].add("box", Vector3(-3.9, 9.4, s * 0.3), Vector3(0.06, 9.8, 0.06), METAL_D)
	return [9.6, 8.6, 4.0, 18.6]


## 8) Testere çatılı atölye: uzun alçak hol, dört dişli testere çatı (dik yüzde cam şerit), iki tuğla baca, büyük sürgülü kapı
static func _t_testere(T: Dictionary) -> Array:
	var w := 14.0
	var d := 11.0
	_blk(T, Vector3(0, 2.6, 0), Vector3(w, 5.2, d))
	var teeth := 4
	var td := d / teeth
	for i in teeth:
		var z := -d * 0.5 + (i + 0.5) * td
		var ang := rad_to_deg(atan2(2.0, td))
		T["r"].add("box", Vector3(0, 6.2, z + 0.15), Vector3(w + 0.4, 0.16, sqrt(td * td + 4.0)), R, Vector3(ang, 0, 0))
		T["d"].add("box", Vector3(0, 6.2, z - td * 0.5 + 0.06), Vector3(w * 0.96, 1.9, 0.08), GLASS)
		T["w"].add("box", Vector3(0, 6.2, z - td * 0.5), Vector3(w, 2.0, 0.12), W)
	for s in [-1.0, 1.0]:
		T["w"].add("box", Vector3(s * 4.5, 9.0, 3.0), Vector3(1.2, 7.0, 1.2), RUST)
		T["d"].add("box", Vector3(s * 4.5, 12.6, 3.0), Vector3(1.5, 0.25, 1.5), METAL_D)
	T["d"].add("box", Vector3(-2.0, 1.8, -d * 0.5 - 0.06), Vector3(4.4, 3.6, 0.1), Color(0.3, 0.32, 0.33))
	for q in 6:
		T["d"].add("box", Vector3(-2.0, 0.3 + q * 0.6, -d * 0.5 - 0.12), Vector3(4.3, 0.06, 0.05), METAL_D)
	T["d"].add("box", Vector3(-2.0, 3.75, -d * 0.5 - 0.2), Vector3(5.0, 0.16, 0.2), METAL_D)   # ray
	_door(T, Vector3(3.8, 0, -d * 0.5))
	_slits_x(T, w * 0.5 + 0.02, [-3.0, 0.0, 3.0], [2.6], 1.4, 1.0)
	_drain(T, Vector3(w * 0.5 + 0.2, 0, -d * 0.5 + 0.3), 5.2, Vector3(1, 0, 0))
	return [w + 1.0, d + 1.0, 5.2, 13.0]


## 9) Tonozlu depo: yarım silindir oluklu sac çatı (kemer kaburgaları), ön alın duvarında büyük kapı, yanında varil yığını
static func _t_tonoz(T: Dictionary) -> Array:
	var w := 10.0
	var d := 13.0
	_blk(T, Vector3(0, 1.2, 0), Vector3(w, 2.4, d))
	T["r"].add("cyl", Vector3(0, 2.4, 0), Vector3(w, d, w * 0.9), R, Vector3(90, 0, 0), 16)
	for i in 6:
		var z := -d * 0.5 + 0.3 + i * (d - 0.6) / 5.0
		T["d"].add("cyl", Vector3(0, 2.4, z), Vector3(w + 0.16, 0.2, w * 0.9 + 0.16), METAL_D, Vector3(90, 0, 0), 16)
	# uç duvarlar tonozun kendi kesitinde (yarım daire): 2026-12-09 Discord (Cottos) — düz dikdörtgen alın duvarı kavisli çatının
	# içinden taşıyor, çatı başka binanın içinden geçiyormuş gibi görünüyordu
	for ez in [-1.0, 1.0]:
		T["w"].add("cyl", Vector3(0, 2.4, ez * (d * 0.5 + 0.06)), Vector3(w * 0.97, 0.14, w * 0.9 * 0.97), W, Vector3(90, 0, 0), 16)
	T["d"].add("box", Vector3(0, 1.8, -d * 0.5 - 0.16), Vector3(4.0, 3.6, 0.08), Color(0.28, 0.3, 0.31))
	_slits(T, -d * 0.5 - 0.14, [-3.0, 3.0], [4.4], 0.9, 0.9)
	for k in 5:
		T["d"].add("cyl", Vector3(w * 0.5 + 0.8, 0.55 + (k / 3) * 1.1, -2.0 + (k % 3) * 1.0 + (k / 3) * 0.5), Vector3(0.9, 1.1, 0.9), [RUST, PIPE, Color(0.35, 0.4, 0.5)][k % 3], Vector3.ZERO, 8)
	return [w + 2.6, d + 0.6, 2.4, 7.0]


## 10) Koridorlu apartman: dört katlı, her katta önde boydan açık koridor (korkuluk + dikmeler), uçta dış merdiven kulesi, koridorlarda
## kapı sırası + saçağa asılı çamaşır; damda iki depo
static func _t_koridor(T: Dictionary) -> Array:
	var w := 14.0
	var d := 8.0
	var fh := 3.2
	var fl := 4
	_blk(T, Vector3(0, fl * fh * 0.5, 0.6), Vector3(w, fl * fh, d - 1.2))
	for f in fl:
		var y := f * fh
		if f > 0:
			T["w"].add("box", Vector3(0, y, -d * 0.5 + 0.6), Vector3(w + 0.2, 0.25, 1.6), W)   # koridor döşemesi (konsol)
			T["d"].add("box", Vector3(0, y + 1.05, -d * 0.5 - 0.15), Vector3(w + 0.2, 0.08, 0.08), METAL_D)   # korkuluk
			for k in 9:
				T["d"].add("box", Vector3(-w * 0.5 + k * w / 8.0, y + 0.55, -d * 0.5 - 0.15), Vector3(0.08, 1.0, 0.08), METAL_D)
		for k in 4:
			var x := -w * 0.375 + k * w * 0.25
			T["d"].add("box", Vector3(x - 0.9, y + 1.15, -d * 0.5 + 1.17), Vector3(0.95, 2.1, 0.06), DARK)
			T["d"].add("box", Vector3(x + 0.9, y + 1.6, -d * 0.5 + 1.17), Vector3(1.2, 0.7, 0.06), GLASS if T["rng"].randf() < 0.3 else DARK)
		if f > 0 and f < fl:
			KI._laundry(T, Vector3(-w * 0.45, y + fh - 0.5, -d * 0.5 - 0.2), Vector3(-w * 0.1, y + fh - 0.3, -d * 0.5 - 0.2))
	T["r"].add("box", Vector3(0, fl * fh + 0.15, 0.3), Vector3(w + 0.4, 0.3, d - 0.4), R)
	_parapet(T, fl * fh + 0.3, w, d - 0.8)
	_tank(T, Vector3(-3.0, fl * fh + 0.3, 1.2), 1.4, 2.2, 1.0)
	_tank(T, Vector3(3.0, fl * fh + 0.3, 1.2), 1.4, 2.2, 1.0)
	# dış merdiven kulesi (sağ uç)
	_blk(T, Vector3(w * 0.5 + 1.3, fl * fh * 0.5 + 0.4, -0.5), Vector3(2.6, fl * fh + 0.8, 3.0))
	_slits_x(T, w * 0.5 + 2.62, [-0.5], range(2, fl * int(fh), 3), 0.5, 1.2)
	_drain(T, Vector3(-w * 0.5 - 0.2, 0, 1.0), fl * fh, Vector3(-1, 0, 0))
	return [w + 3.4, d + 0.6, fl * fh, fl * fh + 4.0]


## 11) İnce kule: dar kare gövde (6 m), dört köşede boydan boya boru, iki ara balkon halkası, tepede iğne + çapraz anten
static func _t_ince_kule(T: Dictionary) -> Array:
	var w := 6.0
	var H := 24.0
	_blk(T, Vector3(0, H * 0.5, 0), Vector3(w, H, w))
	for y: float in [8.0, 16.0]:
		_blk(T, Vector3(0, y, 0), Vector3(w + 2.4, 0.3, w + 2.4), WD)
		for s in [-1.0, 1.0]:
			T["d"].add("box", Vector3(0, y + 0.55, s * (w * 0.5 + 1.15)), Vector3(w + 2.4, 0.08, 0.08), METAL_D)
			T["d"].add("box", Vector3(s * (w * 0.5 + 1.15), y + 0.55, 0), Vector3(0.08, 0.08, w + 2.4), METAL_D)
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var p := Vector3(sin(a), 0, cos(a)) * (w * 0.5 * 1.414 + 0.1)
		T["d"].add("cyl", p + Vector3(0, H * 0.5, 0), Vector3(0.7, H, 0.7), PIPE if k % 2 == 0 else PIPE_L, Vector3.ZERO, 8)
	_slits(T, -w * 0.5 - 0.02, [-1.2, 1.2], range(4, int(H) - 1, 3))
	_slits(T, w * 0.5 + 0.02, [0.0], range(4, int(H) - 1, 3))
	_slits_x(T, w * 0.5 + 0.02, [0.0], range(4, int(H) - 1, 3))
	_slits_x(T, -w * 0.5 - 0.02, [0.0], range(4, int(H) - 1, 3))
	_blk(T, Vector3(0, H + 1.0, 0), Vector3(w * 0.6, 2.0, w * 0.6), WD)
	_tank(T, Vector3(-0.6, H + 2.0, -0.4), 1.0, 1.6, 0.6)   # düz dam üstü depo (sivri külah kaldırıldı)
	T["d"].add("cyl", Vector3(1.4, H + 4.0, 1.0), Vector3(0.16, 4.0, 0.16), METAL_D, Vector3.ZERO, 5)
	T["d"].add("box", Vector3(1.4, H + 5.4, 1.0), Vector3(3.2, 0.14, 0.14), METAL_D)
	_door(T, Vector3(0, 0, -w * 0.5))
	return [w + 2.6, w + 2.6, H, H + 6.0]

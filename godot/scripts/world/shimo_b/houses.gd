extends RefCounted
## Shimogakure evleri — elle 3B ev seti (2026-12-05 gece). Builder._house_body kancası: b.house(..., "shimo", ...) buraya gelir.
## Kaynak: Narutopedia Shimogakure / Land of Frost (görsel yok; Sıcak Su ile Yıldırım ülkeleri arasında ayaz ülkesi). Köyün
## 2026-12-02 tasarımı (taş kaide, koyu ahşap, kırağılı çatılar) sürdürülür: kütük evler, taş evler, kalın kar örtülü ALÇAK
## çatılar (sivri yok), düz ağızlı taş bacalar, kardan korunan kazıklı ambar, odun yığınları, avcı post germe çerçevesi.
const KI = preload("res://scripts/world/kiri_b/houses.gd")
const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.06, 0.06, 0.07)
const GLOW := Color(1.0, 0.76, 0.42)
const LOG := Color(0.42, 0.3, 0.2)
const LOG_D := Color(0.28, 0.2, 0.14)
const STONE := Color(0.55, 0.56, 0.58)
const STONE_D := Color(0.4, 0.41, 0.43)
const SNOW := Color(0.94, 0.96, 1.0)
const HIDE := Color(0.62, 0.48, 0.34)
const W := Color(0.95, 0.95, 0.95)
const R := Color(1, 1, 1)

const PAL_W := [
	[Color(0.62, 0.46, 0.32), Color(0.58, 0.43, 0.3), Color(0.66, 0.49, 0.34)],
	[Color(0.46, 0.36, 0.28), Color(0.42, 0.33, 0.26), Color(0.5, 0.39, 0.3)],
	[Color(0.7, 0.7, 0.72), Color(0.66, 0.66, 0.68), Color(0.74, 0.74, 0.76)],
	[Color(0.56, 0.48, 0.4), Color(0.52, 0.45, 0.38), Color(0.6, 0.51, 0.43)],
	[Color(0.5, 0.42, 0.36), Color(0.46, 0.39, 0.33), Color(0.54, 0.45, 0.39)],
]
const PAL_R := [
	[Color(0.26, 0.22, 0.2), Color(0.3, 0.25, 0.22)],
	[Color(0.24, 0.27, 0.32), Color(0.28, 0.31, 0.36)],
	[Color(0.36, 0.22, 0.18), Color(0.32, 0.2, 0.17)],
	[Color(0.22, 0.26, 0.22), Color(0.26, 0.3, 0.26)],
	[Color(0.3, 0.28, 0.27), Color(0.34, 0.32, 0.3)],
]
const TYPES := [
	["kutuk_ev", ["res", "edge"], 0], ["iki_kat_kutuk", ["core", "res"], 1], ["tas_ev", ["core", "res"], 0], ["kazikli_ambar", ["edge", "res"], 0],
	["uzun_ev", ["core", "res"], 0], ["avci_kulube", ["edge"], 0], ["demirci", ["core"], 0], ["kulube", ["edge", "res"], 0],
]

static var templates: Array = []
static var _mx := Mutex.new()


static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var rr := Vector2(x, n).length()
	var zone := "core" if rr < 160.0 else ("res" if rr < 340.0 else "edge")
	if String(b.key) != "shimo":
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
		return 7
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
			rng.seed = 9900 + i * 19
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
		print("SH tur %d %s w %.1f d %.1f h %.1f ucgen %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"]])
	kp.preview_meshes()


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_kutuk(T)
		1: return _t_iki_kat(T)
		2: return _t_tas_ev(T)
		3: return _t_ambar(T)
		4: return _t_uzun(T)
		5: return _t_avci(T)
		6: return _t_demirci(T)
		7: return _t_kulube(T)
	return _t_kulube(T)


# ------------------------------------------------------------------ ortak parçalar (ön -Z, zemin y 0)
static func _det(T: Dictionary, p: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	T["d"].add("box", p, s, col, rot)


## Kütük duvar: gövde katı kutu + dış yüzlerde yatay yuvarlak kütükler, köşelerde taşan kütük uçları
static func _logs(T: Dictionary, cx: float, cz: float, y0: float, w: float, d: float, h: float) -> void:
	T["w"].add("box", Vector3(cx, y0 + h * 0.5, cz), Vector3(w, h, d), W)
	var dia := 0.36
	var y := y0 + dia * 0.5
	var k := 0
	while y < y0 + h:
		for s in [-1.0, 1.0]:
			T["d"].add("cyl", Vector3(cx, y, cz + s * d * 0.5), Vector3(dia, w + 0.6, dia), LOG if k % 2 == 0 else LOG.darkened(0.08), Vector3(0, 0, 90), 6)
			T["d"].add("cyl", Vector3(cx + s * w * 0.5, y + dia * 0.5, cz), Vector3(dia, d + 0.6, dia), LOG.darkened(0.04), Vector3(90, 0, 0), 6)
		y += dia
		k += 1


## Alçak beşik çatı + üstünde kalın kar örtüsü (saçak kenarından içeride, ucu kalın), kar sarkıntıları yok (sivri olmasın)
static func _snow_roof(T: Dictionary, cx: float, cz: float, y: float, w: float, d: float, over := 0.8) -> float:
	var ang := 22.0
	var half := (d + over * 2.0) * 0.5
	var L := half / cos(deg_to_rad(ang))
	var h := half * tan(deg_to_rad(ang))
	for s in [-1.0, 1.0]:
		var c := Vector3(cx, y + h * 0.5, cz + s * half * 0.5)
		T["r"].add("box", c, Vector3(w + over * 2.0, 0.3, L), R, Vector3(s * ang, 0, 0))
		T["d"].add("box", c + Vector3(0, 0.3, 0), Vector3(w + over * 2.0 - 0.3, 0.35, L - 0.25), SNOW, Vector3(s * ang, 0, 0))
	# alınlık üçgen dolgusu: iki yanda (gövde rengi)
	for s in [-1.0, 1.0]:
		T["w"].add("prism", Vector3(cx + s * w * 0.5, y + h * 0.5, cz), Vector3(d, h, 0.3), W, Vector3(0, 90, 0))
	_det(T, Vector3(cx, y + h + 0.2, cz), Vector3(w + over * 2.0, 0.3, 0.6), SNOW)   # mahyada kar
	return y + h + 0.4


## Taş baca: kare, düz ağızlı (sivri yok), ağızda koyu kapak
static func _chimney(T: Dictionary, p: Vector3, h: float) -> void:
	T["w"].add("box", p + Vector3(0, h * 0.5, 0), Vector3(1.1, h, 1.1), STONE)
	_det(T, p + Vector3(0, h + 0.1, 0), Vector3(1.4, 0.2, 1.4), STONE_D)
	_det(T, p + Vector3(0, h + 0.21, 0), Vector3(0.7, 0.04, 0.7), DARK)
	_det(T, p + Vector3(0, h + 0.3, 0), Vector3(1.2, 0.15, 1.2), SNOW)


static func _win(T: Dictionary, p: Vector3, w: float, h: float, f := -1.0) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	_det(T, p, Vector3(w, h, 0.06), GLOW if rng.randf() < 0.45 else DARK)
	_det(T, Vector3(p.x, p.y, p.z + f * 0.05), Vector3(0.08, h, 0.05), LOG_D)
	_det(T, Vector3(p.x, p.y, p.z + f * 0.05), Vector3(w, 0.08, 0.05), LOG_D)
	for s in [-1.0, 1.0]:   # kepenk
		_det(T, Vector3(p.x + s * (w * 0.5 + 0.3), p.y, p.z + f * 0.08), Vector3(0.5, h + 0.1, 0.06), LOG_D)
	_det(T, Vector3(p.x, p.y - h * 0.5 - 0.08, p.z + f * 0.12), Vector3(w + 1.2, 0.12, 0.3), SNOW)   # pervazda kar


static func _door(T: Dictionary, p: Vector3, w := 1.3, h := 2.2) -> void:
	_det(T, p + Vector3(0, h * 0.5, -0.05), Vector3(w, h, 0.1), LOG_D)
	for i in 4:
		_det(T, p + Vector3(-w * 0.375 + i * w * 0.25, h * 0.5, -0.11), Vector3(0.04, h * 0.95, 0.03), DARK)
	_det(T, p + Vector3(0, h + 0.15, -0.1), Vector3(w + 0.4, 0.3, 0.2), LOG)


static func _woodpile(T: Dictionary, p: Vector3, along_x := false) -> void:
	for q in 3:
		for k in 3 - q:
			var o := Vector3(0, 0.22 + q * 0.38, (k - (2 - q) * 0.5) * 0.42)
			if along_x:
				o = Vector3(o.z, o.y, 0)
			T["d"].add("cyl", p + o, Vector3(0.4, 2.0, 0.4), LOG.lightened(0.1), Vector3(0, 0, 90) if not along_x else Vector3(90, 0, 0), 6)
	_det(T, p + Vector3(0, 1.3, 0), Vector3(2.2, 0.15, 1.6) if not along_x else Vector3(1.6, 0.15, 2.2), SNOW)


# ------------------------------------------------------------------ türler
## 0) Kütük ev: taş temel, kütük duvar, karlı beşik çatı, yan duvar bacası, odun yığını
static func _t_kutuk(T: Dictionary) -> Array:
	var w := 8.0
	var d := 6.5
	T["w"].add("box", Vector3(0, 0.3, 0), Vector3(w + 0.6, 0.6, d + 0.6), STONE)
	_logs(T, 0.0, 0.0, 0.6, w, d, 3.0)
	_door(T, Vector3(-1.6, 0.6, -d * 0.5 - 0.2))
	_win(T, Vector3(1.8, 2.2, -d * 0.5 - 0.22), 1.2, 1.0)
	_win(T, Vector3(0.0, 2.2, d * 0.5 + 0.22), 1.2, 1.0, 1.0)
	_chimney(T, Vector3(w * 0.5 + 0.5, 0, 1.2), 6.0)
	_woodpile(T, Vector3(-w * 0.5 - 0.9, 0, 0.5), true)
	var top := _snow_roof(T, 0.0, 0.0, 3.6, w, d)
	return [w + 3.0, d + 2.4, 3.6, maxf(top, 6.5)]


## 1) İki katlı kütük ev: alt kat taş, üst kat kütük, balkon, karlı çatı, iki baca
static func _t_iki_kat(T: Dictionary) -> Array:
	var w := 10.0
	var d := 8.0
	T["w"].add("box", Vector3(0, 1.6, 0), Vector3(w, 3.2, d), STONE)
	for i in 6:   # taş sıraları
		_det(T, Vector3(0, 0.5 + i * 0.5, -d * 0.5 - 0.03), Vector3(w, 0.05, 0.04), STONE_D)
	_logs(T, 0.0, 0.0, 3.2, w, d, 3.0)
	_door(T, Vector3(0, 0, -d * 0.5), 1.6, 2.4)
	for s in [-1.0, 1.0]:
		_win(T, Vector3(s * 3.0, 1.8, -d * 0.5 - 0.04), 1.2, 1.0)
		_win(T, Vector3(s * 2.6, 4.8, -d * 0.5 - 0.22), 1.4, 1.1)
	# balkon (üst kat önü)
	T["w"].add("box", Vector3(0, 3.25, -d * 0.5 - 0.9), Vector3(w - 2.0, 0.2, 1.6), LOG_D)
	_det(T, Vector3(0, 4.2, -d * 0.5 - 1.65), Vector3(w - 2.0, 0.12, 0.12), LOG)
	for i in 12:
		_det(T, Vector3(-w * 0.5 + 1.3 + i * (w - 2.6) / 11.0, 3.75, -d * 0.5 - 1.65), Vector3(0.1, 0.9, 0.1), LOG)
	_det(T, Vector3(0, 4.3, -d * 0.5 - 1.65), Vector3(w - 2.0, 0.12, 0.3), SNOW)
	_chimney(T, Vector3(-w * 0.5 + 1.2, 0, 2.0), 9.6)
	_chimney(T, Vector3(w * 0.5 - 1.2, 0, 2.0), 9.6)
	var top := _snow_roof(T, 0.0, 0.0, 6.2, w, d)
	return [w + 2.2, d + 3.4, 6.2, maxf(top, 10.0)]


## 2) Taş ev: kalın taş duvar, küçük pencereler, derin kapı nişi, ağır karlı çatı
static func _t_tas_ev(T: Dictionary) -> Array:
	var w := 9.0
	var d := 7.0
	T["w"].add("box", Vector3(0, 1.8, 0), Vector3(w, 3.6, d), STONE)
	var rng: RandomNumberGenerator = T["rng"]
	for i in 14:   # çıkıntılı iri taşlar
		var f := -1.0 if i % 2 == 0 else 1.0
		_det(T, Vector3(rng.randf_range(-w * 0.45, w * 0.45), rng.randf_range(0.4, 3.2), f * (d * 0.5 + 0.04)), Vector3(rng.randf_range(0.6, 1.2), rng.randf_range(0.35, 0.6), 0.1), STONE_D if i % 3 == 0 else STONE.lightened(0.05))
	T["w"].add("box", Vector3(0, 1.4, -d * 0.5 - 0.5), Vector3(2.6, 2.8, 1.0), STONE_D)
	_door(T, Vector3(0, 0, -d * 0.5 - 1.0), 1.4, 2.2)
	for s in [-1.0, 1.0]:
		_win(T, Vector3(s * 2.8, 2.2, -d * 0.5 - 0.04), 0.9, 0.9)
	_chimney(T, Vector3(0, 0, d * 0.5 - 0.6), 6.4)
	var top := _snow_roof(T, 0.0, 0.0, 3.6, w, d, 1.0)
	return [w + 2.6, d + 3.0, 3.6, maxf(top, 6.8)]


## 3) Kazıklı ambar: dört kalın ayak üstünde kütük ambar (fare / kar için), ayak başlarında taş disk, merdiven
static func _t_ambar(T: Dictionary) -> Array:
	var w := 6.0
	var d := 5.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			T["w"].add("cyl", Vector3(sx * (w * 0.5 - 0.4), 0.9, sz * (d * 0.5 - 0.4)), Vector3(0.5, 1.8, 0.5), LOG_D, Vector3.ZERO, 8)
			T["d"].add("cyl", Vector3(sx * (w * 0.5 - 0.4), 1.85, sz * (d * 0.5 - 0.4)), Vector3(1.0, 0.12, 1.0), STONE, Vector3.ZERO, 10)
	_logs(T, 0.0, 0.0, 1.9, w, d, 2.6)
	_det(T, Vector3(0, 3.1, -d * 0.5 - 0.22), Vector3(1.2, 1.8, 0.08), LOG_D)
	for q in 6:
		_det(T, Vector3(0, 0.3 + q * 0.3, -d * 0.5 - 0.9 - (5 - q) * 0.0), Vector3(0.9, 0.08, 0.08), LOG)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(s * 0.48, 1.0, -d * 0.5 - 0.9), Vector3(0.1, 2.0, 0.1), LOG, Vector3(-12, 0, 0))
	var top := _snow_roof(T, 0.0, 0.0, 4.5, w, d, 0.7)
	return [w + 1.8, d + 2.4, 4.5, top]


## 4) Uzun ev (meclis evinin küçüğü): taş kaide, koyu kütük, önde direkli sundurma (karlı), iki kapı
static func _t_uzun(T: Dictionary) -> Array:
	var w := 15.0
	var d := 7.0
	T["w"].add("box", Vector3(0, 0.35, 0), Vector3(w + 0.6, 0.7, d + 0.6), STONE)
	_logs(T, 0.0, 0.0, 0.7, w, d, 3.2)
	for s in [-1.0, 1.0]:
		_door(T, Vector3(s * 3.5, 0.7, -d * 0.5 - 0.2))
	for x: float in [-6.0, 0.0, 6.0]:
		_win(T, Vector3(x, 2.4, -d * 0.5 - 0.22), 1.2, 1.0)
	# sundurma: direkler + tek eğim + kar
	for i in 5:
		_det(T, Vector3(-w * 0.5 + 1.0 + i * (w - 2.0) / 4.0, 1.6, -d * 0.5 - 2.2), Vector3(0.3, 3.2, 0.3), LOG)
	T["r"].add("box", Vector3(0, 3.6, -d * 0.5 - 1.2), Vector3(w, 0.2, 2.8), R, Vector3(-14, 0, 0))
	_det(T, Vector3(0, 3.85, -d * 0.5 - 1.2), Vector3(w - 0.3, 0.3, 2.5), SNOW, Vector3(-14, 0, 0))
	_chimney(T, Vector3(w * 0.5 - 2.0, 0, d * 0.5 - 0.6), 7.4)
	var top := _snow_roof(T, 0.0, 0.0, 3.9, w, d)
	return [w + 2.2, d + 5.4, 3.9, maxf(top, 7.8)]


## 5) Avcı kulübesi: küçük kütük ev, önde post germe çerçevesi (gerili deri), yere saplı mızrak, kızak
static func _t_avci(T: Dictionary) -> Array:
	var w := 6.0
	var d := 5.0
	_logs(T, 0.0, 0.6, 0.0, w, d, 2.6)
	_door(T, Vector3(-1.2, 0, 0.6 - d * 0.5 - 0.2), 1.1, 2.0)
	_win(T, Vector3(1.3, 1.6, 0.6 - d * 0.5 - 0.22), 0.9, 0.8)
	for s in [-1.0, 1.0]:   # germe çerçevesi
		_det(T, Vector3(s * 1.2, 1.1, -3.4), Vector3(0.12, 2.2, 0.12), LOG)
	_det(T, Vector3(0, 2.1, -3.4), Vector3(2.6, 0.12, 0.12), LOG)
	_det(T, Vector3(0, 0.6, -3.4), Vector3(2.6, 0.12, 0.12), LOG)
	_det(T, Vector3(0, 1.35, -3.4), Vector3(1.8, 1.3, 0.04), HIDE)
	_det(T, Vector3(2.4, 1.2, -2.8), Vector3(0.06, 2.4, 0.06), LOG_D, Vector3(0, 0, 8))
	T["d"].add("box", Vector3(-w * 0.5 - 0.8, 0.25, -0.6), Vector3(1.0, 0.12, 2.4), LOG)   # kızak
	for s in [-1.0, 1.0]:
		_det(T, Vector3(-w * 0.5 - 0.8 + s * 0.45, 0.1, -0.6), Vector3(0.08, 0.08, 2.6), LOG_D)
	var top := _snow_roof(T, 0.0, 0.6, 2.6, w, d, 0.7)
	return [w + 3.0, d + 4.6, 2.6, top]


## 6) Demirci: taş ocak + büyük taş baca, açık yan sundurma altında örs, kömür sandığı
static func _t_demirci(T: Dictionary) -> Array:
	var w := 9.0
	var d := 7.0
	T["w"].add("box", Vector3(-1.5, 1.7, 0), Vector3(6.0, 3.4, d), STONE)
	_door(T, Vector3(-2.5, 0, -d * 0.5), 1.4, 2.3)
	_win(T, Vector3(-0.2, 2.0, -d * 0.5 - 0.04), 1.0, 0.9)
	_chimney(T, Vector3(-3.5, 0, d * 0.5 - 0.8), 7.2)
	for i in 3:   # açık sundurma direkleri (sağ yanda)
		_det(T, Vector3(w * 0.5 - 0.3, 1.5, -d * 0.5 + 0.5 + i * (d - 1.0) / 2.0), Vector3(0.3, 3.0, 0.3), LOG)
	T["r"].add("box", Vector3(w * 0.5 - 1.5, 3.2, 0), Vector3(3.6, 0.2, d + 0.8), R, Vector3(0, 0, -10))
	_det(T, Vector3(w * 0.5 - 1.5, 3.42, 0), Vector3(3.3, 0.3, d + 0.5), SNOW, Vector3(0, 0, -10))
	_det(T, Vector3(w * 0.5 - 1.6, 0.45, -0.5), Vector3(0.5, 0.9, 0.5), LOG_D)   # örs kütüğü
	_det(T, Vector3(w * 0.5 - 1.6, 1.0, -0.5), Vector3(0.9, 0.25, 0.4), Color(0.2, 0.2, 0.22))   # örs
	_det(T, Vector3(w * 0.5 - 1.6, 0.4, 1.6), Vector3(1.2, 0.8, 0.8), LOG)
	_det(T, Vector3(w * 0.5 - 1.6, 0.82, 1.6), Vector3(1.0, 0.06, 0.6), Color(0.08, 0.08, 0.08))   # kömür
	T["d"].add("box", Vector3(-1.5, 2.2, d * 0.5 + 0.3), Vector3(1.6, 1.0, 0.6), Color(0.9, 0.42, 0.14))   # ocak ağzı kızıllığı (arka)
	var top := _snow_roof(T, -1.5, 0.0, 3.4, 6.0, d)
	return [w + 1.4, d + 2.2, 3.4, maxf(top, 7.6)]


## 7) Kulübe: tek oda kütük, kalın kar örtüsü, kapı önünde kürek
static func _t_kulube(T: Dictionary) -> Array:
	var w := 5.0
	var d := 4.5
	_logs(T, 0.0, 0.0, 0.0, w, d, 2.4)
	_door(T, Vector3(0, 0, -d * 0.5 - 0.2), 1.1, 2.0)
	_win(T, Vector3(0, 1.5, d * 0.5 + 0.22), 0.9, 0.8, 1.0)
	_det(T, Vector3(1.4, 0.8, -d * 0.5 - 0.5), Vector3(0.06, 1.6, 0.06), LOG, Vector3(0, 0, 12))
	_det(T, Vector3(1.55, 0.15, -d * 0.5 - 0.5), Vector3(0.4, 0.3, 0.06), Color(0.3, 0.3, 0.32))
	_chimney(T, Vector3(-w * 0.5 + 0.7, 0, d * 0.5 - 0.6), 4.6)
	var top := _snow_roof(T, 0.0, 0.0, 2.4, w, d, 0.7)
	return [w + 2.0, d + 2.4, 2.4, maxf(top, 5.0)]

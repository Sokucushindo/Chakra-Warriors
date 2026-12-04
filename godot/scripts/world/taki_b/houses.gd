extends RefCounted
## Takigakure evleri — elle 3B ev seti (2026-12-05 gece). Builder._house_body kancası: b.house(..., "taki", ...) buraya gelir.
## Kaynak refs/taki/Takigakure_Head_Residence.png: koyu ahşap tahta duvarlar, direkli veranda + çubuk korkuluk, pembe-kızıl
## kiremit çatı, geniş KIVRIK (dışa açılan) saçak, koyu turkuaz mahya / oluk şeritleri, çatıda küçük üçgen pencereler.
## Kaynaktaki sivri köşe külahları ALINMADI (kullanıcı: sivri çatı yasak) → orta eğimli kırma çatı + yayvan saçak.
## Şelale köyü: su değirmeni, balıkçı kulübesi (ağ kurutma), kazıklı ev. Altyapı: kiri_b/houses + konoha_b _hip.
const KI = preload("res://scripts/world/kiri_b/houses.gd")
const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.08, 0.07, 0.06)
const GLOW := Color(0.95, 0.76, 0.42)
const WOOD := Color(0.56, 0.4, 0.26)
const WOOD_D := Color(0.36, 0.25, 0.16)
const WOOD_L := Color(0.66, 0.5, 0.34)
const TEAL := Color(0.14, 0.32, 0.34)
const STONE := Color(0.52, 0.52, 0.5)
const NET := Color(0.3, 0.32, 0.28)
const W := Color(0.95, 0.95, 0.95)
const R := Color(1, 1, 1)

## Duvar: koyu ahşap / orta kahve / gri ahşap / kızıl kahve; çatı: pembe-kızıl (ref), gül, toprak kızılı, soluk bordo
const PAL_W := [
	[Color(0.62, 0.46, 0.32), Color(0.58, 0.43, 0.3), Color(0.66, 0.5, 0.35)],
	[Color(0.5, 0.38, 0.27), Color(0.46, 0.35, 0.25), Color(0.54, 0.41, 0.29)],
	[Color(0.56, 0.52, 0.46), Color(0.52, 0.48, 0.43), Color(0.6, 0.55, 0.49)],
	[Color(0.6, 0.42, 0.3), Color(0.56, 0.39, 0.28), Color(0.64, 0.45, 0.32)],
	[Color(0.68, 0.55, 0.4), Color(0.64, 0.52, 0.38), Color(0.72, 0.58, 0.43)],
]
const PAL_R := [
	[Color(0.74, 0.42, 0.42), Color(0.7, 0.4, 0.4)],
	[Color(0.66, 0.36, 0.38), Color(0.62, 0.34, 0.36)],
	[Color(0.7, 0.4, 0.32), Color(0.66, 0.38, 0.3)],
	[Color(0.56, 0.3, 0.32), Color(0.52, 0.28, 0.3)],
	[Color(0.76, 0.48, 0.46), Color(0.72, 0.45, 0.43)],
]
const TYPES := [
	["veranda_ev", ["res", "core"], 0], ["iki_kat_ev", ["core", "res"], 1], ["kazikli_ev", ["shore", "res"], 1], ["uzun_ev", ["res"], 0],
	["kulube", ["shore", "res"], 0], ["dukkan", ["core"], 0], ["su_degirmeni", ["shore"], 0], ["balikci", ["shore"], 0],
	["ambar", ["res", "shore"], 0], ["konak", ["core"], 2],
]

static var templates: Array = []
static var _mx := Mutex.new()


static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var rr := Vector2(x, n).length()
	var zone := "core" if rr < 170.0 else ("res" if rr < 360.0 else "shore")
	if String(b.key) != "taki":
		zone = "res"
	elif absi(hash(Vector2i(floori(x / 120.0), floori(n / 120.0)))) % 4 == 0:
		zone = "shore"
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
		return 4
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
			rng.seed = 9300 + i * 31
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
		print("TH tur %d %s w %.1f d %.1f h %.1f ucgen %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"]])
	kp.preview_meshes()


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_veranda(T)
		1: return _t_iki_kat(T)
		2: return _t_kazikli(T)
		3: return _t_uzun(T)
		4: return _t_kulube(T)
		5: return _t_dukkan(T)
		6: return _t_degirmen(T)
		7: return _t_balikci(T)
		8: return _t_ambar(T)
		9: return _t_konak(T)
	return _t_kulube(T)


# ------------------------------------------------------------------ ortak parçalar (ön -Z, zemin y 0)
static func _blk(T: Dictionary, p: Vector3, s: Vector3, col := W) -> void:
	T["w"].add("box", p, s, col)


static func _det(T: Dictionary, p: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	T["d"].add("box", p, s, col, rot)


## Kıvrık saçaklı kırma çatı (ref): altta yayvan geniş saçak katı (alçak eğim) + üstte orta eğimli gövde; turkuaz mahya,
## saçak boyunca turkuaz oluk şeridi, önde küçük üçgen pencere. Sivri değil: gövde eğimi ~35°, saçak ~12°.
static func _roof(T: Dictionary, cx: float, cz: float, y: float, w: float, d: float, dormer := true) -> float:
	var rf = T["r"]
	var st: int = rf.verts.size()
	var ew := w + 3.2
	var ed := d + 3.2
	KH._hip(rf, Vector3(cx, y - 0.2, cz), ew, ed, 0.55, R)         # yayvan saçak
	rf.parts.append([st, rf.verts.size()])
	var h: float = minf(w, d) * 0.36
	st = rf.verts.size()
	KH._hip(rf, Vector3(cx, y + 0.15, cz), w + 0.8, d + 0.8, h, R)   # gövde
	rf.parts.append([st, rf.verts.size()])
	_det(T, Vector3(cx, y - 0.3, cz), Vector3(ew, 0.16, ed), WOOD_D)   # saçak altı
	# turkuaz oluk şeridi saçak kenarında + mahya
	for s in [-1.0, 1.0]:
		_det(T, Vector3(cx, y - 0.18, cz + s * ed * 0.5), Vector3(ew, 0.16, 0.18), TEAL)
		_det(T, Vector3(cx + s * ew * 0.5, y - 0.18, cz), Vector3(0.18, 0.16, ed), TEAL)
	var rl: float = absf(w - d) + 0.9
	if w >= d:
		_det(T, Vector3(cx, y + 0.15 + h + 0.12, cz), Vector3(rl, 0.26, 0.34), TEAL)
	else:
		_det(T, Vector3(cx, y + 0.15 + h + 0.12, cz), Vector3(0.34, 0.26, rl), TEAL)
	if dormer:   # çatıda küçük üçgen pencere (ref): ön yüzde
		var ang := rad_to_deg(atan2(h, (d + 0.8) * 0.5))
		var dz := cz - (d + 0.8) * 0.25
		T["r"].add("prism", Vector3(cx, y + 0.15 + h * 0.5 + 0.2, dz - 0.15), Vector3(1.4, 1.0, 0.6), R.darkened(0.08))
		_det(T, Vector3(cx, y + 0.15 + h * 0.5 + 0.1, dz - 0.46), Vector3(0.6, 0.45, 0.04), DARK)
	return y + 0.15 + h + 0.3


## Tahta kaplama: yatay tahta çizgileri (ref koyu tahta duvar)
static func _planks(T: Dictionary, cx: float, y0: float, w: float, d: float, h: float) -> void:
	var y := y0 + 0.45
	while y < y0 + h - 0.2:
		for s in [-1.0, 1.0]:
			_det(T, Vector3(cx, y, s * (d * 0.5 + 0.02)), Vector3(w + 0.02, 0.05, 0.04), WOOD_D)
			_det(T, Vector3(cx + s * (w * 0.5 + 0.02), y, 0), Vector3(0.04, 0.05, d + 0.02), WOOD_D)
		y += 0.5
	for sx in [-1.0, 1.0]:   # köşe direkleri
		for sz in [-1.0, 1.0]:
			_det(T, Vector3(cx + sx * w * 0.5, y0 + h * 0.5, sz * d * 0.5), Vector3(0.3, h, 0.3), WOOD_D)


## Ön veranda: döşeme, direkler, çubuk korkuluk (ortası basamak), üstünü ana çatının saçağı örter
static func _veranda(T: Dictionary, cx: float, w: float, z0: float, dep: float, y := 0.5) -> void:
	T["w"].add("box", Vector3(cx, y * 0.5, z0 - dep * 0.5), Vector3(w, y, dep), WOOD)
	var n := maxi(2, roundi(w / 2.6))
	for i in n + 1:
		var x := cx - w * 0.5 + 0.15 + i * (w - 0.3) / n
		_det(T, Vector3(x, y + 1.45, z0 - dep + 0.15), Vector3(0.22, 2.9, 0.22), WOOD_L)
	for s in [-1.0, 1.0]:   # korkuluk: iki yarı (ortada basamak boşluğu)
		var hw := w * 0.5 - 1.0
		var xc: float = cx + s * (1.0 + hw * 0.5)
		_det(T, Vector3(xc, y + 0.85, z0 - dep + 0.15), Vector3(hw, 0.1, 0.1), WOOD_L)
		_det(T, Vector3(xc, y + 0.3, z0 - dep + 0.15), Vector3(hw, 0.08, 0.08), WOOD_L)
		var k := int(hw / 0.3)
		for i in k:
			_det(T, Vector3(xc - hw * 0.5 + (i + 0.5) * hw / k, y + 0.57, z0 - dep + 0.15), Vector3(0.05, 0.55, 0.05), WOOD_L)
	for q in 2:
		T["w"].add("box", Vector3(cx, y * (q + 1) / 3.0 * 0.5, z0 - dep - 0.25 - (1 - q) * 0.3), Vector3(1.8, y * (q + 1) / 3.0, 0.32), WOOD_D)


## Kafes pencere (ref: koyu dikey çubuklu)
static func _win(T: Dictionary, p: Vector3, w: float, h: float, f := -1.0) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	_det(T, p, Vector3(w, h, 0.05), GLOW if rng.randf() < 0.22 else DARK)
	var k := maxi(3, int(w / 0.22))
	for i in k:
		_det(T, Vector3(p.x - w * 0.5 + (i + 0.5) * w / k, p.y, p.z + f * 0.05), Vector3(0.05, h, 0.05), WOOD_L)
	_det(T, Vector3(p.x, p.y - h * 0.5 - 0.06, p.z + f * 0.06), Vector3(w + 0.2, 0.1, 0.12), WOOD_L)


static func _door(T: Dictionary, p: Vector3, w := 1.4, h := 2.2) -> void:
	_det(T, p + Vector3(0, h * 0.5, -0.04), Vector3(w, h, 0.08), WOOD_D)
	for i in 3:
		_det(T, p + Vector3(-w * 0.33 + i * w * 0.33, h * 0.5, -0.09), Vector3(0.05, h * 0.9, 0.04), WOOD_L)
	_det(T, p + Vector3(0, h + 0.1, -0.1), Vector3(w + 0.3, 0.18, 0.14), WOOD_L)


# ------------------------------------------------------------------ türler
## 0) Verandalı ev: tek kat ahşap + önde direkli veranda, kıvrık saçaklı çatı
static func _t_veranda(T: Dictionary) -> Array:
	var w := 9.0
	var d := 6.5
	var y0 := 0.5
	_blk(T, Vector3(0, y0 + 1.6, 0), Vector3(w, 3.2, d))
	_planks(T, 0.0, y0, w, d, 3.2)
	_veranda(T, 0.0, w + 0.4, -d * 0.5, 1.8, y0)
	_door(T, Vector3(0, y0, -d * 0.5))
	for s in [-1.0, 1.0]:
		_win(T, Vector3(s * 2.8, y0 + 1.7, -d * 0.5 - 0.03), 1.8, 1.0)
		_win(T, Vector3(s * 2.0, y0 + 1.7, d * 0.5 + 0.03), 1.6, 1.0, 1.0)
	var top := _roof(T, 0.0, -0.6, y0 + 3.2, w, d + 1.4)
	return [w + 3.4, d + 5.6, y0 + 3.2, top]


## 1) İki katlı ev (ref konutun gövdesi): alt kat veranda, üst kat geri çekik balkonlu, iki kat kıvrık çatı
static func _t_iki_kat(T: Dictionary) -> Array:
	var w := 10.0
	var d := 7.5
	var y0 := 0.6
	_blk(T, Vector3(0, y0 + 1.6, 0), Vector3(w, 3.2, d))
	_planks(T, 0.0, y0, w, d, 3.2)
	_veranda(T, 0.0, w + 0.4, -d * 0.5, 1.8, y0)
	_door(T, Vector3(0, y0, -d * 0.5))
	for s in [-1.0, 1.0]:
		_win(T, Vector3(s * 3.0, y0 + 1.7, -d * 0.5 - 0.03), 2.0, 1.0)
	_roof(T, 0.0, -0.6, y0 + 3.2, w, d + 1.4, false)
	var w2 := 7.0
	var d2 := 5.0
	var y1 := y0 + 3.2 + 1.0
	_blk(T, Vector3(0, y1 + 1.4, 0.6), Vector3(w2, 2.8, d2))
	_planks(T, 0.0, y1, w2, d2, 2.8)
	for s in [-1.0, 1.0]:
		_win(T, Vector3(s * 1.7, y1 + 1.5, 0.6 - d2 * 0.5 - 0.03), 1.8, 1.1)
	# üst balkon korkuluğu (alt çatının üstünde, önde)
	_det(T, Vector3(0, y1 + 0.75, 0.6 - d2 * 0.5 - 0.9), Vector3(w2, 0.1, 0.1), WOOD_L)
	for i in 14:
		_det(T, Vector3(-w2 * 0.5 + (i + 0.5) * w2 / 14.0, y1 + 0.45, 0.6 - d2 * 0.5 - 0.9), Vector3(0.05, 0.6, 0.05), WOOD_L)
	var top := _roof(T, 0.0, 0.6, y1 + 2.8, w2, d2)
	return [w + 3.4, d + 5.6, y1 + 2.8, top]


## 2) Kazıklı ev (göl / dere kıyısı): kazıklar üstünde döşeme, ahşap ev, çevre korkuluğu, yanda merdiven
static func _t_kazikli(T: Dictionary) -> Array:
	var w := 8.0
	var d := 6.5
	var y0 := 2.0
	for i in 4:
		for j in 3:
			T["w"].add("cyl", Vector3(-w * 0.5 - 0.6 + i * (w + 1.2) / 3.0, y0 * 0.5, -d * 0.5 - 0.6 + j * (d + 1.2) / 2.0), Vector3(0.36, y0, 0.36), WOOD_D, Vector3.ZERO, 6)
	T["w"].add("box", Vector3(0, y0 + 0.15, 0), Vector3(w + 1.6, 0.3, d + 1.6), WOOD)
	_blk(T, Vector3(0, y0 + 0.3 + 1.5, 0), Vector3(w, 3.0, d))
	_planks(T, 0.0, y0 + 0.3, w, d, 3.0)
	_door(T, Vector3(-1.8, y0 + 0.3, -d * 0.5))
	_win(T, Vector3(1.6, y0 + 1.9, -d * 0.5 - 0.03), 2.4, 1.0)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(0, y0 + 1.0, s * (d * 0.5 + 0.75)), Vector3(w + 1.5, 0.1, 0.1), WOOD_L)
		_det(T, Vector3(s * (w * 0.5 + 0.75), y0 + 1.0, 0), Vector3(0.1, 0.1, d + 1.5), WOOD_L)
	for q in 7:
		T["w"].add("box", Vector3(-w * 0.5 - 1.6, (q + 1) * 0.3 - 0.15, -d * 0.5 + 0.4 + (6 - q) * 0.42), Vector3(1.1, 0.3, 0.42), WOOD_D)
	var top := _roof(T, 0.0, 0.0, y0 + 3.3, w, d)
	return [w + 4.2, d + 3.4, y0 + 3.3, top]


## 3) Uzun ev: tek kat, boydan veranda, üç kapı
static func _t_uzun(T: Dictionary) -> Array:
	var w := 15.0
	var d := 6.0
	var y0 := 0.5
	_blk(T, Vector3(0, y0 + 1.5, 0), Vector3(w, 3.0, d))
	_planks(T, 0.0, y0, w, d, 3.0)
	_veranda(T, 0.0, w + 0.4, -d * 0.5, 1.6, y0)
	for i in 3:
		_door(T, Vector3(-5.0 + i * 5.0, y0, -d * 0.5), 1.3, 2.1)
		if i < 2:
			_win(T, Vector3(-2.5 + i * 5.0, y0 + 1.6, -d * 0.5 - 0.03), 1.6, 0.9)
	var top := _roof(T, 0.0, -0.5, y0 + 3.0, w, d + 1.2)
	return [w + 3.4, d + 5.2, y0 + 3.0, top]


## 4) Kulübe: küçük ahşap, kıvrık saçak, yanda su fıçısı
static func _t_kulube(T: Dictionary) -> Array:
	var w := 5.6
	var d := 4.6
	_blk(T, Vector3(0, 1.4, 0), Vector3(w, 2.8, d))
	_planks(T, 0.0, 0.0, w, d, 2.8)
	_door(T, Vector3(-1.0, 0, -d * 0.5), 1.1, 2.0)
	_win(T, Vector3(1.3, 1.6, -d * 0.5 - 0.03), 1.2, 0.8)
	T["d"].add("cyl", Vector3(w * 0.5 + 0.6, 0.5, -1.0), Vector3(0.9, 1.0, 0.9), WOOD, Vector3.ZERO, 8)
	T["d"].add("cyl", Vector3(w * 0.5 + 0.6, 1.02, -1.0), Vector3(0.82, 0.04, 0.82), Color(0.2, 0.32, 0.36), Vector3.ZERO, 8)
	var top := _roof(T, 0.0, 0.0, 2.8, w, d, false)
	return [w + 3.6, d + 3.4, 2.8, top]


## 5) Dükkân: açık ön cephe tezgâh, perde (noren), raflar, kıvrık saçak
static func _t_dukkan(T: Dictionary) -> Array:
	var w := 8.0
	var d := 6.0
	_blk(T, Vector3(0, 1.6, 0.6), Vector3(w, 3.2, d - 1.2))
	_planks(T, 0.0, 0.0, w, d - 1.2, 3.2)
	T["w"].add("box", Vector3(0, 0.5, -d * 0.5 + 0.8), Vector3(w - 0.4, 1.0, 0.8), WOOD)   # tezgâh
	_det(T, Vector3(0, 1.8, -d * 0.5 + 1.25), Vector3(w - 0.6, 1.8, 0.05), DARK)
	for q in 3:
		_det(T, Vector3(0, 1.2 + q * 0.6, -d * 0.5 + 1.3), Vector3(w - 0.8, 0.06, 0.3), WOOD_L)
	var c: Color = T["cloth"]
	for q in 4:
		_det(T, Vector3(-w * 0.375 + q * w * 0.25, 2.75, -d * 0.5 + 0.4), Vector3(w * 0.24, 0.8, 0.04), c)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(s * (w * 0.5 - 0.15), 1.6, -d * 0.5 + 0.3), Vector3(0.24, 3.2, 0.24), WOOD_L)
	var top := _roof(T, 0.0, 0.0, 3.2, w, d, false)
	return [w + 3.4, d + 3.4, 3.2, top]


## 6) Su değirmeni (şelale köyü): ahşap ev + yanda dikey büyük çark (kanatlı), çarka su oluğu
static func _t_degirmen(T: Dictionary) -> Array:
	var w := 7.0
	var d := 6.0
	_blk(T, Vector3(0, 0.3, 0), Vector3(w + 0.6, 0.6, d + 0.6), STONE)
	_blk(T, Vector3(0, 0.6 + 1.7, 0), Vector3(w, 3.4, d))
	_planks(T, 0.0, 0.6, w, d, 3.4)
	_door(T, Vector3(-1.4, 0.6, -d * 0.5))
	_win(T, Vector3(1.6, 2.3, -d * 0.5 - 0.03), 1.6, 1.0)
	# çark: yan duvarda (x+), dikey düzlemde (yz), mil x ekseninde
	var c := Vector3(w * 0.5 + 0.8, 2.8, 0)
	T["d"].add("torus", c, Vector3(5.6, 0.5, 5.6), WOOD_D, Vector3(0, 0, 90), 20)
	T["d"].add("torus", c + Vector3(0.6, 0, 0), Vector3(5.6, 0.5, 5.6), WOOD_D, Vector3(0, 0, 90), 20)
	for k in 12:   # kanatlar
		var a := TAU * k / 12.0
		T["d"].add("box", c + Vector3(0.3, sin(a) * 2.6, cos(a) * 2.6), Vector3(0.7, 0.08, 0.9), WOOD, Vector3(-rad_to_deg(a), 0, 0))
	for k in 6:   # parmaklar
		var a := TAU * k / 6.0
		T["d"].add("box", c + Vector3(0.3, sin(a) * 1.35, cos(a) * 1.35), Vector3(0.12, 2.7, 0.12), WOOD_D, Vector3(-rad_to_deg(a) + 90.0, 0, 0))
	T["d"].add("cyl", c + Vector3(-0.3, 0, 0), Vector3(0.4, 1.6, 0.4), WOOD_D, Vector3(0, 0, 90), 8)
	# su oluğu: çarkın tepesine eğik ahşap kanal
	_det(T, c + Vector3(0.3, 3.3, -2.4), Vector3(0.8, 0.3, 4.6), WOOD, Vector3(-8, 0, 0))
	_det(T, c + Vector3(0.3, 3.36, -2.4), Vector3(0.6, 0.1, 4.6), Color(0.45, 0.65, 0.75), Vector3(-8, 0, 0))
	var top := _roof(T, 0.0, 0.0, 4.0, w, d, false)
	return [w + 4.6, d + 3.4, 4.0, top]


## 7) Balıkçı kulübesi: alçak ahşap, önde ağ kurutma çıtaları (asılı ağlar), ters kayık, sepetler
static func _t_balikci(T: Dictionary) -> Array:
	var w := 6.0
	var d := 5.0
	_blk(T, Vector3(0, 1.3, 0.8), Vector3(w, 2.6, d))
	_planks(T, 0.0, 0.0, w, d, 2.6)
	_door(T, Vector3(-1.2, 0, 0.8 - d * 0.5), 1.1, 2.0)
	for s in [-1.0, 1.0]:   # ağ kurutma çerçevesi
		_det(T, Vector3(s * 2.6, 1.2, -3.2), Vector3(0.14, 2.4, 0.14), WOOD_L)
	_det(T, Vector3(0, 2.35, -3.2), Vector3(5.6, 0.1, 0.1), WOOD_L)
	for i in 5:
		_det(T, Vector3(-2.0 + i * 1.0, 1.55, -3.2), Vector3(0.9, 1.5, 0.04), NET)
	# ters çevrilmiş kayık
	T["d"].add("sphere", Vector3(w * 0.5 + 1.2, 0.35, -1.2), Vector3(1.4, 0.7, 4.2), WOOD_D, Vector3.ZERO, 8)
	for q in 2:
		T["d"].add("cyl", Vector3(-w * 0.5 - 0.6, 0.3, -1.6 + q * 0.9), Vector3(0.7, 0.6, 0.7), Color(0.62, 0.52, 0.34), Vector3.ZERO, 8)
	var top := _roof(T, 0.0, 0.8, 2.6, w, d, false)
	return [w + 4.0, d + 5.0, 2.6, top]


## 8) Ambar: yüksek taş kaide üstünde ahşap depo (nemden korur), önde rampa
static func _t_ambar(T: Dictionary) -> Array:
	var w := 9.0
	var d := 7.0
	_blk(T, Vector3(0, 0.6, 0), Vector3(w, 1.2, d), STONE)
	_blk(T, Vector3(0, 1.2 + 1.8, 0), Vector3(w, 3.6, d))
	_planks(T, 0.0, 1.2, w, d, 3.6)
	_det(T, Vector3(0, 2.6, -d * 0.5 - 0.05), Vector3(2.6, 2.6, 0.08), WOOD_D)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(s * 0.65, 2.6, -d * 0.5 - 0.1), Vector3(0.12, 2.8, 0.05), WOOD_L, Vector3(0, 0, 25.0 * s))
	T["w"].add("box", Vector3(0, 0.6, -d * 0.5 - 1.4), Vector3(2.4, 0.2, 3.0), WOOD, Vector3(-22, 0, 0))
	var top := _roof(T, 0.0, 0.0, 4.8, w, d, false)
	return [w + 3.4, d + 4.6, 4.8, top]


## 9) Konak (ref konut, küçük ölçek): iki katlı, iki yanda balkonlu çıkıntı kanatlar (kendi kıvrık çatıları), ön veranda, alınlıkta 滝 levhası
static func _t_konak(T: Dictionary) -> Array:
	var w := 11.0
	var d := 8.0
	var y0 := 0.7
	_blk(T, Vector3(0, y0 + 1.7, 0), Vector3(w, 3.4, d))
	_planks(T, 0.0, y0, w, d, 3.4)
	_veranda(T, 0.0, w + 0.4, -d * 0.5, 2.0, y0)
	_door(T, Vector3(0, y0, -d * 0.5), 1.8, 2.4)
	for s in [-1.0, 1.0]:
		_win(T, Vector3(s * 3.2, y0 + 1.8, -d * 0.5 - 0.03), 2.4, 1.1)
	var y1 := y0 + 3.4
	_blk(T, Vector3(0, y1 + 1.5, 0.5), Vector3(w - 3.0, 3.0, d - 2.0))
	_planks(T, 0.0, y1, w - 3.0, d - 2.0, 3.0)
	for s in [-1.0, 1.0]:   # yan kanatlar: üst katta öne çıkan balkonlu odalar
		var cx: float = s * (w * 0.5 - 1.4)
		_blk(T, Vector3(cx, y1 + 1.5, -0.6), Vector3(2.8, 3.0, d - 1.0))
		_win(T, Vector3(cx, y1 + 1.6, -0.6 - (d - 1.0) * 0.5 - 0.03), 2.0, 1.2)
		_det(T, Vector3(cx, y1 + 0.6, -0.6 - (d - 1.0) * 0.5 - 0.6), Vector3(2.8, 0.1, 0.1), WOOD_L)
		_roof(T, cx, -0.6, y1 + 3.0, 2.8, d - 1.0, false)
	var top := _roof(T, 0.0, 0.5, y1 + 3.0, w - 3.0, d - 2.0, false)
	# 滝 levhası: altın çerçeveli beyaz levha (ref), ana çatının ön yüzünde
	var lz := 0.5 - (d - 2.0 + 0.8) * 0.5 + 0.8
	_det(T, Vector3(0, y1 + 3.0 + 0.9, lz - 0.1), Vector3(2.2, 1.1, 0.12), Color(0.8, 0.62, 0.2), Vector3(-30, 0, 0))
	_det(T, Vector3(0, y1 + 3.0 + 0.9, lz - 0.18), Vector3(1.8, 0.8, 0.06), Color(0.94, 0.92, 0.88), Vector3(-30, 0, 0))
	_det(T, Vector3(0, y1 + 3.0 + 0.9, lz - 0.22), Vector3(0.6, 0.5, 0.03), Color(0.1, 0.1, 0.1), Vector3(-30, 0, 0))
	return [w + 3.4, d + 6.0, y1 + 3.0, top]

# ------------------------------------------------------------------ LİDER KONAĞI (ref refs/taki/Takigakure_Head_Residence.png)
## Tek yapı, kendi şablonu: alt kat ahşap + önde direkli veranda (ortada basamak), üst kat büyük kıvrık saçaklı kırma çatının
## içinde (iki üçgen çatı penceresi), çatının ön yüzünden saçağa inen iki turkuaz oluk, saçak üstünde dik duran altın çerçeveli
## 滝 levhası (kanji köy kodunda b.kanji ile), ön köşelerde çatıyı delip yükselen iki balkonlu kule. Ref'teki sivri külahlar
## kullanıcı isteğiyle ALÇAK kırma çatı.
static var head_tpl: Array = []


static func head(b, x: float, n: float, y: float) -> void:
	_mx.lock()
	if head_tpl.is_empty():
		HouseKit.ensure()
		var rng := RandomNumberGenerator.new()
		rng.seed = 7171
		var T: Dictionary = KI._new_t(rng)
		head_tpl = [KI._conv(T, _t_head(T))]
	_mx.unlock()
	var kp = KI.SPlacer.new(b.root, b.key)
	kp.view = b.view_dist
	kp.pack_chance = 0.0
	kp.tpl = head_tpl
	if b.placer != null:
		kp.inner = b.placer
	b.placer = kp
	kp.sadd(b.w(Vector3(x, y, n)), 0.0, Color(0.6, 0.44, 0.3), Color(0.82, 0.46, 0.46), 0, int(head_tpl[0]["dti"]))


static func _t_head(T: Dictionary) -> Array:
	var w := 22.0
	var d := 14.0
	var y0 := 0.6
	var gh := 4.2
	_blk(T, Vector3(0, y0 + gh * 0.5, 0), Vector3(w, gh, d))
	_planks(T, 0.0, y0, w, d, gh)
	_veranda(T, 0.0, w + 1.0, -d * 0.5, 2.2, y0)
	_door(T, Vector3(0, y0, -d * 0.5), 2.4, 2.8)
	for x: float in [-7.0, -3.6, 3.6, 7.0]:
		_win(T, Vector3(x, y0 + 2.1, -d * 0.5 - 0.03), 2.4, 1.3)
	for x: float in [-6.0, 0.0, 6.0]:
		_win(T, Vector3(x, y0 + 2.1, d * 0.5 + 0.03), 2.4, 1.3, 1.0)
	var ry := y0 + gh
	var top := _roof(T, 0.0, 0.0, ry, w, d, false)
	var h: float = minf(w, d) * 0.36
	var hd := (d + 0.8) * 0.5
	var ang := atan2(h, hd)
	# çatı pencereleri (üçgen, iki yanda)
	for s in [-1.0, 1.0]:
		var dz := -hd * 0.45
		var dy := ry + 0.15 + h * (1.0 - 0.45)
		T["r"].add("prism", Vector3(s * 4.2, dy + 0.5, dz - 0.2), Vector3(1.8, 1.3, 0.9), R.darkened(0.06))
		_det(T, Vector3(s * 4.2, dy + 0.35, dz - 0.66), Vector3(0.8, 0.6, 0.04), DARK)
	# turkuaz oluklar: mahyadan levhaya doğru ön yüzde iki şerit (eğim boyunca)
	var L := (hd * 0.72) / cos(ang)
	for s in [-1.0, 1.0]:
		var zc := -hd * 0.36 - 0.0
		var yc := ry + 0.15 + h * (1.0 - 0.36) + 0.14
		_det(T, Vector3(s * 1.3, yc, zc), Vector3(0.26, 0.2, L), TEAL, Vector3(-rad_to_deg(ang), 0, 0))
	# 滝 levhası: saçak üstünde dik, altın çerçeve + beyaz zemin (kanji köy kodunda)
	var sz := -hd + 1.6
	var sy := ry + 0.15 + h * (1.6 / hd) + 0.75
	_det(T, Vector3(0, sy, sz), Vector3(3.6, 2.0, 0.3), Color(0.82, 0.64, 0.2))
	_det(T, Vector3(0, sy, sz - 0.17), Vector3(3.0, 1.5, 0.06), Color(0.95, 0.94, 0.9))
	# ön köşe kuleleri: alt kattan çatıyı delip yükselen, üst katı açık balkonlu (korkuluk + direk), alçak kıvrık çatılı
	for s in [-1.0, 1.0]:
		var cx: float = s * (w * 0.5 - 2.4)
		var cz := -d * 0.5 + 2.6
		var tw := 5.0
		var th := 5.6
		_blk(T, Vector3(cx, ry + th * 0.5 - 0.6, cz + 0.6), Vector3(tw, th + 1.2, tw - 1.2))
		_planks(T, cx, ry - 1.2, tw, tw, th + 1.2)
		var fz := cz - tw * 0.5
		T["w"].add("box", Vector3(cx, ry + 1.0, fz + 0.4), Vector3(tw, 0.25, 1.2), WOOD)   # balkon döşemesi
		_det(T, Vector3(cx, ry + 2.0, fz - 0.15), Vector3(tw, 0.12, 0.12), WOOD_L)
		for i in 12:
			_det(T, Vector3(cx - tw * 0.5 + 0.2 + i * (tw - 0.4) / 11.0, ry + 1.55, fz - 0.15), Vector3(0.07, 0.85, 0.07), WOOD_L)
		for q in [-1.0, 1.0]:
			_det(T, Vector3(cx + q * (tw * 0.5 - 0.15), ry + 1.0 + th * 0.5, fz - 0.15), Vector3(0.25, th - 0.4, 0.25), WOOD_L)
		_win(T, Vector3(cx, ry + 3.2, fz + 1.0 - 0.03), tw - 1.4, 2.0)
		_roof(T, cx, cz, ry + th, tw, tw, false)
	return [w + 4.4, d + 5.6, ry, maxf(top, ry + 5.6 + 2.6)]


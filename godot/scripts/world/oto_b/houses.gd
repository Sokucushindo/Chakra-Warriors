extends RefCounted
## Otogakure evleri — elle 3B ev seti (2026-12-05 gece). Builder._house_body kancası: b.house(..., "oto", ...) buraya gelir.
## Kaynak refs/oto (oto_sheet.jpg): turuncu-kahve ahşap çerçeveli, beyaz sıva dolgulu, kafes pencereli tapınak evleri; koyu
## kiremit kırma çatılar; yeşil bakır kubbeli yuvarlak kule; eğimli kiremit kanatlı taş sığınak girişi; yosunlu kaya; yılan oymaları.
## Şablon altyapısı Kiri ev setinin ortak yardımcıları (kiri_b/houses.gd: _new_t, _conv, SPlacer; konoha_b _hip).
const KI = preload("res://scripts/world/kiri_b/houses.gd")
const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.06, 0.05, 0.06)
const GLOW := Color(0.95, 0.72, 0.4)
const WOOD := Color(0.55, 0.32, 0.16)        # ref: turuncu-kahve direkler
const WOOD_D := Color(0.36, 0.21, 0.12)
const LATT := Color(0.62, 0.38, 0.2)
const STONE := Color(0.5, 0.49, 0.46)
const STONE_D := Color(0.38, 0.37, 0.35)
const MOSS := Color(0.3, 0.38, 0.2)
const COPPER := Color(0.36, 0.58, 0.5)
const PAPER := Color(0.92, 0.88, 0.78)
const W := Color(0.95, 0.95, 0.95)           # duvar (örnek rengiyle çarpılır)
const R := Color(1, 1, 1)                    # çatı (örnek çatı rengiyle)

## Mahalle paletleri: duvar (kirli beyaz sıva / gri taş / soluk okra / kül), çatı (koyu arduvaz / koyu kahve / mor-gri)
const PAL_W := [
	[Color(0.88, 0.85, 0.78), Color(0.84, 0.8, 0.72), Color(0.9, 0.87, 0.8)],
	[Color(0.6, 0.59, 0.56), Color(0.55, 0.54, 0.52), Color(0.64, 0.62, 0.58)],
	[Color(0.78, 0.7, 0.56), Color(0.74, 0.66, 0.52), Color(0.8, 0.73, 0.6)],
	[Color(0.7, 0.68, 0.66), Color(0.66, 0.64, 0.63), Color(0.74, 0.72, 0.68)],
	[Color(0.62, 0.52, 0.42), Color(0.58, 0.48, 0.4), Color(0.66, 0.56, 0.46)],
]
const PAL_R := [
	[Color(0.2, 0.21, 0.25), Color(0.24, 0.25, 0.29)],
	[Color(0.28, 0.2, 0.16), Color(0.32, 0.23, 0.18)],
	[Color(0.26, 0.22, 0.3), Color(0.3, 0.26, 0.33)],
	[Color(0.22, 0.24, 0.24), Color(0.18, 0.2, 0.21)],
	[Color(0.3, 0.27, 0.25), Color(0.26, 0.24, 0.22)],
]
## [ad, bölgeler, boy sınıfı 0 alçak / 1 orta / 2 yüksek]
const TYPES := [
	["ahsap_ev", ["res", "core"], 0], ["iki_kat_tapinak", ["core"], 2], ["siginak", ["work", "slum"], 0], ["kaya_bunker", ["slum", "work"], 0],
	["kubbe_kule", ["core", "res"], 2], ["gozcu_kulesi", ["slum", "work"], 1], ["lab", ["work"], 1], ["uzun_ev", ["res"], 0],
	["kandil_tapinak", ["core", "res"], 0], ["kulube", ["slum"], 0], ["yamac_ev", ["res", "slum"], 1],
]

static var templates: Array = []
static var _mx := Mutex.new()


static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var rr := Vector2(x, n).length()
	var zone := "core" if rr < 200.0 else ("res" if rr < 440.0 else "slum")
	if String(b.key) != "oto":
		zone = "res"
	elif absi(hash(Vector2i(floori(x / 150.0), floori(n / 150.0)))) % 5 == 0:
		zone = "work"   # sığınak / laboratuvar cepleri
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
		return 9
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
			rng.seed = 8100 + i * 37
			var T: Dictionary = KI._new_t(rng)
			out.append(KI._conv(T, _call(i, T)))
		templates = out
	_mx.unlock()


## Önizleme: bütün türler sıra sıra
static func build(b, x: float, n: float, dn: float) -> void:
	templates.clear()
	ensure()
	var kp = KI.SPlacer.new(b.root, b.key)
	kp.tpl = templates
	for k in templates.size():
		var s := k % 5
		kp.sadd(b.w(Vector3(x + (k % 6 - 2.5) * 22.0, 0, n + (k / 6) * 26.0 * -dn)), 0.0 if dn < 0.0 else 180.0, PAL_W[s][0], PAL_R[s][0], k, int(templates[k]["dti"]))
		print("OH tur %d %s w %.1f d %.1f h %.1f ucgen %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"]])
	kp.preview_meshes()


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_ahsap_ev(T)
		1: return _t_iki_kat(T)
		2: return _t_siginak(T)
		3: return _t_bunker(T)
		4: return _t_kubbe_kule(T)
		5: return _t_gozcu(T)
		6: return _t_lab(T)
		7: return _t_uzun_ev(T)
		8: return _t_kandil(T)
		9: return _t_kulube(T)
		10: return _t_yamac(T)
	return _t_kulube(T)


# ------------------------------------------------------------------ ortak parçalar (şablon uzayı: ön -Z, zemin y 0)
static func _blk(T: Dictionary, p: Vector3, s: Vector3, col := W, rot := Vector3.ZERO) -> void:
	T["w"].add("box", p, s, col, rot)


static func _det(T: Dictionary, p: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	T["d"].add("box", p, s, col, rot)


## Kırma kiremit çatı (ref: koyu kiremit, geniş saçak) + uçları kalkık köşe mahyaları + mahya kirişi; tavanı katı
static func _roof(T: Dictionary, y: float, w: float, d: float, h: float, over := 1.0) -> float:
	var rf = T["r"]
	var st: int = rf.verts.size()
	KH._hip(rf, Vector3(0, y, 0), w + over * 2.0, d + over * 2.0, h, R)
	rf.parts.append([st, rf.verts.size()])
	# saçak kalınlığı (ince koyu bant)
	_det(T, Vector3(0, y - 0.1, 0), Vector3(w + over * 2.0, 0.2, d + over * 2.0), WOOD_D)
	# kalkık köşeler: her köşeye yukarı bakan küçük kiremit ucu
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cp := Vector3(sx * (w * 0.5 + over), y + 0.15, sz * (d * 0.5 + over))
			T["r"].add("box", cp, Vector3(0.9, 0.18, 0.9), R.darkened(0.15), Vector3(-sz * 18.0, 45.0 * sx * sz, sx * 18.0))
	# mahya kirişi
	var rl: float = absf(w - d) + 0.6
	if w >= d:
		_det(T, Vector3(0, y + h + 0.12, 0), Vector3(rl, 0.3, 0.4), R.darkened(0.35))
	else:
		_det(T, Vector3(0, y + h + 0.12, 0), Vector3(0.4, 0.3, rl), R.darkened(0.35))
	for s in [-1.0, 1.0]:   # mahya uç süsü (oni-gawara benzeri küçük blok)
		if w >= d:
			_det(T, Vector3(s * rl * 0.5, y + h + 0.3, 0), Vector3(0.4, 0.6, 0.5), R.darkened(0.4))
		else:
			_det(T, Vector3(0, y + h + 0.3, s * rl * 0.5), Vector3(0.5, 0.6, 0.4), R.darkened(0.4))
	return y + h + 0.6


## Ahşap çerçeve: köşe + ara direkler ve kat kirişleri (sıva duvarın üstünde, ref turuncu-kahve iskelet)
static func _frame(T: Dictionary, y0: float, w: float, d: float, h: float, step := 2.2) -> void:
	var nx := maxi(1, roundi(w / step))
	var nz := maxi(1, roundi(d / step))
	for i in nx + 1:
		var x := -w * 0.5 + w * i / nx
		for s in [-1.0, 1.0]:
			_det(T, Vector3(x, y0 + h * 0.5, s * (d * 0.5 + 0.06)), Vector3(0.3, h, 0.16), WOOD)
	for i in nz + 1:
		var z := -d * 0.5 + d * i / nz
		for s in [-1.0, 1.0]:
			_det(T, Vector3(s * (w * 0.5 + 0.06), y0 + h * 0.5, z), Vector3(0.16, h, 0.3), WOOD)
	for yy: float in [y0 + 0.15, y0 + h - 0.2]:
		for s in [-1.0, 1.0]:
			_det(T, Vector3(0, yy, s * (d * 0.5 + 0.08)), Vector3(w + 0.3, 0.26, 0.18), WOOD_D)
			_det(T, Vector3(s * (w * 0.5 + 0.08), yy, 0), Vector3(0.18, 0.26, d + 0.3), WOOD_D)


## Kafes pencere (ref: kırmızımsı ahşap ızgara, arkası kâğıt/ışık): yüz z'si ve yönü (-1 ön, 1 arka)
static func _lattice(T: Dictionary, p: Vector3, w: float, h: float, face := -1.0) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	_det(T, p, Vector3(w, h, 0.06), GLOW if rng.randf() < 0.3 else PAPER)
	var z := p.z + face * 0.06
	var cols := maxi(2, roundi(w / 0.55))
	for i in cols + 1:
		_det(T, Vector3(p.x - w * 0.5 + w * i / cols, p.y, z), Vector3(0.06, h, 0.06), LATT)
	var rows := maxi(2, roundi(h / 0.6))
	for i in rows + 1:
		_det(T, Vector3(p.x, p.y - h * 0.5 + h * i / rows, z), Vector3(w, 0.06, 0.06), LATT)
	_det(T, Vector3(p.x, p.y, z + face * 0.03), Vector3(w + 0.3, h + 0.3, 0.05), WOOD_D)


## Yan yüz kafes pencere (x sabit)
static func _lattice_x(T: Dictionary, p: Vector3, w: float, h: float, face := 1.0) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	_det(T, p, Vector3(0.06, h, w), GLOW if rng.randf() < 0.3 else PAPER)
	var x := p.x + face * 0.06
	var cols := maxi(2, roundi(w / 0.55))
	for i in cols + 1:
		_det(T, Vector3(x, p.y, p.z - w * 0.5 + w * i / cols), Vector3(0.06, h, 0.06), LATT)
	for i in 4:
		_det(T, Vector3(x, p.y - h * 0.5 + h * i / 3.0, p.z), Vector3(0.06, 0.06, w), LATT)


## Ahşap sürgü kapı + noren perdesi
static func _door(T: Dictionary, p: Vector3, w := 1.5, h := 2.3, noren := true) -> void:
	_det(T, p + Vector3(0, h * 0.5, -0.04), Vector3(w, h, 0.08), DARK)
	_det(T, p + Vector3(0, h * 0.5, -0.09), Vector3(w * 0.48, h * 0.96, 0.05), WOOD_D)
	_det(T, p + Vector3(0, h + 0.15, -0.12), Vector3(w + 0.4, 0.3, 0.2), WOOD)
	for s in [-1.0, 1.0]:
		_det(T, p + Vector3(s * (w * 0.5 + 0.12), h * 0.5, -0.12), Vector3(0.22, h + 0.3, 0.2), WOOD)
	if noren:
		var c: Color = T["cloth"]
		for q in 3:
			_det(T, p + Vector3((q - 1) * w / 3.0, h - 0.45, -0.25), Vector3(w / 3.0 - 0.05, 0.85, 0.03), c)


## Taş kaide (yosunlu)
static func _plinth(T: Dictionary, w: float, d: float, h := 0.7) -> void:
	T["w"].add("box", Vector3(0, h * 0.5, 0), Vector3(w + 0.6, h, d + 0.6), STONE)
	var rng: RandomNumberGenerator = T["rng"]
	for k in 4:
		var sx := -1.0 if k % 2 == 0 else 1.0
		var sz := -1.0 if k < 2 else 1.0
		if rng.randf() < 0.6:
			T["d"].add("sphere", Vector3(sx * (w * 0.5 + 0.2), 0.15, sz * (d * 0.5 + 0.2)), Vector3(1.4, 0.5, 1.2), MOSS, Vector3.ZERO, 6)


## Basamak (öne)
static func _steps(T: Dictionary, z: float, w: float, h: float) -> void:
	var n := maxi(1, roundi(h / 0.3))
	for i in n:
		var hh := h * (i + 1) / n
		T["w"].add("box", Vector3(0, hh * 0.5, z - (n - i) * 0.4 + 0.2), Vector3(w, hh, 0.4), STONE_D)


## Taş fener (tōrō)
static func _toro(T: Dictionary, p: Vector3) -> void:
	_det(T, p + Vector3(0, 0.15, 0), Vector3(0.7, 0.3, 0.7), STONE_D)
	T["d"].add("cyl", p + Vector3(0, 0.75, 0), Vector3(0.24, 0.9, 0.24), STONE, Vector3.ZERO, 6)
	_det(T, p + Vector3(0, 1.4, 0), Vector3(0.6, 0.45, 0.6), GLOW)
	T["d"].add("cone", p + Vector3(0, 1.85, 0), Vector3(0.9, 0.45, 0.9), STONE_D, Vector3.ZERO, 4)


## Yılan oyması arma (ref Oto sığınağı alınlığı: S kıvrımlı yılan): yüz düzleminde bir dizi küçük disk
static func _snake_mark(T: Dictionary, c: Vector3, s := 1.0, face := -1.0) -> void:
	for i in 9:
		var t := i / 8.0
		var p := c + Vector3(sin(t * TAU * 1.1) * 0.35 * s, (t - 0.5) * 1.2 * s, face * 0.05)
		T["d"].add("cyl", p, Vector3(0.22 * s * (1.2 - t * 0.5), 0.06, 0.22 * s * (1.2 - t * 0.5)), STONE_D.darkened(0.3), Vector3(90, 0, 0), 6)
	T["d"].add("sphere", c + Vector3(sin(TAU * 1.1) * 0.35 * s, 0.68 * s, face * 0.06), Vector3(0.36 * s, 0.26 * s, 0.12), STONE_D.darkened(0.3), Vector3.ZERO, 6)


# ------------------------------------------------------------------ türler
## 0) Ahşap ev (ref uçurum tapınağı alt katı): taş kaide, ahşap çerçeveli sıva duvar, ön kafes pencereler, kırma kiremit çatı
static func _t_ahsap_ev(T: Dictionary) -> Array:
	var w := 9.0
	var d := 7.0
	_plinth(T, w, d)
	_blk(T, Vector3(0, 0.7 + 2.0, 0), Vector3(w, 4.0, d))
	_frame(T, 0.7, w, d, 4.0)
	_door(T, Vector3(-1.6, 0.7, -d * 0.5 - 0.1))
	_steps(T, -d * 0.5 - 0.3, 2.2, 0.7)
	_lattice(T, Vector3(2.4, 3.0, -d * 0.5 - 0.1), 2.6, 1.3)
	_lattice(T, Vector3(0, 3.0, d * 0.5 + 0.1), 3.4, 1.3, 1.0)
	_lattice_x(T, Vector3(w * 0.5 + 0.1, 3.0, 0), 2.6, 1.2)
	var top := _roof(T, 4.7, w, d, 2.6, 1.2)
	return [w + 2.6, d + 2.8, 4.7, top]


## 1) İki katlı tapınak evi (ref Otogakure.png): alt kat geniş, üstte çevre balkonu + sürekli kafes pencere kuşağı, iki kiremit çatı
static func _t_iki_kat(T: Dictionary) -> Array:
	var w := 11.0
	var d := 9.0
	_plinth(T, w, d, 1.0)
	_blk(T, Vector3(0, 1.0 + 2.1, 0), Vector3(w, 4.2, d))
	_frame(T, 1.0, w, d, 4.2)
	_door(T, Vector3(0, 1.0, -d * 0.5 - 0.1), 2.2, 2.6)
	_steps(T, -d * 0.5 - 0.3, 3.0, 1.0)
	for s in [-1.0, 1.0]:
		_lattice(T, Vector3(s * 3.4, 3.4, -d * 0.5 - 0.1), 2.4, 1.4)
	# alt kat saçağı (pent çatı) + balkon
	_roof(T, 5.2, w, d, 0.9, 1.1)
	var w2 := 8.4
	var d2 := 6.6
	_blk(T, Vector3(0, 6.1 + 1.8, 0), Vector3(w2, 3.6, d2))
	_frame(T, 6.1, w2, d2, 3.6, 2.1)
	for s in [-1.0, 1.0]:   # sürekli kafes kuşağı ön + arka
		_lattice(T, Vector3(0, 8.1, s * (d2 * 0.5 + 0.1)), w2 - 1.0, 1.4, s)
		_lattice_x(T, Vector3(s * (w2 * 0.5 + 0.1), 8.1, 0), d2 - 1.2, 1.4, s)
	# balkon korkuluğu (alt saçağın üstünde)
	for s in [-1.0, 1.0]:
		_det(T, Vector3(0, 6.75, s * (d2 * 0.5 + 0.9)), Vector3(w2 + 1.8, 0.12, 0.12), WOOD)
		_det(T, Vector3(s * (w2 * 0.5 + 0.9), 6.75, 0), Vector3(0.12, 0.12, d2 + 1.8), WOOD)
	var top := _roof(T, 9.7, w2, d2, 2.8, 1.5)
	return [w + 2.4, d + 3.4, 9.7, top]


## 2) Sığınak girişi (ref Otogakure_Hideout): gri taş orta gövde, alınlıkta yılan, iki yanda yere inen eğimli kiremit kanatlar
static func _t_siginak(T: Dictionary) -> Array:
	var cw := 5.6
	var d := 6.0
	T["w"].add("box", Vector3(0, 0.25, 0), Vector3(18.0, 0.5, d + 1.2), STONE_D)
	T["w"].add("box", Vector3(0, 3.8, 0), Vector3(cw, 7.6, d), STONE)
	var st: int = T["r"].verts.size()
	KH._hip(T["r"], Vector3(0, 7.6, 0), cw + 1.2, d + 0.8, 2.6, R)
	T["r"].parts.append([st, T["r"].verts.size()])
	var ang := rad_to_deg(atan2(5.2, 6.6))
	for sx in [-1.0, 1.0]:
		T["r"].add("box", Vector3(sx * 6.0, 3.0, 0), Vector3(8.4, 0.4, d + 0.6), R, Vector3(0, 0, -sx * ang))
		T["w"].add("box", Vector3(sx * 4.6, 1.3, 0), Vector3(3.6, 2.6, d - 0.4), STONE.darkened(0.06))
		T["w"].add("box", Vector3(sx * 7.6, 0.6, 0), Vector3(2.6, 1.2, d - 0.6), STONE.darkened(0.1))
		_snake_mark(T, Vector3(sx * 1.6, 5.9, -d * 0.5 - 0.02), 0.7)
	_det(T, Vector3(0, 1.9, -d * 0.5 - 0.03), Vector3(2.2, 3.8, 0.06), DARK)
	for sx in [-1.0, 1.0]:
		_det(T, Vector3(sx * 1.25, 2.0, -d * 0.5 - 0.1), Vector3(0.3, 4.0, 0.2), STONE_D)
	_det(T, Vector3(0, 4.05, -d * 0.5 - 0.1), Vector3(2.8, 0.3, 0.22), STONE_D)
	_steps(T, -d * 0.5 - 0.6, 3.0, 0.5)
	return [18.4, d + 2.4, 7.6, 10.2]


## 3) Kaya sığınağı: yarı gömülü yosunlu kaya tepeciği, önde taş kapı çerçevesi ve demir kapı
static func _t_bunker(T: Dictionary) -> Array:
	var rng: RandomNumberGenerator = T["rng"]
	T["w"].add("sphere", Vector3(0, 0.6, 0.6), Vector3(10.0, 6.4, 9.0), W, Vector3.ZERO, 10)
	for k in 5:   # yamru yumru ek kaya kütleleri
		var a := TAU * k / 5.0 + 0.4
		T["w"].add("sphere", Vector3(sin(a) * 3.2, 1.2 + rng.randf() * 0.6, 0.6 + cos(a) * 2.8), Vector3(4.6, 3.6, 4.2), W.darkened(rng.randf() * 0.1), Vector3(0, rng.randf() * 90.0, 0), 7)
	for k in 6:   # yosun öbekleri tepede
		var a := TAU * k / 6.0
		T["d"].add("sphere", Vector3(sin(a) * 2.0, 3.6 - absf(sin(a)) * 0.4, 0.6 + cos(a) * 1.8), Vector3(2.6, 0.8, 2.2), MOSS.lightened(rng.randf() * 0.12), Vector3.ZERO, 6)
	# kapı: taş çerçeve, içe gömük karanlık + demir levha
	T["w"].add("box", Vector3(0, 1.7, -3.4), Vector3(3.6, 3.4, 1.4), STONE)
	_det(T, Vector3(0, 1.4, -4.12), Vector3(1.8, 2.6, 0.06), DARK)
	_det(T, Vector3(0, 1.4, -4.16), Vector3(1.6, 2.4, 0.05), Color(0.26, 0.27, 0.29))
	for q in 4:
		_det(T, Vector3(0, 0.5 + q * 0.6, -4.2), Vector3(1.6, 0.06, 0.04), Color(0.16, 0.16, 0.18))
	_snake_mark(T, Vector3(0, 3.0, -4.12), 0.45)
	_toro(T, Vector3(-2.4, 0, -4.6))
	return [10.6, 9.6, 3.8, 4.0]


## 4) Kubbeli kule (ref Otogakure.png): taş kaide, yuvarlak sıva gövde, ahşap direk halkası, kafes pencere kuşağı, yeşil bakır kubbe
static func _t_kubbe_kule(T: Dictionary) -> Array:
	var r := 3.4
	T["w"].add("cyl", Vector3(0, 0.6, 0), Vector3(r * 2.0 + 1.2, 1.2, r * 2.0 + 1.2), STONE, Vector3.ZERO, 16)
	T["w"].add("cyl", Vector3(0, 1.2 + 4.5, 0), Vector3(r * 2.0, 9.0, r * 2.0), W, Vector3.ZERO, 16)
	for k in 12:
		var a := TAU * k / 12.0
		_det(T, Vector3(sin(a) * (r + 0.05), 5.7, -cos(a) * (r + 0.05)), Vector3(0.28, 9.0, 0.28), WOOD)
	for yy: float in [1.4, 5.6, 10.1]:
		T["d"].add("cyl", Vector3(0, yy, 0), Vector3(r * 2.0 + 0.3, 0.3, r * 2.0 + 0.3), WOOD_D, Vector3.ZERO, 16)
	for k in 12:   # üst kafes kuşağı (her direk arası)
		var a := TAU * (k + 0.5) / 12.0
		var p := Vector3(sin(a) * (r + 0.04), 8.0, -cos(a) * (r + 0.04))
		_det(T, p, Vector3(1.4, 2.6, 0.06), GLOW if k % 4 == 0 else PAPER.darkened(0.3), Vector3(0, rad_to_deg(-a), 0))
		for q in 4:
			_det(T, p + Vector3(sin(a), 0, -cos(a)) * 0.04 + Vector3(0, -1.2 + q * 0.8, 0), Vector3(1.4, 0.06, 0.06), LATT, Vector3(0, rad_to_deg(-a), 0))
	# saçak halkası + kubbe + tepe sivrisi
	T["r"].add("cyl", Vector3(0, 10.4, 0), Vector3(r * 2.0 + 1.6, 0.4, r * 2.0 + 1.6), R, Vector3.ZERO, 16)
	T["d"].add("hemi", Vector3(0, 10.6, 0), Vector3(r * 2.0, r * 1.7, r * 2.0), COPPER, Vector3.ZERO, 16)
	T["d"].add("torus", Vector3(0, 10.75, 0), Vector3(r * 2.05, 0.5, r * 2.05), COPPER.darkened(0.25), Vector3.ZERO, 16)   # kubbe etek bileziği
	T["d"].add("cyl", Vector3(0, 10.6 + r * 1.7 + 0.6, 0), Vector3(0.3, 1.4, 0.3), COPPER.darkened(0.3), Vector3.ZERO, 6)
	T["d"].add("sphere", Vector3(0, 10.6 + r * 1.7 + 1.4, 0), Vector3(0.5, 0.5, 0.5), Color(0.75, 0.6, 0.3), Vector3.ZERO, 6)
	_door(T, Vector3(0, 1.2, -r - 0.05), 1.4, 2.2, false)
	_steps(T, -r - 0.6, 2.0, 1.2)
	return [r * 2.0 + 1.8, r * 2.0 + 3.0, 10.6, 10.6 + r * 1.7 + 1.8]


## 5) Gözcü kulesi: dört kalın direk + çapraz kuşaklar, üstte kafes pencereli kulübe, kiremit çatı, dış merdiven
static func _t_gozcu(T: Dictionary) -> Array:
	var s := 2.2
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			T["w"].add("box", Vector3(sx * s, 3.5, sz * s), Vector3(0.5, 7.0, 0.5), WOOD)
	for yy: float in [2.2, 4.8]:
		for sd in [-1.0, 1.0]:
			_det(T, Vector3(0, yy, sd * s), Vector3(s * 2.0, 0.22, 0.22), WOOD_D)
			_det(T, Vector3(sd * s, yy, 0), Vector3(0.22, 0.22, s * 2.0), WOOD_D)
			_det(T, Vector3(0, yy + 1.2, sd * s), Vector3(s * 2.4, 0.18, 0.18), WOOD_D, Vector3(0, 0, 45.0 * sd))
	T["w"].add("box", Vector3(0, 7.15, 0), Vector3(s * 2.0 + 1.6, 0.3, s * 2.0 + 1.6), WOOD_D)
	_blk(T, Vector3(0, 7.3 + 1.3, 0), Vector3(s * 2.0 - 0.2, 2.6, s * 2.0 - 0.2))
	for f in [-1.0, 1.0]:
		_lattice(T, Vector3(0, 8.8, f * (s - 0.05)), 2.6, 1.0, f)
		_lattice_x(T, Vector3(f * (s - 0.05), 8.8, 0), 2.6, 1.0, f)
	for f in [-1.0, 1.0]:
		_det(T, Vector3(0, 7.85, f * (s + 0.75)), Vector3(s * 2.0 + 1.6, 0.1, 0.1), WOOD)
		_det(T, Vector3(f * (s + 0.75), 7.85, 0), Vector3(0.1, 0.1, s * 2.0 + 1.6), WOOD)
	var top := _roof(T, 9.9, s * 2.0 - 0.2, s * 2.0 - 0.2, 1.8, 1.1)
	for q in 22:   # merdiven (ön yüzde dik)
		_det(T, Vector3(0, 0.3 + q * 0.32, -s - 0.35), Vector3(0.8, 0.06, 0.08), WOOD_D)
	for sx in [-1.0, 1.0]:
		_det(T, Vector3(sx * 0.42, 3.6, -s - 0.35), Vector3(0.08, 7.2, 0.08), WOOD)
	return [s * 2.0 + 2.6, s * 2.0 + 2.6, 9.9, top]


## 6) Laboratuvar: alçak taş blok, düz dam, havalandırma bacaları, demir kapı, yarık pencereler, yan yakıt tankı
static func _t_lab(T: Dictionary) -> Array:
	var w := 12.0
	var d := 9.0
	T["w"].add("box", Vector3(0, 2.6, 0), Vector3(w, 5.2, d), STONE)
	T["w"].add("box", Vector3(0, 5.35, 0), Vector3(w + 0.4, 0.3, d + 0.4), STONE_D)
	for s in [-1.0, 1.0]:
		for x: float in [-4.0, -1.5, 1.5, 4.0]:
			_det(T, Vector3(x, 3.6, s * (d * 0.5 + 0.02)), Vector3(0.4, 1.4, 0.06), GLOW if absf(x) < 2.0 and s < 0.0 else DARK)
	_det(T, Vector3(0, 1.4, -d * 0.5 - 0.03), Vector3(2.6, 2.8, 0.06), Color(0.26, 0.27, 0.29))
	_det(T, Vector3(0, 1.4, -d * 0.5 - 0.07), Vector3(0.06, 2.8, 0.04), Color(0.12, 0.12, 0.14))
	_snake_mark(T, Vector3(0, 3.8, -d * 0.5 - 0.02), 0.55)
	for p: Vector3 in [Vector3(-3.5, 5.5, 1.5), Vector3(2.0, 5.5, 2.5), Vector3(4.5, 5.5, -2.0)]:
		T["d"].add("cyl", p + Vector3(0, 1.2, 0), Vector3(0.7, 2.4, 0.7), Color(0.3, 0.3, 0.32), Vector3.ZERO, 8)
		T["d"].add("cone", p + Vector3(0, 2.6, 0), Vector3(1.2, 0.5, 1.2), Color(0.22, 0.22, 0.24), Vector3.ZERO, 8)
	T["w"].add("cyl", Vector3(w * 0.5 + 1.4, 1.6, 1.5), Vector3(2.2, 3.2, 2.2), Color(0.5, 0.48, 0.44), Vector3.ZERO, 10)
	T["d"].add("cyl", Vector3(w * 0.5 + 0.6, 3.6, 1.5), Vector3(0.24, 1.8, 0.24), Color(0.3, 0.3, 0.32), Vector3(0, 0, 60), 6)
	T["d"].add("sphere", Vector3(-w * 0.5, 0.2, -d * 0.5), Vector3(2.2, 0.7, 1.6), MOSS, Vector3.ZERO, 6)
	return [w + 3.6, d + 1.0, 5.5, 8.6]


## 7) Uzun ev (sıra ev): taş kaide, ahşap çerçeve, üç kapı + noren, kafes pencereler, uzun kırma çatı
static func _t_uzun_ev(T: Dictionary) -> Array:
	var w := 14.0
	var d := 6.0
	_plinth(T, w, d, 0.5)
	_blk(T, Vector3(0, 0.5 + 1.8, 0), Vector3(w, 3.6, d))
	_frame(T, 0.5, w, d, 3.6, 2.4)
	for i in 3:
		var x := -4.6 + i * 4.6
		_door(T, Vector3(x - 0.9, 0.5, -d * 0.5 - 0.1), 1.3, 2.2)
		_lattice(T, Vector3(x + 1.0, 2.6, -d * 0.5 - 0.1), 1.2, 1.0)
	_lattice(T, Vector3(-3.5, 2.6, d * 0.5 + 0.1), 3.0, 1.1, 1.0)
	_lattice(T, Vector3(3.5, 2.6, d * 0.5 + 0.1), 3.0, 1.1, 1.0)
	var top := _roof(T, 4.1, w, d, 2.3, 1.0)
	return [w + 2.6, d + 2.6, 4.1, top]


## 8) Kandil tapınağı: yüksek taş platform, basamaklar, küçük ahşap mabet, iki taş fener, önde iki yılan heykeli
static func _t_kandil(T: Dictionary) -> Array:
	T["w"].add("box", Vector3(0, 0.6, 0.6), Vector3(7.6, 1.2, 7.6), STONE)
	_steps(T, -3.2, 3.0, 1.2)
	_blk(T, Vector3(0, 1.2 + 1.5, 1.0), Vector3(4.4, 3.0, 4.2))
	_frame(T, 1.2, 4.4, 4.2, 3.0, 2.2)
	_lattice(T, Vector3(0, 2.6, 1.0 - 2.2), 2.4, 2.0)
	var st: int = T["r"].verts.size()
	KH._hip(T["r"], Vector3(0, 4.2, 1.0), 6.6, 6.4, 2.2, R)
	T["r"].parts.append([st, T["r"].verts.size()])
	_det(T, Vector3(0, 6.5, 1.0), Vector3(0.5, 0.5, 0.5), Color(0.75, 0.6, 0.3))
	for sx in [-1.0, 1.0]:
		_toro(T, Vector3(sx * 3.0, 1.2, -2.4))
		# yılan heykeli: kıvrılmış gövde halkaları + kalkık baş
		var c := Vector3(sx * 4.6, 0, -3.8)
		for q in 3:
			T["d"].add("torus", c + Vector3(0, 0.15 + q * 0.28, 0), Vector3(1.4 - q * 0.3, 0.6, 1.4 - q * 0.3), STONE_D, Vector3.ZERO, 10)
		T["d"].add("cyl", c + Vector3(0, 1.3, -0.1), Vector3(0.32, 1.0, 0.32), STONE_D, Vector3(-15, 0, 0), 6)
		T["d"].add("sphere", c + Vector3(0, 1.85, -0.3), Vector3(0.6, 0.4, 0.8), STONE_D, Vector3.ZERO, 6)
	return [11.0, 9.6, 4.2, 6.8]


## 9) Kulübe: küçük ahşap ev, tek eğimli kiremit çatı, yanda odun yığını
static func _t_kulube(T: Dictionary) -> Array:
	var w := 6.0
	var d := 5.0
	_blk(T, Vector3(0, 1.5, 0), Vector3(w, 3.0, d), W.darkened(0.1))
	for i in 7:   # dikey ahşap kaplama çıtaları
		for s in [-1.0, 1.0]:
			_det(T, Vector3(-w * 0.5 + 0.4 + i * (w - 0.8) / 6.0, 1.5, s * (d * 0.5 + 0.04)), Vector3(0.12, 3.0, 0.06), WOOD_D)
	_door(T, Vector3(-1.2, 0, -d * 0.5 - 0.06), 1.2, 2.1, false)
	_lattice(T, Vector3(1.4, 1.8, -d * 0.5 - 0.06), 1.2, 0.8)
	var ang := rad_to_deg(atan2(1.2, d + 1.4))
	T["r"].add("box", Vector3(0, 3.6, 0), Vector3(w + 1.2, 0.2, d + 1.6), R, Vector3(-ang, 0, 0))
	T["w"].add("box", Vector3(0, 3.3, 0.6), Vector3(w, 0.8, d - 1.2), W.darkened(0.1))
	for q in 3:   # odun yığını
		T["d"].add("cyl", Vector3(w * 0.5 + 0.6, 0.25 + q * 0.4, -0.5), Vector3(0.4, 2.4, 0.4), WOOD.lightened(0.1), Vector3(90, 0, 0), 6)
		T["d"].add("cyl", Vector3(w * 0.5 + 0.6, 0.45 + q * 0.4, 0.4), Vector3(0.4, 2.4, 0.4), WOOD, Vector3(90, 0, 0), 6)
	return [w + 2.2, d + 1.8, 3.0, 4.4]


## 10) Yamaç evi (kakezukuri): yüksek ahşap direk iskelesi üstünde ev, çevre verandası, yanda merdiven
static func _t_yamac(T: Dictionary) -> Array:
	var w := 8.0
	var d := 7.0
	var y0 := 3.0
	for i in 4:
		for j in 3:
			T["w"].add("box", Vector3(-w * 0.5 - 0.4 + i * (w + 0.8) / 3.0, y0 * 0.5, -d * 0.5 - 0.4 + j * (d + 0.8) / 2.0), Vector3(0.4, y0, 0.4), WOOD_D)
	for sd in [-1.0, 1.0]:
		_det(T, Vector3(0, y0 * 0.5, sd * (d * 0.5 + 0.4)), Vector3(w + 1.4, 0.18, 0.18), WOOD, Vector3(0, 0, 20.0 * sd))
	T["w"].add("box", Vector3(0, y0 + 0.15, 0), Vector3(w + 1.6, 0.3, d + 1.6), WOOD)
	_blk(T, Vector3(0, y0 + 0.3 + 1.6, 0), Vector3(w, 3.2, d))
	_frame(T, y0 + 0.3, w, d, 3.2)
	_door(T, Vector3(-2.2, y0 + 0.3, -d * 0.5 - 0.1), 1.3, 2.2)
	_lattice(T, Vector3(1.6, y0 + 2.2, -d * 0.5 - 0.1), 3.0, 1.2)
	_lattice_x(T, Vector3(-w * 0.5 - 0.1, y0 + 2.2, 0), 3.0, 1.2, -1.0)
	for sd in [-1.0, 1.0]:   # veranda korkuluğu
		_det(T, Vector3(0, y0 + 0.9, sd * (d * 0.5 + 0.75)), Vector3(w + 1.5, 0.1, 0.1), WOOD)
	for q in 10:   # merdiven: sağ yandan yere
		T["w"].add("box", Vector3(w * 0.5 + 1.4, (q + 1) * 0.3 - 0.15, -d * 0.5 + 0.6 + (9 - q) * 0.45), Vector3(1.2, 0.3, 0.45), WOOD_D)
	var top := _roof(T, y0 + 3.5, w, d, 2.4, 1.1)
	return [w + 3.2, d + 2.6, y0 + 3.5, top]

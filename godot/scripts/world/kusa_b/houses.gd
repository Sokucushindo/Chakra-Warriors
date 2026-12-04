extends RefCounted
## Kusagakure evleri — elle 3B ev seti (2026-12-05 gece). Builder._house_body kancası: b.house(..., "kusa", ...) buraya gelir.
## Kaynak refs/kusa/_sheet.png (Kusa hastanesi): beton gri-kahve bloklar, ALÇAK eğimli kızıl-kahve kırma çatılar, kareli
## (çok bölmeli) pencereler, dar kare kuleler, bloklar arası camlı köprü; çevresi çimen ülkesi → çiftlik evi, ambar, sera.
## Çatılar alçak eğimli (kullanıcı: sivri çatı YASAK). Altyapı: kiri_b/houses (_new_t, _conv, SPlacer) + konoha_b _hip.
const KI = preload("res://scripts/world/kiri_b/houses.gd")
const KH = preload("res://scripts/world/konoha_b/houses.gd")

const DARK := Color(0.08, 0.09, 0.1)
const GLASS := Color(0.55, 0.68, 0.72)
const GLOW := Color(0.95, 0.78, 0.45)
const FRAME := Color(0.85, 0.84, 0.8)
const CONC_D := Color(0.42, 0.4, 0.37)
const WOOD := Color(0.45, 0.32, 0.2)
const WOOD_D := Color(0.3, 0.21, 0.14)
const THATCH := Color(0.62, 0.55, 0.36)
const GREEN := Color(0.3, 0.45, 0.22)
const W := Color(0.95, 0.95, 0.95)
const R := Color(1, 1, 1)

## Duvar: beton gri-kahve (ref), soluk bej, açık gri, toprak kahve; çatı: kızıl-kahve (ref), koyu kırmızı, kahve, koyu yeşil-gri
const PAL_W := [
	[Color(0.6, 0.56, 0.5), Color(0.56, 0.52, 0.47), Color(0.64, 0.6, 0.54)],
	[Color(0.74, 0.7, 0.62), Color(0.7, 0.66, 0.58), Color(0.78, 0.74, 0.66)],
	[Color(0.64, 0.64, 0.62), Color(0.6, 0.6, 0.58), Color(0.68, 0.67, 0.64)],
	[Color(0.56, 0.5, 0.42), Color(0.52, 0.47, 0.4), Color(0.6, 0.54, 0.46)],
	[Color(0.68, 0.62, 0.54), Color(0.64, 0.58, 0.5), Color(0.72, 0.66, 0.58)],
]
const PAL_R := [
	[Color(0.52, 0.28, 0.22), Color(0.48, 0.26, 0.21)],
	[Color(0.44, 0.2, 0.18), Color(0.4, 0.19, 0.17)],
	[Color(0.42, 0.3, 0.22), Color(0.38, 0.27, 0.2)],
	[Color(0.32, 0.36, 0.32), Color(0.3, 0.33, 0.3)],
	[Color(0.5, 0.32, 0.24), Color(0.46, 0.3, 0.22)],
]
const TYPES := [
	["beton_ev", ["res", "core"], 1], ["l_blok", ["core", "res"], 1], ["kule_ev", ["core"], 2], ["koprulu_ikiz", ["core"], 2],
	["ciftlik_evi", ["farm", "res"], 0], ["ambar", ["farm"], 0], ["dukkan", ["core", "res"], 0], ["sera", ["farm"], 0],
	["uzun_blok", ["res", "core"], 1], ["kulube", ["farm", "res"], 0],
]

static var templates: Array = []
static var _mx := Mutex.new()


static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var rr := Vector2(x, n).length()
	var zone := "core" if rr < 180.0 else ("res" if rr < 380.0 else "farm")
	if String(b.key) != "kusa":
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
			rng.seed = 8800 + i * 29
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
		print("KH tur %d %s w %.1f d %.1f h %.1f ucgen %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"]])
	kp.preview_meshes()


static func _call(i: int, T: Dictionary) -> Array:
	match i:
		0: return _t_beton_ev(T)
		1: return _t_l_blok(T)
		2: return _t_kule_ev(T)
		3: return _t_ikiz(T)
		4: return _t_ciftlik(T)
		5: return _t_ambar(T)
		6: return _t_dukkan(T)
		7: return _t_sera(T)
		8: return _t_uzun_blok(T)
		9: return _t_kulube(T)
	return _t_kulube(T)


# ------------------------------------------------------------------ ortak parçalar (ön -Z, zemin y 0)
static func _blk(T: Dictionary, p: Vector3, s: Vector3, col := W) -> void:
	T["w"].add("box", p, s, col)


static func _det(T: Dictionary, p: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	T["d"].add("box", p, s, col, rot)


## Alçak kırma çatı (ref: kızıl-kahve, yayvan, ince saçak). Eğim ~20°: h = kısa kenarın 0.18'i
static func _roof(T: Dictionary, cx: float, cz: float, y: float, w: float, d: float, over := 0.6) -> float:
	var h: float = minf(w, d) * 0.18 + 0.4
	var rf = T["r"]
	var st: int = rf.verts.size()
	KH._hip(rf, Vector3(cx, y, cz), w + over * 2.0, d + over * 2.0, h, R)
	rf.parts.append([st, rf.verts.size()])
	_det(T, Vector3(cx, y - 0.12, cz), Vector3(w + over * 2.0, 0.24, d + over * 2.0), R.darkened(0.3))
	return y + h


## Kareli pencere (ref: beyaz çerçeveli, 2x2 / 3x2 bölmeli): yüz z, yön f (-1 ön / 1 arka)
static func _win(T: Dictionary, p: Vector3, w: float, h: float, f := -1.0, cols := 3) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	_det(T, p, Vector3(w, h, 0.06), GLOW if rng.randf() < 0.18 else GLASS)
	var z := p.z + f * 0.05
	_det(T, Vector3(p.x, p.y + h * 0.5, z), Vector3(w + 0.16, 0.12, 0.08), FRAME)
	_det(T, Vector3(p.x, p.y - h * 0.5, z), Vector3(w + 0.3, 0.16, 0.2), FRAME)   # denizlik
	_det(T, Vector3(p.x, p.y, z), Vector3(w, 0.07, 0.06), FRAME)
	for i in cols + 1:
		_det(T, Vector3(p.x - w * 0.5 + w * i / cols, p.y, z), Vector3(0.08 if (i == 0 or i == cols) else 0.05, h, 0.06), FRAME)


static func _win_x(T: Dictionary, p: Vector3, w: float, h: float, f := 1.0) -> void:
	var rng: RandomNumberGenerator = T["rng"]
	_det(T, p, Vector3(0.06, h, w), GLOW if rng.randf() < 0.18 else GLASS)
	var x := p.x + f * 0.05
	_det(T, Vector3(x, p.y + h * 0.5, p.z), Vector3(0.08, 0.12, w + 0.16), FRAME)
	_det(T, Vector3(x, p.y - h * 0.5, p.z), Vector3(0.2, 0.16, w + 0.3), FRAME)
	_det(T, Vector3(x, p.y, p.z), Vector3(0.06, 0.07, w), FRAME)
	for i in 3:
		_det(T, Vector3(x, p.y, p.z - w * 0.5 + w * i / 2.0), Vector3(0.06, h, 0.06), FRAME)


## Pencere sırası: ön ve arka yüzde katlar boyunca
static func _rows(T: Dictionary, cx: float, w: float, d: float, floors: int, fh: float, y0 := 0.0, skip_door := true) -> void:
	var n := maxi(1, int(w / 2.6))
	for f in floors:
		for i in n:
			var x := cx - w * 0.5 + (i + 0.5) * w / n
			if f == 0 and skip_door and absf(x - cx) < 1.4:
				continue
			_win(T, Vector3(x, y0 + f * fh + fh * 0.55, -d * 0.5 - 0.04), minf(1.6, w / n - 0.7), 1.3)
			_win(T, Vector3(x, y0 + f * fh + fh * 0.55, d * 0.5 + 0.04), minf(1.6, w / n - 0.7), 1.3, 1.0)


## Kat kuşağı (ince koyu beton band)
static func _bands(T: Dictionary, cx: float, w: float, d: float, floors: int, fh: float) -> void:
	for f in range(1, floors):
		_det(T, Vector3(cx, f * fh, 0), Vector3(w + 0.12, 0.22, d + 0.12), CONC_D)
	_det(T, Vector3(cx, 0.3, 0), Vector3(w + 0.2, 0.6, d + 0.2), CONC_D)   # süpürgelik


static func _door(T: Dictionary, p: Vector3, w := 1.6, h := 2.4) -> void:
	_det(T, p + Vector3(0, h * 0.5, -0.04), Vector3(w, h, 0.08), DARK)
	_det(T, p + Vector3(0, h * 0.5, -0.08), Vector3(w * 0.46, h * 0.95, 0.04), WOOD)
	_det(T, p + Vector3(0, h + 0.5, -0.6), Vector3(w + 1.2, 0.16, 1.2), CONC_D)   # beton saçak
	_det(T, p + Vector3(0, 0.08, -0.7), Vector3(w + 1.0, 0.16, 1.4), CONC_D)      # eşik


## Saman kırma çatı: kendi rengiyle (detay katmanı, palet çarpmaz) + katı gövde (köşeler + mahya)
static func _thatch(T: Dictionary, y: float, w: float, d: float, h: float) -> void:
	KH._hip(T["d"], Vector3(0, y, 0), w, d, h, THATCH)
	var pts := PackedVector3Array()
	for sx: float in [-0.5, 0.5]:
		for sz: float in [-0.5, 0.5]:
			pts.append(Vector3(sx * w, y, sz * d))
	var rl := absf(w - d) * 0.5
	pts.append(Vector3(-rl, y + h, 0) if w >= d else Vector3(0, y + h, -rl))
	pts.append(Vector3(rl, y + h, 0) if w >= d else Vector3(0, y + h, rl))
	T["solid"].append(pts)


# ------------------------------------------------------------------ türler
## 0) Beton ev: iki katlı, kareli pencereler, alçak kırma çatı
static func _t_beton_ev(T: Dictionary) -> Array:
	var w := 10.0
	var d := 8.0
	var fh := 3.4
	_blk(T, Vector3(0, fh, 0), Vector3(w, fh * 2.0, d))
	_bands(T, 0.0, w, d, 2, fh)
	_rows(T, 0.0, w, d, 2, fh)
	_win_x(T, Vector3(w * 0.5 + 0.04, fh * 1.55, 0), 1.6, 1.3)
	_door(T, Vector3(0, 0, -d * 0.5))
	var top := _roof(T, 0.0, 0.0, fh * 2.0, w, d)
	return [w + 1.4, d + 2.6, fh * 2.0, top]


## 1) L blok: üç katlı ana kanat + iki katlı yan kanat, ayrı çatılar
static func _t_l_blok(T: Dictionary) -> Array:
	var fh := 3.3
	_blk(T, Vector3(-2.0, fh * 1.5, 0), Vector3(9.0, fh * 3.0, 8.0))
	_bands(T, -2.0, 9.0, 8.0, 3, fh)
	_rows(T, -2.0, 9.0, 8.0, 3, fh)
	_blk(T, Vector3(5.5, fh, 1.5), Vector3(6.0, fh * 2.0, 11.0))
	for f in 2:
		for z: float in [-2.0, 2.0, 5.0]:
			_win_x(T, Vector3(8.54, f * fh + fh * 0.55, 1.5 + z - 1.0), 1.5, 1.3)
		_win(T, Vector3(5.5, f * fh + fh * 0.55, -4.04), 1.5, 1.3)
	_door(T, Vector3(-2.0, 0, -4.0))
	_roof(T, -2.0, 0.0, fh * 3.0, 9.0, 8.0)
	var top := _roof(T, 5.5, 1.5, fh * 2.0, 6.0, 11.0)
	return [16.0, 14.0, fh * 3.0, maxf(top, fh * 3.0 + 1.9)]


## 2) Kule ev (ref "医" kulesi): dar kare kule, dar dikey pencereler, üstte yuvarlak arma levhası, yayvan şapka çatı
static func _t_kule_ev(T: Dictionary) -> Array:
	var s := 5.0
	var H := 15.0
	_blk(T, Vector3(0, H * 0.5, 0), Vector3(s, H, s))
	_det(T, Vector3(0, H - 0.4, 0), Vector3(s + 0.5, 0.8, s + 0.5), CONC_D)
	for y: float in [4.0, 7.5, 11.0]:
		for f in [-1.0, 1.0]:
			_win(T, Vector3(0, y, f * (s * 0.5 + 0.04)), 0.9, 1.6, f, 2)
			_win_x(T, Vector3(f * (s * 0.5 + 0.04), y, 0), 0.9, 1.6, f)
	# yuvarlak çerçeveli pencere (ref kule levhasının biçimi)
	T["d"].add("cyl", Vector3(0, H - 2.4, -s * 0.5 - 0.12), Vector3(2.4, 0.16, 2.4), Color(0.45, 0.28, 0.2), Vector3(90, 0, 0), 16)
	T["d"].add("cyl", Vector3(0, H - 2.4, -s * 0.5 - 0.22), Vector3(1.9, 0.08, 1.9), Color(0.86, 0.82, 0.74), Vector3(90, 0, 0), 16)
	T["d"].add("cyl", Vector3(0, H - 2.4, -s * 0.5 - 0.26), Vector3(1.5, 0.06, 1.5), GLASS, Vector3(90, 0, 0), 16)   # yuvarlak pencere (konutta arma yok)
	_det(T, Vector3(0, H - 2.4, -s * 0.5 - 0.3), Vector3(1.5, 0.06, 0.04), FRAME)
	_door(T, Vector3(0, 0, -s * 0.5), 1.4, 2.3)
	var top := _roof(T, 0.0, 0.0, H, s, s, 0.5)
	return [s + 1.2, s + 2.2, H, top]


## 3) Köprülü ikiz blok (ref: bloklar arası camlı geçit): iki üç katlı blok, üst katta camlı köprü
static func _t_ikiz(T: Dictionary) -> Array:
	var fh := 3.3
	for sx in [-1.0, 1.0]:
		var cx: float = sx * 5.0
		_blk(T, Vector3(cx, fh * 1.5, 0), Vector3(6.0, fh * 3.0, 7.0))
		_bands(T, cx, 6.0, 7.0, 3, fh)
		for f in 3:
			for x: float in [-1.4, 1.4]:
				_win(T, Vector3(cx + x, f * fh + fh * 0.55, -3.54), 1.2, 1.3)
				_win(T, Vector3(cx + x, f * fh + fh * 0.55, 3.54), 1.2, 1.3, 1.0)
		_roof(T, cx, 0.0, fh * 3.0, 6.0, 7.0, 0.5)
	# camlı köprü
	_blk(T, Vector3(0, fh * 2.0 + 0.2, 0), Vector3(4.2, 0.4, 2.6), CONC_D)
	_det(T, Vector3(0, fh * 2.0 + 1.3, 0), Vector3(4.0, 1.8, 2.4), GLASS)
	_blk(T, Vector3(0, fh * 2.0 + 2.35, 0), Vector3(4.2, 0.3, 2.8), CONC_D)
	for i in 5:
		for sz in [-1.0, 1.0]:
			_det(T, Vector3(-2.0 + i, fh * 2.0 + 1.3, sz * 1.22), Vector3(0.08, 1.8, 0.06), FRAME)
	_door(T, Vector3(-5.0, 0, -3.5))
	_door(T, Vector3(5.0, 0, -3.5))
	return [17.0, 9.0, fh * 3.0, fh * 3.0 + 1.8]


## 4) Çiftlik evi (çimen ülkesi kırı): taş kaide, ahşap tek kat + saman kırma çatı, sundurma, yanda saman balyaları
static func _t_ciftlik(T: Dictionary) -> Array:
	var w := 9.0
	var d := 7.0
	_blk(T, Vector3(0, 0.3, 0), Vector3(w + 0.4, 0.6, d + 0.4), CONC_D)
	_blk(T, Vector3(0, 0.6 + 1.6, 0), Vector3(w, 3.2, d))
	for i in 10:   # dikey tahta kaplama
		for f in [-1.0, 1.0]:
			_det(T, Vector3(-w * 0.5 + 0.3 + i * (w - 0.6) / 9.0, 2.2, f * (d * 0.5 + 0.03)), Vector3(0.1, 3.2, 0.05), WOOD_D)
	_door(T, Vector3(-1.5, 0.6, -d * 0.5), 1.4, 2.2)
	_win(T, Vector3(2.2, 2.4, -d * 0.5 - 0.04), 1.6, 1.1, -1.0, 2)
	# saman çatı: kalın, yayvan, çatı malzemesiyle değil saman rengiyle (detay)
	_thatch(T, 3.8, w + 2.0, d + 2.0, 2.0)
	_det(T, Vector3(0, 3.65, 0), Vector3(w + 2.0, 0.35, d + 2.0), THATCH.darkened(0.2))
	# sundurma: iki direk + eğik tahta
	for sx in [-1.0, 1.0]:
		_det(T, Vector3(sx * 3.0 - 0.5, 1.4, -d * 0.5 - 1.6), Vector3(0.2, 2.8, 0.2), WOOD)
	_det(T, Vector3(-0.5, 2.9, -d * 0.5 - 0.9), Vector3(6.8, 0.12, 2.0), WOOD, Vector3(12, 0, 0))
	for q in 3:
		T["d"].add("cyl", Vector3(w * 0.5 + 1.0, 0.45, -1.5 + q * 1.0), Vector3(0.9, 1.0, 0.9), THATCH, Vector3(90, 0, 0), 8)
	return [w + 3.0, d + 4.0, 3.8, 5.8]


## 5) Ambar: büyük ahşap gövde, beşik yerine yayvan kırma çatı, büyük çift kanatlı kapı, üstte samanlık kapağı
static func _t_ambar(T: Dictionary) -> Array:
	var w := 12.0
	var d := 9.0
	_blk(T, Vector3(0, 2.6, 0), Vector3(w, 5.2, d), W.darkened(0.15))
	for i in 13:
		for f in [-1.0, 1.0]:
			_det(T, Vector3(-w * 0.5 + 0.3 + i * (w - 0.6) / 12.0, 2.6, f * (d * 0.5 + 0.03)), Vector3(0.12, 5.2, 0.05), WOOD_D)
	_det(T, Vector3(0, 1.8, -d * 0.5 - 0.06), Vector3(4.0, 3.6, 0.08), WOOD_D)
	for sx in [-1.0, 1.0]:   # kapı kanatlarında çapraz kuşak
		_det(T, Vector3(sx, 1.8, -d * 0.5 - 0.12), Vector3(0.18, 4.0, 0.05), WOOD, Vector3(0, 0, 28.0 * sx))
	_det(T, Vector3(0, 4.3, -d * 0.5 - 0.06), Vector3(1.6, 1.2, 0.08), DARK)
	_roof(T, 0.0, 0.0, 5.2, w, d, 0.8)
	return [w + 1.6, d + 1.6, 5.2, 7.4]


## 6) Dükkân: tek katlı beton, geniş vitrin, kumaş tente, üstte tabela
static func _t_dukkan(T: Dictionary) -> Array:
	var w := 9.0
	var d := 7.0
	_blk(T, Vector3(0, 2.0, 0), Vector3(w, 4.0, d))
	_bands(T, 0.0, w, d, 1, 4.0)
	_det(T, Vector3(1.5, 1.6, -d * 0.5 - 0.04), Vector3(4.6, 2.2, 0.06), GLASS)
	for i in 4:
		_det(T, Vector3(-0.8 + i * 1.53, 1.6, -d * 0.5 - 0.09), Vector3(0.08, 2.2, 0.05), FRAME)
	_door(T, Vector3(-2.8, 0, -d * 0.5), 1.4, 2.4)
	var c: Color = T["cloth"]
	_det(T, Vector3(0, 3.2, -d * 0.5 - 0.9), Vector3(w, 0.1, 1.8), c, Vector3(-16, 0, 0))
	for i in 6:   # tente şeritleri
		_det(T, Vector3(-w * 0.5 + 0.75 + i * 1.5, 3.22, -d * 0.5 - 0.9), Vector3(0.7, 0.11, 1.82), c.lightened(0.35), Vector3(-16, 0, 0))
	_det(T, Vector3(0, 3.8, -d * 0.5 - 0.1), Vector3(4.0, 0.7, 0.12), WOOD_D)
	_det(T, Vector3(w * 0.5 - 0.6, 1.0, -d * 0.5 - 1.2), Vector3(1.4, 0.8, 0.8), WOOD)   # sandık
	var top := _roof(T, 0.0, 0.0, 4.0, w, d)
	return [w + 1.4, d + 3.2, 4.0, top]


## 7) Sera: alçak taş duvar üstünde camlı gövde, beyaz çerçeve kaburgaları, içinde yeşil sıralar
static func _t_sera(T: Dictionary) -> Array:
	var w := 10.0
	var d := 6.0
	_blk(T, Vector3(0, 0.4, 0), Vector3(w, 0.8, d), CONC_D)
	for i in 3:   # içerde yeşil sıralar
		_det(T, Vector3(0, 1.0, -1.8 + i * 1.8), Vector3(w - 1.2, 0.5, 0.8), GREEN.lightened(i * 0.05))
	T["d"].add("box", Vector3(0, 1.9, 0), Vector3(w - 0.1, 2.2, d - 0.1), Color(0.7, 0.82, 0.82, 1.0))
	# beşik değil, yayvan cam çatı (iki eğim) + kaburgalar
	for sz in [-1.0, 1.0]:
		_det(T, Vector3(0, 3.35, sz * d * 0.25), Vector3(w, 0.06, d * 0.54), Color(0.7, 0.82, 0.82), Vector3(sz * 16.0, 0, 0))
	for i in 6:
		var x := -w * 0.5 + i * w / 5.0
		for sz in [-1.0, 1.0]:
			_det(T, Vector3(x, 1.9, sz * d * 0.5), Vector3(0.1, 2.2, 0.1), FRAME)
			_det(T, Vector3(x, 3.36, sz * d * 0.25), Vector3(0.1, 0.1, d * 0.54), FRAME, Vector3(sz * 16.0, 0, 0))
	_det(T, Vector3(0, 3.0, 0), Vector3(w, 0.1, 0.1), FRAME)
	# çarpışma: gövde katı (cam da olsa tırmanılır)
	T["w"].add("box", Vector3(0, 1.9, 0), Vector3(w - 0.2, 2.2, d - 0.2), Color(0.7, 0.82, 0.82))
	return [w + 0.6, d + 0.6, 3.0, 3.8]


## 8) Uzun blok: iki katlı uzun beton, giriş saçakları, yan merdiven kulesi, alçak çatı
static func _t_uzun_blok(T: Dictionary) -> Array:
	var w := 16.0
	var d := 7.5
	var fh := 3.3
	_blk(T, Vector3(0, fh, 0), Vector3(w, fh * 2.0, d))
	_bands(T, 0.0, w, d, 2, fh)
	_rows(T, 0.0, w, d, 2, fh, 0.0, false)
	_door(T, Vector3(-4.0, 0, -d * 0.5), 1.4, 2.3)
	_door(T, Vector3(4.0, 0, -d * 0.5), 1.4, 2.3)
	_blk(T, Vector3(w * 0.5 + 1.4, fh * 1.2, 0), Vector3(2.8, fh * 2.4, 3.2))
	_win_x(T, Vector3(w * 0.5 + 2.84, fh * 1.6, 0), 1.0, 2.2)
	_roof(T, w * 0.5 + 1.4, 0.0, fh * 2.4, 2.8, 3.2, 0.3)
	var top := _roof(T, 0.0, 0.0, fh * 2.0, w, d)
	return [w + 4.4, d + 2.6, fh * 2.0, top]


## 9) Kulübe: küçük ahşap, saman çatı, önde odun yığını
static func _t_kulube(T: Dictionary) -> Array:
	var w := 6.0
	var d := 5.0
	_blk(T, Vector3(0, 1.4, 0), Vector3(w, 2.8, d), W.darkened(0.1))
	for i in 7:
		for f in [-1.0, 1.0]:
			_det(T, Vector3(-w * 0.5 + 0.3 + i * (w - 0.6) / 6.0, 1.4, f * (d * 0.5 + 0.03)), Vector3(0.1, 2.8, 0.05), WOOD_D)
	_door(T, Vector3(-1.2, 0, -d * 0.5), 1.2, 2.1)
	_win(T, Vector3(1.4, 1.7, -d * 0.5 - 0.04), 1.2, 0.9, -1.0, 2)
	_thatch(T, 2.8, w + 1.6, d + 1.6, 1.6)
	_det(T, Vector3(0, 2.68, 0), Vector3(w + 1.6, 0.3, d + 1.6), THATCH.darkened(0.2))
	for q in 3:
		T["d"].add("cyl", Vector3(w * 0.5 + 0.7, 0.25 + q * 0.4, -0.4), Vector3(0.4, 2.2, 0.4), WOOD, Vector3(90, 0, 0), 6)
	return [w + 2.2, d + 1.8, 2.8, 4.4]

extends RefCounted
## Nami (Dalga Ülkesi) balıkçı evleri: şablon ev seti (2026-12-09). Builder._house_body kancası: b.house(..., "nami", ...) buraya gelir.
## Görünüş VillageStyles.nami_house'un birebir aktarımı (ref refs/nami/Land_of_Waves.png: tuzla grileşmiş yatay tahta kaplama, pas
## kırmızısı kiremit çatı, yamalı tahta, saçak altında kuruyan balık, duvarda balık ağı, kapı önünde sepetler). Şablona alınma nedeni:
## bina yıkımı (WorldDamage) yalnız şablonla kurulan evleri tanıyor; Nami evleri tek tek çizildiği için yıkılmıyordu (Discord).
## Ön -Z, taban y = 0; duvar / çatı rengi örnekten (MultiMesh), ayrıntı kendi renginde.
const KI = preload("res://scripts/world/kiri_b/houses.gd")

const DARK := Color(0.18, 0.16, 0.14)
const TIM := Color(0.3, 0.24, 0.2)
const PLANK := Color(0.42, 0.37, 0.32)      # kaplama derzi (duvarın koyusu)
const PATCH := Color(0.6, 0.55, 0.49)       # yamalı tahta
const ROW := Color(0.45, 0.22, 0.16)        # kiremit sırası
const EAVE := Color(0.42, 0.2, 0.15)
const FISH := Color(0.66, 0.62, 0.55)
const NET := Color(0.42, 0.44, 0.36)
const BASKET := Color(0.6, 0.5, 0.3)
const PLINTH := Color(0.42, 0.4, 0.38)
const W := Color(0.95, 0.95, 0.95)
const R := Color(1, 1, 1)

const PAL_W := [
	[Color(0.56, 0.5, 0.44), Color(0.53, 0.47, 0.41), Color(0.5, 0.44, 0.38)],
	[Color(0.52, 0.46, 0.4), Color(0.48, 0.42, 0.36), Color(0.5, 0.45, 0.4)],
	[Color(0.55, 0.5, 0.45), Color(0.51, 0.46, 0.41), Color(0.47, 0.42, 0.37)],
	[Color(0.54, 0.48, 0.42), Color(0.5, 0.43, 0.37), Color(0.46, 0.4, 0.35)],
	[Color(0.53, 0.49, 0.45), Color(0.49, 0.45, 0.41), Color(0.45, 0.41, 0.37)],
]
const PAL_R := [
	[Color(0.66, 0.3, 0.2), Color(0.62, 0.29, 0.21)],
	[Color(0.6, 0.29, 0.21), Color(0.56, 0.28, 0.22)],
	[Color(0.64, 0.31, 0.22), Color(0.58, 0.27, 0.2)],
	[Color(0.63, 0.3, 0.2), Color(0.57, 0.29, 0.22)],
	[Color(0.65, 0.32, 0.23), Color(0.6, 0.28, 0.2)],
]
## [ad, [bw, bd, kat]]: nami_house'un arsa -> gövde hesabının kapsadığı ölçüler
const TYPES := [
	["kulube", [6.0, 5.0, 1]], ["kucuk_ev", [7.5, 6.0, 1]], ["ev", [9.0, 7.2, 1]], ["genis_ev", [11.5, 8.5, 1]],
	["iki_kat_dar", [7.5, 6.0, 2]], ["iki_kat", [9.0, 7.2, 2]], ["iki_kat_genis", [11.5, 8.5, 2]], ["konak", [13.0, 10.0, 2]],
]

static var templates: Array = []
static var _mx := Mutex.new()


static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var bw := minf(wdt * 0.88, 13.0)
	var bd := minf(dep * 0.8, 10.0)
	var fl := clampi(floors - 1, 1, 2)
	# arsaya sığan, aynı kat sayılı en büyük tür (yoksa sığan en büyüğü)
	var ti := 0
	var best := -1.0
	for i in TYPES.size():
		var d: Array = TYPES[i][1]
		if float(d[0]) > bw + 0.6 or float(d[1]) > bd + 0.6:
			continue
		var sc := float(d[0]) * float(d[1]) + (100.0 if int(d[2]) == fl else 0.0) + rng.randf() * 8.0
		if sc > best:
			best = sc
			ti = i
	var sector := absi(hash(Vector2i(floori(x / 120.0), floori(n / 120.0)))) % 5
	var pw: Array = PAL_W[sector]
	var pr: Array = PAL_R[sector]
	var t: Dictionary = templates[ti]
	_placer(b).sadd(b.w(Vector3(x, 0, n)), yaw, (pw[rng.randi() % pw.size()] as Color).darkened(rng.randf_range(0.0, 0.08)), pr[rng.randi() % pr.size()], ti, int(t["dti"]))
	b.last_house = {"w": t["w"], "d": t["d"], "h": t["h"], "cols": []}
	return true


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
			rng.seed = 7300 + i * 23
			var T: Dictionary = KI._new_t(rng)
			var d: Array = TYPES[i][1]
			out.append(KI._conv(T, _house(T, float(d[0]), float(d[1]), int(d[2]))))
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
		kp.sadd(b.w(Vector3(x + (k % 4 - 1.5) * 20.0, 0, n + (k / 4) * 22.0 * -dn)), 0.0 if dn < 0.0 else 180.0, PAL_W[s][0], PAL_R[s][0], k, int(templates[k]["dti"]))
		print("NB tur %d %s w %.1f d %.1f h %.1f ucgen %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"]])
	kp.preview_meshes()


static func _det(T: Dictionary, p: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	T["d"].add("box", p, s, col, rot)


## VillageStyles.nami_house aktarımı (şablon uzayı: x = -lx, z = ln; ön yüz z = -bd/2)
static func _house(T: Dictionary, bw: float, bd: float, fl: int) -> Array:
	var rng: RandomNumberGenerator = T["rng"]
	var hgt := fl * 3.3
	T["w"].add("box", Vector3(0, 0.25, 0), Vector3(bw + 0.3, 0.5, bd + 0.3), PLINTH)
	T["w"].add("box", Vector3(0, 0.5 + hgt * 0.5, 0), Vector3(bw, hgt, bd), W)
	for side in [-1.0, 1.0]:
		var yy := 0.8
		while yy < 0.5 + hgt:   # yatay tahta kaplama derzleri
			_det(T, Vector3(0, yy, side * (bd * 0.5 + 0.02)), Vector3(bw, 0.05, 0.03), PLANK)
			yy += 0.38
		for k in 3:   # dikmeler
			_det(T, Vector3(-bw * 0.5 + k * bw * 0.5, 0.5 + hgt * 0.5, side * (bd * 0.5 + 0.05)), Vector3(0.22, hgt, 0.1), TIM)
		for q in rng.randi_range(0, 2):   # yamalı tahta
			_det(T, Vector3(rng.randf_range(-bw * 0.4, bw * 0.4), rng.randf_range(1.0, hgt), side * (bd * 0.5 + 0.06)), Vector3(rng.randf_range(0.8, 1.6), 0.5, 0.04), PATCH, Vector3(0, 0, rng.randf_range(-8, 8)))
		var cnt := maxi(2, int(bw / 3.6))
		for f in fl:
			for k in cnt:
				var lx := -bw * 0.5 + (k + 0.5) * bw / cnt
				if f == 0 and side < 0.0 and absf(lx) < 1.4:
					continue   # kapı yeri
				_det(T, Vector3(lx, 0.5 + f * 3.3 + 1.8, side * (bd * 0.5 + 0.06)), Vector3(1.1, 0.9, 0.05), DARK)
				_det(T, Vector3(lx, 0.5 + f * 3.3 + 1.8, side * (bd * 0.5 + 0.09)), Vector3(0.05, 0.9, 0.05), TIM)
	# yan duvarlarda da dikme (köşeler)
	for sx in [-1.0, 1.0]:
		_det(T, Vector3(sx * (bw * 0.5 + 0.05), 0.5 + hgt * 0.5, 0), Vector3(0.1, hgt, 0.22), TIM)
	var top := 0.5 + hgt
	var rh := minf(bw, bd) * 0.36 + 0.9
	_det(T, Vector3(0, top + 0.1, 0), Vector3(bw + 1.8, 0.2, bd + 1.8), EAVE)
	T["r"].add("prism", Vector3(0, top + 0.2 + rh * 0.5, 0), Vector3(bw + 1.6, rh, bd + 1.6), R)
	# kiremit sıraları: çatı sırtı önden arkaya (z) uzanır, eğimler yanlarda (±x); sıralar eğim yüzeyine oturur
	# (eski çizimde sıralar ters eksende çatının dışına çubuk gibi taşıyordu)
	var half := (bw + 1.6) * 0.5
	var slope := atan2(rh, half)
	for side in [-1.0, 1.0]:
		for q in range(1, 5):
			var u := q / 5.0
			_det(T, Vector3(side * half * (1.0 - u), top + 0.2 + rh * u + 0.06, 0), Vector3(0.12, 0.07, bd + 1.6), ROW, Vector3(0, 0, side * rad_to_deg(slope)))
	if rng.randf() < 0.6:   # saçak altında kuruyan balıklar
		_det(T, Vector3(0, top - 0.4, -bd * 0.5 - 0.7), Vector3(bw * 0.6, 0.04, 0.04), TIM)
		var k2 := -bw * 0.28
		while k2 < bw * 0.28:
			_det(T, Vector3(k2, top - 0.75, -bd * 0.5 - 0.7), Vector3(0.12, 0.6, 0.05), FISH)
			k2 += 0.35
	if rng.randf() < 0.5:   # duvara asılı balık ağı
		_det(T, Vector3(-bw * 0.25, 1.6, -bd * 0.5 - 0.07), Vector3(2.2, 1.8, 0.02), NET)
	for q in rng.randi_range(1, 2):   # kapı önünde sepet
		T["d"].add("cyl", Vector3(rng.randf_range(-bw * 0.4, bw * 0.4), 0.3, -bd * 0.5 - 0.6), Vector3(0.7, 0.6, 0.7), BASKET, Vector3.ZERO, 8)
	# kapı: sürgülü tahta kapı + üst kiriş + eşik
	_det(T, Vector3(0, 0.5 + 1.1, -bd * 0.5 - 0.05), Vector3(1.4, 2.2, 0.08), TIM)
	for i in 3:
		_det(T, Vector3(-0.47 + i * 0.47, 0.5 + 1.1, -bd * 0.5 - 0.1), Vector3(0.04, 2.1, 0.03), DARK)
	_det(T, Vector3(0, 0.5 + 2.35, -bd * 0.5 - 0.1), Vector3(1.8, 0.2, 0.18), TIM)
	_det(T, Vector3(0, 0.55, -bd * 0.5 - 0.35), Vector3(1.8, 0.1, 0.6), PLINTH)
	return [bw + 1.8, bd + 2.2, hgt + 0.5, top + 0.2 + rh]

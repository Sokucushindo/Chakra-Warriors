extends RefCounted
## Karlı ahşap evler (Tetsu no Kuni köyü + kar biyomu mezraları): şablon ev seti (2026-12-09). Builder._house_body kancası:
## b.house(..., "snow", ...) buraya gelir. Görünüş VillageStyles.snow_house'un birebir aktarımı (taş kaide, koyu ahşap gövde,
## köşe dikmeleri, dik çatı + kalın kar örtüsü, saçak buzları, yan duvara dayalı odun yığını, kar yığını). Şablona alınma nedeni:
## bina yıkımı (WorldDamage) yalnız şablonla kurulan evleri tanıyor; Tetsu evleri tek tek çizildiği için yıkılmıyordu (Discord).
## Ön -Z, taban y = 0; duvar / çatı rengi örnekten (MultiMesh), ayrıntı kendi renginde.
const KI = preload("res://scripts/world/kiri_b/houses.gd")

const STONE := Color(0.5, 0.5, 0.52)
const POST := Color(0.3, 0.21, 0.14)
const GLOW := Color(0.95, 0.82, 0.5)
const DARK := Color(0.2, 0.25, 0.32)
const SNOW := Color(0.95, 0.97, 1.0)
const ICE := Color(0.85, 0.92, 1.0)
const LOGS := Color(0.45, 0.32, 0.2)
const W := Color(0.95, 0.95, 0.95)
const R := Color(1, 1, 1)
const ROOF := Color(0.3, 0.25, 0.22)

## [ad, [genişlik, derinlik, kat]]
const TYPES := [
	["kulube", [8.0, 7.0, 1]], ["ev", [10.0, 8.0, 1]], ["genis_ev", [13.0, 11.0, 1]], ["iki_kat_dar", [10.0, 9.0, 2]],
	["iki_kat", [12.0, 10.0, 2]], ["iki_kat_genis", [14.0, 11.5, 2]], ["konak", [16.0, 12.5, 2]], ["buyuk_konak", [18.0, 14.0, 2]],
]

static var templates: Array = []
static var _mx := Mutex.new()


static func house_body(b, x: float, n: float, wdt: float, dep: float, floors: int, yaw: float, rng: RandomNumberGenerator) -> bool:
	ensure()
	var fl := mini(floors, 2)
	var ti := 0
	var best := -1.0
	for i in TYPES.size():
		var d: Array = TYPES[i][1]
		if float(d[0]) > wdt + 0.5 or float(d[1]) > dep + 0.5:
			continue
		var sc := float(d[0]) * float(d[1]) + (100.0 if int(d[2]) == fl else 0.0) + rng.randf() * 10.0
		if sc > best:
			best = sc
			ti = i
	var wood := Color(0.48, 0.34, 0.22).darkened(rng.randf_range(0.0, 0.2))
	var t: Dictionary = templates[ti]
	_placer(b).sadd(b.w(Vector3(x, 0, n)), yaw, wood, ROOF, ti, int(t["dti"]))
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
			rng.seed = 7700 + i * 29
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
		kp.sadd(b.w(Vector3(x + (k % 4 - 1.5) * 24.0, 0, n + (k / 4) * 26.0 * -dn)), 0.0 if dn < 0.0 else 180.0, Color(0.44, 0.31, 0.2), ROOF, k, int(templates[k]["dti"]))
		print("SB tur %d %s w %.1f d %.1f h %.1f ucgen %d" % [k, TYPES[k][0], templates[k]["w"], templates[k]["d"], templates[k]["h"], templates[k]["tris"]])
	kp.preview_meshes()


static func _det(T: Dictionary, p: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
	T["d"].add("box", p, s, col, rot)


## VillageStyles.snow_house aktarımı (şablon uzayı: x = -lx, z = ln; ön yüz z = -dep/2)
static func _house(T: Dictionary, wdt: float, dep: float, floors: int) -> Array:
	var rng: RandomNumberGenerator = T["rng"]
	var hgt := floors * 3.8
	T["w"].add("box", Vector3(0, 0.4, 0), Vector3(wdt + 0.4, 0.8, dep + 0.4), STONE)
	T["w"].add("box", Vector3(0, hgt * 0.5 + 0.8, 0), Vector3(wdt, hgt, dep), W)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_det(T, Vector3(sx * wdt * 0.5, hgt * 0.5 + 0.8, sz * dep * 0.5), Vector3(0.4, hgt, 0.4), POST)
	var cnt := maxi(1, int(wdt / 3.0))
	for f in floors:
		for k in cnt:
			var lx := -wdt * 0.5 + (k + 0.5) * wdt / cnt
			if f == 0 and absf(lx) < 1.2:
				continue   # kapı yeri
			_det(T, Vector3(lx, f * 3.8 + 2.6, -dep * 0.5 - 0.05), Vector3(1.2, 1.2, 0.2), GLOW if rng.randf() < 0.4 else DARK)
	# dik çatı + üstünde kalın kar + saçak buzları
	T["r"].add("prism", Vector3(0, hgt + 0.8 + 2.1, 0), Vector3(wdt + 2.2, 4.2, dep + 1.6), R)
	T["d"].add("prism", Vector3(0, hgt + 1.15 + 2.0, 0), Vector3(wdt + 2.4, 4.0, dep + 1.8), SNOW)
	for k in 6:
		T["d"].add("cone", Vector3(-wdt * 0.5 + k * wdt / 5.0, hgt + 0.45, -dep * 0.5 - 0.9), Vector3(0.25, 0.8, 0.25), ICE, Vector3(180, 0, 0), 5)
	# kapı: kalın tahta kanat + üst kiriş + kar sundurması
	_det(T, Vector3(0, 0.8 + 1.15, -dep * 0.5 - 0.06), Vector3(1.5, 2.3, 0.1), POST)
	for i in 3:
		_det(T, Vector3(-0.5 + i * 0.5, 0.8 + 1.15, -dep * 0.5 - 0.12), Vector3(0.05, 2.2, 0.03), Color(0.18, 0.13, 0.1))
	_det(T, Vector3(0, 0.8 + 2.45, -dep * 0.5 - 0.3), Vector3(2.2, 0.15, 0.7), POST)
	_det(T, Vector3(0, 0.8 + 2.58, -dep * 0.5 - 0.3), Vector3(2.2, 0.12, 0.7), SNOW)
	# yan duvara dayalı odun yığını + karşı yanda kar yığını
	_det(T, Vector3(-(wdt * 0.5 + 0.8), 0.8, 0), Vector3(1.2, 1.6, dep * 0.6), LOGS)
	for q in 4:
		T["d"].add("cyl", Vector3(-(wdt * 0.5 + 1.42), 0.3 + q * 0.38, rng.randf_range(-dep * 0.2, dep * 0.2)), Vector3(0.36, 1.0, 0.36), LOGS.darkened(0.15), Vector3(90, 0, 0), 6)
	T["d"].add("hemi", Vector3(wdt * 0.5 + 0.96, 0, 0), Vector3(3.0, 1.6, 3.0), SNOW, Vector3.ZERO, 10)
	return [wdt + 2.4, dep + 1.8, hgt + 0.8, hgt + 0.8 + 4.2]

extends RefCounted
## Kiri ekonomik kuşak — elle 3B (2026-12-05). Su ülkesinin geçimi: balıkçılık, tuz, pirinç, tersane.
##  - TUZLA (doğu dış kuşak): sığ buharlaştırma havuzları (ince su / beyaz tuz kabuğu), aralarında yürünür toprak setler,
##    kürek dayalı beyaz tuz yığınları, tahta su kanalı oluğu, tuz ambarı (köyün ev şablonu "ikiz silo / tonoz" village.gd'de)
##  - BALIK ÇİFTLİĞİ havuzları (kuzeydoğu, gölün yanı): taş kenarlı dikdörtgen havuzlar, besleme iskelesi, ağ çerçeveleri
##  - ÇELTİK (güneybatı / batı dış kuşak): FarmKit.paddy / field_lite (oyunun mevcut tarla sistemi), tarla kulübeleri village.gd'de
##  - TERSANE (göl güneydoğu kıyısı): kızak rampası, iskelet halinde tekne (kaburga), kereste yığınları, vinç direği
##  - SU ANTRENMAN GÖLETİ (antrenman alanının yanı): yuvarlak gölet (gerçek su: su üstünde yürüme çalışması), kazık hedefleri
## Yerleşim fonksiyonları köy yerel (x, n) alır; hepsi yolları (Game.roads) ve korunan alanları atlayan çağıran tarafından konur.

const K = preload("res://scripts/world/kiri_b/kit.gd")

const SOIL := Color(0.46, 0.4, 0.3)
const BUND := Color(0.52, 0.46, 0.34)
const BRINE := Color(0.58, 0.68, 0.72)
const SALT := Color(0.93, 0.93, 0.92)
const STONE := Color(0.62, 0.62, 0.62)
const WOOD := Color(0.46, 0.34, 0.24)
const WOOD_D := Color(0.3, 0.22, 0.16)
const NET := Color(0.34, 0.36, 0.3)
const FK = preload("res://scripts/world/farm_kit.gd")
const POND := Color(0.24, 0.42, 0.44)


## Çeltik parseli (oyunun tarla sistemi: yakında ayrıntılı paddy, uzakta field_lite)
static func paddy(b, x: float, n: float, yaw: float, w: float, d: float, rng: RandomNumberGenerator, rich: bool) -> void:
	if rich:
		await FK.paddy(b, x, n, yaw, w, d, rng, true)
	else:
		FK.field_lite(b, x, n, yaw, w, d, rng, 0)


## Tersane: kızak rampası (göle iner), kaburgalı yarım tekne, kereste yığını, vinç direği + makara
static func shipyard(b, x: float, n: float, yaw: float, rng: RandomNumberGenerator) -> void:
	var c := K.ctx(b, x, n, yaw)
	# kızak: iki ray + traversler (göle doğru +f)
	for s in [-1.0, 1.0]:
		K.box(c, Vector3(s * 2.2, 0.25, 6.0), Vector3(0.5, 0.5, 28.0), WOOD_D, 0.0, true)
	for k in 10:
		K.prim(c, "box", Vector3(0, 0.08, -7.0 + k * 2.8), Vector3(5.6, 0.16, 0.5), WOOD)
	# iskelet tekne (omurga + kaburgalar)
	K.box(c, Vector3(0, 0.9, -1.0), Vector3(0.4, 0.4, 14.0), WOOD, 0.0, true)
	for k in 9:
		var f := -7.0 + k * 1.6
		var wdt := 3.2 * sin(PI * (k + 0.5) / 9.0) + 0.4
		for s in [-1.0, 1.0]:
			K.rod(c, Vector3(0, 0.9, f), Vector3(s * wdt * 0.5, 2.6, f), 0.09, WOOD.lightened(0.08), 5)
		K.prim(c, "box", Vector3(0, 2.6, f), Vector3(wdt, 0.12, 0.14), WOOD)
	for s in [-1.0, 1.0]:   # destek payandaları
		for k in 3:
			K.rod(c, Vector3(s * 3.4, 0.0, -5.0 + k * 4.5), Vector3(s * 1.4, 2.0, -5.0 + k * 4.5), 0.1, WOOD_D, 5, true)
	# kereste yığını
	for k in 4:
		for j in 3 - k % 2:
			K.cyl(c, Vector3(-7.0 + j * 0.5 + (k % 2) * 0.25, 0.25 + k * 0.42, -6.0), 0.45, 6.0, WOOD.lightened(0.12), 6, false)
	# vinç direği + kol + makara ipi
	K.cyl(c, Vector3(5.0, 4.5, -3.0), 0.5, 9.0, WOOD_D, 8, true)
	K.rod(c, Vector3(5.0, 8.6, -3.0), Vector3(0.5, 8.0, -1.0), 0.16, WOOD_D, 6)
	K.rod(c, Vector3(0.5, 8.0, -1.0), Vector3(0.5, 3.2, -1.0), 0.03, Color(0.7, 0.62, 0.46), 4)
	K.prim(c, "box", Vector3(0.5, 3.0, -1.0), Vector3(0.6, 0.4, 0.6), Color(0.4, 0.4, 0.42))


## Su antrenman göleti: yuvarlak gölet (gerçek su), kenar taşları, ortada su üstü kazık hedefleri
static func training_pond(b, x: float, n: float, r: float, rng: RandomNumberGenerator) -> void:
	var c := K.ctx(b, x, n, 0.0)
	K.lathe(c, Vector3(0, 0.03, 0), [Vector2(r, 0.0), Vector2(0.0, 0.0)], POND.darkened(0.4), 32, false)
	b._grass_clear(K.wp(c, Vector3.ZERO), Vector3(r * 2.2, 0.1, r * 2.2), 0.0)
	var seg := 40
	for k in seg:   # kenar taşları (yuvarlak kaya; katı)
		var a := 360.0 * k / seg
		var p := K.P(a, r + 0.6, 0.0)
		var s := rng.randf_range(0.9, 1.6)
		K.prim(c, "sphere", p + Vector3(0, s * 0.2, 0), Vector3(s * 1.4, s * 0.7, s * 1.2), STONE.darkened(rng.randf() * 0.15), Vector3(0, rng.randf() * 180.0, 0), 7)
	K.arc(c, 0.0, 360.0, r + 0.1, r + 1.1, 0.0, 0.35, STONE, 9.0, true)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	cm.radial_segments = 40
	mi.mesh = cm
	mi.material_override = WaterWaves.flat_water_mat(Color(0.22, 0.46, 0.56, 0.84))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 900.0
	b.root.add_child(mi)
	mi.global_position = K.wp(c, Vector3(0, 0.3, 0))
	Game.add_water_mesh(mi, Vector2(r * 2.0, r * 2.0), true)
	for k in 6:   # su üstünde kazıklar (zıplama / denge)
		var a := 60.0 * k + 15.0
		var p := K.P(a, r * rng.randf_range(0.3, 0.7), 0.0)
		var h := rng.randf_range(0.8, 1.6)
		K.cyl(c, p + Vector3(0, h * 0.5, 0), 0.6, h, WOOD_D, 8, true)

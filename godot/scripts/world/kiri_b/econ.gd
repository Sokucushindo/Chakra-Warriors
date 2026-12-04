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


## Tuz havuzu bloğu: w x d, 3 x 2 havuz (yaw derece); her havuz ya parlak sığ su ya beyaz tuz kabuğu, setler katı (yürünür, 0.35 m)
static func salt_block(b, x: float, n: float, yaw: float, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var c := K.ctx(b, x, n, yaw)
	var nx := 3
	var nz := 2
	var cw := w / nx
	var cd := d / nz
	K.prim(c, "box", Vector3(0, 0.02, 0), Vector3(w + 1.0, 0.04, d + 1.0), SOIL)
	b._grass_clear(K.wp(c, Vector3.ZERO), Vector3(w + 1.4, 0.1, d + 1.4), -yaw)
	for i in nx:
		for j in nz:
			var p := Vector3(-w * 0.5 + (i + 0.5) * cw, 0.0, -d * 0.5 + (j + 0.5) * cd)
			var dry := rng.randf() < 0.45
			K.prim(c, "box", p + Vector3(0, 0.08, 0), Vector3(cw - 1.0, 0.04, cd - 1.0), SALT.darkened(rng.randf() * 0.06) if dry else BRINE.lightened(rng.randf() * 0.12))
			if dry:   # kürekle toplanmış tuz yığınları + dayalı kürek
				for k in rng.randi_range(1, 3):
					var q := p + Vector3(rng.randf_range(-cw * 0.3, cw * 0.3), 0.08, rng.randf_range(-cd * 0.3, cd * 0.3))
					var s := rng.randf_range(0.9, 1.6)
					K.prim(c, "cone", q + Vector3(0, s * 0.35, 0), Vector3(s * 1.6, s * 0.7, s * 1.6), SALT, Vector3.ZERO, 9)
				var tq := p + Vector3(cw * 0.3, 0.0, -cd * 0.3)
				K.rod(c, tq, tq + Vector3(0.3, 1.5, 0.2), 0.04, WOOD_D, 4)
				K.prim(c, "box", tq + Vector3(0.0, 0.08, -0.05), Vector3(0.4, 0.05, 0.3), WOOD)
	# setler (dış + iç ızgara), katı
	for i in nx + 1:
		K.box(c, Vector3(-w * 0.5 + i * cw, 0.17, 0), Vector3(0.9, 0.35, d + 0.9), BUND, 0.0, true, 0.0, 0.0)
	for j in nz + 1:
		K.box(c, Vector3(0, 0.17, -d * 0.5 + j * cd), Vector3(w + 0.9, 0.35, 0.9), BUND, 0.0, true, 0.0, 0.0)
	# tahta besleme oluğu (havuz dizisinin kuzey kenarı boyunca, sehpalı)
	K.box(c, Vector3(0, 0.75, -d * 0.5 - 1.2), Vector3(w, 0.3, 0.6), WOOD, 0.0, false)
	K.prim(c, "box", Vector3(0, 0.88, -d * 0.5 - 1.2), Vector3(w - 0.2, 0.04, 0.4), BRINE)
	var k2 := -w * 0.5 + 1.0
	while k2 < w * 0.5:
		K.box(c, Vector3(k2, 0.3, -d * 0.5 - 1.2), Vector3(0.16, 0.6, 0.6), WOOD_D, 0.0, true)
		k2 += 3.0


## Balık çiftliği havuzu: taş kenarlı dikdörtgen gölet (gerçek su), ortasına uzanan besleme iskelesi, köşede ağ çerçevesi
static func fish_pond(b, x: float, n: float, yaw: float, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var c := K.ctx(b, x, n, yaw)
	K.prim(c, "box", Vector3(0, 0.03, 0), Vector3(w, 0.04, d), POND.darkened(0.35))
	b._grass_clear(K.wp(c, Vector3.ZERO), Vector3(w + 2.0, 0.1, d + 2.0), -yaw)
	for s in [-1.0, 1.0]:
		K.box(c, Vector3(s * (w * 0.5 + 0.4), 0.2, 0), Vector3(0.8, 0.4, d + 1.6), STONE, 0.0, true, 0.0, 0.0)
		K.box(c, Vector3(0, 0.2, s * (d * 0.5 + 0.4)), Vector3(w, 0.4, 0.8), STONE, 0.0, true, 0.0, 0.0)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, d)
	mi.mesh = pm
	mi.material_override = WaterWaves.flat_water_mat(Color(0.24, 0.44, 0.46, 0.82))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 900.0
	b.root.add_child(mi)
	mi.global_position = K.wp(c, Vector3(0, 0.25, 0))
	mi.rotation.y = deg_to_rad(-yaw)
	Game.add_water_mesh(mi, Vector2(w, d))
	# besleme iskelesi
	K.box(c, Vector3(0, 0.42, -d * 0.25), Vector3(1.6, 0.16, d * 0.5 + 0.4), WOOD, 0.0, true)
	var f := -d * 0.5
	while f < 0.0:
		for s in [-0.7, 0.7]:
			K.cyl(c, Vector3(s, 0.2, f), 0.18, 0.5, WOOD_D, 5, false)
		f += 2.5
	K.cyl(c, Vector3(0.0, 0.9, -1.0), 0.8, 0.9, WOOD, 8, true)   # yem kovası
	# ağ çerçevesi
	var np := Vector3(w * 0.5 + 2.6, 0.0, d * 0.25)
	for s in [-1.0, 1.0]:
		K.rod(c, np + Vector3(0, 0, s * 1.5), np + Vector3(0, 2.4, s * 1.5), 0.07, WOOD_D, 5, true)
	K.rod(c, np + Vector3(0, 2.3, -1.6), np + Vector3(0, 2.3, 1.6), 0.05, WOOD_D, 4)
	K.prim(c, "box", np + Vector3(0, 1.4, 0), Vector3(0.04, 1.7, 2.9), NET)
	if rng.randf() < 0.6:
		K.prim(c, "box", Vector3(-w * 0.5 + 1.5, 0.27, d * 0.3), Vector3(2.4, 0.1, 1.0), WOOD.lightened(0.1), Vector3(0, 20, 0))   # sal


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

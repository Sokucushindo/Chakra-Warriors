extends RefCounted
## Kirigakure Chūnin Sınavı arenası — elle 3B (2026-12-05). Kiri mimarisinin arenası (anime Kiri: pembe-gri tuğla silindir gövdeler,
## yatay yarık pencere sıraları, mavi / mor taşkın kiremit bilezikler, borular ve su depoları, sis):
##  - dışta dev TUĞLA DAVUL duvar (r 76-78.4, 24 m): derz çizgileri, kat kat yarık pencereler, üstte taşkın mavi kiremit bilezik,
##    aralıklarla dikey iniş boruları ve duvar tepesinde su depoları
##  - içte sahayı çevreleyen alçak taş duvar + SU KANALI halkası (saha kenarı; Kiri: suyla çevrili dövüş alanı), taş saha döşemesi
##  - 6 basamaklı tribün (Exams.spawn_audience ile aynı ölçü: basamak ortası r 60.2 + 2.4 t, üst y 9.8 + 1.6 t)
##  - Kage tarafında (kdir) iki yuvarlak kule arasında KAGE LOCASI: sahaya taşan yükseltilmiş platform, mor kiremit yuvarlak saçak,
##    iki koltuk (Stadium.mark_kage_box ile işaretli), arkada merdiven kulesi
##  - karşıda giriş tüneli + iki tuğla kule kapı + 霧 levhası
## Oyun ayak izi eski Stadium.build ile aynı: saha r 58 (düz, y ~0.06), dış duvar r 78, yapı alanı 92 içinde.
## Çerçeve: kit ctx(yaw = kdir) -> a = 0 Kage locası yönü, a = 180 giriş.

const K = preload("res://scripts/world/kiri_b/kit.gd")

const BRICK := Color(0.78, 0.69, 0.68)
const BRICK_D := Color(0.64, 0.56, 0.56)
const BRICK2 := Color(0.74, 0.72, 0.78)
const STONE := Color(0.66, 0.66, 0.66)
const STONE_L := Color(0.76, 0.76, 0.76)
const FIELD := Color(0.6, 0.6, 0.56)
const FIELD_D := Color(0.52, 0.53, 0.5)
const WATER := Color(0.3, 0.5, 0.58)
const BLUE := Color(0.36, 0.44, 0.72)
const BLUE_D := Color(0.26, 0.32, 0.54)
const PURPLE := Color(0.46, 0.33, 0.47)
const PURPLE_D := Color(0.32, 0.23, 0.34)
const SEAT := Color(0.2, 0.32, 0.5)
const DARK := Color(0.12, 0.11, 0.12)
const GLASS := Color(0.55, 0.72, 0.85)
const METAL := Color(0.62, 0.65, 0.68)
const WOOD := Color(0.42, 0.3, 0.22)
const R_FIELD := 58.0
const R_OUT0 := 76.0
const R_OUT1 := 78.4
const H_OUT := 24.0
const GATE := 5.0      # giriş yarım açı (derece)
const KAGE_A := 10.0   # Kage locası bölümünde tribün yok (yarım açı)


static func build(b, kdir: float, rng: RandomNumberGenerator) -> void:
	var c := K.ctx(b, 0.0, 0.0, kdir)
	_field(c)
	_inner(c)
	_stands(c)
	_outer(c, rng)
	_gate(c)
	_kage_box(c, rng)
	_plaza(c, rng)


static func _spans(a0: float, a1: float, gaps: Array) -> Array:
	var out := [[a0, a1]]
	for g in gaps:
		var nx := []
		for sp in out:
			if g[1] <= sp[0] or g[0] >= sp[1]:
				nx.append(sp)
				continue
			if g[0] > sp[0]:
				nx.append([sp[0], g[0]])
			if g[1] < sp[1]:
				nx.append([g[1], sp[1]])
		out = nx
	return out


# ------------------------------------------------------------------ saha: taş döşeme, merkez arması, kenarda su kanalı
static func _field(c: Dictionary) -> void:
	var b = c.b
	b._collide_cyl(K.wp(c, Vector3(0, 0.03, 0)), R_FIELD + 0.2, 0.06)
	K.lathe(c, Vector3.ZERO, [Vector2(R_FIELD - 3.4, 0.06), Vector2(0.0, 0.06)], FIELD, 64, false)
	# eş merkezli taş halkalar (döşeme derzi)
	for rr in [12.0, 26.0, 40.0]:
		K.lathe(c, Vector3.ZERO, [Vector2(rr + 0.35, 0.075), Vector2(rr - 0.35, 0.075)], FIELD_D, 48, false)
	for k in 12:
		var a := 30.0 * k
		K.prim(c, "box", K.P(a, 33.0, 0.075), Vector3(0.5, 0.02, 42.0), FIELD_D, Vector3(0, -a, 0))
	# merkez arması: koyu disk + açık halka + 霧
	K.lathe(c, Vector3.ZERO, [Vector2(7.0, 0.085), Vector2(0.0, 0.085)], Color(0.36, 0.42, 0.5), 32, false)
	K.lathe(c, Vector3.ZERO, [Vector2(6.0, 0.095), Vector2(5.2, 0.095)], STONE_L, 32, false)
	# su kanalı (r 54.6..57.4): taş bordür + su yüzü (görsel; 0.3 m sığ — sahaya basılır)
	K.lathe(c, Vector3.ZERO, [Vector2(R_FIELD - 0.6, 0.12), Vector2(R_FIELD - 3.4, 0.12)], WATER, 72, false)
	# kanal üstünde beş taş geçit (giriş a = 180 + 45, 135, 225, 315): bordürde geçit boşluğu, geçit yüzü sahayla aynı
	# seviyede (basamak yok: oyuncu kanalı yürüyerek geçer, bordür yalnız geçit dışında katı)
	var br := [45.0, 135.0, 180.0, 225.0, 315.0]
	var gaps := []
	for a in br:
		gaps.append([a - 2.2, a + 2.2])
	for sp in _spans(-0.001, 360.0, gaps):
		K.arc(c, float(sp[0]), float(sp[1]), R_FIELD - 3.9, R_FIELD - 3.4, 0.0, 0.32, STONE_L, 6.0, true)
	for a in br:
		K.box(c, K.P(a, R_FIELD - 2.0, 0.08), Vector3(3.6, 0.16, 4.6), STONE, -a, false)
		for sx in [-1.0, 1.0]:   # geçit kenar taşları (alçak, süs)
			K.prim(c, "box", K.P(a, R_FIELD - 2.0, 0.2) + Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * sx * 1.9, Vector3(0.3, 0.24, 4.6), STONE_L, Vector3(0, -a, 0))


# ------------------------------------------------------------------ iç duvar (saha kenarı, 9 m)
static func _inner(c: Dictionary) -> void:
	for sp in _spans(-180.0, 180.0, [[-180.0, -180.0 + GATE], [180.0 - GATE, 180.0]]):
		K.arc(c, float(sp[0]), float(sp[1]), R_FIELD - 0.6, R_FIELD + 1.4, 0.0, 9.0, STONE, 5.0, true, STONE_L, STONE)
	# taç kuşağı + derz
	for sp in _spans(-180.0, 180.0, [[-180.0, -180.0 + GATE], [180.0 - GATE, 180.0]]):
		K.arc(c, float(sp[0]), float(sp[1]), R_FIELD - 0.9, R_FIELD - 0.6, 8.4, 9.0, STONE_L, 5.0, false)
		K.arc(c, float(sp[0]), float(sp[1]), R_FIELD - 0.66, R_FIELD - 0.6, 3.0, 3.12, STONE.darkened(0.15), 5.0, false)
		K.arc(c, float(sp[0]), float(sp[1]), R_FIELD - 0.66, R_FIELD - 0.6, 6.0, 6.12, STONE.darkened(0.15), 5.0, false)


# ------------------------------------------------------------------ tribün
static func _stands(c: Dictionary) -> void:
	var gaps := [[-KAGE_A, KAGE_A], [180.0 - GATE - 2.0, 180.0 + GATE + 2.0]]
	for t in 6:
		var r0 := R_FIELD + 1.0 + t * 2.4
		var top := 9.8 + 1.6 * t
		for sp in _spans(-180.0 + 0.001, 180.0, gaps + [[-180.0, -180.0 + GATE + 2.0]]):
			K.arc(c, float(sp[0]), float(sp[1]), r0, r0 + 2.4, top - 1.6 if t > 0 else 8.6, top, BRICK2.lightened(0.06) if t % 2 == 0 else BRICK2, 5.0, true, STONE_L, BRICK2.darkened(0.12))
			# oturma bandı (mavi ahşap oturak)
			K.arc(c, float(sp[0]) + 0.4, float(sp[1]) - 0.4, r0 + 0.3, r0 + 1.0, top, top + 0.35, SEAT, 5.0, false)
	# tribün arkası ile dış duvar arası dolgu (tribünün altı) — en üst basamak dış duvara yaslanır
	for sp in _spans(-180.0 + 0.001, 180.0, gaps + [[-180.0, -180.0 + GATE + 2.0]]):
		K.arc(c, float(sp[0]), float(sp[1]), R_FIELD + 15.4, R_OUT0, 0.0, 17.8, BRICK2.darkened(0.08), 5.0, true, STONE_L)


# ------------------------------------------------------------------ dış davul duvar
static func _outer(c: Dictionary, rng: RandomNumberGenerator) -> void:
	for sp in _spans(-180.0, 180.0, [[-180.0, -180.0 + GATE], [180.0 - GATE, 180.0]]):
		var a0 := float(sp[0])
		var a1 := float(sp[1])
		K.arc(c, a0, a1, R_OUT0, R_OUT1, 0.0, H_OUT, BRICK, 4.0, true, STONE_L, BRICK2.darkened(0.08))
		# derz kuşakları (dış yüz)
		var y := 2.0
		while y < H_OUT - 1.0:
			K.arc(c, a0, a1, R_OUT1, R_OUT1 + 0.04, y, y + 0.12, BRICK_D, 4.0, false)
			y += 2.0
		# taşkın mavi kiremit bilezik (üst) + alt kenarı
		K.arc(c, a0, a1, R_OUT0 - 0.4, R_OUT1 + 1.4, H_OUT, H_OUT + 0.5, BLUE_D, 4.0, true, BLUE)
		K.arc(c, a0, a1, R_OUT1 + 0.4, R_OUT1 + 1.2, H_OUT + 0.5, H_OUT + 1.6, BLUE, 4.0, false, BLUE.lightened(0.08))
		K.arc(c, a0, a1, R_OUT0 - 0.4, R_OUT0 + 0.2, H_OUT + 0.5, H_OUT + 1.5, STONE_L, 4.0, true)
		# taş taban
		K.arc(c, a0, a1, R_OUT1, R_OUT1 + 0.5, 0.0, 1.4, STONE, 4.0, false)
	# yarık pencere sıraları (dış yüz)
	for k in 90:
		var a := 4.0 * k + 2.0
		if absf(wrapf(a - 180.0, -180.0, 180.0)) < GATE + 8.0:
			continue
		for f in 5:
			var yy := 4.0 + f * 4.0
			if (k + f) % 3 == 2:
				continue
			K.prim(c, "box", K.P(a, R_OUT1 + 0.04, yy), Vector3(2.4, 0.55, 0.06), DARK if (k + f) % 5 != 0 else GLASS, Vector3(0, -a, 0))
	# dikey iniş boruları + kelepçe
	for k in 12:
		var a := 30.0 * k + 15.0
		if absf(wrapf(a - 180.0, -180.0, 180.0)) < GATE + 10.0 or absf(wrapf(a, -180.0, 180.0)) < 20.0:
			continue
		var p0 := K.P(a, R_OUT1 + 0.45, 0.0)
		K.rod(c, p0, p0 + Vector3(0, H_OUT + 0.2, 0), 0.3, METAL, 6)
		for j in 6:
			K.prim(c, "box", K.P(a, R_OUT1 + 0.25, 2.0 + j * 3.8), Vector3(0.9, 0.16, 0.6), METAL.darkened(0.25), Vector3(0, -a, 0))
	# duvar tepesinde su depoları (ayaklı)
	for k in 6:
		var a := 60.0 * k + 30.0 + rng.randf_range(-6.0, 6.0)
		if absf(wrapf(a - 180.0, -180.0, 180.0)) < 25.0 or absf(wrapf(a, -180.0, 180.0)) < 25.0:
			continue
		var p := K.P(a, (R_OUT0 + R_OUT1) * 0.5, H_OUT + 0.5)
		for j in 4:
			var o := Vector3(cos(j * PI * 0.5) * 0.8, 0.0, sin(j * PI * 0.5) * 0.8)
			K.cyl(c, p + o + Vector3(0, 0.6, 0), 0.22, 1.2, METAL.darkened(0.25), 6, false)
		K.cyl(c, p + Vector3(0, 2.4, 0), 2.4, 2.4, METAL, 12, true)
		K.prim(c, "cone", p + Vector3(0, 3.9, 0), Vector3(2.5, 0.6, 2.5), METAL.darkened(0.2), Vector3.ZERO, 12)


# ------------------------------------------------------------------ giriş (a = 180): tünel + iki kule + levha
static func _gate(c: Dictionary) -> void:
	var b = c.b
	# tünel tavanı (dış duvar boşluğunun üstü) + tünel yan duvarları (tribün altı)
	K.arc(c, 180.0 - GATE, 180.0 + GATE, R_OUT0 - 0.4, R_OUT1, 7.0, H_OUT, BRICK, 2.0, true, STONE_L, BRICK2.darkened(0.08))
	K.arc(c, 180.0 - GATE, 180.0 + GATE, R_FIELD + 1.4, R_OUT0 - 0.4, 7.0, 17.8, BRICK2.darkened(0.1), 2.0, true, STONE_L)
	K.arc(c, 180.0 - GATE, 180.0 + GATE, R_OUT0 - 0.4, R_OUT1 + 1.4, H_OUT, H_OUT + 0.5, BLUE_D, 2.0, true, BLUE)
	var hw := sin(deg_to_rad(GATE)) * R_FIELD - 0.4
	for s in [-1.0, 1.0]:
		K.box(c, Vector3(s * (hw + 0.5), 3.5, R_FIELD + 9.0), Vector3(1.0, 7.0, 19.0), STONE, 0.0, true)
	K.prim(c, "box", Vector3(0, 0.05, R_FIELD + 10.0), Vector3(hw * 2.0, 0.1, 21.0), STONE)
	# kapı kuleleri (dış yüzde iki tuğla silindir + mavi bilezik + çalı)
	var gf := R_OUT1 + 3.0
	var gw := sin(deg_to_rad(GATE)) * R_OUT1 + 4.2
	for s in [-1.0, 1.0]:
		var p := Vector3(s * gw, 0.0, gf)
		var pc: Array = K.brick_prof(4.0, 3.8, 0.0, 28.0, 1.6, BRICK, BRICK_D, true)
		K.lathe(c, p, pc[0], BRICK, 20, true, pc[1])
		K.lathe(c, p, [Vector2(3.7, 27.8), Vector2(4.8, 28.0), Vector2(4.6, 29.2), Vector2(4.1, 29.6), Vector2(0.0, 29.6)], BLUE, 20, true)
		K.shrubs(c, p + Vector3(0, 29.6, 0), 3.0, 5, RandomNumberGenerator.new())
		for f in 6:
			K.prim(c, "box", p + K.P(180.0 - s * 25.0, 3.85, 6.0 + f * 3.6), Vector3(1.4, 0.5, 0.06), DARK, Vector3(0, -(180.0 - s * 25.0), 0))
	# levha (iki kule arasında, tünel ağzının üstü)
	K.box(c, Vector3(0, 10.0, gf - 1.4), Vector3(gw * 2.0 - 6.0, 2.6, 1.0), PURPLE_D, 0.0, true)
	K.box(c, Vector3(0, 11.6, gf - 1.4), Vector3(gw * 2.0 - 5.0, 0.6, 1.6), PURPLE, 0.0, false)
	b.kanji(K.bl(c, Vector3(0, 10.0, gf - 0.85)), "霧の試験場", 1.4, Color(0.95, 0.96, 1.0), float(c.yaw))


# ------------------------------------------------------------------ Kage locası (a = 0)
static func _kage_box(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var b = c.b
	var py := 13.6            # platform üstü
	var f0 := -(R_FIELD + 0.4)   # sahaya taşan ön kenar (f eksi = Kage tarafı)
	var f1 := -(R_FIELD + 9.0)
	var hw := 7.0
	# platform (taş döşeme) + ön ve yan korkuluk
	K.box(c, Vector3(0, py - 0.35, (f0 + f1) * 0.5), Vector3(hw * 2.0, 0.7, f0 - f1), STONE, 0.0, true)
	K.box(c, Vector3(0, py + 0.5, f0 - 0.15), Vector3(hw * 2.0, 1.0, 0.3), BRICK2, 0.0, true)
	K.box(c, Vector3(0, py + 1.05, f0 - 0.15), Vector3(hw * 2.0 + 0.2, 0.12, 0.45), STONE_L, 0.0, false)
	for s in [-1.0, 1.0]:
		K.box(c, Vector3(s * (hw - 0.15), py + 0.5, (f0 + f1) * 0.5), Vector3(0.3, 1.0, f0 - f1), BRICK2, 0.0, true)
	# locanın altı ve arkası dolu tuğla kütle (tribün boşluğu; içi görünmesin)
	K.arc(c, -KAGE_A, KAGE_A, R_FIELD + 1.4, R_FIELD + 8.8, 0.0, py - 0.7, BRICK2.darkened(0.04), 5.0, true, STONE_L)
	K.arc(c, -KAGE_A, KAGE_A, R_FIELD + 8.8, R_OUT0, 0.0, 17.8, BRICK2.darkened(0.08), 5.0, true, STONE_L)
	# iki koltuk (yüksek arkalıklı, mavi minder) — sahaya bakar (+f)
	var seats: Array = []
	for s in [-1.0, 1.0]:
		var sp := Vector3(s * 2.0, py, f0 - 3.2)
		K.box(c, sp + Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 1.3), WOOD, 0.0, true)
		K.box(c, sp + Vector3(0, 0.98, 0.05), Vector3(1.2, 0.16, 1.1), SEAT, 0.0, false)
		K.box(c, sp + Vector3(0, 1.75, -0.6), Vector3(1.4, 2.0, 0.24), WOOD, 0.0, true)
		K.box(c, sp + Vector3(0, 1.9, -0.45), Vector3(1.1, 1.5, 0.08), SEAT, 0.0, false)
		for t in [-1.0, 1.0]:
			K.box(c, sp + Vector3(t * 0.72, 1.25, 0.0), Vector3(0.14, 0.12, 1.2), WOOD.darkened(0.2), 0.0, false)
		seats.append(K.wp(c, sp + Vector3(0, 0.5, 0)))
	K.box(c, Vector3(0, py + 0.35, f0 - 3.0), Vector3(0.9, 0.7, 0.9), WOOD.darkened(0.15), 0.0, true)   # arada küçük masa
	# yuvarlak mor saçak (Mizukage binasının etek çatısının küçüğü) + dört direk
	var rc := Vector3(0, py, (f0 + f1) * 0.5)
	for k in 4:
		var u := -hw + 0.5 + (hw * 2.0 - 1.0) * float(k % 2)
		var f := f0 - 0.6 if k < 2 else f1 + 0.6
		K.cyl(c, Vector3(u, py + 2.6, f), 0.4, 5.2, STONE_L, 8, true)
	K.lathe(c, rc + Vector3(0, 5.1, 0), [Vector2(0.0, 0.0), Vector2(8.6, -0.5), Vector2(9.0, 0.0), Vector2(8.2, 0.6), Vector2(4.0, 2.0), Vector2(1.0, 2.4), Vector2(0.0, 2.4)],
		PURPLE, 24, true, [PURPLE_D, PURPLE_D, PURPLE_D, PURPLE, PURPLE, PURPLE, PURPLE], 0.95, 0.65)
	K.prim(c, "cyl", rc + Vector3(0, 5.9, 0), Vector3(15.6, 0.08, 10.8), PURPLE_D, Vector3.ZERO, 24)
	# arka: merdiven kulesi (dış duvara kadar) + platforma kapı
	var tc := Vector3(0, 0, f1 - 4.2)
	var pc: Array = K.brick_prof(5.0, 5.0, 0.0, py + 9.0, 1.6, BRICK, BRICK_D, true)
	K.lathe(c, tc, pc[0], BRICK, 24, true, pc[1])
	K.lathe(c, tc, [Vector2(4.8, py + 8.8), Vector2(6.0, py + 9.0), Vector2(5.8, py + 10.2), Vector2(5.2, py + 10.6), Vector2(0.0, py + 10.6)], PURPLE, 24, true)
	K.shrubs(c, tc + Vector3(0, py + 10.6, 0), 4.0, 6, rng)
	K.prim(c, "box", tc + K.P(180.0, 5.03, py + 1.3), Vector3(1.8, 2.6, 0.06), DARK)
	for f in 5:
		K.prim(c, "box", tc + K.P(90.0, 5.03, 3.0 + f * 3.4), Vector3(1.2, 0.5, 0.06), DARK, Vector3(0, -90, 0))
		K.prim(c, "box", tc + K.P(270.0, 5.03, 3.0 + f * 3.4), Vector3(1.2, 0.5, 0.06), DARK, Vector3(0, -270, 0))
	# yan kuleler (locayı iki yandan çerçeveler, ref: kule çiftleri)
	for s in [-1.0, 1.0]:
		var sc := K.P(s * KAGE_A, R_FIELD + 8.0, 0.0)
		var sp2: Array = K.brick_prof(3.2, 3.0, 0.0, 22.0, 1.6, BRICK2, BRICK2.darkened(0.15), true)
		K.lathe(c, sc, sp2[0], BRICK2, 18, true, sp2[1])
		K.lathe(c, sc, [Vector2(2.9, 21.8), Vector2(4.0, 22.0), Vector2(3.8, 23.0), Vector2(2.4, 24.6), Vector2(0.0, 24.8)], BLUE, 18, true)
		for f in 4:
			K.prim(c, "box", sc + K.P(180.0, 3.14, 5.0 + f * 4.0), Vector3(1.1, 0.5, 0.06), DARK)
	# işaret: dünya konumu + sahaya bakış + iki koltuk
	Stadium.mark_kage_box(b, K.wp(c, Vector3(0, py, (f0 + f1) * 0.5)), K.wp(c, Vector3.ZERO), seats, "kiri")


# ------------------------------------------------------------------ çevre meydanı: taş döşeme halkası, fenerler, ağaçlar (yalnız görsel)
static func _plaza(c: Dictionary, rng: RandomNumberGenerator) -> void:
	K.lathe(c, Vector3.ZERO, [Vector2(R_OUT1 + 12.0, 0.04), Vector2(R_OUT1 + 0.4, 0.04)], STONE.darkened(0.05), 64, false)
	for k in 16:
		var a := 22.5 * k + 11.25
		if absf(wrapf(a - 180.0, -180.0, 180.0)) < 12.0:
			continue
		var p := K.P(a, R_OUT1 + 8.0, 0.0)
		K.cyl(c, p + Vector3(0, 1.6, 0), 0.3, 3.2, METAL.darkened(0.3), 6, true)
		K.prim(c, "cyl", p + Vector3(0, 3.5, 0), Vector3(0.8, 0.9, 0.8), Color(0.95, 0.9, 0.7), Vector3.ZERO, 8)
		K.prim(c, "cone", p + Vector3(0, 4.15, 0), Vector3(1.1, 0.4, 1.1), BLUE_D, Vector3.ZERO, 8)
	for k in 10:
		var a := 36.0 * k + rng.randf_range(4.0, 30.0)
		if absf(wrapf(a - 180.0, -180.0, 180.0)) < 18.0:
			continue
		var p := K.P(a, R_OUT1 + 6.0, 0.0)
		var lp := K.bl(c, p)
		c.b.tree(lp.x, lp.z, rng.randf_range(0.8, 1.05), rng, 0.0)

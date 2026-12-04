extends RefCounted
## Mizukage binası — elle 3B (2026-12-05). Kaynak: köyler/Current_Kirigakure.webp (anime, Mizukage binası önden) + _tmp/kref/kiri_ref.jpg
## (anime + renkli manga havadan). Ortak tasarım:
##  - geniş TUĞLA KAİDE (teras) ön yüzünde büyük KEMERLİ TÜNEL ağzı (taş kemer taşları), sol alt duvarda ikinci küçük tünel
##  - kaidenin yanlarından terasa çapraz tırmanan rampa duvarları (ref sağdaki uzun çapraz duvar)
##  - terasın üstünde beyaz-gri tuğla geniş DAVUL gövde: alt kuşakta yuvarlak lomboz sırası, önde yuvarlak arma
##  - davulun üstünde dışa taşan MOR kiremit etek, onun üstünde cam pencere şeridi (kafes kayıtlı), en üstte ikinci mor etek çatı
## Oyun noktaları (eski kiri() ile aynı, köy yerel): kapı (0, -50) KageHall.door; meydan önü -52; arka bahçe Builder.rot(0, 45, 20).
## Yerel çerçeve (kit): u doğu, f güney (ön), y yukarı. Kaide önü f = +48 (köy n = -48), kapı noktası f = +50.

const K = preload("res://scripts/world/kiri_b/kit.gd")

const BRICK := Color(0.76, 0.66, 0.64)       # kaide: pembe-kahve tuğla (ref)
const BRICK_D := Color(0.62, 0.53, 0.52)
const WHITE := Color(0.88, 0.88, 0.9)        # davul: beyaz-gri tuğla
const WHITE_D := Color(0.74, 0.74, 0.78)
const PURPLE := Color(0.46, 0.33, 0.47)      # mor kiremit
const PURPLE_D := Color(0.34, 0.24, 0.36)
const PURPLE_U := Color(0.3, 0.22, 0.3)
const GLASS := Color(0.55, 0.72, 0.85)       # MB.WIN_KEY: gece yanar
const GLASS_D := Color(0.24, 0.3, 0.38)
const FRAME := Color(0.92, 0.93, 0.95)
const STONE := Color(0.7, 0.68, 0.66)
const PAVE := Color(0.7, 0.7, 0.7)
const DARK := Color(0.1, 0.09, 0.1)
const METAL := Color(0.6, 0.63, 0.66)

const HW := 52.0     # kaide yarı genişlik
const F0 := 48.0     # kaide ön yüzü
const F1 := -42.0    # kaide arka yüzü
const TH := 15.0     # teras yüksekliği
const DR := 32.0     # davul yarıçapı
const DC := Vector3(0, 0, -2.0)


static func build(b, x: float, n: float, dn: float) -> void:
	var c := K.ctx(b, x, n, 0.0 if dn < 0.0 else 180.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4407
	_base(c)
	_ramps(c)
	_drum(c, rng)
	_roofs(c)
	_roof_top(c, rng)


# ------------------------------------------------------------------ kaide + tüneller
static func _base(c: Dictionary) -> void:
	var fm := (F0 + F1) * 0.5
	var dp := F0 - F1
	K.box(c, Vector3(0, TH * 0.5, fm), Vector3(HW * 2.0, TH, dp), BRICK, 0.0, true, 0.0, 0.4)
	# taş taban kuşağı + üst kenar (teras korkuluğunun altı)
	K.box(c, Vector3(0, 0.6, fm), Vector3(HW * 2.0 + 0.6, 1.2, dp + 0.6), STONE, 0.0, false)
	K.box(c, Vector3(0, TH + 0.12, fm), Vector3(HW * 2.0 + 0.5, 0.24, dp + 0.5), STONE.lightened(0.08), 0.0, false)
	# tuğla derz çizgileri (ön + yanlar + arka): her 1.5 m
	var y := 2.2
	while y < TH - 0.3:
		K.prim(c, "box", Vector3(0, y, F0 + 0.03), Vector3(HW * 2.0, 0.07, 0.04), BRICK_D)
		K.prim(c, "box", Vector3(0, y, F1 - 0.03), Vector3(HW * 2.0, 0.07, 0.04), BRICK_D)
		for s in [-1.0, 1.0]:
			K.prim(c, "box", Vector3(s * (HW + 0.03), y, fm), Vector3(0.04, 0.07, dp), BRICK_D)
		y += 1.5
	# dikey derz (sıra atlamalı) — yalnız ön yüz, seyrek
	for row in 8:
		var yy := 1.45 + row * 1.5
		if yy > TH - 0.5:
			break
		var u := -HW + 3.0 + (1.5 if row % 2 == 1 else 0.0)
		while u < HW - 1.0:
			if absf(u) > 9.8 and absf(u + 38.0) > 5.0:
				K.prim(c, "box", Vector3(u, yy + 0.75, F0 + 0.03), Vector3(0.06, 1.4, 0.04), BRICK_D.lightened(0.06))
			u += 3.0
	# büyük kemerli tünel: koyu boşluk (dikdörtgen + yarım daire) + kemer taşları + eşik
	var aw := 16.0
	var ay := 5.0     # kemer başlangıcı (yarım dairenin merkezi)
	K.prim(c, "box", Vector3(0, ay * 0.5, F0 + 0.05), Vector3(aw, ay, 0.06), DARK)
	K.prim(c, "cyl", Vector3(0, ay, F0 + 0.05), Vector3(aw, 0.06, aw), DARK, Vector3(90, 0, 0), 24)
	K.prim(c, "box", Vector3(0, -0.05, F0 + 0.05), Vector3(aw, 0.1, 0.1), DARK)
	var nv := 15
	for k in nv:
		var t := PI * (k + 0.5) / nv
		var p := Vector3(-cos(t) * (aw * 0.5 + 0.8), ay + sin(t) * (aw * 0.5 + 0.8), F0 + 0.35)
		var cr := K.wp(c, p)
		var bas: Basis = (c.T as Transform3D).basis * Basis(Vector3(0, 0, 1), -(t - PI * 0.5))
		c.b._mb(cr, 2.0).add_soft(cr, Vector3(1.5, 1.8, 0.7), 0.12, STONE.lightened(0.05), bas, 1)
	for s in [-1.0, 1.0]:   # kemer ayakları (taş sövelər)
		K.box(c, Vector3(s * (aw * 0.5 + 0.8), ay * 0.5, F0 + 0.35), Vector3(1.6, ay, 0.7), STONE, 0.0, false)
	# tünelin içi: kısa koridor (gölgeli derinlik hissi) — yalnız görsel, çarpışmasız
	K.prim(c, "box", Vector3(0, 0.02, F0 + 1.6), Vector3(aw + 2.0, 0.04, 3.2), PAVE.darkened(0.1))
	# kemer üstünde 水影 levhası
	K.box(c, Vector3(0, ay + aw * 0.5 + 2.6, F0 + 0.4), Vector3(9.0, 2.4, 0.6), PURPLE_D, 0.0, false)
	var b = c.b
	b.kanji(K.bl(c, Vector3(0, ay + aw * 0.5 + 2.6, F0 + 0.75)), "水影", 1.5, Color(0.95, 0.97, 1.0), float(c.yaw))
	# sol alt küçük tünel (ref: yandaki dere tüneli) + taş dudak + akan su izi
	var su := -38.0
	K.prim(c, "box", Vector3(su, 2.2, F0 + 0.07), Vector3(7.0, 4.4, 0.04), DARK)
	K.prim(c, "box", Vector3(su, 2.2, F0 + 0.02), Vector3(8.6, 4.4, 0.03), STONE)
	K.prim(c, "cyl", Vector3(su, 4.4, F0 + 0.07), Vector3(7.0, 0.04, 7.0), DARK, Vector3(90, 0, 0), 18)
	K.prim(c, "cyl", Vector3(su, 4.4, F0 + 0.02), Vector3(8.6, 0.03, 8.6), STONE, Vector3(90, 0, 0), 18)
	K.box(c, Vector3(su, 0.3, F0 + 1.5), Vector3(8.0, 0.6, 3.0), STONE, 0.0, true)
	K.prim(c, "box", Vector3(su, 0.62, F0 + 1.5), Vector3(5.6, 0.04, 3.0), GLASS.darkened(0.2))


# ------------------------------------------------------------------ yan rampalar (terasa çıkış, ref: çapraz tırmanan duvar)
static func _ramps(c: Dictionary) -> void:
	var w := 7.0
	var fa := F0 - 2.0     # rampa dibi (ön)
	var fb := F1 + 6.0     # rampa tepesi (arka)
	var L := fa - fb
	var ang := rad_to_deg(atan2(TH, L))
	var sl := sqrt(L * L + TH * TH)
	for s in [-1.0, 1.0]:
		var u: float = s * (HW + w * 0.5)
		# rampa döşemesi (eğik plaka; çarpışma aynı kutu)
		K.box(c, Vector3(u, TH * 0.5 - 0.3, (fa + fb) * 0.5), Vector3(w, 0.6, sl), PAVE, 0.0, true, ang)
		# rampanın altını dolduran tuğla duvar (üçgen kütle: eğik kutu + dik kutular)
		var steps := 8
		for k in steps:
			var f0 := fa - L * k / steps
			var f1 := fa - L * (k + 1) / steps
			var hh := TH * (k + 0.5) / steps - 0.6
			if hh > 0.3:
				K.box(c, Vector3(u, hh * 0.5, (f0 + f1) * 0.5), Vector3(w - 0.2, hh, f0 - f1 + 0.05), BRICK, 0.0, true, 0.0, 0.0)
		# dış korkuluk duvarı (eğik, rampa boyunca)
		K.box(c, Vector3(s * (HW + w - 0.3), TH * 0.5 + 0.55, (fa + fb) * 0.5), Vector3(0.6, 1.1, sl), BRICK_D.lightened(0.1), 0.0, true, ang)
		# rampa başında ve tepesinde taş baba
		for ff in [fa + 0.6, fb - 0.6]:
			var yy: float = 0.0 if ff > 0.0 else TH
			K.box(c, Vector3(s * (HW + w - 0.3), yy + 0.9, ff), Vector3(1.0, 1.8, 1.0), STONE, 0.0, true)
		# basamak izleri (ince koyu çizgiler)
		for k in 30:
			var f := fa - L * (k + 0.5) / 30.0
			var yy := TH * (fa - f) / L
			K.prim(c, "box", Vector3(u, yy + 0.02, f), Vector3(w - 0.8, 0.05, 0.12), PAVE.darkened(0.18), Vector3(ang, 0, 0))


# ------------------------------------------------------------------ davul gövde
static func _drum(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var pc: Array = K.brick_prof(DR, DR, TH, TH + 22.0, 1.4, WHITE, WHITE_D, true)
	K.lathe(c, DC, pc[0], WHITE, 48, true, pc[1])
	# teras döşemesi + korkuluk (kaidenin üstü; rampa tepelerinde açıklık)
	var fm := (F0 + F1) * 0.5
	K.prim(c, "box", Vector3(0, TH + 0.26, fm), Vector3(HW * 2.0 - 0.6, 0.04, F0 - F1 - 0.6), PAVE)
	for s in [-1.0, 1.0]:
		K.box(c, Vector3(s * (HW - 0.3), TH + 0.75, fm + 6.0), Vector3(0.6, 1.0, F0 - F1 - 12.0), STONE.lightened(0.06), 0.0, true)
	K.box(c, Vector3(0, TH + 0.75, F0 - 0.3), Vector3(HW * 2.0, 1.0, 0.6), STONE.lightened(0.06), 0.0, true)
	K.box(c, Vector3(0, TH + 0.75, F1 + 0.3), Vector3(HW * 2.0, 1.0, 0.6), STONE.lightened(0.06), 0.0, true)
	# lomboz sırası (alt kuşak) — ref: davulda aralıklı yuvarlak pencereler
	for k in 28:
		var a := 360.0 * (k + 0.5) / 28.0
		var d := K.P(a, DR + 0.05, 0.0)
		var p := DC + d + Vector3(0, TH + 5.5, 0)
		var ry := -a
		K.prim(c, "cyl", p, Vector3(1.9, 0.12, 1.9), DARK if k % 3 != 0 else GLASS, Vector3(90, ry, 0), 12)
		K.prim(c, "cyl", p - d.normalized() * 0.03, Vector3(2.5, 0.08, 2.5), FRAME, Vector3(90, ry, 0), 12)
	# üst kuşakta küçük kare pencereler (arka yarı) + ön arma
	for k in 20:
		var a := 360.0 * (k + 0.5) / 20.0
		if absf(wrapf(a - 180.0, -180.0, 180.0)) < 30.0:
			continue
		var d := K.P(a, DR + 0.05, 0.0)
		K.prim(c, "box", DC + d + Vector3(0, TH + 14.0, 0), Vector3(1.6, 1.6, 0.06), DARK, Vector3(0, -a, 0))
	# arma: beyaz disk + koyu halka + 水 (ref: davulun önünde yuvarlak amblem)
	var ep := DC + K.P(180.0, DR + 0.25, TH + 13.0)
	K.prim(c, "cyl", ep, Vector3(7.4, 0.3, 7.4), Color(0.3, 0.34, 0.42), Vector3(90, 0, 0), 24)
	K.prim(c, "cyl", ep + Vector3(0, 0, 0.12), Vector3(6.4, 0.3, 6.4), Color(0.95, 0.96, 0.98), Vector3(90, 0, 0), 24)
	c.b.kanji(K.bl(c, ep + Vector3(0, 0, 0.35)), "水", 5.0, Color(0.18, 0.34, 0.58), float(c.yaw))
	# iniş boruları (davulun yanlarında)
	for a in [125.0, 235.0, 20.0, 340.0]:
		var d := K.P(a, DR + 0.35, 0.0)
		K.rod(c, DC + d + Vector3(0, TH, 0), DC + d + Vector3(0, TH + 21.5, 0), 0.22, METAL, 6)
		for j in 5:
			K.prim(c, "box", DC + K.P(a, DR + 0.18, TH + 2.0 + j * 4.2), Vector3(0.7, 0.14, 0.5), METAL.darkened(0.25), Vector3(0, -a, 0))


# ------------------------------------------------------------------ etek çatılar + cam şerit
static func _roofs(c: Dictionary) -> void:
	var y0 := TH + 22.0
	# alt etek: dışa taşkın mor kiremit, alt yüz koyu
	var p1 := [Vector2(DR - 0.4, y0 - 0.3), Vector2(DR + 6.4, y0 - 0.9), Vector2(DR + 6.8, y0 - 0.4), Vector2(DR + 6.2, y0 + 0.3),
		Vector2(DR + 1.6, y0 + 2.6), Vector2(DR - 0.6, y0 + 2.9), Vector2(0.0, y0 + 2.9)]
	var c1 := [PURPLE_U, PURPLE_U, PURPLE_D, PURPLE, PURPLE, PURPLE, PURPLE]
	K.lathe(c, DC, p1, PURPLE, 48, true, c1)
	# kiremit sıra çizgileri
	for f in [0.25, 0.55, 0.8]:
		var rr: float = lerpf(DR + 6.2, DR + 1.6, f) + 0.05
		var yy: float = lerpf(y0 + 0.3, y0 + 2.6, f) + 0.04
		K.prim(c, "cyl", DC + Vector3(0, yy, 0), Vector3(rr * 2.0, 0.08, rr * 2.0), PURPLE_D, Vector3.ZERO, 40)
	# cam şerit: kafes kayıtlı pencere bandı (ref: iki etek arasında kesintisiz pencere sırası)
	var g0 := y0 + 2.9
	var g1 := g0 + 5.6
	var gr := DR - 1.4
	K.lathe(c, DC, [Vector2(gr, g0), Vector2(gr, g1), Vector2(0.0, g1)], GLASS, 48, true)
	for k in 64:
		var a := 360.0 * k / 64.0
		var d := K.P(a, gr + 0.08, 0.0)
		K.prim(c, "box", DC + d + Vector3(0, (g0 + g1) * 0.5, 0), Vector3(0.22, g1 - g0, 0.14), FRAME, Vector3(0, -a, 0))
		if k % 5 == 2:   # koyu (perdesiz) bölmeler
			var d2 := K.P(a + 2.8, gr + 0.03, 0.0)
			K.prim(c, "box", DC + d2 + Vector3(0, g0 + 1.6, 0), Vector3(2.2, 2.4, 0.05), GLASS_D, Vector3(0, -(a + 2.8), 0))
	for yy in [g0 + 2.8, g1 - 0.15]:
		K.prim(c, "cyl", DC + Vector3(0, yy, 0), Vector3(gr * 2.0 + 0.3, 0.2, gr * 2.0 + 0.3), FRAME, Vector3.ZERO, 48)
	# üst etek çatı (daha geniş, üstü düz teras)
	var y2 := g1
	var p2 := [Vector2(gr - 0.2, y2 - 0.2), Vector2(DR + 7.4, y2 - 0.8), Vector2(DR + 7.8, y2 - 0.3), Vector2(DR + 7.0, y2 + 0.4),
		Vector2(DR + 1.0, y2 + 2.8), Vector2(DR - 1.5, y2 + 3.1), Vector2(0.0, y2 + 3.1)]
	K.lathe(c, DC, p2, PURPLE, 48, true, c1)
	for f in [0.25, 0.55, 0.8]:
		var rr2: float = lerpf(DR + 7.0, DR + 1.0, f) + 0.05
		var yy2: float = lerpf(y2 + 0.4, y2 + 2.8, f) + 0.04
		K.prim(c, "cyl", DC + Vector3(0, yy2, 0), Vector3(rr2 * 2.0, 0.08, rr2 * 2.0), PURPLE_D, Vector3.ZERO, 40)


# ------------------------------------------------------------------ çatı terası: korkuluk, merdiven kulübesi, su depoları, saksılar
static func _roof_top(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var y := TH + 22.0 + 2.9 + 5.6 + 3.1
	K.arc(c, 0.0, 360.0, DR - 2.2, DR - 1.4, y, y + 1.0, STONE.lightened(0.1), 8.0, true)
	var hc := DC + Vector3(9.0, y, 8.0)
	var pc: Array = K.brick_prof(3.2, 3.2, 0.0, 3.4, 1.2, WHITE, WHITE_D, true)
	K.lathe(c, hc, pc[0], WHITE, 16, true, pc[1])
	K.lathe(c, hc, [Vector2(3.0, 3.3), Vector2(4.0, 3.2), Vector2(2.6, 4.6), Vector2(0.0, 4.8)], PURPLE, 16, true)
	K.prim(c, "box", hc + K.P(180.0, 3.22, 1.15), Vector3(1.4, 2.3, 0.06), DARK)
	for k in 2:
		var tp := DC + Vector3(-10.0 + k * 5.0, y, -10.0)
		K.cyl(c, tp + Vector3(0, 0.6, 0), 0.4, 1.2, METAL.darkened(0.2), 6, false)
		K.cyl(c, tp + Vector3(0, 2.6, 0), 3.4, 2.8, METAL, 12, true)
		K.prim(c, "cone", tp + Vector3(0, 4.3, 0), Vector3(3.6, 0.6, 3.6), METAL.darkened(0.2), Vector3.ZERO, 12)
	for k in 8:   # büyük saksılarda çalılar (ref: bina tepelerinde yeşillik)
		var a := 360.0 * (k + 0.5) / 8.0
		var p := DC + K.P(a, DR - 5.0, y)
		K.cyl(c, p + Vector3(0, 0.45, 0), 2.6, 0.9, STONE, 10, true)
		K.shrubs(c, p + Vector3(0, 0.9, 0), 1.6, 3, rng)

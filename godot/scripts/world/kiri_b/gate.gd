extends RefCounted
## Kirigakure ana kapısı — elle 3B (2026-12-05). Kayalık sur halkasının kapı boşluğunu kapatan tuğla sur parçaları + iki kalın
## tuğla silindir kapı kulesi (mavi kiremit bilezik, tepede çalı bahçesi; ref kule dili), aralarında kemerli geçit köprüsü
## (üstünde yürüyüş yolu + korkuluk), 霧 levhası, açık duran iki kanat kapı, kule diplerinde nöbetçi kulübesi ve fenerler.
## build(b, ang, r): ang kapı açısı (derece, köy yerel; 180 = güney), r kapının merkeze uzaklığı. Geçit açıklığı 26 m.

const K = preload("res://scripts/world/kiri_b/kit.gd")

const BRICK := Color(0.74, 0.66, 0.65)
const BRICK_D := Color(0.6, 0.53, 0.52)
const STONE := Color(0.64, 0.64, 0.64)
const STONE_L := Color(0.76, 0.76, 0.77)
const BLUE := Color(0.36, 0.44, 0.72)
const BLUE_D := Color(0.26, 0.32, 0.54)
const DARK := Color(0.12, 0.11, 0.12)
const WOOD := Color(0.36, 0.26, 0.2)
const METAL := Color(0.58, 0.6, 0.63)
const OPEN := 13.0     # geçit yarı genişlik
const TR := 7.5        # kule yarıçapı
const TH := 30.0       # kule boyu


static func build(b, ang: float, r: float, wing := 70.0) -> void:
	# kapı çerçevesi: f+ dışarı (merkezden uzağa); kit ctx yaw: +f yönü = ang
	var o := Builder.rot(0.0, r, ang)
	var c := K.ctx(b, o.x, o.y, ang + 180.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711
	for s in [-1.0, 1.0]:
		var tc := Vector3(s * (OPEN + TR), 0.0, 0.0)
		var pc: Array = K.brick_prof(TR, TR - 0.4, 0.0, TH, 1.6, BRICK, BRICK_D, true)
		K.lathe(c, tc, pc[0], BRICK, 28, true, pc[1])
		K.lathe(c, tc, [Vector2(TR - 0.5, TH - 0.2), Vector2(TR + 0.9, TH), Vector2(TR + 0.7, TH + 1.4), Vector2(TR + 0.2, TH + 1.8), Vector2(TR - 0.6, TH + 1.8), Vector2(0.0, TH + 1.6)], BLUE, 28, true,
			[BLUE_D, BLUE_D, BLUE, BLUE, BLUE, BLUE])
		K.shrubs(c, tc + Vector3(0, TH + 1.6, 0), TR * 0.6, 7, rng)
		# yarık pencereler (dışa ve içe bakan yüzler)
		for f in 7:
			for a in [150.0, 180.0, 210.0, 0.0, 330.0, 30.0]:
				if (f + int(a)) % 3 == 0:
					continue
				K.prim(c, "box", tc + K.P(a, TR - 0.4 * (3.0 + f * 3.8) / TH + 0.03, 3.0 + f * 3.8), Vector3(1.8, 0.5, 0.06), DARK, Vector3(0, -a, 0))
		# kule dibinde taş kaide halkası
		K.lathe(c, tc, [Vector2(TR + 0.6, 0.0), Vector2(TR + 0.6, 1.4), Vector2(TR, 1.6)], STONE, 28, false)
		# nöbetçi kulübesi kapısı (içe bakan yüz) + fener
		K.prim(c, "box", tc + K.P(0.0, TR - 0.05, 1.4), Vector3(1.6, 2.8, 0.06), DARK)
		var lp := tc + Vector3(-s * (TR + 1.6), 0.0, -3.0)
		K.cyl(c, lp + Vector3(0, 1.8, 0), 0.32, 3.6, METAL.darkened(0.3), 6, true)
		K.prim(c, "cyl", lp + Vector3(0, 3.9, 0), Vector3(0.9, 1.0, 0.9), Color(0.95, 0.9, 0.7), Vector3.ZERO, 8)
		K.prim(c, "cone", lp + Vector3(0, 4.6, 0), Vector3(1.2, 0.5, 1.2), BLUE_D, Vector3.ZERO, 8)
		# sur kanadı: kuleden kayalara (yana) tuğla duvar + taç + yürüyüş yolu
		var w0 := OPEN + TR * 1.6
		var w1 := OPEN + TR + wing
		var wl := w1 - w0
		var wc := Vector3(s * (w0 + wl * 0.5), 0.0, 0.0)
		K.box(c, wc + Vector3(0, 9.0, 0), Vector3(wl, 18.0, 6.0), BRICK, 0.0, true, 0.0, 0.3)
		K.box(c, wc + Vector3(0, 18.3, 0), Vector3(wl, 0.6, 7.0), STONE_L, 0.0, true)
		K.box(c, wc + Vector3(0, 19.2, 3.2), Vector3(wl, 1.2, 0.6), BRICK_D, 0.0, true)
		K.box(c, wc + Vector3(0, 19.2, -3.2), Vector3(wl, 1.2, 0.6), BRICK_D, 0.0, true)
		var yy := 2.0
		while yy < 17.5:
			K.prim(c, "box", wc + Vector3(0, yy, 3.03), Vector3(wl, 0.08, 0.04), BRICK_D)
			K.prim(c, "box", wc + Vector3(0, yy, -3.03), Vector3(wl, 0.08, 0.04), BRICK_D)
			yy += 1.6
		for k in int(wl / 9.0):   # dış yüzde mazgal pencereleri
			K.prim(c, "box", wc + Vector3(-wl * 0.5 + 4.5 + k * 9.0, 14.0, 3.04), Vector3(0.6, 1.6, 0.06), DARK)
		# iç yüze yaslı merdiven (sur yürüyüş yoluna çıkış)
		for k in 18:
			var u: float = s * (w1 - 3.0 - k * 1.05)
			K.box(c, Vector3(u, (k + 1) * 0.5, -4.6), Vector3(1.1, k + 1.0, 3.2), STONE, 0.0, true)
	# geçit köprüsü: kemer kirişi (kuleler arası), üstü yürüyüş yolu + korkuluk
	var bw := OPEN * 2.0 + 2.0
	K.box(c, Vector3(0, 21.0, 0), Vector3(bw, 4.0, 7.0), BRICK, 0.0, true, 0.0, 0.3)
	K.box(c, Vector3(0, 23.3, 0), Vector3(bw + 1.0, 0.6, 7.6), STONE_L, 0.0, true)
	for z in [3.4, -3.4]:
		K.box(c, Vector3(0, 24.2, z), Vector3(bw, 1.2, 0.5), BRICK_D, 0.0, true)
	# kemer alt yüzü (yarım daire süs) + levha
	K.prim(c, "cyl", Vector3(0, 19.0, 3.55), Vector3(bw, 0.1, 5.0), STONE_L, Vector3(90, 0, 0), 20)
	K.box(c, Vector3(0, 21.0, 3.8), Vector3(10.0, 3.0, 0.6), BLUE_D, 0.0, false)
	(c.b).kanji(K.bl(c, Vector3(0, 21.0, 4.15)), "霧隠れの里", 1.6, Color(0.95, 0.96, 1.0), float(c.yaw))
	K.box(c, Vector3(0, 21.0, -3.8), Vector3(5.0, 3.0, 0.6), BLUE_D, 0.0, false)
	(c.b).kanji(K.bl(c, Vector3(0, 21.0, -4.15)), "霧", 2.2, Color(0.95, 0.96, 1.0), float(c.yaw) + 180.0)
	# açık kapı kanatları (iç tarafa dönük, duvara yaslı) + geçit döşemesi
	for s in [-1.0, 1.0]:
		var hp := Vector3(s * (OPEN - 0.3), 0.0, -1.0)
		var leaf := Vector3(s * (OPEN - 0.6), 7.5, -1.0 - 6.0)
		K.box(c, leaf, Vector3(0.5, 15.0, 12.0), WOOD, 0.0, true)
		for k in 4:
			K.prim(c, "box", leaf + Vector3(-s * 0.28, -5.5 + k * 3.6, 0), Vector3(0.06, 0.4, 12.2), METAL)
		K.prim(c, "box", hp + Vector3(0, 7.5, 0), Vector3(0.6, 15.0, 0.6), METAL.darkened(0.3))
	K.box(c, Vector3(0, -0.2, 0), Vector3(OPEN * 2.0, 0.5, 14.0), STONE, 0.0, false)

extends RefCounted
## Suna Chūnin Sınavı arenası — elle 3B (2026-12-04). build_village_story buraya yönlenir (OLDB=1: ortak eski stadyum).
## Eski ortak stadyumla aynı ayak izi: saha r 58 (zemin y 0), iç duvar 9 m (giriş boşluğu kapıda), tribün 6 kademe, dış duvar r 78
## (23 m). Suna tarzı: kum taşı sıva, dış duvarı saran yuvarlak uçlu kapsül pencere şeritleri, taç kuşağı, kapıda iki kubbeli
## kule; Kage tarafında dış duvarın arkasında şişkin katlı Kazekage seyir kulesi, iç duvarın üstünde sahaya taşan KAZEKAGE LOCASI:
## kubbeli köşk (dört sütun), yeşil perde + 風 arması, iki taş koltuk (minderli). Loca Stadium.mark_kage_box ile işaretli
## ("kage_box" grubu: kullanıcı ileride bir mekanikte kullanacak).

const K = preload("res://scripts/world/suna_b/kit.gd")
const R_FIELD := 58.0
const R_OUT := 78.0
const SAND := Color(0.85, 0.71, 0.5)
const SAND_L := Color(0.92, 0.81, 0.62)
const SAND_D := Color(0.7, 0.56, 0.38)
const BAND := Color(0.76, 0.61, 0.42)
const FIELD := Color(0.86, 0.74, 0.52)
const SEAT := Color(0.8, 0.7, 0.54)
const GREEN := Color(0.16, 0.45, 0.38)
const INK := Color(0.5, 0.16, 0.1)


static func build(b, kdir: float, rng: RandomNumberGenerator) -> void:
	var c := K.ctx(b, 0.0, 0.0, -1.0)
	var gate_a := kdir + 180.0
	var seg := 44
	# saha: kum + taş kenar kuşağı, ortada çizili daire
	K.prim(c, "cyl", Vector3(0, 0.05, 0), Vector3(R_FIELD * 2.0, 0.1, R_FIELD * 2.0), FIELD, Vector3.ZERO, 48)
	K.prim(c, "torus", Vector3(0, 0.11, 0), Vector3(40.0, 0.1, 40.0), FIELD.darkened(0.12), Vector3.ZERO, 40)
	for k in seg:
		var A := k * 360.0 / seg
		var dv := Vector3(sin(deg_to_rad(A)), 0, cos(deg_to_rad(A)))
		var gate := absf(wrapf(A - gate_a, -180.0, 180.0)) < 6.5
		var kage := absf(wrapf(A - kdir, -180.0, 180.0)) < 9.0
		var Lin := TAU * R_FIELD / seg + 0.4
		if not gate:
			# iç duvar: alt etek + gövde + üst kuşak; sahaya bakan yüzde kapsül pencere (çift dilimde)
			K.box(c, dv * (R_FIELD + 0.7) + Vector3(0, 4.5, 0), Vector3(Lin, 9.0, 1.4), SAND, A, true)
			K.box(c, dv * (R_FIELD + 0.4) + Vector3(0, 0.6, 0), Vector3(Lin + 0.05, 1.2, 1.2), SAND_D, A)
			K.box(c, dv * (R_FIELD + 0.5) + Vector3(0, 9.1, 0), Vector3(Lin + 0.1, 0.5, 1.9), BAND, A)
			if k % 2 == 0 and not kage:
				K.box(c, dv * (R_FIELD - 0.05) + Vector3(0, 5.2, 0), Vector3(Lin * 0.7, 1.5, 0.3), BAND, A)
				for j in 3:
					K.box(c, dv * (R_FIELD - 0.22) + Vector3(0, 5.2, 0) + Vector3(cos(deg_to_rad(A)), 0, -sin(deg_to_rad(A))) * (j - 1) * 1.5, Vector3(0.7, 0.8, 0.1), K.DARK, A)
		# tribün kademeleri
		for t in 6:
			var ro := R_FIELD + 2.2 + t * 2.4
			if gate and t < 6:
				continue
			K.box(c, dv * ro + Vector3(0, 9.4 + t * 1.6, 0), Vector3(TAU * ro / seg + 0.3, 0.8, 2.6), SEAT.lightened(0.06) if t % 2 == 0 else SEAT, A, true, 0.0, true)
			K.box(c, dv * (ro + 1.0) + Vector3(0, 9.0 + t * 1.6 - 0.8, 0), Vector3(TAU * ro / seg + 0.3, 1.6, 0.6), SAND_D, A, false, 0.0, true)
		# dış duvar: hafif dışa şişkin iki parça (alt + üst), kapsül pencere şeridi, taç kuşağı
		if not gate:
			var Lo := TAU * R_OUT / seg + 0.5
			K.box(c, dv * R_OUT + Vector3(0, 6.0, 0), Vector3(Lo, 12.0, 2.4), SAND, A, true)
			K.box(c, dv * (R_OUT + 0.25) + Vector3(0, 17.4, 0), Vector3(Lo + 0.1, 11.2, 2.2), SAND_L, A, true, -4.0)
			K.box(c, dv * (R_OUT + 0.4) + Vector3(0, 12.0, 0), Vector3(Lo + 0.2, 1.1, 2.9), BAND, A)
			K.box(c, dv * (R_OUT + 0.5) + Vector3(0, 23.2, 0), Vector3(Lo + 0.3, 0.9, 3.4), BAND, A)
			if k % 2 == 1:
				var a := PI - deg_to_rad(A)
				K.pill(c, Vector3.ZERO, 7.0, R_OUT + 1.0, a, Lo * 1.6, 2.6, BAND, 3)
				K.pill(c, Vector3.ZERO, 18.0, R_OUT + 1.6, a, Lo * 1.6, 2.6, BAND, 3)
	# kapı tüneli (2026-12-05: kapı açıklığı gökyüzüne açıktı, Kumo'daki hatanın aynısı): boşluk dilim dilim tribün altı kütleyle
	# kapanır; ortada 12 m genişlik x 9 m yükseklik tavanlı geçit, yan duvarlar, iç ve dış ağız çerçevesi
	var half := 0.0
	for k in seg:
		var dA := absf(wrapf(k * 360.0 / seg - gate_a, -180.0, 180.0))
		if dA < 6.5:
			half = maxf(half, dA + 180.0 / seg)
	var hr := deg_to_rad(half)
	var gdv := Vector3(sin(deg_to_rad(gate_a)), 0, cos(deg_to_rad(gate_a)))
	var tw := 6.0
	for q in 8:
		var r0 := R_FIELD + (R_OUT - R_FIELD + 1.0) * q / 8.0
		var r1 := R_FIELD + (R_OUT - R_FIELD + 1.0) * (q + 1) / 8.0
		var rm := (r0 + r1) * 0.5
		var gw := 2.0 * r1 * sin(hr) + 1.2
		var sideW := (gw * 0.5 - tw)
		for s in [-1.0, 1.0]:   # yan dolgu (tünel duvarı dahil)
			var sv: Vector3 = Vector3(cos(deg_to_rad(gate_a)), 0, -sin(deg_to_rad(gate_a))) * s * (tw + sideW * 0.5)
			K.box(c, gdv * rm + sv + Vector3(0, 9.6, 0), Vector3(sideW, 19.2, r1 - r0 + 0.1), SAND_D if q % 2 == 0 else SAND, gate_a, true)
		K.box(c, gdv * rm + Vector3(0, 14.4, 0), Vector3(gw, 9.6, r1 - r0 + 0.1), SAND, gate_a, true)   # tavan + üst kütle
		K.box(c, gdv * rm + Vector3(0, 9.45, 0), Vector3(tw * 2.0, 0.3, r1 - r0 + 0.1), SAND_D.darkened(0.15), gate_a)   # tavan alt yüzü
	for rr in [R_FIELD, R_OUT + 1.0]:   # ağız çerçevesi
		K.box(c, gdv * rr + Vector3(0, 9.6, 0), Vector3(tw * 2.0 + 1.6, 1.2, 1.2), BAND, gate_a)
		for s in [-1.0, 1.0]:
			K.box(c, gdv * rr + Vector3(cos(deg_to_rad(gate_a)), 0, -sin(deg_to_rad(gate_a))) * s * (tw + 0.4) + Vector3(0, 4.6, 0), Vector3(0.8, 9.2, 1.2), BAND, gate_a)
	# kapı: iki yanda kubbeli kule + kemer kirişi + perde
	var gd := Vector3(sin(deg_to_rad(gate_a)), 0, cos(deg_to_rad(gate_a)))
	var gs := Vector3(cos(deg_to_rad(gate_a)), 0, -sin(deg_to_rad(gate_a)))
	for s in [-1.0, 1.0]:
		var tp: Vector3 = gd * (R_OUT + 2.0) + gs * s * 10.0
		var prof := [Vector2(5.0, 0.0), Vector2(5.4, 10.0), Vector2(4.8, 24.0)]
		K.lathe(c, tp, prof, SAND_L, 20)
		K.band(c, tp, 9.0, 5.4, 1.8, BAND, 8)
		K.band(c, tp, 19.0, 5.0, 1.8, BAND, 8)
		K.lathe(c, tp + Vector3(0, 24.0, 0), [Vector2(5.6, 0.0), Vector2(5.0, 2.4), Vector2(3.0, 4.6), Vector2(0.0, 5.6)], SAND, 20)
		K.knob(c, tp + Vector3(0, 29.4, 0), 0.9, SAND_L)
	K.box(c, gd * (R_OUT + 2.0) + Vector3(0, 13.0, 0), Vector3(16.0, 4.0, 4.0), SAND, gate_a, true)
	K.box(c, gd * (R_OUT + 2.0) + Vector3(0, 15.4, 0), Vector3(17.0, 0.8, 4.6), BAND, gate_a)
	K.box(c, gd * (R_OUT + 4.2) + Vector3(0, 13.0, 0), Vector3(6.0, 3.0, 0.1), GREEN, gate_a)
	_kanji(b, c, gd * (R_OUT + 4.3) + Vector3(0, 13.0, 0), "砂", 2.2, Color(0.95, 0.92, 0.84), gate_a + 180.0)
	# Kazekage seyir kulesi (dış duvarın arkasında, Kage tarafı)
	var kd := Vector3(sin(deg_to_rad(kdir)), 0, cos(deg_to_rad(kdir)))
	var ks := Vector3(cos(deg_to_rad(kdir)), 0, -sin(deg_to_rad(kdir)))
	var tc := kd * (R_OUT + 10.0)
	var y := 0.0
	var r := 11.0
	for t in 3:
		var th := 10.0 - t * 1.0
		var prof2 := [Vector2(r, y), Vector2(r * 1.06, y + th * 0.45), Vector2(r * 0.9, y + th)]
		K.lathe(c, tc, prof2, SAND if t % 2 == 0 else SAND_L, 28)
		K.band(c, tc, y + th * 0.55, K.r_at(prof2, y + th * 0.55), 2.2, BAND, -1)
		y += th
		r *= 0.88
	K.lathe(c, tc + Vector3(0, y, 0), [Vector2(r + 0.6, 0.0), Vector2(r * 0.9, 3.0), Vector2(r * 0.55, 5.8), Vector2(0.0, 7.0)], SAND_L, 28)
	K.knob(c, tc + Vector3(0, y + 6.8, 0), 1.2, SAND_L)
	K.door(c, tc + kd * 10.9, PI - deg_to_rad(kdir), 2.8, 4.0, BAND, GREEN)
	# KAZEKAGE LOCASI: iç duvarın üstünden sahaya taşan platform (y 12), köşk
	var py := 12.6
	var bc := kd * (R_FIELD + 1.0)
	K.box(c, bc + Vector3(0, py - 0.4, 0), Vector3(14.0, 0.8, 9.0), SAND_D, kdir, true)
	K.box(c, bc + Vector3(0, py - 0.9, 0), Vector3(14.6, 0.3, 9.6), BAND, kdir)
	for s in [-1.0, 1.0]:
		K.rod(c, bc - kd * 3.6 + ks * s * 5.5 + Vector3(0, 5.0, 0), bc - kd * 1.0 + ks * s * 5.5 + Vector3(0, py - 0.9, 0), 0.5, SAND_D, 8)   # payanda
	# ön korkuluk (alçak kum taşı duvar + başlık), yanlar
	K.box(c, bc - kd * 4.2 + Vector3(0, py + 0.55, 0), Vector3(13.6, 1.1, 0.5), SAND_L, kdir, true)
	K.box(c, bc - kd * 4.2 + Vector3(0, py + 1.15, 0), Vector3(14.0, 0.15, 0.8), BAND, kdir)
	for s in [-1.0, 1.0]:
		K.box(c, bc + ks * s * 6.75 + Vector3(0, py + 0.55, 0), Vector3(0.5, 1.1, 9.0), SAND_L, kdir, true)
	# dört sütun + kubbeli çatı + saçak kuşağı
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cp: Vector3 = bc + ks * sx * 5.6 + kd * sz * 3.4 + Vector3(0, py, 0)
			K.lathe(c, cp, [Vector2(0.55, 0.0), Vector2(0.45, 5.2), Vector2(0.75, 5.5), Vector2(0.75, 5.8)], SAND_L, 10)
	K.box(c, bc + Vector3(0, py + 6.1, 0), Vector3(13.4, 0.6, 8.4), BAND, kdir)
	K.lathe(c, bc + Vector3(0, py + 6.4, 0), [Vector2(6.4, 0.0), Vector2(5.8, 1.8), Vector2(3.8, 3.4), Vector2(0.0, 4.2)], SAND_L, 24, false, 1.0, 0.68)
	K.knob(c, bc + Vector3(0, py + 10.4, 0), 0.6, SAND_L)
	# arka yeşil perde + 風 arması (sahaya bakar)
	K.box(c, bc + kd * 4.0 + Vector3(0, py + 3.0, 0), Vector3(10.0, 5.6, 0.2), GREEN, kdir)
	K.prim(c, "cyl", bc + kd * 3.85 + Vector3(0, py + 3.4, 0), Vector3(3.4, 0.1, 3.4), Color(0.88, 0.85, 0.76), Vector3(90, kdir, 0), 24)
	_kanji(b, c, bc + kd * 3.75 + Vector3(0, py + 3.4, 0), "風", 2.4, INK, kdir)
	# iki taş koltuk (yüksek arkalık + kolçak + minder), sahaya bakar
	var seats: Array = []
	for s in [-1.0, 1.0]:
		var sp: Vector3 = bc + ks * s * 2.2 + kd * 1.2 + Vector3(0, py, 0)
		K.box(c, sp + Vector3(0, 0.25, 0), Vector3(1.6, 0.5, 1.4), SAND_D, kdir, true)
		K.box(c, sp + Vector3(0, 0.56, 0), Vector3(1.4, 0.14, 1.2), Color(0.62, 0.16, 0.13), kdir)
		K.box(c, sp + kd * 0.62 + Vector3(0, 1.4, 0), Vector3(1.6, 2.4, 0.3), SAND_D, kdir)
		for t in [-1.0, 1.0]:
			K.box(c, sp + ks * t * 0.74 + Vector3(0, 0.8, 0), Vector3(0.22, 0.5, 1.3), SAND_D, kdir)
		seats.append(K.wp(c, sp + Vector3(0, 0.6, 0)))
	# kuleden locaya köprü (dış duvar üstünden)
	K.box(c, kd * (R_OUT - 4.0) + Vector3(0, py - 0.4, 0), Vector3(4.0, 0.8, 22.0), SAND_D, kdir, true)
	Stadium.mark_kage_box(b, K.wp(c, bc + Vector3(0, py, 0)), K.wp(c, Vector3.ZERO), seats, "suna")


static func _kanji(b, c: Dictionary, p: Vector3, txt: String, s: float, col: Color, yaw: float) -> void:
	b.kanji(K.loc(c, p), txt, s, col, yaw)

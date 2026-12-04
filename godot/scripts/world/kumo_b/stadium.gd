extends RefCounted
## Kumogakure Chūnin Sınavı arenası — elle 3B (2026-12-05). BuildVillageStory stadyum yerinde çağırır: build(b, kdir, rng).
## b yereli: (0, 0, 0) saha merkezi zeminde; kdir: köy merkezine bakan yön (derece) -> Kage locası o yanda, giriş karşıda.
## Tarz (köyler/Kumogakure.webp + anime Kumo): kaya kütlesine oturmuş beyaz yuvarlak gövde, mavi kuşaklar, yuvarlatılmış köşeler,
## sarı korkuluklar; dışta kaya payandalar (köy kaya sütunlarının küçüğü), tribünün üstünde mavi saçak halkası; Kage locası
## mini Raikage yumurtası gibi mavi kubbeli, 雷 armalı köşk; giriş: iki kaya sütun arasında mavi kemer + 雲.
## Eşzamanlı (await yok). Oyun ayak izi eski Stadium ile aynı: saha yarıçapı 58, dış duvar ~78; seyirci basamakları
## Exams.spawn_audience ile aynı (R 60.2 + 2.4 t, üst y 9.85 + 1.6 t, t 0..4).

const KIT = preload("res://scripts/world/kumo_b/kit.gd")

const R_FIELD := 58.0
const R_OUT := 78.0
const WHITE := Color(0.92, 0.92, 0.9)
const WHITE_D := Color(0.8, 0.8, 0.79)
const BLUE := Color(0.24, 0.45, 0.72)
const BLUE_D := Color(0.18, 0.34, 0.56)
const YEL := Color(0.92, 0.75, 0.2)
const ROCK := Color(0.6, 0.57, 0.52)
const FIELD := Color(0.64, 0.61, 0.55)
const SEAT := Color(0.84, 0.84, 0.82)
const DARK := Color(0.12, 0.14, 0.19)
const GLASS := Color(0.55, 0.72, 0.85)


static func _u(a: float) -> Vector2:
	return Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a)))


static func build(b, kdir: float, rng: RandomNumberGenerator) -> void:
	var gate_a := kdir + 180.0
	var seg := 72
	# --- saha: taş döşeli düz saha + mavi çizgili kenar + ortada 雲 dairesi (zemin boyası)
	b.cyl(Vector3(0, 0.04, 0), R_FIELD * 2.0, 0.08, FIELD, false, 56)
	b.cyl(Vector3(0, 0.02, 0), R_FIELD * 2.0 + 2.4, 0.05, WHITE_D, false, 56)
	KIT.ring(b, Vector3(0, 0.1, 0), R_FIELD - 1.4, 0.08, BLUE, 72, 3)
	KIT.ring(b, Vector3(0, 0.1, 0), 12.0, 0.08, BLUE, 40, 3)
	b.add_solid(b.w(Vector3(0, 0, 0)), R_FIELD, R_FIELD, 0.0)
	for k in seg:
		var a := 360.0 * (k + 0.5) / seg
		var u := _u(a)
		var gate := absf(wrapf(a - gate_a, -180.0, 180.0)) < 6.5
		var kage := absf(wrapf(a - kdir, -180.0, 180.0)) < 8.0
		var L := TAU * R_FIELD / seg
		# kapı dilimleri (2026-12-05 düzeltme: duvar yerden tepeye kesik, tünel tavansızdı, içi dışarıdan görünüyordu): yalnız alt 6 m
		# tünele açılır; tribün, galeri, dış gövde ve saçak kapının üstünden kesintisiz devam eder (tünel aşağıda _tunnel)
		# iç duvar: beyaz yuvarlatılmış bant + üstte sarı boru korkuluk
		var p := u * (R_FIELD + 0.8)
		if gate:
			KIT.sbox(b, Vector3(p.x, 7.25, p.y), Vector3(L + 0.35, 2.5, 1.6), WHITE, a, true, Vector3.ZERO, 0.3)
		else:
			KIT.sbox(b, Vector3(p.x, 4.25, p.y), Vector3(L + 0.35, 8.5, 1.6), WHITE if k % 2 == 0 else WHITE.darkened(0.03), a, true, Vector3.ZERO, 0.3)
			KIT.sbox(b, Vector3(p.x, 1.0, p.y) - Vector3(u.x, 0, u.y) * 0.85, Vector3(L + 0.35, 0.6, 0.3), BLUE, a, false)
		if not kage:
			# seyirci basamakları (spawn_audience ile aynı)
			for t in 5:
				var ro := R_FIELD + 2.2 + t * 2.4
				var top := 9.85 + t * 1.6
				var q := u * ro
				var hh := top - 6.0
				KIT.sbox(b, Vector3(q.x, top - hh * 0.5, q.y), Vector3(TAU * ro / seg + 0.4, hh, 2.45), SEAT if t % 2 == 0 else SEAT.darkened(0.06), a, true, Vector3.ZERO, 0.08)
				if t % 2 == 1:   # mavi oturak şeridi
					var qs := u * (ro - 0.9)
					KIT.sbox(b, Vector3(qs.x, top + 0.2, qs.y), Vector3(TAU * ro / seg - 0.2, 0.4, 0.6), BLUE, a, false)
			# basamakların altı: dolu taş kütle (arkaya kadar)
			var qb := u * (R_FIELD + 9.0)
			if not gate:
				KIT.sbox(b, Vector3(qb.x, 3.0, qb.y), Vector3(TAU * (R_FIELD + 9.0) / seg + 0.4, 6.0, 14.0), WHITE_D, a, true, Vector3.ZERO, 0.0)
			var qr := u * (R_FIELD + 1.0)
			if k % 3 == 0:
				KIT.rod(b, Vector3(qr.x, 8.5, qr.y), Vector3(qr.x, 9.6, qr.y), 0.12, YEL, 4)
		# dış gövde: hafif dışa şişkin beyaz duvar (iki parça: alt içe yatık, üst dikey) + mavi kuşaklar
		var po := u * R_OUT
		if gate:   # tünel ağzının üstü (lento)
			KIT.sbox(b, Vector3(po.x, 9.0, po.y), Vector3(TAU * R_OUT / seg + 0.5, 6.0, 2.4), WHITE, a, true, Vector3.ZERO, 0.4)
		else:
			KIT.sbox(b, Vector3(po.x, 6.0, po.y), Vector3(TAU * R_OUT / seg + 0.5, 12.0, 2.4), WHITE, a, true, Vector3(6, 0, 0), 0.4)
		var po2 := u * (R_OUT - 0.4)
		KIT.sbox(b, Vector3(po2.x, 17.5, po2.y), Vector3(TAU * R_OUT / seg + 0.5, 11.0, 2.2), WHITE.darkened(0.02 * (k % 2)), a, true, Vector3.ZERO, 0.4)
		var pb := u * (R_OUT + 0.9)
		KIT.sbox(b, Vector3(pb.x, 11.9, pb.y), Vector3(TAU * R_OUT / seg + 0.6, 1.4, 0.8), BLUE, a, false)
		var pt := u * (R_OUT - 0.4)
		KIT.sbox(b, Vector3(pt.x, 23.3, pt.y), Vector3(TAU * R_OUT / seg + 0.7, 0.9, 3.2), BLUE, a, true, Vector3.ZERO, 0.2)
		if k % 3 == 1:   # yuvarlak köşeli pencereler (gece ışıklı)
			var pw := u * (R_OUT + 1.15)
			KIT.sbox(b, Vector3(pw.x, 17.5, pw.y), Vector3(1.8, 2.6, 0.3), GLASS, a, false, Vector3.ZERO, 0.12)
			KIT.sbox(b, Vector3(pw.x, 16.05, pw.y), Vector3(2.2, 0.25, 0.5), BLUE, a, false)
		# üst tribün dış duvarı ile gövde arası (basamak arkası) yürünür galeri
		var pg := u * (R_FIELD + 15.8)
		KIT.sbox(b, Vector3(pg.x, 16.05, pg.y), Vector3(TAU * (R_FIELD + 15.8) / seg + 0.4, 0.5, 4.8), SEAT.darkened(0.08), a, true)
		# tribün saçağı: dış gövdeden içe uzanan eğimli mavi saçak (gölgelik)
		if not kage:
			var pc := u * (R_OUT - 5.5)
			KIT.sbox(b, Vector3(pc.x, 24.6, pc.y), Vector3(TAU * (R_OUT - 5.5) / seg + 0.3, 0.3, 10.0), BLUE if k % 2 == 0 else BLUE_D, a, false, Vector3(-9, 0, 0))
	# basamak / galeri arası: basamak üstü y 16.25 -> galeri 16.3 aynı seviyede, basamaklar yürünebilir merdiven (her 9 dilimde)
	for k in 8:
		var a2 := gate_a + 22.5 + 45.0 * k
		if absf(wrapf(a2 - kdir, -180.0, 180.0)) < 14.0:
			continue
		var u2 := _u(a2)
		# sahadan ilk tribün basamağına (üst 9.85) iç duvara yaslı merdiven: görünüşte 26 basamak, çarpışma tek eğik rampa (~29°;
		# basamak kenarları 0.4 m eşik olup oyuncuyu takıyordu), üstte duvarın üstünden tribüne geçen sahanlık
		var tg := _u(a2 + 90.0)
		var y1 := 9.85
		for s in 26:
			var t := (float(s) + 0.5) / 26.0
			var q2 := u2 * (R_FIELD - 1.4) + tg * (-9.0 + t * 18.0)
			var hh := maxf(0.2, t * y1)
			KIT.sbox(b, Vector3(q2.x, hh * 0.5, q2.y), Vector3(0.75, hh, 2.0), WHITE_D if s % 2 == 0 else WHITE_D.darkened(0.04), a2, false, Vector3.ZERO, 0.03)
		var pts := PackedVector3Array()
		var c0 := u2 * (R_FIELD - 1.4) - tg * 9.0
		var wc: Vector3 = b.w(Vector3(c0.x, 0, c0.y))
		for e in [[-9.0, 0.0], [9.0, y1]]:
			for rr in [R_FIELD - 2.4, R_FIELD - 0.4]:
				var q3: Vector2 = u2 * rr + tg * float(e[0])
				pts.append(b.w(Vector3(q3.x, float(e[1]), q3.y)) - wc)
				pts.append(b.w(Vector3(q3.x, 0.0, q3.y)) - wc)
		b._collide_convex(wc, pts, 10.0)
		var lq := u2 * (R_FIELD + 0.4) + tg * 10.4
		KIT.sbox(b, Vector3(lq.x, y1 - 0.25, lq.y), Vector3(2.6, 0.5, 4.4), WHITE_D, a2, true, Vector3.ZERO, 0.05)
		KIT.lathe(b, Vector3(lq.x, 0, lq.y), [Vector2(0.4, 0.0), Vector2(0.35, y1 - 0.5)], WHITE, 8, true)
	# --- dış kaya payandalar: gövdenin dibinde kaya kütleleri (köyün kaya sütunlarının küçükleri)
	for k in 14:
		var a3 := 360.0 * k / 14.0 + rng.randf_range(-6, 6)
		if absf(wrapf(a3 - gate_a, -180.0, 180.0)) < 18.0 or absf(wrapf(a3 - kdir, -180.0, 180.0)) < 18.0:
			continue
		var q3 := _u(a3) * (R_OUT + 4.0)
		b.crag(Vector3(q3.x, -3, q3.y), rng.randf_range(10.0, 15.0), rng.randf_range(14.0, 30.0), ROCK.darkened(rng.randf() * 0.1), 210 + k % 6, true, rng.randf() * 360.0)
	_kage_box(b, kdir)
	_tunnel(b, gate_a)
	_gate(b, gate_a, rng)


## Kage locası: sahaya taşan çatılı köşk (mini Raikage yumurtası: mavi kubbe, sarı kuşak, 雷 arması) + arkada kule
static func _kage_box(b, kdir: float) -> void:
	var u := _u(kdir)
	var yaw := kdir + 180.0   # ön sahaya bakar (Builder: ön yaw+180)
	var c := u * (R_FIELD + 6.0)
	var py := 12.0
	# platform (iç duvarın üstünden sahaya 3 m taşar) + altında payanda
	KIT.lathe(b, Vector3(c.x, py - 1.4, c.y), [Vector2(4.0, -2.0), Vector2(9.0, 0.0), Vector2(9.0, 1.4), Vector2(0.0, 1.4)], WHITE, 32, true)
	KIT.lathe(b, Vector3(c.x, py - 0.25, c.y), [Vector2(9.12, 0.0), Vector2(9.12, 0.5)], BLUE, 32, false)
	KIT.lathe(b, Vector3(c.x, 0, c.y), [Vector2(4.6, 0.0), Vector2(4.0, 8.0), Vector2(3.2, py - 3.4)], WHITE_D, 20, true)
	# sarı korkuluk (ön yarım), arka yarım duvar
	KIT.rail_ring(b, Vector3(c.x, py, c.y), 8.6, 1.1, 1.6, YEL, kdir, 95.0)
	var back := c + u * 6.0
	KIT.sbox(b, Vector3(back.x, py + 3.5, back.y), Vector3(16.0, 7.0, 1.2), WHITE, yaw)
	for s in [-1.0, 1.0]:   # yan dikmeler (mavi kubbe taşır)
		var o := Builder.rot(s * 7.6, -1.0, yaw)
		KIT.lathe(b, Vector3(c.x + o.x, py, c.y + o.y), [Vector2(0.55, 0.0), Vector2(0.45, 7.2), Vector2(0.7, 7.6)], WHITE, 10, true)
	# kubbe çatı: mavi yarım yumurta + sarı kuşak + tepede küçük sarı topuz
	KIT.lathe(b, Vector3(c.x, py + 7.6, c.y), [Vector2(9.4, 0.0), Vector2(9.0, 1.6), Vector2(7.6, 3.4), Vector2(5.0, 5.0), Vector2(0.0, 5.8)], BLUE, 32, true)
	KIT.ring(b, Vector3(c.x, py + 7.8, c.y), 9.5, 0.3, YEL, 40, 4)
	b.sphere(Vector3(c.x, py + 14.0, c.y), Vector3(1.4, 1.4, 1.4), YEL, 10)
	# iki koltuk (beyaz gövde, mavi minder, yüksek arka)
	var seats: Array = []
	for s in [-1.0, 1.0]:
		var so := Builder.rot(s * 2.2, 1.0, yaw)
		var sp := Vector3(c.x + so.x, py, c.y + so.y)
		KIT.sbox(b, sp + Vector3(0, 0.5, 0), Vector3(1.6, 1.0, 1.5), WHITE, yaw)
		KIT.sbox(b, sp + Vector3(0, 1.06, 0), Vector3(1.4, 0.16, 1.3), BLUE, yaw, false)
		var bo := Builder.rot(0, 0.7, yaw)
		KIT.sbox(b, sp + Vector3(bo.x, 1.9, bo.y), Vector3(1.6, 2.0, 0.3), WHITE, yaw, false)
		seats.append(b.w(sp + Vector3(0, 0.5, 0)))
	# arma (arka duvarın üstünde, sahaya bakar)
	var ep := back - u * 0.7
	b.disc(Vector3(ep.x, py + 5.0, ep.y), 4.2, 0.3, YEL, yaw, 24)
	b.disc(Vector3(ep.x - u.x * 0.2, py + 5.0, ep.y - u.y * 0.2), 3.4, 0.3, WHITE, yaw, 24)
	b.kanji(Vector3(ep.x - u.x * 0.45, py + 5.0, ep.y - u.y * 0.45), "雷", 2.6, DARK, yaw)
	Stadium.mark_kage_box(b, b.w(Vector3(c.x, py, c.y)), b.w(Vector3(0, 0, 0)), seats, "kumo")
	# arkada kule: dış gövdenin dışında mavi kubbeli beyaz silindir (Raikage binası ufak kopyası), locaya köprüyle bağlı
	var tc := u * (R_OUT + 12.0)
	KIT.lathe(b, Vector3(tc.x, 0, tc.y), [Vector2(9.0, 0.0), Vector2(9.0, 26.0), Vector2(10.4, 27.0), Vector2(10.4, 28.2)], WHITE, 32, true)
	for y in [7.0, 14.0, 21.0]:
		KIT.lathe(b, Vector3(tc.x, y - 0.5, tc.y), [Vector2(9.15, 0.0), Vector2(9.15, 1.0)], BLUE, 32, false)
		for j in 10:
			var wa := 36.0 * j
			var wu := _u(wa)
			KIT.sbox(b, Vector3(tc.x + wu.x * 9.05, y + 2.6, tc.y + wu.y * 9.05), Vector3(1.4, 2.4, 0.3), GLASS, wa, false, Vector3.ZERO, 0.1)
	KIT.lathe(b, Vector3(tc.x, 28.2, tc.y), [Vector2(10.0, 0.0), Vector2(9.0, 3.2), Vector2(6.0, 6.4), Vector2(0.0, 8.0)], BLUE, 32, true)
	KIT.ring(b, Vector3(tc.x, 28.4, tc.y), 10.2, 0.32, YEL, 40, 4)
	KIT.rod(b, Vector3(tc.x, 36.0, tc.y), Vector3(tc.x, 44.0, tc.y), 0.35, Color(0.62, 0.6, 0.56), 5)
	var td := tc - u * 9.4
	KIT.sbox(b, Vector3(td.x, 2.2, td.y), Vector3(3.6, 4.4, 0.4), DARK, kdir, false)
	KIT.sbox(b, Vector3(td.x, 4.7, td.y) - Vector3(u.x, 0, u.y) * 0.4, Vector3(5.0, 0.5, 1.2), BLUE, kdir, false)


## Giriş tüneli: sahadan dışarı düz, 12 m geniş, 6 m yüksek; iki yan duvar + tavan, dış ağızda kapı ayakları (kesik dilim kenarlarını örter)
static func _tunnel(b, gate_a: float) -> void:
	var u := _u(gate_a)
	var sd := _u(gate_a + 90.0)
	var rm := (R_FIELD + R_OUT) * 0.5
	var ln := R_OUT - R_FIELD + 3.0
	for s in [-1.0, 1.0]:
		var q: Vector2 = u * rm + sd * s * 6.4
		KIT.sbox(b, Vector3(q.x, 3.0, q.y), Vector3(0.8, 6.0, ln), WHITE_D, gate_a, true, Vector3.ZERO, 0.1)
		KIT.sbox(b, Vector3(q.x - sd.x * s * 0.45, 1.0, q.y - sd.y * s * 0.45), Vector3(0.12, 0.6, ln), BLUE, gate_a, false)
		var qo: Vector2 = u * (R_OUT + 0.6) + sd * s * 9.0   # dış kapı ayağı
		KIT.sbox(b, Vector3(qo.x, 6.0, qo.y), Vector3(5.2, 12.0, 3.4), WHITE, gate_a, true, Vector3.ZERO, 0.5)
		KIT.sbox(b, Vector3(qo.x, 11.9, qo.y), Vector3(5.6, 1.4, 3.8), BLUE, gate_a, false, Vector3.ZERO, 0.3)
		var qi: Vector2 = u * (R_FIELD + 0.8) + sd * s * 7.2   # saha tarafı kapı ayağı
		KIT.sbox(b, Vector3(qi.x, 4.25, qi.y), Vector3(1.8, 8.5, 1.8), WHITE, gate_a, true, Vector3.ZERO, 0.3)
	var qc: Vector2 = u * rm
	KIT.sbox(b, Vector3(qc.x, 6.25, qc.y), Vector3(13.6, 0.5, ln), WHITE_D.darkened(0.05), gate_a, true)
	KIT.sbox(b, Vector3(qc.x, 0.06, qc.y), Vector3(12.0, 0.12, ln), FIELD.darkened(0.06), gate_a, false)
	# dış ağız: mavi çerçeve
	var qf: Vector2 = u * (R_OUT + 1.5)
	KIT.sbox(b, Vector3(qf.x, 6.6, qf.y), Vector3(14.4, 1.2, 1.2), BLUE, gate_a, true, Vector3.ZERO, 0.3)
	for s in [-1.0, 1.0]:
		var qj: Vector2 = qf + sd * s * 6.6
		KIT.sbox(b, Vector3(qj.x, 3.3, qj.y), Vector3(1.0, 6.6, 1.2), BLUE, gate_a, true, Vector3.ZERO, 0.2)


## Giriş: iki kaya sütun + aralarında mavi kemerli yüksek kapı köprüsü + 雲 levhası
static func _gate(b, gate_a: float, rng: RandomNumberGenerator) -> void:
	var u := _u(gate_a)
	var sd := _u(gate_a + 90.0)
	for s in [-1.0, 1.0]:   # kapının iki yanında kaya sütunlar (duvara yaslı)
		var p: Vector2 = u * (R_OUT + 5.0) + sd * s * 15.5
		b.crag(Vector3(p.x, -3, p.y), 8.0, 30.0, ROCK.darkened(0.05), 214 + int(s + 1.0), true, rng.randf() * 360.0)
	# kapının üstünde lentoya oturan 雲 arması
	var e: Vector2 = u * (R_OUT + 1.4)
	b.disc(Vector3(e.x, 9.6, e.y), 4.4, 0.3, YEL, gate_a + 180.0, 24)
	var e2: Vector2 = u * (R_OUT + 1.6)
	b.disc(Vector3(e2.x, 9.6, e2.y), 3.6, 0.3, WHITE, gate_a + 180.0, 24)
	var e3: Vector2 = u * (R_OUT + 1.8)
	b.kanji(Vector3(e3.x, 9.6, e3.y), "雲", 2.8, Color(0.15, 0.25, 0.45), gate_a + 180.0)
	for s in [-1.0, 1.0]:   # kapı ayaklarının önünde asılı sancaklar
		var bq: Vector2 = u * (R_OUT + 2.35) + sd * s * 9.0
		KIT.sbox(b, Vector3(bq.x, 7.0, bq.y), Vector3(2.4, 7.0, 0.08), BLUE, gate_a + 180.0, false)
		KIT.sbox(b, Vector3(bq.x, 10.6, bq.y), Vector3(2.8, 0.25, 0.3), YEL, gate_a + 180.0, false)

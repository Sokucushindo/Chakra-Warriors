extends RefCounted
## Iwagakure Chūnin Sınavı arenası — elle 3B (2026-12-05). BuildVillageStory stadyum yerinde çağırır: build(b, kdir, rng).
## b yereli: (0, 0, 0) saha merkezi zeminde; kdir: köy merkezine bakan yön (derece) -> Kage locası o yanda, giriş karşıda.
## Kaynak / tarz: anime Iwa (köyler/Iwagakure_no_Sato.webp) — kaba kesme gri taş, sağdaki yuvarlak korkuluklu taş teras (balüster
## sırası), aşınmış kaya sütunlar, renkli küt başlık çatılar. Yaratıcı: kayaya oyulmuş amfi (dış kabuk payanda kaya sütunlarıyla),
## iç duvarda balüstrad, kademeli taş oturma basamakları, kaya kulesine yaslı yuvarlak Kage köşkü (iki taş taht).
## Eşzamanlı (await yok): çağıran hemen ardından b.finish() çağırır.
## Oyun ayak izi eski Stadium ile aynı: saha yarıçapı 58, dış duvar ~80; saha düz ve boş.

const K = preload("res://scripts/world/iwa_b/kit.gd")

const R_FIELD := 58.0
const R_OUT := 80.0
const STONE := Color(0.6, 0.57, 0.53)
const STONE_D := Color(0.47, 0.44, 0.41)
const SEAT := Color(0.66, 0.63, 0.58)


static func build(b, kdir: float, rng: RandomNumberGenerator) -> void:
	var gate_a := kdir + 180.0
	var seg := 64
	# saha: sıkıştırılmış toprak + kenar bandı
	b.cyl(Vector3(0, 0.04, 0), R_FIELD * 2.0, 0.08, Color(0.6, 0.53, 0.43), false, 48)
	b.cyl(Vector3(0, 0.02, 0), R_FIELD * 2.0 + 2.0, 0.05, STONE_D, false, 48)
	b.add_solid(b.w(Vector3(0, 0, 0)), R_FIELD, R_FIELD, 0.0)
	for k in seg:
		var a := 360.0 * (k + 0.5) / seg
		var gate := absf(wrapf(a - gate_a, -180.0, 180.0)) < 7.0
		var kage := absf(wrapf(a - kdir, -180.0, 180.0)) < 9.0
		var u := Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a)))
		var L := TAU * R_FIELD / seg
		if not gate:
			# iç duvar: kaba kesme taş (alternatif sıra tonları) + üstte balüstradlı korkuluk (ref: yuvarlak taş teras)
			var p := u * (R_FIELD + 0.8)
			b.box(Vector3(p.x, 4.0, p.y), Vector3(L + 0.3, 8.0, 1.6), STONE.darkened(0.04 * (k % 3)), a, true)
			b.box(Vector3(p.x, 1.2, p.y) - Vector3(u.x, 0, u.y) * 0.9, Vector3(L + 0.3, 0.5, 0.4), STONE_D, a, false)
			b.box(Vector3(p.x, 8.15, p.y), Vector3(L + 0.4, 0.3, 2.0), STONE_D, a, true)
			var rp := u * (R_FIELD + 0.3)
			for j in 3:
				var bp := rp + Vector2(u.y, -u.x) * (-L * 0.33 + j * L * 0.33)
				b.cyl(Vector3(bp.x, 8.75, bp.y), 0.34, 0.9, SEAT, false, 6)
			b.box(Vector3(rp.x, 9.3, rp.y), Vector3(L + 0.2, 0.24, 0.5), SEAT, a, true)
			# oturma basamakları
			for t in 7:
				var ro := R_FIELD + 2.4 + t * 2.4
				if kage and t < 6:
					continue   # Kage köşkü bu dilimde basamakların yerinde
				var q := u * ro
				var top := 8.6 + t * 1.5
				b.box(Vector3(q.x, top - 0.7, q.y), Vector3(TAU * ro / seg + 0.35, 1.4, 2.5), SEAT if t % 2 == 0 else SEAT.darkened(0.08), a, true)
			# dış kabuk: hafif içe yatık kesme taş duvar + taç taşları
			var po := u * R_OUT
			b.box(Vector3(po.x, 11.5, po.y), Vector3(TAU * R_OUT / seg + 0.5, 23.0, 2.6), STONE.darkened(0.08 + 0.03 * (k % 2)), a, true, Vector3(-5, 0, 0))
			if k % 2 == 0:
				var pc := u * (R_OUT - 0.4)
				b.box(Vector3(pc.x, 23.6, pc.y), Vector3(2.0, 1.4, 3.0), STONE_D, a, true)
			for t in 4:   # pencere / ışık yarıkları
				if k % 4 == 1 and t % 2 == 0:
					var pw := u * (R_OUT + 1.2)
					b.box(Vector3(pw.x, 5.0 + t * 4.5, pw.y), Vector3(0.9, 1.8, 0.6), K.DARK, a, false)
			# basamakların arkası (dolgu: oturma basamakları ile dış duvar arası boşluk kapanır)
			var pf := u * (R_OUT - 2.4)
			b.box(Vector3(pf.x, 9.0, pf.y), Vector3(TAU * (R_OUT - 2.4) / seg + 0.4, 18.0, 2.4), STONE_D, a, true)
	# dış kabuğa yaslı payanda kaya sütunları (aşınmış, küt) + bazılarında renkli başlık
	for k in 12:
		var a := 360.0 * (k + 0.5) / 12.0
		if absf(wrapf(a - gate_a, -180.0, 180.0)) < 14.0 or absf(wrapf(a - kdir, -180.0, 180.0)) < 14.0:
			continue
		var u := Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a)))
		var p := u * (R_OUT + 4.5)
		var info := K.rock(b, p.x, -0.5, p.y, rng.randf_range(5.0, 6.5), rng.randf_range(24.0, 30.0), 820 + k, STONE.darkened(rng.randf_range(0.04, 0.12)), 0.6, true)
		if k % 3 == 0:
			K.cap(b, p.x, info["top"], p.y, minf(3.2, float(info["top_r"]) * 0.8), [K.CAP_PURPLE, K.CAP_ORANGE][k % 2], 2.8)
	# giriş: kaya sütunlu kapı, kademeli taş lento, 岩 levhası, içeri basamaklar (tribüne çıkış)
	var gu := Vector2(sin(deg_to_rad(gate_a)), cos(deg_to_rad(gate_a)))
	var gs := Vector2(gu.y, -gu.x)
	for s in [-1.0, 1.0]:
		var gp: Vector2 = gu * (R_OUT + 3.0) + gs * s * 10.5
		K.rock(b, gp.x, -0.5, gp.y, 5.4, 27.0, 860 + int(s), STONE.darkened(0.1), 0.66, true)
		for t in 6:   # tribüne çıkan basamaklar (kapı geçidinin iki yanında)
			var sp: Vector2 = gu * (R_FIELD + 6.0 + t * 2.0) + gs * s * 7.2
			var top := 1.5 * (t + 1) + 0.5
			b.box(Vector3(sp.x, top * 0.5, sp.y), Vector3(3.0, top, 2.0), SEAT.darkened(0.05), gate_a, true)
	var lp := gu * (R_OUT + 3.0)
	b.box(Vector3(lp.x, 18.5, lp.y), Vector3(24.0, 3.0, 5.0), STONE_D, gate_a, true)
	b.box(Vector3(lp.x, 20.6, lp.y), Vector3(18.0, 1.2, 4.0), STONE, gate_a, true)
	K.cap(b, lp.x, 21.2, lp.y, 3.6, K.CAP_ORANGE, 3.0)
	var sg := gu * (R_OUT + 5.6)
	b.box(Vector3(sg.x, 15.4, sg.y), Vector3(5.0, 2.6, 0.3), Color(0.9, 0.86, 0.76), gate_a, false)
	b.kanji(Vector3(sg.x + gu.x * 0.2, 15.4, sg.y + gu.y * 0.2), "岩", 2.0, Color(0.36, 0.16, 0.1), gate_a + 180.0)
	for s in [-1.0, 1.0]:
		var bp: Vector2 = gu * (R_OUT + 6.5) + gs * s * 6.0
		K.lantern(b, bp.x, bp.y)
	_kage_box(b, kdir, rng)


## Kage locası: dış kabuğun arkasında oymalı kaya kulesi, ondan sahaya uzanan yuvarlak taş köşk (6 sütun, renkli basamaklı
## çatı, alçak korkuluk), sahaya dönük iki taş taht. Stadium.mark_kage_box ile işaretlenir.
static func _kage_box(b, kdir: float, rng: RandomNumberGenerator) -> void:
	var u := Vector2(sin(deg_to_rad(kdir)), cos(deg_to_rad(kdir)))
	var sd := Vector2(u.y, -u.x)
	var yaw_f := kdir   # sahaya bakan yaw (fd = -u)
	var tw := K.rock(b, u.x * (R_OUT + 12.0), -0.5, u.y * (R_OUT + 12.0), 13.0, 46.0, 880, STONE.darkened(0.06), 0.62, true)
	K.carve(b, tw, rng, 0.8, 1, [[atan2(-u.x, -u.y), 0.9]])
	K.cap(b, u.x * (R_OUT + 12.0), tw["top"], u.y * (R_OUT + 12.0), 6.0, K.CAP_PURPLE, 5.4)
	# köşk: dolgu kaide (tribün dilimini doldurur), döşeme, korkuluk, 6 sütun, çatı
	var c := u * (R_FIELD + 9.5)
	var py := 19.0
	b.box(Vector3(c.x, py * 0.5 - 0.3, c.y), Vector3(15.0, py - 0.6, 15.0), STONE_D, kdir, true)
	for t in 3:   # kaidenin sahaya bakan yüzünde kademeli bant
		var q := u * (R_FIELD + 2.2 + t * 0.6)
		b.box(Vector3(q.x, 9.0 + t * 3.0, q.y), Vector3(15.6, 0.5, 1.0), STONE, kdir, false)
	b.cyl(Vector3(c.x, py - 0.2, c.y), 17.0, 0.8, STONE, true, 28)
	# köşke çıkış: arkadan (dış duvar tarafı) basamaklar, kaya kulesinin oyma kapısından
	for t in 5:
		var q := u * (R_FIELD + 18.0 + t * 1.2)
		b.box(Vector3(q.x, py - 0.6 - t * 0.35, q.y), Vector3(4.0, 0.5, 1.2), STONE_D, kdir, true)
	K.door(b, tw, atan2(-u.x, -u.y) + 0.0, 2.2, 3.0)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var o := Vector2(sin(a), cos(a)) * 7.0
		b.cyl(Vector3(c.x + o.x, py + 3.3, c.y + o.y), 0.9, 6.6, SEAT, true, 10)
		b.cyl(Vector3(c.x + o.x, py + 0.25, c.y + o.y), 1.5, 0.5, STONE_D, false, 10)
	# sahaya dönük yarım korkuluk (balüster + tırabzan), arka yarı açık
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0
		var o := Vector2(sin(a), cos(a))
		if o.dot(u) > 0.2:
			continue
		var rp := c + o * 7.9
		b.box(Vector3(rp.x, py + 0.55, rp.y), Vector3(3.2, 1.1, 0.4), SEAT, rad_to_deg(atan2(o.x, o.y)), true)
		b.box(Vector3(rp.x, py + 1.2, rp.y), Vector3(3.3, 0.2, 0.6), STONE_D, rad_to_deg(atan2(o.x, o.y)), false)
	b.cyl(Vector3(c.x, py + 6.8, c.y), 17.4, 0.6, STONE_D, true, 28)
	K.lathe(b, c.x, py + 7.1, c.y, [Vector2(9.4, 0.0), Vector2(9.2, 0.4), Vector2(7.2, 1.6), Vector2(7.2, 2.0), Vector2(5.2, 3.1), Vector2(5.2, 3.5),
		Vector2(3.0, 4.6), Vector2(1.2, 5.3), Vector2(0.0, 5.45)], Color(0.7, 0.34, 0.2), 28, true)
	b.sphere(Vector3(c.x, py + 12.8, c.y), Vector3(1.2, 0.9, 1.2), STONE_D, 8)
	# iki taş taht (sahaya bakar) + kırmızı minder
	var seats: Array = []
	for s in [-1.0, 1.0]:
		var sp: Vector2 = c - u * 2.2 + sd * s * 2.0
		b.box(Vector3(sp.x, py + 0.45, sp.y), Vector3(1.6, 0.9, 1.4), STONE, yaw_f, true)
		var bk: Vector2 = sp + u * 0.75
		b.box(Vector3(bk.x, py + 1.6, bk.y), Vector3(1.8, 2.4, 0.35), STONE_D, yaw_f, false)
		b.box(Vector3(sp.x, py + 0.95, sp.y), Vector3(1.3, 0.12, 1.1), Color(0.62, 0.18, 0.14), yaw_f, false)
		for q in [-1.0, 1.0]:
			var ar: Vector2 = sp + sd * q * 0.85
			b.box(Vector3(ar.x, py + 1.2, ar.y), Vector3(0.25, 0.6, 1.3), STONE_D, yaw_f, false)
		seats.append(b.w(Vector3(sp.x, py + 0.9, sp.y)))
	b.box(Vector3(c.x + u.x * 4.0, py + 5.2, c.y + u.y * 4.0), Vector3(4.0, 2.0, 0.2), Color(0.9, 0.86, 0.76), yaw_f, false)
	b.kanji(Vector3(c.x + u.x * 3.85, py + 5.2, c.y + u.y * 3.85), "土影", 1.0, Color(0.42, 0.16, 0.12), yaw_f)
	Stadium.mark_kage_box(b, b.w(Vector3(c.x, py + 0.2, c.y)), b.w(Vector3(0, 0, 0)), seats, "iwa")

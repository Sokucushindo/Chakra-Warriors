extends RefCounted
## Kazekage Konutu — elle 3B (2026-12-04). İç mekân ayrı (interiors / KageHall), dokunulmadı; kapı tetikleyicisi build_sites'taki yerinde.
## Kaynak refs/suna/Kazekage_Residence.jpg + köyler/Sunagakure.webp: alçak yuvarlak kaide duvarı içinde iri, hafif basık küre gövde;
## gövdede SÜREKLİ OLMAYAN yatay kapsül şeritler (yuvarlak uçlu taşkın sıva, içinde koyu yarık pencereler), tepede tam kuşak + basık
## kapak, kapağın üstünde iki küçük topuz kule; önde çerçeveli yuvarlak 風 arması, sağında dikey kapsül levha; çatlak sıva;
## kuleden komşu yapılara gerilmiş ipler. Havadan: köyün ortasında yuvarlak meydan halkası.
## Eski ölçüler korunur (iç mekân / kapı / meydan buna göre): kaide halkası r 70 (y 0..4), iç set r 58 (y 0..8), küre merkezi y 52,
## yatay yarıçap 57, düşey 48; kapı (0, -62); meydan önü -70.

const K = preload("res://scripts/world/suna_b/kit.gd")
const SAND := Color(0.87, 0.74, 0.54)
const SAND_L := Color(0.93, 0.82, 0.62)
const SAND_D := Color(0.72, 0.58, 0.4)
const BAND := Color(0.8, 0.66, 0.46)
const EMB := Color(0.82, 0.8, 0.74)
const INK := Color(0.5, 0.16, 0.1)
const GREEN := Color(0.16, 0.45, 0.38)


## önizleme (BLD=suna_b/kazekage): kapı güneyde
static func build(b, x: float, n: float, dn: float) -> void:
	place(b, x, n)


static func place(b, x := 0.0, n := 0.0) -> void:
	var c := K.ctx(b, x, n, -1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	# kaide: dış alçak halka duvar (önde giriş açıklığı) + iç set
	var seg := 40
	for k in seg:
		var a := TAU * (k + 0.5) / seg
		if absf(wrapf(a, -PI, PI)) < 0.2:
			continue   # giriş
		var d := K.dir(a)
		var L := TAU * 69.0 / seg + 0.3
		K.box(c, d * 69.0 + Vector3(0, 2.0, 0), Vector3(L, 4.0, 3.4), SAND_D, rad_to_deg(-a), true)
		K.box(c, d * 69.0 + Vector3(0, 4.15, 0), Vector3(L + 0.1, 0.35, 3.9), BAND, rad_to_deg(-a))
	# kaide halkası ile iç set arasındaki kanal: zemin yoktu (altta arazi deliği, oyuncu düşüyordu; 2026-12-05) → halka duvarı
	# yüksekliğinde (4 m) katı teras, meydan rampası bu terasa çıkar
	for k in seg:
		var a2 := TAU * (k + 0.5) / seg
		var d2 := K.dir(a2)
		K.box(c, d2 * 63.6 + Vector3(0, 2.0, 0), Vector3(TAU * 63.6 / seg + 0.6, 4.0, 11.4), SAND_D.lightened(0.03), rad_to_deg(-a2), true)
	K.lathe(c, Vector3.ZERO, [Vector2(58.4, 0.0), Vector2(58.0, 7.4), Vector2(57.0, 8.0), Vector2(0.0, 8.0)], SAND_D.lightened(0.05), 48)
	K.prim(c, "cyl", Vector3(0, 7.7, 0), Vector3(118.6, 0.6, 118.6), BAND, Vector3.ZERO, 48)
	# gövde: basık küre (yatay 57, düşey 48), tabanı setin içinde
	var prof: Array = []
	for i in 15:
		var t := lerpf(-0.93, 1.0, float(i) / 14.0)
		var yy := 52.0 + t * 48.0
		prof.append(Vector2(57.0 * sqrt(maxf(0.0, 1.0 - t * t)), yy))
	prof[prof.size() - 1] = Vector2(0.0, 100.0)
	prof.insert(0, Vector2(20.0, 7.0))
	K.lathe(c, Vector3.ZERO, prof, SAND, 48)
	# kapsül şeritler: her enlemde dört-altı parça, armanın önü boş
	var rows := [[25.0, 6, 0.0], [39.0, 7, 0.4], [53.0, 7, 0.0], [67.0, 7, 0.25], [80.0, 5, 0.1]]
	for row in rows:
		var y: float = row[0]
		var cnt: int = row[1]
		var r := K.r_at(prof, y)
		for k in cnt:
			var a := TAU * (k + 0.5 + float(row[2])) / cnt
			if absf(wrapf(a, -PI, PI)) < 0.55 and y > 30.0 and y < 75.0:
				continue
			K.pill(c, Vector3.ZERO, y, r, a, minf(TAU * r / cnt * 0.66, 30.0), 4.6, BAND)
	# tepe: tam kuşak + basık kapak + iki topuz kule
	K.band(c, Vector3.ZERO, 90.5, K.r_at(prof, 90.5), 2.6, BAND, 22)
	K.lathe(c, Vector3(0, 93.5, 0), [Vector2(19.0, 0.0), Vector2(18.0, 3.0), Vector2(13.0, 6.4), Vector2(0.0, 7.6)], SAND_L, 28)
	for sx in [-1.0, 1.0]:
		var tp := Vector3(sx * 8.5, 99.0, 3.5)
		K.lathe(c, tp, [Vector2(3.0, 0.0), Vector2(3.0, 3.4), Vector2(3.6, 3.6), Vector2(3.6, 4.2), Vector2(2.4, 5.6), Vector2(0.0, 6.2)], SAND_L, 16)
		K.box(c, tp + Vector3(0, 2.0, -3.0), Vector3(1.4, 1.6, 0.14), K.DARK)
	# arma: çerçeveli yuvarlak levha (yüzeye oturur), 風, sağında dikey kapsül levha
	var ay := 56.0
	var ar := K.r_at(prof, ay)
	var fp := Vector3(0, ay, -ar - 0.6)
	K.prim(c, "cyl", fp, Vector3(32.0, 1.6, 32.0), SAND_D, Vector3(90, 0, 0), 40)
	K.prim(c, "cyl", fp + Vector3(0, 0, -0.5), Vector3(29.0, 1.2, 29.0), BAND, Vector3(90, 0, 0), 40)
	K.prim(c, "cyl", fp + Vector3(0, 0, -0.9), Vector3(25.5, 0.9, 25.5), EMB, Vector3(90, 0, 0), 40)
	_kanji(b, c, fp + Vector3(0, 0, -1.45))
	var vp := Vector3(17.5, ay + 1.0, -K.r_at(prof, ay) * 0.95 - 0.4)
	K.box(c, vp, Vector3(2.4, 13.0, 1.2), BAND, -18.0)
	for s in [-1.0, 1.0]:
		K.prim(c, "cyl", vp + Vector3(0, s * 6.5, 0), Vector3(2.4, 1.2, 2.4), BAND, Vector3(90, -18, 0), 12)
	for k in 4:
		K.box(c, vp + Vector3(0, -4.2 + k * 2.8, -0.65), Vector3(0.9, 1.6, 0.1), K.DARK, -18.0)
	# alt kuşak (gövde setle buluştuğu yerde) + çatlaklar
	K.band(c, Vector3.ZERO, 12.0, K.r_at(prof, 12.0), 2.2, SAND_D, 0)
	K.cracks(c, Vector3.ZERO, prof, 14.0, 88.0, 70, rng)
	# giriş: setten küreye uzanan kemerli revak (sütunlar, kubbe, yeşil perde), basamaklar
	for sx in [-1.0, 1.0]:
		K.lathe(c, Vector3(sx * 8.0, 0, -62.0), [Vector2(1.5, 0.0), Vector2(1.3, 15.6), Vector2(1.9, 16.0), Vector2(1.9, 16.8), Vector2(0.0, 16.8)], SAND_L, 14)
	K.box(c, Vector3(0, 17.6, -60.0), Vector3(20.0, 2.0, 6.0), BAND, 0.0, true)
	K.lathe(c, Vector3(0, 18.6, -60.0), [Vector2(6.0, 0.0), Vector2(5.4, 2.0), Vector2(3.4, 3.6), Vector2(0.0, 4.2)], SAND_L, 22)
	# kapı (2026-12-05 kullanıcı DUZELTamk.png + "yine aşağı düşüyoruz"): meydan rampası 4 m yükseklikte bitiyor, altında zemin
	# yoktu (kapı yerde, araya üç basamak konmuştu). Şimdi rampanın ucundan kapıya kadar 4 m yüksek katı taş sahanlık, kapı
	# sahanlık seviyesinden açılır; yeşil 風影 perdesi kapının üstünde, revak kirişinin altında
	K.box(c, Vector3(0, 2.0, -64.4), Vector3(14.0, 4.0, 12.4), SAND_D, 0.0, true)
	K.box(c, Vector3(0, 4.06, -64.4), Vector3(14.4, 0.12, 12.8), BAND)
	K.box(c, Vector3(0, 14.3, -58.6), Vector3(9.0, 4.2, 0.3), GREEN)
	_kanji2(b, c, Vector3(0, 14.3, -58.9), "風影", 2.0)
	K.box(c, Vector3(0, 7.4, -59.7), Vector3(6.4, 6.8, 1.0), K.DARK)   # set kuşağının (r 59.3) önünde
	for sx2 in [-1.0, 1.0]:
		K.box(c, Vector3(sx2 * 3.6, 7.6, -60.0), Vector3(0.8, 7.2, 0.8), BAND)
	K.box(c, Vector3(0, 11.3, -60.0), Vector3(8.0, 0.8, 0.8), BAND)
	# kuleden çevreye gerilmiş ipler (anime): tepe kuşaktan aşağı, köy yönüne
	for k in 6:
		var a := TAU * (k + 0.3) / 6.0
		var p0 := K.dir(a) * (K.r_at(prof, 84.0) + 0.5) + Vector3(0, 84.0, 0)
		var p1 := K.dir(a) * 96.0 + Vector3(0, 14.0, 0)
		var mid := (p0 + p1) * 0.5 + Vector3(0, -9.0, 0)
		K.rod(c, p0, mid, 0.1, Color(0.3, 0.25, 0.2), 4)
		K.rod(c, mid, p1, 0.1, Color(0.3, 0.25, 0.2), 4)
		K.rod(c, p1, p1 - Vector3(0, 14.5, 0), 0.35, K.WOOD, 6)   # ipi taşıyan direk (meydan halkasında)
		K.prim(c, "sphere", p1, Vector3(0.9, 0.9, 0.9), K.WOOD_D, Vector3.ZERO, 8)


static func _kanji(b, c: Dictionary, p: Vector3) -> void:
	_kanji2(b, c, p, "風", 19.0)


## Builder.kanji yerel (x, y, n) ister: dünya noktasını Builder yereline çevir
static func _kanji2(b, c: Dictionary, p: Vector3, txt: String, s: float) -> void:
	b.kanji(K.loc(c, p), txt, s, INK if txt == "風" else Color(0.98, 0.95, 0.88), 0)

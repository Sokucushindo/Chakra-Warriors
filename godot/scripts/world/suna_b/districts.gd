extends RefCounted
## Suna ekonomik bölgeleri + çarşı — elle 3B (2026-12-04, kullanıcı: "Konoha'daki tarlalar gibi ekonomik bölgeler, animeye uy").
## Rüzgâr Ülkesi çölde: tarla yerine sulanan VAHA BAHÇELERİ (hurma + sebze parselleri, ortada taş kenarlı su kanalı, kuyu kaldıracı
## = şaduf, gölgelik bezleri, kerpiç ambar). Anime Suna'nın kanon işleri: Kukla Birliği (kugutsu atölyeleri: asılı uzuvlar, kafalar,
## tezgâhta yarım kukla), zehir / şifalı ot (bahçede kurutma çerçeveleri). Çöl kenti işleri: çömlekçi fırınları (kovan fırın, kuruyan
## küpler, kil çukuru), boyahane (boya kazanları + uzun kurutulan kumaşlar), kervansaray (avlulu han, at arabası, yük sandıkları, su
## yalağı), sarnıç (alçak kubbeli su deposu + dolap çarkı + havuz), mahalle meydanı (kuyu, palmiye, sedir), çarşı tezgâhları.
## Tüm fonksiyonlar yerel (x, y, n) = Builder yereli; y zemin.

const K = preload("res://scripts/world/suna_b/kit.gd")
const STALLS = preload("res://scripts/world/street_stalls.gd")
const SAND := Color(0.86, 0.73, 0.53)
const SAND_L := Color(0.92, 0.82, 0.64)
const SAND_D := Color(0.72, 0.58, 0.4)
const STONE := Color(0.7, 0.62, 0.5)
const WATER := Color(0.24, 0.46, 0.52)
const SOIL := Color(0.5, 0.36, 0.24)


static func gy(b, x: float, n: float) -> float:
	return float(b._ground_off(x, n, 1.0).x)


static func build(b, x: float, n: float, dn: float) -> void:   # önizleme: her bölgeden biri
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var c := K.ctx(b, 0.0, 0.0, -1.0)
	oasis(c, -80.0, 40.0, 0.0, 70.0, 50.0, rng)
	kilns(c, 0.0, 40.0, 0.0, rng)
	dyeworks(c, 60.0, 40.0, 0.0, rng)
	puppets(c, -70.0, -40.0, 0.0, rng)
	caravanserai(c, 10.0, -40.0, 0.0, rng)
	cistern(c, 80.0, -40.0, rng)
	square(c, 0.0, -100.0, rng)
	for k in 4:
		stall(c, Vector3(-30.0 + k * 9.0, 0, 100.0), 0.0, k, rng)


# ------------------------------------------------------------------ yardımcılar
## yerel bölge çerçevesi: merkez (x, n), dönme rot (derece, 0 = ön güney), u/v bölge içi
static func _p(x: float, n: float, rot: float, u: float, v: float, y := 0.0) -> Vector3:
	var r := deg_to_rad(rot)
	return Vector3(x + u * cos(r) + v * sin(r), y, n - u * sin(r) + v * cos(r))


static func _g(c: Dictionary, p: Vector3) -> Vector3:
	return Vector3(p.x, p.y + gy(c.b, p.x, p.z), p.z)


## alçak kerpiç duvar parçası (a -> e), yumuşak başlık
static func _wall(c: Dictionary, a: Vector3, e: Vector3, h: float, col: Color) -> void:
	var d := e - a
	d.y = 0.0
	var L := d.length()
	if L < 0.3:
		return
	var ry := rad_to_deg(atan2(d.x, d.z))
	var m := _g(c, (a + e) * 0.5)
	K.box(c, m + Vector3(0, h * 0.5, 0), Vector3(0.7, h, L), col, ry, true)
	K.box(c, m + Vector3(0, h + 0.1, 0), Vector3(0.95, 0.22, L + 0.1), col.lightened(0.08), ry)


## sarkık gölgelik bezi: 4 köşe direği + iki eğik yarım bez (ortası sarkar)
static func _sail(c: Dictionary, p: Vector3, w: float, d: float, h: float, ry: float, cloth: Color) -> void:
	var r := deg_to_rad(ry)
	var ax := Vector3(cos(r), 0, -sin(r))
	var az := Vector3(sin(r), 0, cos(r))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var q := _g(c, p + ax * sx * w * 0.5 + az * sz * d * 0.5)
			K.rod(c, q, q + Vector3(0, h + 0.3, 0), 0.1, K.WOOD, 6)
	var top := _g(c, p) + Vector3(0, h, 0)
	for sx in [-1.0, 1.0]:
		K.box(c, top + ax * sx * w * 0.25 - Vector3(0, 0.25, 0), Vector3(w * 0.52, 0.05, d), cloth, ry, false)
		# eğim: bez dış kenardan ortaya doğru 0.5 m sarkar (yan yana iki hafif eğik parça)
	K.box(c, top - Vector3(0, 0.45, 0), Vector3(w * 0.2, 0.05, d * 0.98), cloth.darkened(0.08), ry)


# ------------------------------------------------------------------ çarşı tezgâhı
## 2026-12-05: köyün yemek / kukla tezgâhı (StreetStalls, Suna tarzı: kerpiç tezgâh, sarkık çizgili bez); ön = K.dir(a)
static func stall(c: Dictionary, p: Vector3, a: float, kind: int, rng: RandomNumberGenerator) -> void:
	var q := _g(c, p)
	var o: Vector3 = K.wp(c, q)
	var fw: Vector3 = K.wp(c, q + K.dir(a)) - o
	STALLS.stall(c.b, STALLS.frame(o, fw), "suna", kind, rng)


# ------------------------------------------------------------------ vaha bahçesi (tarla karşılığı)
static func oasis(c: Dictionary, x: float, n: float, rot: float, w: float, d: float, rng: RandomNumberGenerator) -> void:
	var b = c.b
	var hw := w * 0.5
	var hd := d * 0.5
	# çevre kerpiç duvar (ön ve arkada geçit)
	var corners := [_p(x, n, rot, -hw, -hd), _p(x, n, rot, hw, -hd), _p(x, n, rot, hw, hd), _p(x, n, rot, -hw, hd)]
	for i in 4:
		var a: Vector3 = corners[i]
		var e: Vector3 = corners[(i + 1) % 4]
		if i % 2 == 0:
			var m := (a + e) * 0.5
			var u := (e - a).normalized()
			_wall(c, a, m - u * 2.2, 1.6, SAND_D)
			_wall(c, m + u * 2.2, e, 1.6, SAND_D)
			for s in [-1.0, 1.0]:
				var gp := _g(c, m + u * s * 2.4)
				K.box(c, gp + Vector3(0, 1.3, 0), Vector3(1.0, 2.6, 1.0), SAND_L, 0.0, true)
				K.knob(c, gp + Vector3(0, 2.6, 0), 0.45, SAND_L)
		else:
			_wall(c, a, e, 1.6, SAND_D)
	# orta su kanalı (taş kenarlı) + iki uçta kuyu kaldıracı
	var k0 := _g(c, _p(x, n, rot, 0.0, -hd + 1.0))
	var k1 := _g(c, _p(x, n, rot, 0.0, hd - 1.0))
	var kr := rad_to_deg(atan2((k1 - k0).x, (k1 - k0).z))
	var km := (k0 + k1) * 0.5
	var kl := k0.distance_to(k1)
	K.box(c, km + Vector3(0, 0.08, 0), Vector3(1.4, 0.1, kl), WATER, kr)
	for s in [-1.0, 1.0]:
		var side := Vector3(cos(deg_to_rad(kr)), 0, -sin(deg_to_rad(kr)))
		K.box(c, km + side * s * 0.95 + Vector3(0, 0.15, 0), Vector3(0.5, 0.4, kl), STONE, kr, true)
	_shaduf(c, _p(x, n, rot, 2.6, -hd + 3.0), rot, rng)
	_shaduf(c, _p(x, n, rot, -2.6, hd - 3.0), rot + 180.0, rng)
	# parseller: iki yanda sebze / şifalı ot sıraları (FarmKit), aralarında hurmalar
	var cols := maxi(1, int((hw - 4.0) / 11.0))
	var rows := maxi(1, int((d - 6.0) / 10.0))
	for side in [-1.0, 1.0]:
		for ci in cols:
			for ri in rows:
				var u: float = side * (3.5 + 5.0 + ci * 11.0)
				var v := -hd + 4.0 + 5.0 + ri * 10.0
				var cp := _p(x, n, rot, u, v)
				load("res://scripts/world/farm_kit.gd").veg(b, cp.x, cp.z, rot, 8.0, 7.6, rng, ["", "yesillik", "balkabagi", "fasulye"][(ci + ri) % 4])
				if (ci + ri) % 3 == 0:
					_sail(c, cp, 8.6, 8.0, 2.8, rot, K.CLOTH[(ci * 2 + ri) % K.CLOTH.size()].lightened(0.1))
	# hurmalar: kanal boyu + duvar dibi
	var pv := -hd + 3.0
	while pv < hd - 2.0:
		for s in [-1.0, 1.0]:
			K.palm(c, _g(c, _p(x, n, rot, s * 2.6, pv)), rng.randf_range(0.85, 1.15), rng.randi(), rng.randf() * 360.0)
		pv += 9.0
	for k in int(w / 9.0):
		var u := -hw + 4.0 + k * 9.0
		K.palm(c, _g(c, _p(x, n, rot, u, hd - 1.8)), rng.randf_range(0.9, 1.25), rng.randi(), rng.randf() * 360.0)
	# kerpiç ambar + şifalı ot kurutma çerçevesi + küpler
	var ap := _g(c, _p(x, n, rot, hw - 5.0, -hd + 5.0))
	K.box(c, ap + Vector3(0, 1.8, 0), Vector3(6.0, 3.6, 5.0), SAND, rot, true)
	K.lathe(c, ap + Vector3(0, 3.6, 0), [Vector2(2.6, 0.0), Vector2(2.2, 1.2), Vector2(0.0, 1.9)], SAND_L, 16, false)
	K.door(c, ap + K.dir(-deg_to_rad(rot)) * 2.5, -deg_to_rad(rot), 1.4, 2.2, SAND_D, K.CLOTH[0])
	_herb_rack(c, _p(x, n, rot, -hw + 5.0, -hd + 5.0), rot)
	for k in 3:
		K.jar(c, _g(c, _p(x, n, rot, hw - 8.6 + k * 0.9, -hd + 2.0)), 0.8)


## şaduf: iki ayak + yatay mil + uzun kaldıraç (bir ucunda kova, öbüründe taş karşı ağırlık) + taş kuyu ağzı
static func _shaduf(c: Dictionary, p: Vector3, rot: float, rng: RandomNumberGenerator) -> void:
	var q := _g(c, p)
	K.prim(c, "cyl", q + Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 1.8), STONE, Vector3.ZERO, 14)
	K.prim(c, "cyl", q + Vector3(0, 0.91, 0), Vector3(1.3, 0.04, 1.3), WATER.darkened(0.3), Vector3.ZERO, 14)
	var r := deg_to_rad(rot)
	var ax := Vector3(cos(r), 0, -sin(r))
	var piv := q + ax * 1.6 + Vector3(0, 3.0, 0)
	for s in [-1.0, 1.0]:
		var f: Vector3 = q + ax * 1.6 + Vector3(sin(r), 0, cos(r)) * s * 0.5
		K.rod(c, f, f + Vector3(0, 3.1, 0), 0.12, K.WOOD, 6)
	var lv := Vector3(-ax.x, 0.35, -ax.z).normalized()
	var a0 := piv + lv * 2.4
	var a1 := piv - lv * 2.0
	K.rod(c, a1, a0, 0.1, K.WOOD_D, 6)
	K.prim(c, "sphere", a1 - Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.7), STONE.darkened(0.1), Vector3.ZERO, 8)
	K.rod(c, a0, Vector3(q.x, a0.y - 2.2, q.z), 0.025, K.WOOD_D, 4)
	K.prim(c, "cyl", Vector3(q.x, a0.y - 2.4, q.z), Vector3(0.45, 0.45, 0.45), K.WOOD, Vector3.ZERO, 8)


static func _herb_rack(c: Dictionary, p: Vector3, rot: float) -> void:
	var q := _g(c, p)
	var r := deg_to_rad(rot)
	var ax := Vector3(cos(r), 0, -sin(r))
	for s in [-1.0, 1.0]:
		K.rod(c, q + ax * s * 2.0, q + ax * s * 2.0 + Vector3(0, 2.4, 0), 0.08, K.WOOD, 6)
	for y in [1.4, 2.2]:
		K.rod(c, q - ax * 2.0 + Vector3(0, y, 0), q + ax * 2.0 + Vector3(0, y, 0), 0.04, K.WOOD_D, 4)
		for k in 7:
			var hp := q + ax * (-1.6 + k * 0.53) + Vector3(0, y - 0.35, 0)
			K.prim(c, "cone", hp, Vector3(0.24, 0.6, 0.24), Color(0.42, 0.5, 0.26).lerp(Color(0.6, 0.5, 0.3), (k % 3) / 2.0), Vector3(180, 0, 0), 5)


# ------------------------------------------------------------------ çömlekçi fırınları
static func kilns(c: Dictionary, x: float, n: float, rot: float, rng: RandomNumberGenerator) -> void:
	for k in 3:
		var kp := _g(c, _p(x, n, rot, -12.0 + k * 12.0, 6.0))
		var prof := [Vector2(3.6, 0.0), Vector2(3.8, 1.4), Vector2(3.2, 3.4), Vector2(1.6, 5.0), Vector2(0.7, 5.6)]
		K.lathe(c, kp, prof, CLAY_SOOT(k), 18)
		K.prim(c, "cyl", kp + Vector3(0, 6.1, 0), Vector3(1.4, 1.2, 1.4), K.CLAY_D.darkened(0.2), Vector3.ZERO, 10)   # baca ağzı
		var fa := deg_to_rad(-rot)
		var fd := K.dir(fa)
		K.box(c, kp + fd * 3.4 + Vector3(0, 0.75, 0), Vector3(1.4, 1.5, 0.6), K.DARK, rad_to_deg(-fa))   # ateş ağzı
		K.prim(c, "sphere", kp + fd * 3.5 + Vector3(0, 0.35, 0), Vector3(1.0, 0.4, 0.5), Color(1.0, 0.5, 0.15), Vector3.ZERO, 8)   # köz
		for j in 4:   # odun yığını
			K.rod(c, kp + fd * 5.2 + Vector3(-0.8, 0.2 + j * 0.24, (j % 2) * 0.3), kp + fd * 5.2 + Vector3(0.8, 0.2 + j * 0.24, (j % 2) * 0.3), 0.12, K.WOOD_D, 5)
	# kuruma rafları: kademeli tahta raflarda sıra sıra küp
	for r2 in 2:
		var rp := _p(x, n, rot, -8.0 + r2 * 16.0, -6.0)
		var q := _g(c, rp)
		for y in [0.0, 0.9, 1.8]:
			K.box(c, q + Vector3(0, y + 0.5, 0), Vector3(8.0, 0.1, 1.4), K.WOOD, rot)
			for j in 6:
				var jp := _p(rp.x, rp.z, rot, -3.3 + j * 1.3, 0.0)
				K.jar(c, Vector3(jp.x, q.y + y + 0.55, jp.z), 0.5 + (j % 2) * 0.1)
		for s in [-1.0, 1.0]:
			var lp := _g(c, _p(rp.x, rp.z, rot, s * 4.0, 0.0))
			K.box(c, lp + Vector3(0, 1.3, 0), Vector3(0.15, 2.6, 1.4), K.WOOD_D, rot)
	# kil çukuru + kerpiç atölye (tenteli) + çark
	var cp := _g(c, _p(x, n, rot, 15.0, -8.0))
	K.prim(c, "cyl", cp + Vector3(0, 0.05, 0), Vector3(7.0, 0.1, 7.0), SOIL.darkened(0.1), Vector3.ZERO, 16)
	K.prim(c, "cyl", cp + Vector3(0, 0.25, 0), Vector3(7.6, 0.5, 7.6), SAND_D, Vector3.ZERO, 16)
	var wp2 := _g(c, _p(x, n, rot, -16.0, -8.0))
	K.box(c, wp2 + Vector3(0, 1.8, 0), Vector3(7.0, 3.6, 5.0), SAND, rot, true)
	K.awning(c, wp2 + K.dir(deg_to_rad(-rot)) * 2.5, deg_to_rad(-rot), 6.0, 2.6, 3.2, K.CLOTH[3])
	K.prim(c, "cyl", wp2 + K.dir(deg_to_rad(-rot)) * 4.0 + Vector3(0, 0.6, 0), Vector3(1.0, 0.12, 1.0), K.WOOD_D, Vector3.ZERO, 12)   # çömlek çarkı
	K.box(c, wp2 + K.dir(deg_to_rad(-rot)) * 4.0 + Vector3(0, 0.27, 0), Vector3(0.3, 0.55, 0.3), K.WOOD_D, rot)
	K.jar(c, wp2 + K.dir(deg_to_rad(-rot)) * 4.0 + Vector3(0, 0.66, 0), 0.35)


static func CLAY_SOOT(k: int) -> Color:
	return Color(0.66, 0.44, 0.3).lerp(Color(0.42, 0.32, 0.26), k * 0.25)


# ------------------------------------------------------------------ boyahane
static func dyeworks(c: Dictionary, x: float, n: float, rot: float, rng: RandomNumberGenerator) -> void:
	var dyes := [Color(0.16, 0.3, 0.62), Color(0.72, 0.16, 0.14), Color(0.9, 0.68, 0.12), Color(0.2, 0.48, 0.36), Color(0.5, 0.24, 0.5), Color(0.86, 0.42, 0.12)]
	# kazan ızgarası (taş kenarlı yuvarlak havuzlar)
	for i in 3:
		for j in 4:
			var vp := _g(c, _p(x, n, rot, -9.0 + j * 6.0, -8.0 + i * 5.0))
			K.prim(c, "cyl", vp + Vector3(0, 0.45, 0), Vector3(3.6, 0.9, 3.6), STONE, Vector3.ZERO, 16)
			K.prim(c, "cyl", vp + Vector3(0, 0.88, 0), Vector3(2.9, 0.06, 2.9), dyes[(i * 4 + j) % dyes.size()], Vector3.ZERO, 16)
	# uzun kurutma çerçeveleri: iki yüksek direk + üst mil + aşağı sarkan uzun kumaşlar
	for f in 3:
		var fp := _p(x, n, rot, -10.0 + f * 10.0, 10.0)
		var q := _g(c, fp)
		var r := deg_to_rad(rot)
		var ax := Vector3(cos(r), 0, -sin(r))
		for s in [-1.0, 1.0]:
			K.rod(c, q + ax * s * 4.2, q + ax * s * 4.2 + Vector3(0, 7.2, 0), 0.14, K.WOOD, 6)
		K.rod(c, q - ax * 4.4 + Vector3(0, 7.0, 0), q + ax * 4.4 + Vector3(0, 7.0, 0), 0.1, K.WOOD_D, 6)
		for k in 6:
			var cp := q + ax * (-3.4 + k * 1.36) + Vector3(0, 7.0 - 2.9, 0)
			K.box(c, cp, Vector3(1.05, 5.8, 0.04), dyes[(k + f * 2) % dyes.size()], rot, false, rng.randf_range(-4, 4))
	# boya ambarı (kerpiç, tenteli) + çuvallar
	var ap := _g(c, _p(x, n, rot, 16.0, -4.0))
	K.box(c, ap + Vector3(0, 2.0, 0), Vector3(6.0, 4.0, 8.0), SAND, rot, true)
	K.awning(c, ap + K.dir(deg_to_rad(-rot) - PI * 0.5) * 3.0, deg_to_rad(-rot) - PI * 0.5, 7.0, 2.4, 3.4, dyes[0])
	for k in 4:
		K.prim(c, "sphere", _g(c, _p(x, n, rot, 12.4, -7.0 + k * 1.6)) + Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 1.1), Color(0.8, 0.72, 0.56), Vector3.ZERO, 8)


# ------------------------------------------------------------------ Kukla Birliği atölyeleri (kugutsu kōbō)
static func puppets(c: Dictionary, x: float, n: float, rot: float, rng: RandomNumberGenerator) -> void:
	for k in 3:
		var u := -14.0 + k * 14.0
		var wp := _g(c, _p(x, n, rot, u, 4.0))
		var fa := -deg_to_rad(rot)
		var fd := K.dir(fa)
		var sd := Vector3(cos(fa), 0, sin(fa))
		# kerpiç atölye: geniş açık ön (koyu iç), üstte alçak kubbe
		K.box(c, wp + Vector3(0, 2.4, 0) - fd * 0.5, Vector3(10.0, 4.8, 7.0), SAND if k != 1 else SAND_L, rot, true)
		K.box(c, wp + fd * 3.02 + Vector3(0, 1.7, 0), Vector3(7.0, 3.2, 0.1), K.DARK, rot)
		K.prim(c, "hemi", wp + Vector3(0, 4.8, -0.5) - fd * 0.0, Vector3(6.0, 3.2, 6.0), SAND_L, Vector3.ZERO, 16)
		K.box(c, wp + fd * 3.3 + Vector3(0, 3.6, 0), Vector3(8.0, 0.5, 0.8), K.WOOD_D, rot)   # kiriş: üstüne asılı parçalar
		# asılı kukla uzuvları + kafaları
		for j in 7:
			var hp := wp + fd * 3.4 + sd * (-3.0 + j * 1.0) + Vector3(0, 3.3, 0)
			K.rod(c, hp, hp - Vector3(0, 0.5, 0), 0.015, K.WOOD_D, 3)
			if j % 3 == 1:
				K.prim(c, "sphere", hp - Vector3(0, 0.85, 0), Vector3(0.5, 0.6, 0.5), Color(0.82, 0.7, 0.52), Vector3.ZERO, 8)
				K.box(c, hp - Vector3(0, 0.8, 0) + fd * 0.24, Vector3(0.3, 0.08, 0.04), K.DARK, rot)
			else:
				K.rod(c, hp - Vector3(0, 0.5, 0), hp - Vector3(0, 1.9, 0), 0.09, Color(0.66, 0.5, 0.34), 6)
				K.prim(c, "sphere", hp - Vector3(0, 1.2, 0), Vector3(0.22, 0.22, 0.22), K.WOOD_D, Vector3.ZERO, 6)
		# önde tezgâh + üstünde yarım kukla (gövde, kafa, kollar) + alet sandığı
		var tp := wp + fd * 5.0
		K.box(c, tp + Vector3(0, 0.45, 0), Vector3(3.6, 0.9, 1.4), K.WOOD, rot, true)
		K.box(c, tp + Vector3(0, 1.25, 0), Vector3(0.9, 0.7, 0.5), Color(0.6, 0.45, 0.3), rot + 90.0)
		K.prim(c, "sphere", tp + Vector3(0.8, 1.15, 0), Vector3(0.55, 0.62, 0.55), Color(0.8, 0.68, 0.5), Vector3.ZERO, 8)
		for s in [-1.0, 1.0]:
			K.rod(c, tp + Vector3(0, 1.3, 0) + sd * s * 0.4, tp + Vector3(-0.9, 1.0, 0) + sd * s * 0.9, 0.07, Color(0.6, 0.45, 0.3), 5)
		K.crate(c, tp + sd * 2.6, 0.9, rot)
		K.crate(c, tp + sd * 2.6 + Vector3(0, 0.9, 0), 0.7, rot + 20.0)
	# avlu: tahta antrenman kuklaları (direk + kollar + kafa)
	for k in 4:
		var dp := _g(c, _p(x, n, rot, -9.0 + k * 6.0, -6.0))
		K.rod(c, dp, dp + Vector3(0, 2.0, 0), 0.16, K.WOOD, 6)
		K.rod(c, dp + Vector3(-0.8, 1.5, 0), dp + Vector3(0.8, 1.5, 0), 0.08, K.WOOD_D, 5)
		K.prim(c, "sphere", dp + Vector3(0, 2.25, 0), Vector3(0.45, 0.5, 0.45), Color(0.78, 0.64, 0.46), Vector3.ZERO, 8)
		(c.b as Builder)._collide(K.wp(c, dp + Vector3(0, 1.0, 0)), Vector3(0.4, 2.0, 0.4), 0.0)


# ------------------------------------------------------------------ kervansaray
static func caravanserai(c: Dictionary, x: float, n: float, rot: float, rng: RandomNumberGenerator) -> void:
	var hw := 15.0
	var h := 5.2
	var corners := [_p(x, n, rot, -hw, -hw), _p(x, n, rot, hw, -hw), _p(x, n, rot, hw, hw), _p(x, n, rot, -hw, hw)]
	for i in 4:
		var a: Vector3 = corners[i]
		var e: Vector3 = corners[(i + 1) % 4]
		var u := (e - a).normalized()
		var m := (a + e) * 0.5
		if i == 0:   # ön: büyük kemerli kapı
			_wall(c, a, m - u * 3.4, h, SAND)
			_wall(c, m + u * 3.4, e, h, SAND)
			var gp := _g(c, m)
			K.box(c, gp + Vector3(0, h + 1.6, 0), Vector3(8.4, 3.2, 1.6), SAND_L, rot, true)
			for s in [-1.0, 1.0]:
				K.box(c, gp + u * s * 3.9 + Vector3(0, (h + 3.2) * 0.5, 0), Vector3(1.2, h + 3.2, 1.8), SAND_D, rot, true)
				K.knob(c, gp + u * s * 3.9 + Vector3(0, h + 3.2, 0), 0.7, SAND_L)
		else:
			_wall(c, a, e, h, SAND)
	# içte revak: duvar diplerinde sütunlu gölgelik (üç kenar)
	for i in range(1, 4):
		var a: Vector3 = corners[i]
		var e: Vector3 = corners[(i + 1) % 4]
		var u := (e - a).normalized()
		var inn := (_p(x, n, rot, 0, 0) - (a + e) * 0.5).normalized()
		var L := a.distance_to(e)
		var m := (a + e) * 0.5
		K.box(c, _g(c, m + inn * 2.2) + Vector3(0, 3.6, 0), Vector3(L - 2.0, 0.3, 4.0), SAND_L, rad_to_deg(atan2(inn.x, inn.z)))
		for k in int((L - 4.0) / 4.0) + 1:
			var pp := _g(c, a + u * (2.0 + k * 4.0) + inn * 4.0)
			K.lathe(c, pp, [Vector2(0.35, 0.0), Vector2(0.3, 3.4), Vector2(0.5, 3.6)], SAND_L, 8)
	# avlu: su yalağı, iki araba, sandıklar, çuvallar, çadır
	var tp := _g(c, _p(x, n, rot, 0, 2.0))
	K.box(c, tp + Vector3(0, 0.45, 0), Vector3(6.0, 0.9, 1.6), STONE, rot, true)
	K.box(c, tp + Vector3(0, 0.86, 0), Vector3(5.4, 0.05, 1.1), WATER, rot)
	for s in [-1.0, 1.0]:
		_cart(c, _p(x, n, rot, s * 7.0, -4.0), rot + s * 25.0, rng)
	for k in 6:
		var cp := _p(x, n, rot, -9.0 + (k % 3) * 1.4, 8.0 + (k / 3) * 1.4)
		K.crate(c, _g(c, cp), 1.2, rot + k * 7.0)
	for k in 5:
		K.prim(c, "sphere", _g(c, _p(x, n, rot, 6.0 + k * 1.1, 9.0)) + Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 1.0), Color(0.78, 0.7, 0.54), Vector3.ZERO, 8)


static func _cart(c: Dictionary, p: Vector3, ry: float, rng: RandomNumberGenerator) -> void:
	var q := _g(c, p)
	var r := deg_to_rad(ry)
	var ax := Vector3(cos(r), 0, -sin(r))
	var az := Vector3(sin(r), 0, cos(r))
	K.box(c, q + Vector3(0, 1.1, 0), Vector3(2.2, 0.25, 3.6), K.WOOD, ry, true)
	for s in [-1.0, 1.0]:
		K.box(c, q + ax * s * 1.05 + Vector3(0, 1.5, 0), Vector3(0.1, 0.6, 3.6), K.WOOD_D, ry)
		K.prim(c, "cyl", q + ax * s * 1.25 + Vector3(0, 0.75, 0), Vector3(1.5, 0.16, 1.5), K.WOOD_D, Vector3(0, ry, 90), 12)
	K.rod(c, q + az * 1.8 + Vector3(0, 1.0, 0), q + az * 4.0 + Vector3(0, 0.4, 0), 0.07, K.WOOD, 5)
	K.crate(c, q + Vector3(0, 1.25, 0) - az * 0.6, 1.0, ry)
	K.prim(c, "sphere", q + Vector3(0, 1.75, 0) + az * 0.8, Vector3(1.0, 0.8, 1.0), Color(0.8, 0.72, 0.56), Vector3.ZERO, 8)


# ------------------------------------------------------------------ sarnıç
static func cistern(c: Dictionary, x: float, n: float, rng: RandomNumberGenerator) -> void:
	var q := _g(c, Vector3(x, 0, n))
	# alçak kubbeli depo (yürünebilir kubbe), çevresinde taş kuşak, merdivenli giriş
	K.lathe(c, q, [Vector2(14.0, 0.0), Vector2(14.0, 3.0), Vector2(13.0, 5.4), Vector2(9.0, 8.4), Vector2(0.0, 10.0)], SAND_L, 36)
	K.band(c, q, 2.8, 14.0, 1.4, SAND_D, 18)
	K.knob(c, q + Vector3(0, 9.8, 0), 1.2, SAND_L)
	K.door(c, q + Vector3(0, 0, -14.0), 0.0, 2.2, 3.2, SAND_D, K.CLOTH[2])
	# dolap çarkı (ahşap halka + kovalar) + önündeki havuz
	var wq := q + Vector3(18.0, 0, 0)
	K.prim(c, "cyl", wq + Vector3(0, 0.5, 0), Vector3(9.0, 1.0, 9.0), STONE, Vector3.ZERO, 24)
	K.prim(c, "cyl", wq + Vector3(0, 0.95, 0), Vector3(8.0, 0.06, 8.0), WATER, Vector3.ZERO, 24)
	var hub := wq + Vector3(0, 3.6, 2.2)
	K.prim(c, "torus", hub, Vector3(6.4, 1.2, 6.4), K.WOOD, Vector3(90, 0, 0), 24)
	for k in 8:
		var a := TAU * k / 8.0
		K.rod(c, hub, hub + Vector3(cos(a) * 3.0, sin(a) * 3.0, 0), 0.1, K.WOOD_D, 5)
		K.prim(c, "cyl", hub + Vector3(cos(a) * 3.2, sin(a) * 3.2, 0.5), Vector3(0.5, 0.6, 0.5), K.CLAY, Vector3.ZERO, 8)
	for s in [-1.0, 1.0]:
		K.rod(c, wq + Vector3(s * 0.0, 0.0, 2.2 + s * 1.0), hub + Vector3(0, 0, s * 1.0), 0.18, K.WOOD, 6)
	(c.b as Builder)._collide(K.wp(c, wq + Vector3(0, 0.5, 0)), Vector3(9.0, 1.0, 9.0), 0.0)
	for k in 6:
		K.palm(c, _g(c, q + Vector3(cos(k * 1.05) * 17.5, 0, sin(k * 1.05) * 17.5 + 4.0)), rng.randf_range(0.9, 1.2), rng.randi(), rng.randf() * 360.0)


# ------------------------------------------------------------------ mahalle meydanı
static func square(c: Dictionary, x: float, n: float, rng: RandomNumberGenerator) -> void:
	var q := _g(c, Vector3(x, 0, n))
	K.prim(c, "cyl", q + Vector3(0, 0.03, 0), Vector3(20.0, 0.06, 20.0), Color(0.8, 0.68, 0.5), Vector3.ZERO, 28)
	# kuyu: taş bilezik + iki ayak + çatı tahtası + makara + kova
	K.prim(c, "cyl", q + Vector3(0, 0.5, 0), Vector3(2.4, 1.0, 2.4), STONE, Vector3.ZERO, 16)
	K.prim(c, "cyl", q + Vector3(0, 1.01, 0), Vector3(1.8, 0.04, 1.8), WATER.darkened(0.35), Vector3.ZERO, 16)
	(c.b as Builder)._collide(K.wp(c, q + Vector3(0, 0.5, 0)), Vector3(2.4, 1.0, 2.4), 0.0)
	for s in [-1.0, 1.0]:
		K.rod(c, q + Vector3(s * 1.05, 0.9, 0), q + Vector3(s * 1.05, 3.0, 0), 0.1, K.WOOD, 6)
	K.box(c, q + Vector3(0, 3.15, 0), Vector3(2.8, 0.12, 1.4), K.WOOD_D, 8.0)
	K.rod(c, q + Vector3(-1.0, 2.6, 0), q + Vector3(1.0, 2.6, 0), 0.12, K.WOOD_D, 6)
	K.rod(c, q + Vector3(0.2, 2.6, 0), q + Vector3(0.2, 1.6, 0), 0.02, K.WOOD_D, 3)
	K.prim(c, "cyl", q + Vector3(0.2, 1.4, 0), Vector3(0.4, 0.42, 0.4), K.WOOD, Vector3.ZERO, 8)
	# palmiyeler + sedirler + küpler (her meydan biraz farklı)
	var np := 3 + rng.randi() % 3
	for k in np:
		var a := TAU * k / np + rng.randf() * 0.4
		K.palm(c, _g(c, Vector3(x + cos(a) * 7.5, 0, n + sin(a) * 7.5)), rng.randf_range(0.8, 1.2), rng.randi(), rng.randf() * 360.0)
	for k in 3:
		var a := TAU * (k + 0.5) / 3.0 + rng.randf() * 0.3
		var bp := _g(c, Vector3(x + cos(a) * 5.0, 0, n + sin(a) * 5.0))
		var ry := rad_to_deg(-a) + 90.0
		K.box(c, bp + Vector3(0, 0.45, 0), Vector3(2.6, 0.9, 0.9), SAND_D, ry, true)
		K.box(c, bp + Vector3(0, 0.95, 0), Vector3(2.4, 0.12, 0.8), K.CLOTH[(k + rng.randi()) % K.CLOTH.size()], ry)
	for k in 2 + rng.randi() % 3:
		K.jar(c, _g(c, Vector3(x + rng.randf_range(-3.0, 3.0), 0, n + rng.randf_range(2.0, 3.5))), rng.randf_range(0.6, 1.0))

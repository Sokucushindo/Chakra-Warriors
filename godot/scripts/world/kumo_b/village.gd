extends RefCounted
## Kumogakure — baştan elle 3B köy (2026-12-05). BuildSites.kumo buraya yönlenir (OLDB=1 eski köy).
## Kaynak: köyler/Kumogakure.webp, _tmp/kref/kumo_*.jpg (anime): bulutların üstünde kaya iğneleri ve düz tepeli kaya sütunları;
## sütunların tepesine / yamacına tutunmuş beyaz silindir-kase gövdeli mavi çatılı evler; sütunlar arası asma köprüler; en yüksek
## iğnenin tepesinde mavi yumurta Raikage binası; sütunların belinde bulut kuşakları; pazar sokağında mavi saçaklı dükkânlar + çadırlar.
##
## ŞEHİR PLANI (yerel açı: 0 kuzey, 90 doğu; yarıçap m, köy r = 1100):
##  - Merkez (< 120): Raikage iğnesi + sarmal merdiven + zirve platformu + yumurta bina, güneyde Kage meydanı, kuzeyde bahçe
##  - Pazar (kapı yollarının iki yanı, 130-560): tezgâh sıraları + dükkân türü evler + adı olan 6 dükkân + oyuncu evi
##  - Kajiba / demirhane (~88°, 240-720): yüksek fırın, döküm holü, cevher, ray; sokaklarda demirci evleri
##  - Ishikiriba / taş ocağı (~48°, 930): kesik kaya kademeleri, vinç, maden ağzı
##  - Cha-batake / çay terasları (150-222°, 830-1060): kademeli taş teraslar + çay sıraları, alt sette pirinç (FarmKit)
##  - Taki-ba / şelale (~330°, 620): şelaleli kaya, havuz, su değirmeni, kemerli kanal
##  - Raiton antrenman alanı (~246°, 650)
##  - Konut: tüm sokakların (Game.roads) iki yanı bitişik nizam, çekirdekte (< 480) iki sıra; kaya sütunlarının tepesi ve yamaç
##    çıkıntılarında evler; sütunlar arası asma köprüler
##  - Kapılar: iki kapı yolunun köy kenarında kaya sütunlu kemer

const STALLS = preload("res://scripts/world/street_stalls.gd")
const KIT = preload("res://scripts/world/kumo_b/kit.gd")
const MH = preload("res://scripts/world/kumo_b/houses.gd")
const RAI = preload("res://scripts/world/kumo_b/raikage.gd")
const DIST = preload("res://scripts/world/kumo_b/districts.gd")

const ROCK := Color(0.6, 0.57, 0.52)
const DECK := Color(0.8, 0.8, 0.77)
const STONE := Color(0.72, 0.7, 0.66)
const BLUE := Color(0.24, 0.45, 0.72)
const YEL := Color(0.92, 0.75, 0.2)
const WHITE := Color(0.93, 0.93, 0.91)

const FORGE_A := 88.0
const QUARRY := Vector2(48.0, 930.0)
const HYDRO := Vector2(330.0, 620.0)
const TRAIN := Vector2(246.0, 650.0)
const FARM := [150.0, 222.0, 830.0, 1060.0]
static var crag_discs: Array = []    # ev doldurma: kaya / bölge yapısı dairesi [x, n, r] (crag çarpışması alan kaydına girmiyor)
static var last_bridges: Array = []   # ölçüm testi: [a0 (Vector3 yerel), a1]
static var last_pillars: Array = []   # ölçüm testi (dbg_kumo_check) için: [x, n, tepe yarıçapı, yükseklik]


static func _ang(x: float, n: float) -> float:
	return fposmod(rad_to_deg(atan2(x, n)), 360.0)


static func _adiff(a: float, c: float) -> float:
	return absf(wrapf(a - c, -180.0, 180.0))


## Yerel noktanın bölgesi
static func zone(x: float, n: float, gates: Array) -> String:
	var d := Vector2(x, n).length()
	var a := _ang(x, n)
	if d < 120.0:
		return "center"
	for g in gates:
		if _adiff(a, float(g)) < 16.0 and d < 560.0:
			return "market"
	if _adiff(a, FORGE_A) < 26.0 and d > 240.0 and d < 720.0:
		return "forge"
	if Vector2(x, n).distance_to(KIT.dirv(QUARRY.x) * QUARRY.y) < 95.0:
		return "quarry"
	if a > float(FARM[0]) and a < float(FARM[1]) and d > float(FARM[2]) - 20.0:
		return "farm"
	if Vector2(x, n).distance_to(KIT.dirv(HYDRO.x) * HYDRO.y) < 70.0:
		return "hydro"
	if Vector2(x, n).distance_to(KIT.dirv(TRAIN.x) * TRAIN.y) < 60.0:
		return "train"
	return "core" if d < 480.0 else "outer"


static func build(parent: Node3D, v: Dictionary) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Kumo")
	b.view_dist = 6000.0
	b.landscape = false   # peyzaj boşluk doldurucusu tarla / ocak / şelale alanlarına ev dikiyordu: bölgeler elle
	var rng = BuildSites._rng(4)
	var r := float(v["r"])
	var gates: Array = v.get("gates", [])
	var site_cl: Array = BuildSites._site_clear(v)
	var t0 := Time.get_ticks_msec()
	MH.ensure()
	crag_discs = [[KIT.dirv(FORGE_A).x * 330.0, KIT.dirv(FORGE_A).y * 330.0, 62.0], [KIT.dirv(QUARRY.x).x * QUARRY.y, KIT.dirv(QUARRY.x).y * QUARRY.y, 125.0],
		[KIT.dirv(HYDRO.x).x * HYDRO.y, KIT.dirv(HYDRO.x).y * HYDRO.y, 105.0], [KIT.dirv(TRAIN.x).x * TRAIN.y, KIT.dirv(TRAIN.x).y * TRAIN.y, 45.0]]
	last_bridges = []
	for g0 in gates:
		var gq := KIT.dirv(float(g0)) * (r - 50.0)
		crag_discs.append([gq.x, gq.y, 32.0])
	# ---------------------------------------------------------------- ekonomik bölgeler (önce: katı alanları evleri iter)
	DIST.forge(b, KIT.dirv(FORGE_A) * 330.0, FORGE_A + 180.0, BuildSites._rng(41), site_cl)
	DIST.quarry(b, KIT.dirv(QUARRY.x) * QUARRY.y, QUARRY.x + 180.0, BuildSites._rng(42), site_cl)
	DIST.hydro(b, KIT.dirv(HYDRO.x) * HYDRO.y, HYDRO.x + 180.0, BuildSites._rng(43), site_cl, "kumo_falls")
	DIST.training(b, KIT.dirv(TRAIN.x) * TRAIN.y, BuildSites._rng(44), site_cl)
	await BuildSites._yield()
	if not is_instance_valid(b.root):
		return
	DIST.terraces(b, float(FARM[0]), float(FARM[1]), float(FARM[2]), float(FARM[3]), BuildSites._rng(45), site_cl)
	await BuildSites._yield()
	if not is_instance_valid(b.root):
		return
	for g in gates:
		var gd := KIT.dirv(float(g))
		DIST.gate(b, gd.x * (r - 50.0), gd.y * (r - 50.0), float(g), BuildSites._rng(46))
	# ---------------------------------------------------------------- Raikage iğnesi + merkez
	await _center(b, rng)
	if not is_instance_valid(b.root):
		return
	# ---------------------------------------------------------------- kaya sütunları (eski yerleşim, aynı tohum)
	var mist_pts: Array = []
	var pillars: Array = await _pillars(b, v, rng, site_cl, gates, mist_pts)
	if not is_instance_valid(b.root):
		return
	last_pillars = pillars
	_bridges(b, pillars)
	await BuildSites._yield()
	# ---------------------------------------------------------------- pazar, dükkânlar, oyuncu evi
	await _market(b, v, gates, site_cl)
	if not is_instance_valid(b.root):
		return
	LazyFx.g("GambleHouse").place_auto(b, 80.0)   # kumarhane: evlerden önce
	# ---------------------------------------------------------------- sokak evleri (tüm yolların iki yanı)
	await _street_houses(b, v, gates, site_cl)
	if not is_instance_valid(b.root):
		return
	await _block_fill(b, v, gates, site_cl)
	if not is_instance_valid(b.root):
		return
	# ---------------------------------------------------------------- bulutlar
	LazyFx.g("VillageStyles").mist(b, 70, 40, r * 0.9, 60, 200, 70, rng, 0.42)
	LazyFx.g("VillageStyles").mist_points(b, mist_pts, 46.0, rng, 0.6)
	BuildSites._kage_garden(b, "kumo", Vector2(0, 66.0), 0.0, false, -1.5)   # sarmal merdivenin dibi (kuzey) bahçe kapısı
	print("Kumo elle köy: %d ev, %d sütun, %d ms" % [b.houses.size(), pillars.size(), Time.get_ticks_msec() - t0])
	b.finish()


# ================================================================== merkez: Raikage iğnesi
static func _center(b, rng: RandomNumberGenerator) -> void:
	# iğne (eski ile aynı kaya, onaylı tırmanma)
	b.crag(Vector3(0, -6, 0), 120, 266, ROCK.darkened(0.06), 115, true, 0)
	# sarmal taş merdiven (eski basamak yerleri + çarpışması aynı; her basamağa alt taşıyıcı, dış kenarda korkuluk dikmesi)
	var prev := Vector3.INF
	var NS := 147   # 140 eski basamak + zirveye kadar 7 (eskiden son basamak platformun 11 m altında kalıyordu)
	for s in NS:
		var sp := _stair(s)
		var y := sp.y
		var a := sp.w
		var o := Vector2(sp.x, sp.z)
		var rr := o.length()
		b.box(Vector3(o.x, y, o.y), Vector3(6, 0.6, 3.2), Color(0.72, 0.7, 0.66), a + 90.0, false)   # sahanlık: zemini rampa (kutu kenarı 0.3 m eşik olup oyuncuyu takıyordu)
		var oi := Builder.rot(0, rr - 2.4, a)
		b.box(Vector3(oi.x, y - 0.8, oi.y), Vector3(1.4, 1.0, 2.6), ROCK.darkened(0.1), a + 90.0, false)   # kayaya gömülü konsol taşı
		var oo := Builder.rot(0, rr + 2.8, a)
		var post := Vector3(oo.x, y + 0.3, oo.y)
		if s % 2 == 0:
			KIT.rod(b, post, post + Vector3(0, 1.1, 0), 0.14, Color(0.42, 0.44, 0.47), 4)
			if prev != Vector3.INF:
				KIT.rod(b, prev + Vector3(0, 1.1, 0), post + Vector3(0, 1.1, 0), 0.1, Color(0.42, 0.44, 0.47), 4)
			prev = post
		if s % 20 == 10:   # sahanlık feneri
			KIT.rod(b, post, post + Vector3(0, 2.6, 0), 0.18, Color(0.3, 0.3, 0.32), 5)
			b.sphere(post + Vector3(0, 2.9, 0), Vector3(0.7, 0.7, 0.7), Color(1.0, 0.95, 0.8), 8)
		# basamaklar arası yürünür rampa (eski basamaklar 11 m arayla 1.8 m yükseliyordu: yalnız sıçrayarak çıkılıyordu): görünüşte
		# 5 alt basamak, çarpışma tek eğik dışbükey parça (basamağın kendi şekli)
		if s < NS - 1:
			var sp2 := _stair(s + 1)
			_ramp(b, Vector3(sp.x, sp.y, sp.z), a, Vector3(sp2.x, sp2.y, sp2.z), sp2.w)
		if s % 35 == 34:
			await BuildSites._yield()
			if not is_instance_valid(b.root):
				return
	# son basamaktan zirve platformuna içe doğru rampa
	var se := _stair(NS - 1)
	var land := Builder.rot(0, 33.0, se.w)
	_ramp(b, Vector3(se.x, se.y, se.z), se.w + 90.0, Vector3(land.x, 261.25, land.y), se.w + 90.0)
	# zirve platformu: taş disk + mavi kuşak + korkuluk (kapı önü açık)
	b.cyl(Vector3(0, 260.5, 0), 70, 2, Color(0.85, 0.85, 0.82), true, 40)
	KIT.lathe(b, Vector3(0, 259.2, 0), [Vector2(35.4, 0.0), Vector2(35.4, 1.0)], BLUE, 56, false)
	KIT.rail_ring(b, Vector3(0, 261.5, 0), 34.4, 1.1, 2.4, Color(0.42, 0.44, 0.47), fposmod(_stair(NS - 1).w, 360.0), 6.0)
	# yumurta bina (giriş köşkü güneye; kapısı eski kapı noktasında: n -22)
	var yo = b.yoff
	b.yoff = 261.5
	RAI.build(b, 0.0, 0.0, -1.0)
	b.yoff = yo
	LazyFx.g("KageHall").door(b, 0, -22.0, 261.5, "kumo", "[F] Gir: Raikage Ofisi (Raikage ile görüş, görevler)", 6.0)
	# kaya dibinde giriş revakı (anime: kayaya oyulmuş beyaz giriş): yarım silindir tonoz, mavi saçak, sarı perde, iki kolon, 雷影 levhası
	KIT.sbox(b, Vector3(0, 6.5, -58.0), Vector3(18.0, 13.0, 9.0), WHITE)
	b._mb(b.w(Vector3(0, 13.0, -58.0)), 18.0).add("halfcyl", b.w(Vector3(0, 13.0, -58.0)), Vector3(18.6, 5.0, 9.4), WHITE.darkened(0.05), Vector3.ZERO, 16)
	KIT.sbox(b, Vector3(0, 13.1, -62.9), Vector3(20.0, 0.7, 2.6), BLUE, 0.0, false, Vector3(-12, 0, 0))
	KIT.sbox(b, Vector3(0, 4.2, -62.6), Vector3(7.4, 8.4, 0.3), Color(0.13, 0.15, 0.2), 0.0, false)
	KIT.sbox(b, Vector3(0, 7.6, -62.85), Vector3(7.8, 1.6, 0.12), YEL, 0.0, false)
	for sx in [-1.0, 1.0]:
		KIT.lathe(b, Vector3(sx * 6.0, 0, -63.4), [Vector2(1.0, 0.0), Vector2(0.8, 0.6), Vector2(0.7, 11.2), Vector2(0.95, 12.0)], WHITE, 14, true)
		KIT.sbox(b, Vector3(sx * 6.0, 0.4, -63.4), Vector3(2.4, 0.8, 2.4), STONE, 0.0)
	KIT.sbox(b, Vector3(0, 10.2, -62.9), Vector3(5.0, 1.8, 0.2), Color(0.97, 0.96, 0.92), 0.0, false)
	b.kanji(Vector3(0, 10.2, -63.05), "雷影", 1.7, Color(0.2, 0.4, 0.66), 0)
	LazyFx.g("KageHall").door(b, 0, -64.0, 0.0, "kumo", "[F] Gir: Raikage Ofisi (Raikage ile görüş, görevler)", 6.0)
	LazyFx.g("KageHall").plaza(b, {"vid": "kumo", "front": -62.4, "hw": 34.0, "depth": 30.0, "climate": "cloud", "stone": Color(0.82, 0.82, 0.8),
		"trim": Color(0.55, 0.56, 0.6), "acc": Color(0.2, 0.42, 0.7), "gate": Color(0.92, 0.92, 0.9), "kanji": "雷", "terrace_h": 0.0})
	await BuildSites._yield()


## Sarmal merdiven basamağı s: (x, y, n, açı). Eski yarıçap + 2.5 m dışa (kaya çıkıntıları basamağa taşıp yolu kesiyordu);
## 140'tan sonra yarıçap sabit, yükseklik zirveye kadar sürer.
static func _stair(s: int) -> Vector4:
	var t := float(s) / 140.0
	var tr := minf(t, 1.0)
	var rr := 60.0 * (1.0 - 0.28 * pow(tr, 1.3)) + 6.5
	var a := t * 1440.0
	var o := Builder.rot(0, rr, a)
	return Vector4(o.x, minf(t * 250.0, 260.9), o.y, a)


## İki basamak arası rampa: görünüşte 5 alt basamak, çarpışma eğik dışbükey parça (genişlik 4.6)
static func _ramp(b, e0: Vector3, a0: float, e1: Vector3, a1: float) -> void:
	var segv := Vector2(e1.x - e0.x, e1.z - e0.z)
	var syaw := rad_to_deg(atan2(segv.x, segv.y))
	for j in range(1, 6):
		var q := e0.lerp(e1, float(j) / 6.0)
		b.box(q, Vector3(4.6, 0.5, segv.length() / 6.0 + 0.15), Color(0.7, 0.68, 0.64) if j % 2 == 0 else Color(0.74, 0.72, 0.68), syaw, false)
	var pts := PackedVector3Array()
	var wc: Vector3 = b.w(e0)
	for e in [[e0, a0], [e1, a1]]:
		var ep: Vector3 = e[0]
		var rd := Vector2(sin(deg_to_rad(float(e[1]))), cos(deg_to_rad(float(e[1]))))
		for side in [-2.3, 2.3]:
			for dy in [0.3, -0.45]:
				pts.append(b.w(ep + Vector3(rd.x * side, dy, rd.y * side)) - wc)
	b._collide_convex(wc, pts, segv.length())


# ================================================================== kaya sütunları
## Eski kumo() sütun döngüsü (aynı tohum / sıra: aynı yerler). Yola / bölge alanına düşen sütun kurulmaz (sokaklar açık kalsın).
static func _pillar_ok(b, px: float, pn: float, d: float, site_cl: Array, gates: Array) -> bool:
	if Vector2(px, pn).length() > 1000.0:
		return false
	for sc in site_cl:
		if Vector2(px - float(sc[0]), pn - float(sc[1])).length() < float(sc[2]) + d * 0.55 + 5.0:
			return false
	var zn := zone(px, pn, gates)
	if zn in ["market", "quarry", "farm", "hydro", "train", "center"] or Vector2(px, pn).distance_to(KIT.dirv(FORGE_A) * 330.0) < 90.0:
		return false
	var wp: Vector3 = b.w(Vector3(px, 0, pn))
	return Game.road_dist(wp.x, wp.z) > d * 0.5 + 5.0 and b.area_free(Vector2(wp.x, wp.z), d * 0.5)


## Mesa tepesi: taş güverte + korkuluk + bölge "mesa" evleri; çift sütunlarda yamaçta konsol platform + ev.
static func _pillars(b, v: Dictionary, rng: RandomNumberGenerator, site_cl: Array, gates: Array, mist_pts: Array) -> Array:
	var r := float(v["r"])
	var pillars: Array = []
	for k in 40:
		var a = TAU * (k + rng.randf_range(-0.3, 0.3)) / 40.0 * 3.0
		var rr = lerpf(130, r * 0.9, sqrt(rng.randf()))
		var px: float = rr * sin(a)
		var pn: float = rr * cos(a)
		var d = rng.randf_range(55, 100)
		var h = rng.randf_range(110, 290)
		var c = ROCK.darkened(rng.randf_range(0.0, 0.14))
		# sokakların arasındaki boş bloğa otur: eski yer yola / bölgeye düşüyorsa çevresinde boş yer ara (sokağın ortasına kaya dikilmez)
		var ok := false
		var ox := px
		var on := pn
		for t in 25:
			var tr := 0.0 if t == 0 else 30.0 * ceilf(t / 8.0)
			var tq := Vector2(ox, on) + KIT.dirv(45.0 * t) * tr
			if _pillar_ok(b, tq.x, tq.y, d, site_cl, gates):
				px = tq.x
				pn = tq.y
				ok = true
				break
		var spire = k % 5 == 1 or k % 5 == 3
		if not ok:
			if spire:
				rng.randf()   # eski sıra: iğnede yaw tüketimi
			continue
		if spire:
			var H = h * 1.35
			b.crag(Vector3(px, -6, pn), d, H + 6, c, 200 + k, true, rng.randf() * 360.0)
			crag_discs.append([px, pn, d * 0.55])
			for j in 4:   # yamaçlara tutunan yeşillik
				var gy = H * rng.randf_range(0.25, 0.8)
				var gr = d * lerpf(0.5, 0.025, pow(gy / H, 0.85)) * 0.92
				var go = Builder.rot(0, gr, rng.randf() * 360.0)
				b.sphere(Vector3(px + go.x, gy, pn + go.y), Vector3(d * 0.22, d * 0.1, d * 0.22), Color(0.3, 0.5, 0.26).darkened(rng.randf() * 0.15), 8)
			var my = H * rng.randf_range(0.3, 0.55)
			var mr = d * lerpf(0.5, 0.025, pow(my / H, 0.85))
			for j in 6:
				var mo = Builder.rot(0, mr + 6.0, j * 60.0 + rng.randf() * 30.0)
				mist_pts.append(Vector3(px + mo.x, my + rng.randf_range(-6, 6), pn + mo.y))
			var lr2 := RandomNumberGenerator.new()   # iğne yamacına tutunan ev (alçakta, iğne orada kalın); ayrı tohum: eski sıra bozulmaz
			lr2.seed = 911 * k + 5
			_ledge(b, px, pn, d, H, lr2, lr2.randf() * 360.0, lr2.randf_range(0.12, 0.3), true)
			continue
		var yaw := rng.randf() * 360.0
		b.crag(Vector3(px, -6, pn), d, h + 6, c, 100 + k, true, yaw)
		crag_discs.append([px, pn, d * 0.66])
		for j in 5:
			var mo = Builder.rot(0, d * 0.48 + 6.0, j * 72.0 + rng.randf() * 30.0)
			mist_pts.append(Vector3(px + mo.x, h * rng.randf_range(0.35, 0.55), pn + mo.y))
		for j in 2:
			var oa = rng.randf() * 360.0
			var oo = Builder.rot(0, d * 0.35, oa)
			b.crag(Vector3(px + oo.x, -6, pn + oo.y), d * 0.45, h * rng.randf_range(0.3, 0.6), c.lightened(0.04), k + 20 + j, true, oa)
		# tepe ortası: kaya eğikliği (MB._rocky ile aynı tohum) -> güverte tepenin gerçek ortasına
		var mv := 100 + (100 + k) % 16
		var lr := RandomNumberGenerator.new()
		lr.seed = 7919 * mv + 1
		var lean := Vector2(lr.randf_range(-0.08, 0.08), lr.randf_range(-0.08, 0.08))
		var lo: Vector3 = Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(lean.x * d, 0, lean.y * d)
		var tx: float = px + lo.x
		var tn: float = pn - lo.z
		var top_r: float = d * 0.34
		var hd: float = h + 4.0 + h * 0.03   # kaya tepesi pürüzlü (kenarlar güverteden yükseliyordu): güverte tepenin üstünde
		_mesa_top(b, tx, tn, hd, top_r, k, rng)
		# yamaç evleri: 1-3 kat konsol platform, farklı yön ve yükseklikte (anime: evler sütunların yamacına kat kat tutunur)
		var lr3 := RandomNumberGenerator.new()
		lr3.seed = 733 * k + 11
		var nl := 1 + (1 if k % 2 == 0 else 0) + (1 if h > 190.0 else 0)
		var la0 := lr3.randf() * 360.0
		for j in nl:
			_ledge(b, px, pn, d, h, lr3, la0 + j * 360.0 / nl + lr3.randf_range(-25, 25), 0.25 + 0.5 * (float(j) + lr3.randf_range(0.2, 0.8)) / nl)
		pillars.append([tx, tn, top_r, hd])
		if k % 4 == 3:
			await BuildSites._yield()
			if not is_instance_valid(b.root):
				return pillars
	return pillars


## Mesa tepesi: taş güverte (kaya kenarını örter) + mavi kuşak + korkuluk + evler + saksılar
static func _mesa_top(b, x: float, n: float, h: float, top_r: float, k: int, rng: RandomNumberGenerator) -> void:
	var dr := top_r * 1.15
	KIT.lathe(b, Vector3(x, h - 1.6, n), [Vector2(dr - 3.0, -13.0), Vector2(dr, -1.0), Vector2(dr, 2.0), Vector2(0.0, 2.0)], DECK, 36, true)
	KIT.lathe(b, Vector3(x, h - 0.2, n), [Vector2(dr + 0.15, 0.0), Vector2(dr + 0.15, 0.5)], BLUE, 36, false)
	KIT.rail_ring(b, Vector3(x, h + 0.4, n), dr - 0.4, 1.1, 2.6)
	var nh := rng.randi_range(2, 4)
	var placed: Array = []
	for j in nh:
		var ja := 360.0 * j / nh + rng.randf_range(-20, 20)
		var jo := Builder.rot(0, top_r * 0.5 if nh > 1 else 0.0, ja)
		var lim := top_r * (0.95 if nh <= 2 else 0.8)
		var ti := MH.pick("mesa", lim, lim, rng)
		if ti < 0:
			continue
		var t: Dictionary = MH.templates[ti]
		var hr := maxf(float(t["w"]), float(t["d"])) * 0.5
		var q := Vector2(x + jo.x, n + jo.y)
		# güverte kenarından taşma: içeri çek
		var off := q - Vector2(x, n)
		if off.length() + hr > dr - 1.2:
			q = Vector2(x, n) + off.normalized() * maxf(0.0, dr - 1.2 - hr)
		var clash := false
		for p in placed:
			if (p[0] as Vector2).distance_to(q) < hr + float(p[1]) + 0.5:
				clash = true
		if clash:
			continue
		placed.append([q, hr])
		MH.place(b, q.x, h + 0.4, q.y, ja + 180.0, ti, rng)
	for j in 3:
		var pa := rng.randf() * 360.0
		var po := Builder.rot(0, dr - 2.2, pa)
		var pq := Vector2(x + po.x, n + po.y)
		var free := true
		for p in placed:
			if (p[0] as Vector2).distance_to(pq) < float(p[1]) + 1.6:
				free = false
		if free:
			KIT.sbox(b, Vector3(pq.x, h + 0.75, pq.y), Vector3(2.4, 0.7, 1.2), STONE, pa)
			KIT.bush(b, Vector3(pq.x, h + 1.0, pq.y), 1.4, rng)


## Yamaca tutunan ev: kayadan taşan taş platform (alttan iki eğik payanda), korkuluk, platform üstünde ev
static func _ledge(b, px: float, pn: float, d: float, h: float, rng: RandomNumberGenerator, sa: float, frac: float, spire := false) -> void:
	var sy: float = h * frac
	var sr: float = d * (0.5 - 0.14 * pow(sy / h, 1.3)) + 2.5   # platform kayaya 5.5 m gömülü (havada durmaz)
	if spire:
		sr = d * lerpf(0.5, 0.025, pow(sy / h, 0.85)) + 2.5
	var so := Builder.rot(0, sr, sa)
	var c := Vector3(px + so.x, sy, pn + so.y)
	KIT.lathe(b, c + Vector3(0, -1.4, 0), [Vector2(4.0, -2.0), Vector2(8.0, 0.0), Vector2(8.0, 1.4), Vector2(0.0, 1.4)], DECK, 28, true)
	KIT.lathe(b, c + Vector3(0, -0.2, 0), [Vector2(8.12, 0.0), Vector2(8.12, 0.4)], BLUE, 28, false)
	var inw := KIT.dirv(sa + 180.0)
	for sx in [-1.0, 1.0]:
		var side: Vector2 = KIT.dirv(sa + 90.0) * sx * 3.0
		var a0 := Vector3(c.x + side.x + inw.x * 9.0, sy - 9.0, c.z + side.y + inw.y * 9.0)
		var a1 := Vector3(c.x + side.x - inw.x * 3.0, sy - 2.0, c.z + side.y - inw.y * 3.0)
		KIT.rod(b, a0, a1, 0.9, Color(0.45, 0.32, 0.22), 6, true)
	KIT.rail_ring(b, c + Vector3(0, 0.0, 0), 7.6, 1.1, 2.2, Color(0.42, 0.44, 0.47), sa + 180.0, 40.0)
	var ti := MH.pick("mesa", 12.4, 12.4, rng)
	if ti >= 0:
		MH.place(b, c.x, sy, c.z, sa + 180.0, ti, rng)


# ================================================================== asma köprüler (mesa güverteleri arası)
static func _bridges(b, pillars: Array) -> void:
	var cnt: Array = []
	cnt.resize(pillars.size())
	cnt.fill(0)
	for i in pillars.size():
		var p0: Array = pillars[i]
		for j in range(i + 1, pillars.size()):
			if int(cnt[i]) >= 2 or int(cnt[j]) >= 2:
				continue
			var p1: Array = pillars[j]
			var dv := Vector2(float(p1[0]) - float(p0[0]), float(p1[1]) - float(p0[1]))
			var L := dv.length()
			var dy := absf(float(p1[3]) - float(p0[3]))
			if L < 300.0 and L > 60.0 and dy < L * 0.25:
				var dir := dv.normalized()
				var a0 := Vector2(float(p0[0]), float(p0[1])) + dir * (float(p0[2]) * 1.15 - 0.6)
				var a1 := Vector2(float(p1[0]), float(p1[1])) - dir * (float(p1[2]) * 1.15 - 0.6)
				var y0 := float(p0[3]) + 0.4
				var y1 := float(p1[3]) + 0.4
				LazyFx.g("VillageStyles").rope_bridge(b, Vector3(a0.x, y0, a0.y), Vector3(a1.x, y1, a1.y), 3.0, minf(4.0, L * 0.03))
				last_bridges.append([Vector3(a0.x, y0, a0.y), Vector3(a1.x, y1, a1.y)])
				cnt[i] = int(cnt[i]) + 1
				cnt[j] = int(cnt[j]) + 1
				for e in [[a0, y0, dir], [a1, y1, -dir]]:   # köprü başı: iki taş baba + kemer levha
					var q: Vector2 = e[0]
					var dd: Vector2 = e[2]
					var sd := Vector2(-dd.y, dd.x) * 2.0
					for s in [-1.0, 1.0]:
						KIT.sbox(b, Vector3(q.x + sd.x * s, float(e[1]) + 1.2, q.y + sd.y * s), Vector3(0.8, 2.4, 0.8), STONE, rad_to_deg(atan2(dd.x, dd.y)))
					KIT.sbox(b, Vector3(q.x, float(e[1]) + 2.6, q.y), Vector3(5.0, 0.5, 0.6), BLUE, rad_to_deg(atan2(dd.x, dd.y)) + 0.0, false)


# ================================================================== pazar + adı olan dükkânlar + oyuncu evi
static func _market(b, v: Dictionary, gates: Array, site_cl: Array) -> void:
	var rng := BuildSites._rng(77)
	b.set_meta("shops", true)   # BuildSites._shop_row ikinci kez kurmasın
	var shops: Array = BuildSites.SHOPS
	var si := 0
	for gi in gates.size():
		var ga := float(gates[gi])
		var dir := KIT.dirv(ga)
		var nrm := Vector2(-dir.y, dir.x)
		# tezgâh sıraları: yolun iki kenarında (yolun görünen kenarından 1.5 m içeride değil, dışında)
		var d := 135.0
		var k := 0
		while d < 540.0:
			for s in [-1.0, 1.0]:
				var q: Vector2 = dir * d + nrm * s * 11.0
				var wq: Vector3 = b.w(Vector3(q.x, 0, q.y))
				if Game.road_edge_dist(wq.x, wq.z) > 1.0 and b.area_free(Vector2(wq.x, wq.z), 3.4) and DIST.free_at(b, q.x, q.y, 1.0, site_cl):
					var fd: Vector2 = -nrm * s
					var yaw := rad_to_deg(atan2(-fd.x, -fd.y))
					# 2026-12-05: köyün yemek tezgâhı (StreetStalls; önü yola bakar, [F] ile yemek alınır)
					var fw: Vector3 = b.w(Vector3(q.x + fd.x, 0, q.y + fd.y)) - wq
					STALLS.stall(b, STALLS.frame(wq, fw), "kumo", k * 2 + int(s > 0.0), rng)
					b.add_solid(wq, 3.0, 2.0, deg_to_rad(-yaw))
			d += 9.5
			k += 1
		await BuildSites._yield()
		if not is_instance_valid(b.root):
			return
	# adı olan dükkânlar: kapı yollarının kenarında, dükkân türü evler (uzun dükkân) + noren + kanji tabela + iç mekân kapısı
	for i in shops.size():
		var sh: Array = shops[i]
		var ga2 := float(gates[i % gates.size()]) if not gates.is_empty() else 180.0
		var dir2 := KIT.dirv(ga2)
		var nrm2 := Vector2(-dir2.y, dir2.x)
		var sd := 1.0 if i % 2 == 0 else -1.0
		var along := 170.0 + float(i / gates.size()) * 95.0 + (20.0 if sd < 0.0 else 0.0)
		var placed := false
		for tries in 10:
			var q2: Vector2 = dir2 * (along + tries * 17.0) + nrm2 * sd * 23.0
			var fd2: Vector2 = -nrm2 * sd
			var yaw2 := rad_to_deg(atan2(-fd2.x, -fd2.y))
			MH.force_ti = 10
			MH.district = "market"
			b.shift_off_road = true
			b.house(q2.x, q2.y, 16.0, 11.0, 1, yaw2, "kumo", rng)
			b.shift_off_road = false
			MH.force_ti = -1
			if not b.house_ok:
				continue
			q2 = b.placed_xn
			var hd := float(b.last_house.get("d", 10.0))
			var g: float = b._ground_off(q2.x, q2.y, 2.0).y
			var col: Color = sh[2]
			var so := Builder.rot(0, -hd * 0.5 + 0.9, yaw2)
			b.box(Vector3(q2.x + so.x, g + 4.35, q2.y + so.y), Vector3(3.0, 1.0, 0.14), Color(0.96, 0.93, 0.85), yaw2, false)
			b.kanji(Vector3(q2.x + so.x * 1.02, g + 4.35, q2.y + so.y * 1.02), String(sh[4]), 0.8, Color(0.12, 0.1, 0.1), yaw2)
			for kk in 4:
				var no := Builder.rot(-1.5 + kk * 1.0, -hd * 0.5 + 0.7, yaw2)
				b.box(Vector3(q2.x + no.x, g + 2.6, q2.y + no.y), Vector3(0.92, 0.9, 0.04), col, yaw2, false)
			var door: Vector2 = q2 + fd2 * (hd * 0.5 + 1.2)
			b.interact(Vector3(door.x, g, door.y), 3.0, "enter", String(sh[1]), {"room": sh[0], "alias": sh[3], "vid": v["id"], "out": b.w(Vector3(door.x, g, door.y))})
			placed = true
			break
		if not placed:
			push_warning("kumo: dukkan kurulamadi " + String(sh[0]))
	# bu köyde doğanların evi (oyuncu evi): ikinci kapı yolunun kenarında, kubbe ev
	var hg := float(gates[gates.size() - 1]) if not gates.is_empty() else 180.0
	var hdir := KIT.dirv(hg + 8.0)
	var hn := Vector2(-hdir.y, hdir.x)
	var hrng := RandomNumberGenerator.new()
	hrng.seed = hash(String(v["id"]) + "_ev")
	for tries in 12:
		var hq: Vector2 = hdir * (300.0 + tries * 16.0) + hn * 22.0
		var hfd: Vector2 = -hn
		var hyaw := rad_to_deg(atan2(-hfd.x, -hfd.y))
		MH.force_ti = 3
		MH.district = "core"
		b.shift_off_road = true
		b.house(hq.x, hq.y, 12.0, 14.0, 2, hyaw, "kumo", hrng)
		b.shift_off_road = false
		MH.force_ti = -1
		if not b.house_ok:
			continue
		hq = b.placed_xn
		var hhd := float(b.last_house.get("d", 13.0))
		var hgy: float = b._ground_off(hq.x, hq.y, 2.0).y
		var hso := Builder.rot(0, -hhd * 0.5 - 0.15, hyaw)
		b.box(Vector3(hq.x + hso.x, hgy + 3.3, hq.y + hso.y), Vector3(1.6, 0.5, 0.1), Color(0.9, 0.85, 0.7), hyaw, false)   # kapı üstü isim levhası
		var hdoor: Vector2 = hq + hfd * (hhd * 0.5 + 1.2)
		b.interact(Vector3(hdoor.x, hgy, hdoor.y), 2.6, "enter", "[F] Evine gir (uyu, kaydet)", {"room": "home_player", "home_of": v["id"], "vid": v["id"], "out": b.w(Vector3(hdoor.x, hgy, hdoor.y))})
		break


# ================================================================== sokak evleri
## Köydeki her yol / sokağın iki yanına, ön cephe yola bakan bitişik nizam evler. Bölge (zone) tür havuzunu seçer. Çekirdekte arkalarına
## ikinci sıra. Kavşak / kaya / bölge yapısı / önemli yapı alanı boş kalır (b.area_free + site_cl).
static func _street_houses(b, v: Dictionary, gates: Array, site_cl: Array) -> void:
	var rng := BuildSites._rng(91)
	var r := float(v["r"])
	var vx := float(v["x"])
	var vy := float(v["y"])
	var count := 0
	var lamp_t := 0.0
	for rd in Game.roads:
		if rd["kind"] != "street" and rd["kind"] != "road":
			continue
		var pts: PackedVector2Array = rd["pts"]
		var loc: Array = []
		var near := false
		for p in pts:
			var q := Vector2(p.x - vx, p.y - vy)
			loc.append(q)
			if q.length() < r * 0.95:
				near = true
		if not near:
			continue
		# polyline'ı 1 m'lik adımlarla yürü, her iki yana ayrı "imleç"
		var half := 8.4   # görünen yarı genişlik (sokak 9 x 0.9) + pay
		for s in [-1.0, 1.0]:
			var next := rng.randf_range(0.0, 8.0)
			var acc := 0.0
			var run := 0
			for i in loc.size() - 1:
				var p0: Vector2 = loc[i]
				var p1: Vector2 = loc[i + 1]
				var seg := p0.distance_to(p1)
				if seg < 0.01:
					continue
				var tdir := (p1 - p0) / seg
				var nrm: Vector2 = Vector2(-tdir.y, tdir.x) * s
				var u := 0.0
				while u < seg:
					var pos := acc + u
					if pos >= next:
						var c := p0 + tdir * u
						var dist := c.length()
						if dist > 125.0 and dist < r * 0.93:
							var zn := zone(c.x, c.y, gates)
							var placed_w := _street_lot(b, c, nrm, half, zn, rng, site_cl)
							if placed_w > 0.0:
								count += 1
								run += 1
								next = pos + placed_w + rng.randf_range(0.5, 1.6)
								if run >= rng.randi_range(5, 7):
									next += rng.randf_range(4.0, 7.0)   # ara sokak
									run = 0
								if zn == "core" or zn == "market":   # çekirdek: arka sıra
									var c2 := c + nrm * 17.0
									_street_lot(b, c2, nrm, half, zn, rng, site_cl)
								if count % 10 == 0:
									await BuildSites._yield()
									if not is_instance_valid(b.root):
										return
							else:
								next = pos + 4.0
							if s > 0.0 and pos - lamp_t > 46.0:
								lamp_t = pos
								var lq := c + nrm * (half + 0.8)
								var lw: Vector3 = b.w(Vector3(lq.x, 0, lq.y))
								if b.area_free(Vector2(lw.x, lw.z), 1.0) and Game.road_edge_dist(lw.x, lw.z) > 0.3:
									b.lantern(lq.x, lq.y, 3.2)
						else:
							next = pos + 6.0
					u += 1.0
				acc += seg
	print("Kumo sokak evleri: %d" % count)


## Bir arsaya ev: c yol üstündeki nokta, nrm o yana dik. Dönüş: yerleşen evin genişliği (0 = kurulmadı)
static func _street_lot(b, c: Vector2, nrm: Vector2, half: float, zn: String, rng: RandomNumberGenerator, site_cl: Array) -> float:
	if zn in ["quarry", "farm", "hydro", "train", "center"]:
		return 0.0
	var dist_kind := zn
	if zn == "core" and rng.randf() < 0.12:
		dist_kind = "outer"
	MH.district = dist_kind
	var ti := MH.pick(dist_kind, 16.6, 15.0, rng)
	if ti < 0:
		return 0.0
	var t: Dictionary = MH.templates[ti]
	var w := float(t["w"])
	var dp := float(t["d"])
	var q := c + nrm * (half + 1.2 + dp * 0.5)
	for sc in site_cl:
		if Vector2(q.x - float(sc[0]), q.y - float(sc[1])).length() < float(sc[2]) + maxf(w, dp) * 0.5:
			return 0.0
	if zone(q.x, q.y, []) == "center":
		return 0.0
	var wq: Vector3 = b.w(Vector3(q.x, 0, q.y))
	if not b.area_free(Vector2(wq.x, wq.z), maxf(w, dp) * 0.5):
		return 0.0
	var fd := -nrm   # ön cephe yola bakar
	var yaw := rad_to_deg(atan2(-fd.x, -fd.y))
	MH.force_ti = ti
	b.house(q.x, q.y, w, dp, maxi(1, int(t["floors"])), yaw, "kumo", rng)
	MH.force_ti = -1
	return w if b.house_ok else 0.0


# ================================================================== blok içi doldurma
## Sokak cephesinin arkasındaki bloklar: ızgara (15 m, sarsıntılı) üzerinde, en yakın yola bakan ev kümeleri; 45 m'lik iri hücrelerin
## ~%12'si avlu / küçük meydan olarak boş kalır (fener). Kaya dibine kadar dolar (anime: evler sütunların dibine yığılı).
static func _block_fill(b, v: Dictionary, gates: Array, site_cl: Array) -> void:
	var rng := BuildSites._rng(93)
	var r := float(v["r"])
	var vx := float(v["x"])
	var vy := float(v["y"])
	var count := 0
	var STEP := 15.0
	var lim := int(r * 0.93 / STEP)
	for gi in range(-lim, lim + 1):
		for gj in range(-lim, lim + 1):
			var x := gi * STEP + rng.randf_range(-3.0, 3.0)
			var n := gj * STEP + rng.randf_range(-3.0, 3.0)
			var dist := Vector2(x, n).length()
			if dist < 135.0 or dist > r * 0.93:
				continue
			var zn := zone(x, n, gates)
			if not zn in ["core", "outer", "forge", "market"]:
				continue
			var cx := floori(x / 45.0)
			var cz := floori(n / 45.0)
			if absi(hash(Vector2i(cx, cz) * 7 + Vector2i(3, 1))) % 100 < 12:
				if absi(gi) % 3 == 0 and absi(gj) % 3 == 0:
					b.lantern(x, n, 3.2)   # avlu feneri
				continue
			var hit := false
			for cd in crag_discs:
				if Vector2(x - float(cd[0]), n - float(cd[1])).length() < float(cd[2]) + 6.0:
					hit = true
					break
			if hit:
				continue
			for sc in site_cl:
				if Vector2(x - float(sc[0]), n - float(sc[1])).length() < float(sc[2]) + 8.0:
					hit = true
					break
			if hit:
				continue
			var wq: Vector3 = b.w(Vector3(x, 0, n))
			if Game.road_edge_dist(wq.x, wq.z) < 9.0:
				continue
			if not b.area_free(Vector2(wq.x, wq.z), 6.0):
				continue
			# en yakın yol noktası: ön cephe ona bakar
			var m := Vector2(vx + x, vy + n)
			var best := Vector2.INF
			var bd := 1e9
			for e in Game.road_segments_near(m, 140.0):
				var pts: PackedVector2Array = Game.roads[e.x]["pts"]
				var q := Geometry2D.get_closest_point_to_segment(m, pts[e.y], pts[e.y + 1])
				var dd := q.distance_to(m)
				if dd < bd:
					bd = dd
					best = q
			var fd := Vector2(0, -1) if best == Vector2.INF else (best - m).normalized()
			var yaw := rad_to_deg(atan2(-fd.x, -fd.y)) + rng.randf_range(-6, 6)
			MH.district = zn
			var ti := MH.pick(zn, 13.5, 13.5, rng)
			if ti < 0:
				continue
			var t: Dictionary = MH.templates[ti]
			MH.force_ti = ti
			b.house(x, n, float(t["w"]), float(t["d"]), maxi(1, int(t["floors"])), yaw, "kumo", rng)
			MH.force_ti = -1
			if b.house_ok:
				count += 1
				if count % 12 == 0:
					await BuildSites._yield()
					if not is_instance_valid(b.root):
						return
	print("Kumo blok evleri: %d" % count)

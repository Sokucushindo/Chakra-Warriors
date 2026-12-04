extends RefCounted
## Sunagakure — elle 3B köy + şehir planı (2026-12-04). build_sites.suna() buraya yönlenir (OLDB=1 eski köy).
## Kaynak köyler/Sunagakure.webp (havadan): kayalık kanyon duvarlarıyla çevrili çanak, dar kanyon kapısından merkeze düz ANA CADDE,
## ortada yuvarlak meydan halkası içinde Kazekage konutu, çevresinde sık dizili kubbeli / şişkin evler, dış halkada yüksek kuleler.
##
## Plan (merkezden dışa):
##  - Çekirdek (r < 140): Kazekage konutu + meydan; r 95 halkasında çarşı tezgâhları (meydanın önü boş), ipler direklere.
##  - Kule halkası r 210: 10 büyük katlı kule + aralarında yüksek geçitler (gökten yaya ağı, anime).
##  - Ana cadde (ana kapı açısı): iki yanında tezgâh sıraları + caddenin üstüne gerili gölgelik bezleri (kapalı çarşı).
##  - Çekirdek konut (r < %42): dükkânlı, fener, avlu, ikiz davul evler; Kukla Birliği atölyeleri (kanon, merkeze yakın).
##  - Orta konut (r < %72): su kabağı, kubbe, kerpiç, sarnıç, yonca evler; sarnıç deposu, çömlekçiler, boyahane.
##  - Dış halka (yar dibi): yüksek kovan / silo / rüzgâr kulesi evleri; vaha bahçeleri (sulama kanalı, hurma, sebze), kervansaray
##    kapı yakınında.
##  - Her mahallede kuyulu meydan (palmiye, sedir); bölgeler ev dolgusundan boş tutulur.

const BS = preload("res://scripts/world/build_sites.gd")
const K = preload("res://scripts/world/suna_b/kit.gd")
const KZ = preload("res://scripts/world/suna_b/kazekage.gd")
const TW = preload("res://scripts/world/suna_b/towers.gd")
const DS = preload("res://scripts/world/suna_b/districts.gd")
const WL = preload("res://scripts/world/suna_b/wall.gd")

## bölgeler: [tür, açı (derece), yarıçap oranı, temizlenecek yarıçap, ek (genişlik, derinlik)]
const PLAN := [
	["oasis", 200.0, 0.62, 62.0, 92.0, 66.0],
	["oasis", 300.0, 0.7, 58.0, 84.0, 60.0],
	["oasis", 140.0, 0.8, 56.0, 80.0, 58.0],
	["oasis", 250.0, 0.83, 54.0, 76.0, 56.0],
	["kilns", 255.0, 0.46, 34.0],
	["dye", 340.0, 0.5, 32.0],
	["puppets", 165.0, 0.3, 30.0],
	["caravan", 78.0, 0.8, 26.0],
	["caravan", 47.0, 0.86, 26.0],
	["cistern", 62.0, 0.4, 32.0],
]


static func build(parent: Node3D, v: Dictionary) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Suna")
	b.view_dist = 2500.0
	var rng = BS._rng(2)
	var r = float(v["r"])
	# 2026-12-05: kaya sütunu halkası yerine anime kaya platosu + 3 kanyon geçidi (suna_b/wall.gd); eski halkanın rng tüketimi korunur (kule / bölge yerleşimi değişmesin)
	WL.burn_old_rng(rng, r * 0.97, 120.0, v.get("gates", []).filter(func(g): return not float(g) in Game.EXTRA_GATES.get("suna", [])), 3.6, 5.0)
	await WL.build(b, v)
	# Kazekage konutu (elle 3B) + oyun noktaları eski yerlerinde
	KZ.place(b)
	LazyFx.g("KageHall").door(b, 0, -62.0, 4.0, "suna", "[F] Gir: Kazekage Ofisi (Kazekage ile görüş, görevler)", 6.0)
	LazyFx.g("KageHall").plaza(b, {"vid": "suna", "front": -70.0, "hw": 34.0, "depth": 48.0, "climate": "desert", "stone": Color(0.86, 0.74, 0.56),
		"trim": Color(0.66, 0.52, 0.36), "acc": Color(0.16, 0.45, 0.38), "gate": Color(0.62, 0.48, 0.32), "kanji": "風",
		"terrace_h": 4.0, "terrace_w": 24.0, "terrace_d": 0.6})
	await BS._yield()
	TW.ring(b, rng)   # eski rng sırası: kule başına bir randf_range
	await BS._yield()
	var c := K.ctx(b, 0.0, 0.0, -1.0)
	# meydan halkası çarşısı (r 95), Kazekage önü boş
	var srng := RandomNumberGenerator.new()
	srng.seed = 7702
	for k in 16:
		var a = 360.0 * k / 16.0
		if absf(a - 180.0) < 40.0:
			continue
		var p := Vector3(sin(deg_to_rad(a)) * 95.0, 0, cos(deg_to_rad(a)) * 95.0)
		DS.stall(c, p, -deg_to_rad(a), k, srng)
	b.interact(Vector3(0, 0, 95), 6, "shop_items", "[F] Suna Pazarı")
	await BS._yield()
	# plan: bölge yerleri (yapı alanlarına / kapı caddelerine düşmesin), ev dolgusundan boş tutulur
	var clear: Array = BS._site_clear(v)
	var gates: Array = v.get("gates", [])
	var placed: Array = []
	for e in PLAN:
		var spot := _spot(float(e[1]), float(e[2]) * r, float(e[3]), clear, gates)
		if spot.is_empty():
			continue
		placed.append([e, spot])
		print("SUNA bolge %s x %.0f n %.0f" % [e[0], spot["x"], spot["n"]])
		clear.append([spot["x"], spot["n"], float(e[3])])
	# kapalı çarşı caddesi (ana kapı): tezgâh sıraları + üstte gölgelik bezleri
	if not gates.is_empty():
		_avenue(c, float(gates[0]), 150.0, minf(r * 0.42, 470.0), srng)
		clear.append_array(_avenue_clear(float(gates[0]), 150.0, minf(r * 0.42, 470.0)))
	# mahalle meydanları: üç halkada dağılmış
	var sq := 0
	for ring_f in [0.34, 0.55, 0.76]:
		var cnt := int(TAU * ring_f * r / 230.0)
		for k in cnt:
			var a: float = 360.0 * (k + 0.5 * float(sq % 2)) / cnt + ring_f * 37.0
			var spot := _spot(a, ring_f * r, 13.0, clear, gates)
			if spot.is_empty():
				continue
			DS.square(c, spot["x"], spot["n"], srng)
			clear.append([spot["x"], spot["n"], 13.0])
			sq += 1
		await BS._yield()
	for pe in placed:
		var e: Array = pe[0]
		var s: Dictionary = pe[1]
		match String(e[0]):
			"oasis":
				DS.oasis(c, s["x"], s["n"], s["rot"], float(e[4]), float(e[5]), srng)
			"kilns":
				DS.kilns(c, s["x"], s["n"], s["rot"], srng)
			"dye":
				DS.dyeworks(c, s["x"], s["n"], s["rot"], srng)
			"puppets":
				DS.puppets(c, s["x"], s["n"], s["rot"], srng)
			"caravan":
				DS.caravanserai(c, s["x"], s["n"], s["rot"], srng)
			"cistern":
				DS.cistern(c, s["x"], s["n"], srng)
		await BS._yield()
	print("SUNA plan: %d bolge, %d meydan" % [placed.size(), sq])
	# kum yığıntıları (bölgelerin dışında)
	for k in 70:
		var a = rng.randf() * TAU
		var rr = rng.randf_range(r * 0.3, r * 0.93)
		var px = rr * sin(a)
		var pn = rr * cos(a)
		var s1 = rng.randf_range(10, 30)
		var s2 = rng.randf_range(0.8, 2.5)
		var free := true
		for q in clear:
			if Vector2(px - float(q[0]), pn - float(q[1])).length() < float(q[2]) + s1 * 0.5:
				free = false
				break
		if free:
			b.dome(Vector3(px, -0.2, pn), s1, s2, Color(0.9, 0.78, 0.56), 12)
	await BS._fill(b, r * 0.88, 140, 28, "suna", rng, clear, 1900)
	await BS._streets(b, v, "suna", rng)
	BS._kage_garden(b, "suna", Vector2(0, 70.0), 0.0, true)
	b.finish()


## açı a (derece, 0 = kuzey) / yarıçap rr civarında boş yer: yapı alanlarına ve kapı caddelerine değmesin; rot = merkeze bakış
static func _spot(a: float, rr: float, rad: float, clear: Array, gates: Array) -> Dictionary:
	for t in 16:
		var aa := a + (t / 2) * 7.0 * (1.0 if t % 2 == 0 else -1.0)
		var x := sin(deg_to_rad(aa)) * rr
		var n := cos(deg_to_rad(aa)) * rr
		var ok := true
		for g in gates:
			var gd := absf(wrapf(aa - float(g), -180.0, 180.0))
			if gd < 90.0 and absf(sin(deg_to_rad(gd))) * rr < rad + 14.0:
				ok = false
				break
		if ok:
			for q in clear:
				if Vector2(x - float(q[0]), n - float(q[1])).length() < rad + float(q[2]) + 4.0:
					ok = false
					break
		if ok:
			return {"x": x, "n": n, "rot": aa}
	return {}


static func _avenue(c: Dictionary, ga: float, d0: float, d1: float, rng: RandomNumberGenerator) -> void:
	var g := deg_to_rad(ga)
	var dir := Vector3(sin(g), 0, cos(g))
	var nrm := Vector3(cos(g), 0, -sin(g))
	var d := d0
	var k := 0
	while d < d1:
		for s in [-1.0, 1.0]:
			var p: Vector3 = dir * d + nrm * s * 13.0
			# tezgâh caddeye bakar
			var fa := atan2(-nrm.x * s, nrm.z * s)
			if (k + int(s)) % 4 != 0:
				DS.stall(c, p, fa, k * 2 + int(s > 0.0), rng)
			else:
				K.jar(c, DS._g(c, p), 1.1)
				K.crate(c, DS._g(c, p + dir * 2.0), 1.1, ga)
		if k % 2 == 0:   # caddeyi kapatan gölgelik (yüksek direkler, kavisli bez şeritleri)
			var cl: Color = K.CLOTH[(k / 2) % K.CLOTH.size()]
			var m0: Vector3 = DS._g(c, dir * d + nrm * -10.8)
			var m1: Vector3 = DS._g(c, dir * d + nrm * 10.8)
			for q in [m0, m1]:
				K.rod(c, q, q + Vector3(0, 7.4, 0), 0.16, K.WOOD, 6)
				K.prim(c, "sphere", q + Vector3(0, 7.5, 0), Vector3(0.4, 0.4, 0.4), K.WOOD_D, Vector3.ZERO, 6)
			for j in 6:   # sarkık bez: zincir eğrisi parçaları
				var t0 := float(j) / 6.0
				var t1 := float(j + 1) / 6.0
				var y0 := 7.2 - sin(t0 * PI) * 1.4
				var y1 := 7.2 - sin(t1 * PI) * 1.4
				var a0: Vector3 = m0.lerp(m1, t0) + Vector3(0, y0, 0)
				var a1: Vector3 = m0.lerp(m1, t1) + Vector3(0, y1, 0)
				var mid := (a0 + a1) * 0.5
				var dv := a1 - a0
				var ry := rad_to_deg(atan2(dv.x, dv.z))
				var pitch := rad_to_deg(atan2(dv.y, Vector2(dv.x, dv.z).length()))
				K.box(c, mid, Vector3(9.0, 0.05, dv.length() + 0.05), cl if j % 2 == 0 else cl.lightened(0.25), ry, false, -pitch)
		d += 18.0
		k += 1


static func _avenue_clear(ga: float, d0: float, d1: float) -> Array:
	var out := []
	var g := deg_to_rad(ga)
	var d := d0
	while d < d1:
		out.append([sin(g) * d, cos(g) * d, 22.0])
		d += 20.0
	return out

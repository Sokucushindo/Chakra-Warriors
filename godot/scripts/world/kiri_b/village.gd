extends RefCounted
## Kirigakure — elle 3B köy ve şehir planı (2026-12-05). BuildSites.kiri buraya yönlenir (OLDB=1 eski köy).
## Kaynak: köyler/Current_Kirigakure.webp, _tmp/kref/kiri_ref.jpg, _tmp/vs/v_kiri_00.jpg (anime + renkli manga): sisli sivri dağlarla
## çevrili plato, merkezde tuğla kaideli Mizukage binası, çevresinde kümelenmiş yüksek tuğla silindir kuleler (taşkın mavi / mor
## kiremit bilezik + çatı bahçesi), alçak yuvarlak havuzlu binalar, çapraz rampa duvarları, her yerde sis.
##
## ŞEHİR PLANI (köy yerel x doğu, n kuzey; r = 1000, kayalık sur 970):
##  - MERKEZ (r < 330): Mizukage binası + tören meydanı (eski yerinde), yoğun yüksek kule kümesi ("core" türleri)
##  - ÇARŞI: meydanın güneydoğusunda taş döşeli çarşı meydanı + yuvarlak çarşı salonu ([F] Kiri Pazarı) ve tezgâh sıraları
##  - TÖREN CADDESİ: güney kapısından (180°) meydana; fenerler / ağaçlar BuildSites._streets ile (eski çağrı)
##  - KİRİ GÖLÜ + LİMAN (kuzey): elips göl, taş rıhtım, sokak geçitleri (kazıklı tahta yol), iskeleler, tekneler, kurutma sehpaları,
##    balık kafesleri, sazlık; kıyıda ve suyun içinde kazıklı göl evleri, iskele ucunda fener kulesi, güneydoğu kıyısında tersane
##  - KONUT HALKASI (330-735): orta boy kuleler, havuzlu / yeşil davullar, hilal apartmanlar, halka konaklar ("res")
##  - ATÖLYE MAHALLESİ (güneydoğu, 120-165°): tonozlu atölyeler, silolar, borulu kuleler, depolu evler ("work")
##  - EKONOMİK DIŞ KUŞAK (735-870): kuzeydoğu balık çiftliği havuzları, doğu TUZLA, güneybatı + batı ÇELTİK tarlaları
##    (oyunun FarmKit sistemi), tarla ambarları / kazıklı tarla evleri
##  - antrenman alanının yanında su antrenman göleti; Chūnin arenası (stadium.gd) story yapısı olarak kendi alanında
## Oyun noktaları eski kiri() ile aynı: KageHall.door (0, -50), KageHall.plaza (önü -52), arka bahçe Builder.rot(0, 45, 20),
## yapı alanları (_site_clear), kapılar (v.gates), sokaklar (Game.roads + _streets), kayalık sur (_crag_ring).

const K = preload("res://scripts/world/kiri_b/kit.gd")
const KH = preload("res://scripts/world/kiri_b/houses.gd")
const MZ = preload("res://scripts/world/kiri_b/mizukage.gd")
const HB = preload("res://scripts/world/kiri_b/harbor.gd")
const MK = preload("res://scripts/world/kiri_b/market.gd")
const GT = preload("res://scripts/world/kiri_b/gate.gd")
const EC = preload("res://scripts/world/kiri_b/econ.gd")
const FL = preload("res://scripts/world/kiri_b/farmland.gd")

const MARKET := Vector2(54.0, -150.0)
const R_CORE := 330.0
const R_BELT := 735.0
const R_EDGE := 872.0

static var _res: Array = []      # ayrılmış alanlar [x, n, yarıçap] (ekonomik yapılar; evler girmez)
static var stats := {}


static func build(parent: Node3D, v: Dictionary) -> void:
	_res = []
	stats = {}
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Kiri")
	b.view_dist = 3200.0
	var rng = BuildSites._rng(3)
	var r = float(v["r"])
	var t0 := Time.get_ticks_msec()
	await BuildSites._crag_ring(b, r * 0.97, 70, 130, 90, Color(0.5, 0.56, 0.58), v.get("gates", []), rng, 4.0, 5.0)
	# --- Mizukage binası + gameplay noktaları (eski yerinde)
	MZ.build(b, 0.0, 0.0, -1.0)
	LazyFx.g("KageHall").door(b, 0, -50.0, 0.6, "kiri", "[F] Gir: Mizukage Ofisi (Mizukage ile görüş, görevler)", 6.0)
	LazyFx.g("KageHall").plaza(b, {"vid": "kiri", "front": -52.0, "hw": 36.0, "depth": 34.0, "climate": "mist", "stone": Color(0.68, 0.72, 0.74),
		"trim": Color(0.46, 0.5, 0.54), "acc": Color(0.18, 0.38, 0.72), "gate": Color(0.3, 0.36, 0.42), "kanji": "水", "terrace_h": 0.6, "terrace_w": 20.0, "terrace_d": 3.0})
	# --- köyü saran sisli sivri dağ sırası (eski)
	var peaks_mist = []
	for k in 46:
		var pa = 360.0 * k / 46.0 + rng.randf_range(-3, 3)
		var prr = r * rng.randf_range(1.25, 1.7)
		var po = Builder.rot(0, prr, pa)
		var ph = rng.randf_range(220, 480)
		var pd = ph * rng.randf_range(0.42, 0.6)
		b.crag(Vector3(po.x, -10, po.y), pd, ph, Color(0.6, 0.64, 0.66).darkened(rng.randf() * 0.12), 200 + k, true, rng.randf() * 360.0)
		for j in 3:
			var mo = Builder.rot(rng.randf_range(-pd, pd) * 0.5, prr - pd * 0.4, pa)
			peaks_mist.append(Vector3(mo.x, ph * rng.randf_range(0.2, 0.45), mo.y))
	LazyFx.g("VillageStyles").mist_points(b, peaks_mist, 90.0, rng, 0.55)
	await BuildSites._yield()
	# --- kapılar (kayalık surun boşluğu)
	for ga in v.get("gates", []):
		GT.build(b, float(ga), r * 0.97 - 72.0, 72.0)
	# --- göl + liman
	var hrng := BuildSites._rng(31)
	await HB.build(b, hrng)
	# --- çarşı
	MK.build(b, MARKET.x, MARKET.y, BuildSites._rng(32))
	await BuildSites._yield()
	# --- ekonomik kuşak + tersane + su antrenman göleti
	await _economy(b, v, BuildSites._rng(33))
	LazyFx.g("GambleHouse").place_auto(b, 60.0)   # kumarhane: evlerden önce (evler boş arsa ararken onu görür)
	# --- evler (bölgeli yerleşim)
	await _houses(b, v, BuildSites._rng(34))
	KH.zone_hint = ""
	KH.tall_hint = 0.0
	KH.sector_hint = -1
	LazyFx.g("VillageStyles").mist(b, 90, 0, r * 0.95, 3, 28, 40, rng, 0.3)
	await BuildSites._streets(b, v, "kiri", rng)
	BuildSites._kage_garden(b, "kiri", Builder.rot(0, 45.0, 20.0), 20.0, false)
	stats["ms"] = Time.get_ticks_msec() - t0
	print("KIRI koy: ", stats)
	b.finish()


# ------------------------------------------------------------------ bölgeler
static func _reserved(x: float, n: float, pad: float) -> bool:
	# Mizukage kaidesi + rampalar + meydan + arka bahçe
	if absf(x) < 72.0 + pad and n > -92.0 - pad and n < 96.0 + pad:
		return true
	# tören caddesi (güney kapısına)
	if absf(x) < 14.0 + pad and n < -88.0:
		return true
	# çarşı meydanı
	if absf(x - MARKET.x) < 40.0 + pad and absf(n - MARKET.y) < 50.0 + pad:
		return true
	for e in _res:
		if Vector2(x - float(e[0]), n - float(e[1])).length() < float(e[2]) + pad:
			return true
	return false


static func _zone(x: float, n: float) -> String:
	var d := Vector2(x, n).length()
	if HB.in_lake(x, n, 3.0):
		return ""
	if d < R_CORE:
		return "core"
	if HB.in_lake(x, n, 55.0):
		return "harbor"
	var a := fposmod(rad_to_deg(atan2(x, n)), 360.0)
	if a > 120.0 and a < 165.0 and d > 380.0 and d < R_BELT:
		return "work"
	if d > R_BELT:
		return "farm"
	return "res"


## Mahalle kümelenmesi (90 m hücre): yoğun bloklar / seyrek bahçeli bloklar / küçük parklar
static func _clump(x: float, n: float) -> float:
	var h := absi(hash(Vector2i(floori(x / 90.0), floori(n / 90.0)))) % 100
	if h < 12:
		return 0.15   # küçük park / bahçe boşluğu
	if h < 45:
		return 0.75
	return 1.15


## En yakın sokağa bakış yönü (derece, köy yerel); sokak yoksa merkeze
static func _face(b, x: float, n: float) -> float:
	var q := Vector2(b.origin.x + x, -b.origin.z + n)
	var best := 1e9
	var bp := Vector2.ZERO
	for e in Game.road_segments_near(q, 45.0):
		var rd: Dictionary = Game.roads[e.x]
		var pa: Vector2 = rd["pts"][e.y]
		var pb: Vector2 = rd["pts"][e.y + 1]
		var cp := Geometry2D.get_closest_point_to_segment(q, pa, pb)
		var dd := cp.distance_to(q)
		if dd < best:
			best = dd
			bp = cp
	if best < 1e8:
		return rad_to_deg(atan2(bp.x - q.x, bp.y - q.y))
	if absf(x) < 40.0 and n < -88.0:
		return 90.0 if x < 0.0 else -90.0
	return rad_to_deg(atan2(-x, -n))


static func _houses(b, v: Dictionary, rng: RandomNumberGenerator) -> void:
	var r := float(v["r"])
	var sites: Array = BuildSites._site_clear(v)
	var dens := Builder.house_density() * 2.0
	var prob := {"core": 0.74, "res": 0.3, "harbor": 0.4, "work": 0.46, "farm": 0.05}
	var size := {"core": [12.0, 15.5], "res": [11.0, 16.0], "harbor": [10.0, 13.0], "work": [12.5, 16.5], "farm": [11.0, 15.0]}
	var cnt := {}
	var step := 16.0
	var placed := 0
	var x := -r
	while x <= r:
		var n := -r
		while n <= r:
			var px := x + rng.randf_range(-4.5, 4.5)
			var pn := n + rng.randf_range(-4.5, 4.5)
			n += step
			var d := Vector2(px, pn).length()
			if d > R_EDGE:
				continue
			var zone := _zone(px, pn)
			if zone == "":
				continue
			var pr: float = float(prob[zone]) * dens * _clump(px, pn)
			if zone == "core":
				pr *= lerpf(1.25, 0.8, d / R_CORE)
			if rng.randf() > pr:
				continue
			if _reserved(px, pn, 9.0):
				continue
			var bad := false
			for sc in sites:
				if Vector2(px - float(sc[0]), pn - float(sc[1])).length() < float(sc[2]) + 6.0:
					bad = true
					break
			if bad or BuildSites._on_road(b, px, pn, 9.0):
				continue
			var wq: Vector3 = b.w(Vector3(px, 0, pn))
			if not b.area_free(Vector2(wq.x, wq.z), 5.5):
				continue
			var sz: Array = size[zone]
			var hw := rng.randf_range(float(sz[0]), float(sz[1]))
			var hd := rng.randf_range(float(sz[0]), float(sz[1]))
			KH.zone_hint = zone
			KH.tall_hint = clampf(1.0 - d / R_CORE, 0.0, 1.0) * 1.5 if zone == "core" else 0.0
			KH.sector_hint = absi(hash(Vector2i(floori(px / 160.0), floori(pn / 160.0)))) % 5
			var fl := 5 if zone == "core" else (3 if zone == "res" else 2)
			b.house(px, pn, hw, hd, fl, _face(b, px, pn) + 180.0, "kiri", rng)
			if b.house_ok:
				placed += 1
				cnt[zone] = int(cnt.get(zone, 0)) + 1
			if placed % 10 == 0:
				await BuildSites._yield()
				if not is_instance_valid(b.root):
					return
		x += step
	# göl kıyısında suya taşan kazıklı göl evleri (güney ve batı kıyısı) — iskelelerin arasında
	var t := PI * 0.8
	var stilts := 0
	while t < PI * 1.9:
		var s := HB.shore(t, -7.5)
		t += rng.randf_range(0.03, 0.05)
		var wq2: Vector3 = b.w(Vector3(s.x, 0, s.y))
		if BuildSites._on_road(b, s.x, s.y, 12.0) or not b.area_free(Vector2(wq2.x, wq2.z), 6.5):
			continue
		var inward := HB.LC - s
		KH.zone_hint = "harbor"
		KH.force_ti = 15
		b.house(s.x, s.y, 10.0, 11.0, 1, rad_to_deg(atan2(-inward.x, -inward.y)) + 180.0, "kiri", rng)
		KH.force_ti = -1
		if b.house_ok:
			stilts += 1
		if stilts % 8 == 0:
			await BuildSites._yield()
	# fener kulesi (en uzun iskelenin ucu)
	if b.has_meta("kiri_light"):
		var lp: Vector2 = b.get_meta("kiri_light")
		KH.force_ti = 20
		b.house(lp.x, lp.y, 8.0, 8.0, 3, 0.0, "kiri", rng)
		KH.force_ti = -1
	cnt["stilt"] = stilts
	stats["houses"] = cnt


# ------------------------------------------------------------------ ekonomik kuşak
static func _belt_ok(b, x: float, n: float, rad: float, sites: Array) -> bool:
	if BuildSites._on_road(b, x, n, rad + 4.0):
		return false
	if _reserved(x, n, rad):
		return false
	if HB.in_lake(x, n, rad + 6.0):
		return false
	for sc in sites:
		if Vector2(x - float(sc[0]), n - float(sc[1])).length() < float(sc[2]) + rad:
			return false
	return Vector2(x, n).length() + rad < R_EDGE + 6.0


static func _economy(b, v: Dictionary, rng: RandomNumberGenerator) -> void:
	var sites: Array = BuildSites._site_clear(v)
	# tersane (göl güneydoğu kıyısı) — kızak göle iner
	var ts := HB.shore(PI * 1.86, 9.0)
	var into := (HB.LC - ts).normalized()
	if not BuildSites._on_road(b, ts.x, ts.y, 14.0):
		EC.shipyard(b, ts.x, ts.y, rad_to_deg(atan2(into.x, into.y)) - 180.0, rng)
		_res.append([ts.x, ts.y, 16.0])
	# su antrenman göleti: antrenman alanının yanında, yola değmeyen ilk yer
	var tr: Vector2 = Vector2.ZERO
	for sc in sites:
		if absf(float(sc[2]) - 34.0) < 0.1 and Vector2(float(sc[0]), float(sc[1])).length() > 500.0 and float(sc[1]) < 0.0:
			tr = Vector2(float(sc[0]), float(sc[1]))
	if tr != Vector2.ZERO:
		for k in 16:
			var a := 22.5 * k
			var o := tr + Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a))) * 66.0
			if _belt_ok(b, o.x, o.y, 22.0, sites) or (not BuildSites._on_road(b, o.x, o.y, 24.0) and not _reserved(o.x, o.y, 22.0) and o.length() < R_EDGE - 20.0):
				EC.training_pond(b, o.x, o.y, 15.0, rng)
				_res.append([o.x, o.y, 22.0])
				stats["pond"] = [int(o.x), int(o.y)]
				break
	# toprak / çimen zemin örtüsü + kenar kenara tarla, tuzla, balık havuzu kümeleri, sebze bahçeleri, mezralar (farmland.gd)
	var skip := func(x: float, n: float) -> bool:
		if HB.in_lake(x, n, 22.0) or _reserved(x, n, 0.0):
			return true
		for sc in sites:
			if Vector2(x - float(sc[0]), n - float(sc[1])).length() < float(sc[2]):
				return true
		return false
	FL.ground(b, 734.0, 906.0, skip, BuildSites._rng(35))
	await BuildSites._yield()
	await FL.build(b, func(x: float, n: float, pad: float) -> bool: return _belt_ok(b, x, n, pad, sites), rng)
	stats["econ"] = FL.stats

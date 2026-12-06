class_name BuildSites
extends RefCounted
const STREET_STALLS = preload("res://scripts/world/street_stalls.gd")
const FacadeKit = preload("res://scripts/world/facade_kit.gd")
const GardenKit = preload("res://scripts/world/garden_kit.gd")
## Konoha dışındaki köyler ve önemli yerler (anime ölçeği: köyler kilometrelerce, simge yapılar yüzlerce metre).
## Konoha ve hikâye yerleri yüklemede kurulur; diğer köyler oyuncu yaklaşınca akışla (birkaç karede) kurulur,
## uzaktan ise ucuz siluetleri (far_silhouette) görünür.

const VILLAGE_BUILD_R := 4500.0   # köy bu mesafede kurulur
const VILLAGE_FREE_R := 6500.0
static var _fx_done := {}          # şelale/buhar gibi kalıcı efektler bir kez eklenir


static func build_all(parent: Node3D) -> void:
	for v in Game.world_info["villages"]:
		if v["id"] == "konoha":
			LazyFx.g("BuildKonoha").register_clears(v)   # sur dışı göller: ağaç çıkmasın (önbellekten yüklense de)
			if LazyFx.g("VillageBake").try_load(parent, "konoha") == null:
				var snap = LazyFx.g("VillageBake").snapshot("konoha")
				LazyFx.g("BuildKonoha").build(parent, v)
				while Builder.dressing > 0:   # peyzaj (ara arsa evleri vb.) bitmeden pişirme yok: yarım köy kaydediliyordu
					await Engine.get_main_loop().process_frame
				LazyFx.g("VillageBake").save(parent.get_node_or_null("Konoha"), "konoha", snap)
	for l in Game.world_info["landmarks"]:
		match l["id"]:
			"valley_end": valley_end(parent, l)
			"forest_death": forest_death(parent, l)
			"sage_falls": sage_falls(parent, l)
			"naruto_bridge": naruto_bridge(parent, l)
			"hideout": hideout(parent, l)
			"bandit_camp": camp(parent, l, "bandit")
			"border_post": outpost(parent, l)
			"storm_canyon": storm_canyon(parent, l)
	for rv in Game.ravines:   # Çimen Ülkesi köprüleri (Kannabi, Tenchi): yarık Game._ravine_patch, köprü + uçurum kayaları
		load("res://scripts/world/kusa_bridges.gd").build(parent, rv)
	# diğer köyler: akış düğümü + uzak siluetler
	var vs = VillageStream.new()
	vs.name = "VillageStream"
	parent.add_child(vs)
	for v in Game.world_info["villages"]:
		if v["id"] != "konoha":
			far_silhouette(parent, v)


## Akışla köy kuran düğüm: yaklaşınca kur (eşzamansız, kare kare), uzaklaşınca sil
class VillageStream extends Node3D:
	var built := {}   # id -> {node, inter, done}
	var _t := 0.0

	func _build(node: Node3D, v: Dictionary, rec: Dictionary) -> void:
		var id = String(v["id"])
		var before = Interact.items.size()
		var cached = LazyFx.g("VillageBake").try_load(node, id)
		if cached != null:
			rec["inter"] = Interact.items.slice(before)
			rec["done"] = true
			return
		var snap = LazyFx.g("VillageBake").snapshot(id)
		await BuildSites.build_village(node, v, rec)
		while Builder.dressing > 0 and is_instance_valid(node):   # peyzaj (ara arsa evleri, ağaçlar, sokaklar) bitmeden pişirme: yarım köy kaydediliyordu
			await Engine.get_main_loop().process_frame
		if is_instance_valid(node):
			# pişirme kökü: köy düğümünün çocukları tek bir kökte toplanır
			var bake_root = Node3D.new()
			bake_root.name = "Pisirilmis"
			for ch in node.get_children():
				ch.reparent(bake_root, false)
			node.add_child(bake_root)
			LazyFx.g("VillageBake").split_bodies(bake_root)
			LazyFx.g("VillageBake").save(bake_root, id, snap)
		rec["done"] = true

	## Hızlı seyahat: hedef köyü hemen kurmaya başla (yükleme ekranı bunu bekler)
	func request(id: String) -> Dictionary:
		if built.has(id):
			return built[id]
		var v = Game.village(id)
		var node = Node3D.new()
		node.name = "Koy_" + id
		add_child(node)
		built[id] = {"node": node, "inter": [], "before": Interact.items.size(), "done": false}
		_build(node, v, built[id])
		return built[id]

	func _process(dt: float) -> void:
		_t -= dt
		if _t > 0.0:
			return
		_t = 1.0
		var cam = get_viewport().get_camera_3d()
		var p: Vector3 = Game.player.global_position if Game.player else (cam.global_position if cam else Vector3.ZERO)
		var m = Vector2(p.x, -p.z)
		for v in Game.world_info["villages"]:
			var id: String = v["id"]
			if id == "konoha":
				continue
			var d = m.distance_to(Vector2(v["x"], v["y"])) - float(v["r"])
			if d < VILLAGE_BUILD_R and not built.has(id):
				var node = Node3D.new()
				node.name = "Koy_" + id
				add_child(node)
				built[id] = {"node": node, "inter": [], "before": Interact.items.size(), "done": false}
				_build(node, v, built[id])
			elif d > VILLAGE_FREE_R and built.has(id) and built[id]["done"]:
				unload(id)

	## Köyü sil (noktaları dahil)
	func unload(id: String) -> void:
		if not built.has(id):
			return
		var v = Game.village(id)
		# köyün noktaları SIRAYA göre değil KONUMA göre silinir: kurulum kareler boyunca sürerken başka sistemler de listeye
		# ekleyip sildiği için dilim kayıyordu -> başka yerlerin (akademi, sınav...) harita noktaları siliniyor, köyünkiler kalıyordu
		# etiketli (Builder: _koy) noktalar + kurulumda eklenen etiketsizlerden köy alanında kalanlar; kalıcı noktalar korunur
		var vc = Vector2(float(v["x"]), float(v["y"]))
		var vr = float(v["r"]) * 1.35 + 60.0
		var mine = built[id]["inter"]
		Interact.items = Interact.items.filter(func(it):
			if String(it.get("_koy", "")) == id:
				return false
			if it.has("_koy") or it.get("interior", false) or it.get("relocate", false):
				return true
			return not (mine.has(it) and Game.to_map(it["pos"]).distance_to(vc) < vr))
		built[id]["node"].queue_free()
		built.erase(id)

	## Köyü yerinde yeniden kur (küçük köy gizli köy olunca sur gelir: VillageRise)
	func reload(id: String) -> void:
		if built.has(id) and not built[id]["done"]:
			return
		unload(id)
		request(id)


static func build_village(node: Node3D, v: Dictionary, rec: Dictionary) -> void:
	Builder.roof_points.erase(String(v["id"]).to_lower())
	var before = Interact.items.size()
	var pre_inter = Interact.items.duplicate()   # kurulum sürerken liste kısalabilir: dilim yerine kimlikle ayır
	match v["id"]:
		"suna": await suna(node, v)
		"kiri": await kiri(node, v)
		"kumo": await kumo(node, v)
		"iwa": await iwa(node, v)
		"ame": await ame(node, v)
		"oto": await oto(node, v)
		"kusa": await kusa(node, v)
		"taki": await taki(node, v)
		"yu": await yu(node, v)
		"shimo": await shimo(node, v)
		"tani": await tani(node, v)
		"nami": await nami(node, v)
		"uzushio": uzushio(node, v)
		"tetsu": await tetsu(node, v)
	if is_instance_valid(node):
		_gates(node, v)
		rec["inter"] = Interact.items.filter(func(it): return not pre_inter.has(it))


## Yolların köye girdiği yerlere köy tarzında dev giriş kapısı
const GATE_STYLE := {
	"suna": [Color(0.78, 0.62, 0.42), Color(0.6, 0.45, 0.3)], "kiri": [Color(0.45, 0.52, 0.58), Color(0.28, 0.38, 0.5)],
	"kumo": [Color(0.85, 0.85, 0.82), Color(0.25, 0.45, 0.7)], "iwa": [Color(0.5, 0.4, 0.3), Color(0.35, 0.27, 0.2)],
	"ame": [Color(0.4, 0.42, 0.45), Color(0.3, 0.31, 0.33)], "oto": [Color(0.35, 0.3, 0.4), Color(0.45, 0.3, 0.55)],
	"shimo": [Color(0.6, 0.62, 0.66), Color(0.92, 0.94, 0.97)], "tetsu": [Color(0.4, 0.4, 0.42), Color(0.22, 0.22, 0.25)],
}
## Örülü sur halkası olan köyler: [yükseklik, kalınlık, duvar rengi, başlık rengi]
const RING_WALLS := {
	"iwa": [20.0, 7.0, Color(0.52, 0.42, 0.32), Color(0.58, 0.24, 0.17)],
	"kumo": [18.0, 6.0, Color(0.7, 0.71, 0.7), Color(0.25, 0.45, 0.7)],
	"ame": [24.0, 5.0, Color(0.34, 0.36, 0.39), Color(0.24, 0.25, 0.28)],
	"oto": [12.0, 5.0, Color(0.36, 0.33, 0.38), Color(0.45, 0.3, 0.55)],
	"tetsu": [14.0, 6.0, Color(0.6, 0.6, 0.62), Color(0.22, 0.26, 0.3)],
	"yu": [10.0, 4.0, Color(0.62, 0.55, 0.48), Color(0.55, 0.22, 0.18)],
	"kusa": [9.0, 3.5, Color(0.48, 0.36, 0.24), Color(0.3, 0.45, 0.25)],
	"taki": [10.0, 4.0, Color(0.45, 0.34, 0.22), Color(0.25, 0.42, 0.3)],
	"shimo": [10.0, 4.0, Color(0.7, 0.72, 0.76), Color(0.92, 0.94, 0.97)],
	"tani": [9.0, 4.0, Color(0.55, 0.48, 0.38), Color(0.45, 0.3, 0.2)],
}


## Kanonda suru olmayan küçük köyler (2026-12-02 kullanıcı: "Kusagakure'de canonda duvar yoksa kaldır, şehir olunca duvar gelsin"):
## sur ve kapı yapısı yok (kapı yerinde yalnız nöbetçi + köyün kendi levhası); köy gizli köye dönüşünce (VillageRise) sur gelir.
const NO_WALL := ["kusa", "taki", "oto", "yu", "shimo", "tani", "nami", "tetsu"]   # kanonda suru olmayan küçük köyler (Taki: uçurum + şelale saklar)
static func walled(vid: String) -> bool:
	if not vid in NO_WALL:
		return true
	return not Game.profile.is_empty() and (Game.profile.get("village_city", {}) as Dictionary).has(vid)


static func _gates(parent: Node3D, v: Dictionary) -> void:
	var angles: Array = v.get("gates", [])
	if angles.is_empty():
		return
	# Kiri elle 3B köyü kendi kapısını kayalık surun iç ağzına kurar (kiri_b/gate.gd, r*0.97-72): eski genel kapı 52 m dışarıda ikinci
	# bir gri sur + kapı olarak kalıyordu (2026-12-06 Discord duzeltamk.png "Kiri kapısı yanlış yerde"). Yalnız nöbetçiler, yeni kapıda.
	var own_gate: bool = String(v["id"]) == "kiri" and OS.get_environment("OLDB") == "" and ResourceLoader.exists("res://scripts/world/kiri_b/gate.gd")
	if not walled(String(v["id"])) or own_gate:
		# sursuz köy: kapı yapısı yok, yalnız kapı nöbetçileri (köy hayatı doldurur)
		var r0 = float(v["r"]) * (0.97 if own_gate else 0.95) - (72.0 - 9.0 + 6.0 if own_gate else 0.0)
		var b0 = Builder.new(parent, v["x"], v["y"], v["base"], "Gate_" + String(v["id"]))
		for a in angles:
			var ar0 = deg_to_rad(float(a))
			var out0 = Vector2(sin(ar0), cos(ar0))
			var side0 = Vector2(cos(ar0), -sin(ar0))
			for sx in [-1.0, 1.0]:
				var gp0 = out0 * (r0 - 9.0) + side0 * (10.0 if own_gate else 17.0) * sx
				LazyFx.g("KageHall")._site(String(v["id"]), {"type": "guard", "pos": LazyFx.g("KageHall")._gp(b0, gp0.x, gp0.y), "face": atan2(-out0.x, out0.y)})
		b0.finish()
		return
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Gate_" + String(v["id"]))
	b.view_dist = 5000.0
	var st: Array = GATE_STYLE.get(v["id"], [Color(0.45, 0.3, 0.2), Color(0.62, 0.2, 0.18)])
	var r = float(v["r"]) * 0.95
	# kayalık surlu köy (Suna, Kiri): kapı kanatları sur boşluğunu kayalara kadar kapatır (eskiden boşluğun ortasında yalnız duruyordu)
	var gap = {"suna": 0.001, "kiri": 13.0}.get(v["id"], 0.0)   # Suna: kapı dar kanyon geçidinin içinde, kanat yok (2026-12-05)
	var ring = RING_WALLS.get(v["id"])
	if ring != null:
		# örülü sur: kapı dikmeleri surun boşluğuna tam oturur (kanat/kule gerekmez)
		var half = 12.0 + 3.2
		var gdeg = rad_to_deg(half * 2.0 / r)
		var gaps = []
		for a in angles:
			gaps.append([float(a), gdeg])
		b.wall_ring(r, ring[0], ring[1], ring[2], gaps, 1.0, ring[3])
		gap = 0.001   # kanatsız kapı
	for a in angles:
		if v["id"] == "yu":
			_yu_gate(b, float(a), r)
		else:
			b.village_gate(float(a), r, 12.0, 30.0 if v["id"] != "suna" else 40.0, st[0], st[1], String(v["id"]), gap)
		# kapı nöbetçileri: kapının iç tarafında iki yanda, dışarı bakar (köy hayatı onları doldurur)
		var ar = deg_to_rad(float(a))
		var out = Vector2(sin(ar), cos(ar))
		var side = Vector2(cos(ar), -sin(ar))
		for sx in [-1.0, 1.0]:
			var gp = out * (r - 9.0) + side * 17.0 * sx
			LazyFx.g("KageHall")._site(String(v["id"]), {"type": "guard", "pos": LazyFx.g("KageHall")._gp(b, gp.x, gp.y), "face": atan2(-out.x, out.y)})
	b.finish()


## Yugakure karşılama kapısı (anime ref): yeşil iki direk, uçları kalkık kavisli yeşil çatı, tepede bıyık süsleri,
## "ようこそ!! 温泉郷へ / 隠れ湯の里" tabelası, kırmızı fenerler; yanında hediyelik (おみやげ) dükkânı
static func _yu_gate(b: Builder, ang: float, r: float) -> void:
	var a = deg_to_rad(ang)
	var c = Vector2(r * sin(a), r * cos(a))
	var Y = ang + 180.0
	var g = b._ground_off(c.x, c.y, 14.0).x
	var green = Color(0.24, 0.38, 0.3)
	var at = func(lx: float, y: float, ln: float) -> Vector3:
		var o = Builder.rot(lx, ln, Y)
		return Vector3(c.x + o.x, g + y, c.y + o.y)
	for sx in [-1.0, 1.0]:
		b.cyl(at.call(7.5 * sx, 7.0, 0), 1.8, 14.0, green, true, 12)
		b.cyl(at.call(7.5 * sx, 0.6, 0), 2.6, 1.2, Color(0.5, 0.48, 0.44), true, 12)
		b.box(at.call(9.6 * sx, 14.6, 0), Vector3(4.6, 0.9, 2.6), green.darkened(0.2), Y, false, Vector3(0, 0, -16 * sx))   # kalkık uç
		for k in 4:   # bıyık süsleri
			b.box(at.call(8.5 * sx + sx * k * 0.5, 16.6 + k * 0.3, 0), Vector3(0.18, 3.0, 0.18), Color(0.82, 0.7, 0.42), Y, false, Vector3(0, 0, (-28 - k * 12) * sx))
		b.sphere(at.call(5.2 * sx, 8.6, -0.4), Vector3(1.1, 1.5, 1.1), Color(0.86, 0.22, 0.16), 10)   # kırmızı fener
	b.box(at.call(0, 13.6, 0), Vector3(18.0, 1.2, 1.8), green.darkened(0.1), Y, false)
	b.roof(at.call(0, 14.2, 0), Vector3(17.0, 2.0, 3.0), green.darkened(0.25), Y)
	b.box(at.call(0, 10.8, -0.1), Vector3(12.0, 3.8, 0.5), Color(0.42, 0.3, 0.2), Y, false)
	b.kanji(at.call(0, 11.6, -0.45), "ようこそ!! 温泉郷へ", 0.8, Color(0.96, 0.92, 0.8), Y)
	b.kanji(at.call(0, 10.1, -0.45), "隠れ湯の里", 1.4, Color(0.96, 0.92, 0.8), Y)
	# hediyelik dükkânı (kapının iç yanında)
	var sp = at.call(-15.0, 0.0, 10.0)
	b.box(Vector3(sp.x, g + 2.4, sp.z), Vector3(9.0, 4.8, 6.0), Color(0.82, 0.74, 0.62), Y)
	b.roof(Vector3(sp.x, g + 4.8, sp.z), Vector3(10.0, 2.2, 7.0), Color(0.58, 0.3, 0.2), Y)
	var sf = at.call(-15.0, 3.2, 6.9)
	b.box(Vector3(sf.x, sf.y, sf.z), Vector3(5.0, 1.2, 0.2), Color(0.86, 0.2, 0.16), Y, false)
	var st2 = at.call(-15.0, 3.2, 6.75)
	b.kanji(st2, "おみやげ", 0.8, Color(0.98, 0.95, 0.9), Y)


static func _rng(s: int) -> RandomNumberGenerator:
	var r = RandomNumberGenerator.new()
	r.seed = s
	return r


## Kare kare kurulum için bekleme noktası
static var budget_ms := 8.0     # kare başına kurulum süresi; hızlı seyahat yükleme ekranında 120 ms
static var _ylast := 0
## Oyun sırasında kareye yayılan tüm kurulumların (bölge yapıları, peyzaj) ORTAK bütçesi: her iş kendi payını ayrı alınca
## 12 bölge aynı anda kurulurken kare ~140 ms'ye çıkıyordu (yükleme sonrası 2 dk FPS 7)
const FRAME_BUDGET_MS := 2.5   # 8 ms'de çizimle birlikte kare 16 ms'yi aşıyor, FPS 35'e iniyordu
static var boost := false   # yükleme ekranı: bütçe büyük (oyun akmıyor)
static var _bf := -1
static var _bf_t := 0
static func frame_busy() -> bool:
	var f := Engine.get_process_frames()
	if f != _bf:
		_bf = f
		_bf_t = Time.get_ticks_usec()
		return false
	return Time.get_ticks_usec() - _bf_t > int((100.0 if boost else minf(budget_ms, FRAME_BUDGET_MS)) * 1000.0)
static func _yield() -> void:
	if Time.get_ticks_msec() - _ylast < budget_ms:
		return   # bütçe dolmadı: aynı karede devam (her 12 evde bir kare beklemek binlerce evde dakikalar sürüyordu)
	await Engine.get_main_loop().process_frame
	_ylast = Time.get_ticks_msec()


## Evlerle doldur: merkezde sık, dışa doğru seyrek (anime köyü: yoğun merkez + dağınık dış mahalleler).
## keep_clear: [[x, n, yarıçap]]. En fazla max_houses ev; her 12 evde bir karede bekler.
## Köy dükkânları: [oda, etiket, renk, alias, kanji]
const SHOPS := [["pharmacy", "[F] Gir: Eczane", Color(0.3, 0.6, 0.4), "shop_items", "薬"],
	["weapon_shop", "[F] Gir: Silah Dükkânı", Color(0.2, 0.2, 0.24), "shop_weapons", "武器"],
	["scrolls", "[F] Gir: Parşömenci", Color(0.72, 0.56, 0.22), "shop_scrolls", "巻物"],
	["tailor", "[F] Gir: Terzi (kıyafet, zırh)", Color(0.35, 0.25, 0.45), "tailor", "呉服"],
	["teahouse", "[F] Gir: Dango ve Çay Evi", Color(0.85, 0.45, 0.55), "teahouse", "茶屋"],
	["inn", "[F] Gir: Han (konaklama)", Color(0.25, 0.4, 0.6), "inn", "宿"]]


## Ana caddenin (merkezden ilk kapıya) iki yanına köy mimarisinde dükkânlar: kapısı caddeye bakar, içine girilir.
## Büyük köylerde 6, küçüklerde 4 dükkân. Evlerden önce kurulur (Builder katı alanı: evler üstüne binmez).
static func _shop_row(b: Builder, style: String, rng: RandomNumberGenerator, inner := 40.0) -> void:
	var v = Game.village(b.key)
	if v.is_empty() or b.has_meta("shops"):
		return
	b.set_meta("shops", true)
	var gates: Array = v.get("gates", [])
	var ga = float(gates[0]) if not gates.is_empty() else 180.0
	var r = float(v["r"])
	var dir = Vector2(sin(deg_to_rad(ga)), cos(deg_to_rad(ga)))   # yerel (x doğu, n kuzey)
	var nrm = Vector2(-dir.y, dir.x)
	var list: Array = SHOPS if r >= 700.0 else [SHOPS[0], SHOPS[1], SHOPS[4], SHOPS[5]]
	var d0 = minf(inner + 14.0, r * 0.6)   # merkez meydan / Kage binası dışında, ilk ev halkasında
	# dükkânlar köye dağılır: her biri ayrı bir yönde (kapı caddeleri + aralar), merkezden farklı uzaklıkta;
	# eskiden hepsi ana caddede 24 m arayla iç içe kümeleniyordu (Kiri'nin geniş kuleleri üst üste biniyordu)
	var spread = clampf(r * 0.12, 30.0, 140.0)
	for i in list.size():
		var sh: Array = list[i]
		var sd = 1.0 if i % 2 == 0 else -1.0
		var ang = ga + 360.0 * i / list.size() + rng.randf_range(-12.0, 12.0)
		if i < gates.size():
			ang = float(gates[i]) + rng.randf_range(-6.0, 6.0)   # önce kapı caddelerinin kenarına
		dir = Vector2(sin(deg_to_rad(ang)), cos(deg_to_rad(ang)))
		nrm = Vector2(-dir.y, dir.x)
		var along = d0 + rng.randf_range(0.2, 1.0) * spread
		if b.key == "tani":   # dar vadi: dükkânlar vadi ekseni boyunca, caddenin batı yakasında (doğusu nehir)
			dir = Vector2(0, 1.0 if i % 2 == 0 else -1.0)
			nrm = Vector2(-dir.y, dir.x)
			sd = 1.0 if dir.y > 0.0 else -1.0
			along = 60.0 + float(i / 2) * 70.0
		var q = dir * along + nrm * sd * 18.0
		for tries in 8:
			var wq = b.w(Vector3(q.x, 0, q.y))
			if b.area_free(Vector2(wq.x, wq.z), 12.0):
				break
			q += dir * 22.0   # yer doluysa caddenin ilerisine
		var fd = -nrm * sd   # cadde yönü
		var yaw = rad_to_deg(atan2(-fd.x, -fd.y))
		b.shift_off_road = true
		b.house(q.x, q.y, 15.0, 12.0, 2, yaw, style, rng)
		b.shift_off_road = false
		q = b.placed_xn   # bina yoldan kaydırıldıysa tente/kapı onunla gelir
		var hd = float(b.last_house.get("d", 12.0))
		var front = q + fd * (hd * 0.5 + 0.2)
		var g = b._ground_off(front.x, front.y, 2.0).y
		var col: Color = sh[2]
		# tente + noren + kanji tabela (caddeye dönük)
		var tw = q + fd * (hd * 0.5 + 1.3)
		b.box(Vector3(tw.x, g + 3.3, tw.y), Vector3(7.0, 0.14, 2.4), col.darkened(0.2), yaw, false, Vector3(12, 0, 0))
		for k in 4:
			var o = Builder.rot(-1.5 + k * 1.0, -hd * 0.5 - 0.35, yaw)
			b.box(Vector3(q.x + o.x, g + 2.4, q.y + o.y), Vector3(0.92, 0.9, 0.04), col, yaw, false)
		var so = Builder.rot(0, -hd * 0.5 - 0.3, yaw)
		b.box(Vector3(q.x + so.x, g + 4.3, q.y + so.y), Vector3(2.6, 1.0, 0.12), Color(0.96, 0.93, 0.85), yaw, false)
		b.kanji(Vector3(q.x + so.x * 1.01, g + 4.3, q.y + so.y * 1.01), String(sh[4]), 0.8, Color(0.12, 0.1, 0.1), yaw)
		var door = q + fd * (hd * 0.5 + 1.4)
		b.interact(Vector3(door.x, g, door.y), 3.0, "enter", String(sh[1]), {"room": sh[0], "alias": sh[3], "vid": v["id"], "out": b.w(Vector3(door.x, g, door.y))})
	# küçük köylerin kendi yemeği (2026-12-05): ilk kapı caddesinin iki yanında birer yemek tezgâhı (StreetStalls; büyük beşin kendi pazarı var)
	if not String(v["id"]) in ["konoha", "suna", "kiri", "kumo", "iwa"]:
		var frng := RandomNumberGenerator.new()
		frng.seed = hash(String(v["id"]) + "_yemek")
		var fdir := Vector2(sin(deg_to_rad(ga)), cos(deg_to_rad(ga)))
		if b.key == "tani":
			fdir = Vector2(0, 1)
		var fn := Vector2(-fdir.y, fdir.x)
		var put := 0
		for k in 16:
			if put >= 2:
				break
			var s := 1.0 if k % 2 == 0 else -1.0
			var fq: Vector2 = fdir * (d0 * 0.7 + float(k / 2) * 9.0) + fn * s * 9.5
			var wf: Vector3 = b.w(Vector3(fq.x, 0, fq.y))
			wf.y = Game.terrain_height(wf.x, wf.z)
			if Game.road_edge_dist(wf.x, wf.z) < 1.0 or not b.area_free(Vector2(wf.x, wf.z), 3.4):
				continue
			var fw: Vector3 = b.w(Vector3(fq.x - fn.x * s, 0, fq.y - fn.y * s)) - b.w(Vector3(fq.x, 0, fq.y))
			STREET_STALLS.stall(b, STREET_STALLS.frame(wf, fw), String(v["id"]), put, frng)
			b.add_solid(wf, 3.0, 2.0, atan2(fw.x, fw.z))
			put += 1
	# bu köyde doğanların evi (Konoha'nınki kendi kurulumunda): kapı yalnız köyün kendi ninjasına açılır
	if String(v["id"]) != "konoha" and (r >= 700.0 or Progress.HOME_VILLAGES.has(String(v["id"]))):   # başlangıç köyünde (Kusa) de oyuncu evi
		var hr = RandomNumberGenerator.new()
		hr.seed = hash(String(v["id"]) + "_ev")
		var hang = ga + 150.0
		var hdir = Vector2(sin(deg_to_rad(hang)), cos(deg_to_rad(hang)))
		var hnrm = Vector2(-hdir.y, hdir.x)
		if b.key == "tani":   # vadide: caddenin batı yakası
			hdir = Vector2(0, -1)
			hnrm = Vector2(-1, 0)
		var hq = hdir * (d0 + spread * 0.6) + hnrm * 16.0
		for tries in 10:
			var wq2 = b.w(Vector3(hq.x, 0, hq.y))
			if b.area_free(Vector2(wq2.x, wq2.z), 10.0):
				break
			hq += hdir * 18.0
		var hfd = -hnrm
		var hyaw = rad_to_deg(atan2(-hfd.x, -hfd.y))
		b.shift_off_road = true
		b.house(hq.x, hq.y, 10.0, 9.0, 2, hyaw, style, hr)
		b.shift_off_road = false
		hq = b.placed_xn
		var hhd = float(b.last_house.get("d", 9.0))
		var hfront = hq + hfd * (hhd * 0.5 + 0.2)
		var hg = b._ground_off(hfront.x, hfront.y, 2.0).y
		var hso = Builder.rot(0, -hhd * 0.5 - 0.12, hyaw)
		b.box(Vector3(hq.x + hso.x, hg + 2.6, hq.y + hso.y), Vector3(1.6, 0.5, 0.1), Color(0.9, 0.85, 0.7), hyaw, false)   # kapı üstü isim levhası
		var hdoor = hq + hfd * (hhd * 0.5 + 1.2)
		b.interact(Vector3(hdoor.x, hg, hdoor.y), 2.6, "enter", "[F] Evine gir (uyu, kaydet)", {"room": "home_player", "home_of": v["id"], "vid": v["id"], "out": b.w(Vector3(hdoor.x, hg, hdoor.y))})


static func _fill(b: Builder, r: float, inner: float, spacing: float, style: String, rng: RandomNumberGenerator, keep_clear: Array = [], max_houses := 420, big := 1.0) -> void:
	_shop_row(b, style, rng, inner)
	# Bitişik nizam halkalar: evler halka boyunca gerçek genişlikleriyle yan yana (0.4-1.2 m ara), 5-7 evde bir dar ara sokak;
	# halkalar arası = ev derinliği + 2.5 m arka sokak (sırt sırta). Eskiden sabit aralıklı tek tek evler ayrık duruyordu.
	var count = 0
	var ring = inner + 8.0
	var rows_since = 0
	max_houses *= 4   # bitişik nizam aynı alana ~4 kat ev sığdırır (sınır eskiden ayrık dizilime göreydi)
	var thin = Builder.house_density() < 0.75
	var band := 0.0
	if thin:
		# büyük köylerde en çok 3000 ev (kullanıcı kararı); halka aralığı, bu sayı surun dibine kadar eşit yayılacak şekilde seçilir
		max_houses = mini(int(max_houses * Builder.house_density()), Builder.HOUSE_CAP)
		var area = PI * (pow(r - 8.0, 2.0) - pow(inner + 8.0, 2.0))
		band = area * 0.8 / (16.3 * big * float(max_houses))
	while ring < r - 8.0 and count < max_houses:
		var hd = rng.randf_range(11, 15) * big
		var circ = TAU * ring
		var t = rng.randf() * 8.0
		var run = 0
		var alley_at = rng.randi_range(5, 7)
		while t < circ - 6.0 and count < max_houses:
			var hw = rng.randf_range(12, 19) * big
			var a = (t + hw * 0.5) / ring
			var px = ring * sin(a)
			var pn = ring * cos(a)
			var placed = false
			var ok = true
			for k in keep_clear:
				if Vector2(px - k[0], pn - k[1]).length() < k[2]:
					ok = false
					break
			if ok and not _on_road(b, px, pn, maxf(hw, hd) * 0.55 + 1.0):
				var wq = b.w(Vector3(px, 0, pn))
				if b.area_free(Vector2(wq.x, wq.z), minf(hw, hd) * 0.4):
					var yaw = rad_to_deg(a) + 180.0
					b.house(px, pn, hw, hd, [2, 2, 3, 3, 4, 5].pick_random(), yaw, style, rng)
					count += 1
					placed = true
					if count % 12 == 0:
						await _yield()
						if not is_instance_valid(b.root):
							return
			t += (hw + rng.randf_range(0.4, 1.2)) if placed else 5.0
			run += 1
			if run >= alley_at:
				t += rng.randf_range(3.0, 4.5)   # dar ara sokak
				run = 0
				alley_at = rng.randi_range(5, 7)
		rows_since += 1
		# iki sıra sırt sırta, sonra bir arka sokak (daha geniş)
		if thin:
			ring += maxf(hd * 2.0 + 6.0, band)   # yarı yoğunluk: sırt sırta ikinci sıra yok; her halkanın arkası ev derinliğinde avlu / bahçe + sokak
		else:
			ring += hd + (2.0 if rows_since % 2 == 1 else 6.0)


## Ev yerleşimi yolun/caddenin üstüne düşmesin (yerel x, n; pay = evin yarı boyu + kaldırım)
static func _on_road(b: Builder, px: float, pn: float, pad: float) -> bool:
	var q = Vector2(b.origin.x + px, -b.origin.z + pn)
	for e in Game.road_segments_near(q, pad + 12.0):
		var rd: Dictionary = Game.roads[e.x]
		var pa: Vector2 = rd["pts"][e.y]
		var pb: Vector2 = rd["pts"][e.y + 1]
		var half = 4.5 if rd["kind"] == "street" else 4.0
		if Geometry2D.get_closest_point_to_segment(q, pa, pb).distance_to(q) < pad + half:
			return true
	return false


## Dev kaya halkası (krater/uçurum duvarı): boşluklar kapı açılarında
static func _rock_ring(b: Builder, r: float, hmin: float, hmax: float, thick: float, col: Color, gates: Array, rng: RandomNumberGenerator, step := 4.0, gap := 8.0) -> void:
	var a = 0.0
	while a < 360.0:
		var open = false
		for ga in gates:
			if absf(fmod(a - float(ga) + 540.0, 360.0) - 180.0) <= gap:
				open = true
		if not open:
			var rad = deg_to_rad(a)
			var hh = rng.randf_range(hmin, hmax)
			var L = TAU * r * step / 360.0 + 8.0
			b.box(Vector3(r * sin(rad), hh * 0.5 - 6, r * cos(rad)), Vector3(L, hh, thick * rng.randf_range(0.85, 1.15)), col.darkened(rng.randf_range(0.0, 0.15)), a)
			# tabaka çizgileri / üst kenar
			b.box(Vector3((r - thick * 0.3) * sin(rad), hh - 6 + 1.5, (r - thick * 0.3) * cos(rad)), Vector3(L * 0.9, 3.0, thick * 0.5), col.lightened(0.06), a)   # üst kenar katı: sur tepesinde gömülme
		a += step


# ------------------------------------------------------------------ uzak siluetler (köy kurulmamışken ufukta görünür)
static func far_silhouette(parent: Node3D, v: Dictionary) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Silhouet_" + String(v["id"]))
	b.view_dist = 30000.0
	var r = float(v["r"])
	var rng = _rng(hash(v["id"]) + 5)
	match v["id"]:
		"suna":
			for k in 24:
				var a = TAU * k / 24
				b.box(Vector3(r * 0.95 * sin(a), 60, r * 0.95 * cos(a)), Vector3(TAU * r / 24 + 20, 140, 100), Color(0.78, 0.62, 0.42), rad_to_deg(a), false)
			b.dome(Vector3(0, 0, 0), 110, 70, Color(0.86, 0.74, 0.55), 12)
		"kumo":
			for k in 26:
				var a = rng.randf() * TAU
				var rr = rng.randf_range(80, r * 0.9)
				var h = rng.randf_range(120, 300)
				if k % 5 == 1 or k % 5 == 3:
					b.cone(Vector3(rr * sin(a), h * 0.675, rr * cos(a)), rng.randf_range(50, 90), h * 1.35, Color(0.6, 0.57, 0.52), 8)
				else:
					b.cyl(Vector3(rr * sin(a), h * 0.5, rr * cos(a)), rng.randf_range(40, 80), h, Color(0.6, 0.57, 0.52), false, 8)
			b.cyl(Vector3(0, 130, 0), 70, 260, Color(0.58, 0.55, 0.5), false, 10)
			b.sphere(Vector3(0, 312, 0), Vector3(88, 104, 88), Color(0.27, 0.46, 0.64), 10)   # Raikage "ampul" binası
		"iwa":
			for k in 18:
				var a = rng.randf() * TAU
				var rr = rng.randf_range(80, r * 0.9)
				var h = rng.randf_range(70, 160)
				b.box(Vector3(rr * sin(a), h * 0.5, rr * cos(a)), Vector3(50, h, 50), Color(0.56, 0.56, 0.57), rng.randf() * 90, false)
			b.cyl(Vector3(0, 90, 0), 56, 120, Color(0.58, 0.58, 0.6), false, 10)
			b.cone(Vector3(0, 150, 0), 46, 22, Color(0.58, 0.58, 0.6), 10)
			for k in 24:   # çevredeki gri dağ duvarı
				var a = TAU * k / 24.0
				var mh = rng.randf_range(240, 440)
				b.cone(Vector3(r * 1.3 * sin(a), mh * 0.5 - 10.0, r * 1.3 * cos(a)), 180, mh, Color(0.54, 0.54, 0.56), 8)
		"ame":
			for k in 16:
				var a = rng.randf() * TAU
				var rr = rng.randf_range(60, r * 0.85)
				var h = rng.randf_range(100, 220)
				b.box(Vector3(rr * sin(a), h * 0.5, rr * cos(a)), Vector3(30, h, 30), Color(0.38, 0.4, 0.43), 0, false)
			b.box(Vector3(0, 150, 0), Vector3(50, 300, 50), Color(0.34, 0.36, 0.4), 0, false)
		"taki":
			b.cyl(Vector3(0, 130, 0), 70, 260, Color(0.4, 0.28, 0.18), false, 10)
			b.sphere(Vector3(0, 270, 0), Vector3(300, 110, 300), Color(0.22, 0.48, 0.24), 10)
		"kiri":
			for k in 20:
				var a = TAU * k / 20
				b.box(Vector3(r * 0.95 * sin(a), 50, r * 0.95 * cos(a)), Vector3(TAU * r / 20 + 20, 110, 80), Color(0.55, 0.6, 0.62), rad_to_deg(a), false)
			b.cyl(Vector3(0, 25, 0), 94, 50, Color(0.68, 0.6, 0.58), false, 12)
			for k in 22:   # sisli sivri dağ fonu
				var a = TAU * k / 22.0
				var mh = rng.randf_range(220, 460)
				b.cone(Vector3(r * 1.45 * sin(a), mh * 0.5 - 10.0, r * 1.45 * cos(a)), rng.randf_range(120, 220), mh, Color(0.6, 0.64, 0.66), 8)
		"tetsu":
			b.box(Vector3(0, 40, 0), Vector3(90, 80, 90), Color(0.9, 0.9, 0.9), 0, false)
		_:
			b.cyl(Vector3(0, 20, 0), r * 0.6, 30, Color(0.55, 0.45, 0.35), false, 10)
	b.finish()
	# köy kurulunca (yakında) siluet gizlensin
	for c in b.root.get_children():
		if c is GeometryInstance3D:
			c.visibility_range_begin = VILLAGE_BUILD_R + r * 0.5
			c.visibility_range_begin_margin = 300.0
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------ Sunagakure: katmanlı kaya krateri içinde kerpiç kubbe şehir
static func suna(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-04 gece: köy baştan elle 3B (suna_b/village.gd: şehir planı, ekonomik bölgeler, binalar, arena); OLDB=1 eski köy
	if OS.get_environment("OLDB") == "" and ResourceLoader.exists("res://scripts/world/suna_b/village.gd"):
		await load("res://scripts/world/suna_b/village.gd").build(parent, v)
		return
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Suna")
	b.view_dist = 2500.0   # köy içinden/surdan tümü görünür; uzakta siluet devralır (6000 m'de 14M üçgen hep çiziliyordu)
	var rng = _rng(2)
	var sand = Color(0.87, 0.74, 0.54)
	var r = float(v["r"])
	await _crag_ring(b, r * 0.97, 120, 175, 120, Color(0.78, 0.6, 0.4), v.get("gates", []), rng, 3.6, 5.0)
	# Kazekage binası (anime ref): yuvarlak alçak kaide duvarı içinde şişkin "soğan" gövde; gövdeyi saran çıkıntılı bantlarda
	# yuvarlak köşeli yarık pencereler, önde çerçeveli 風 arması ve yanında dikey levha, tepede iki küçük başlık
	b.cyl(Vector3(0, 2, 0), 140, 4, sand.darkened(0.1), true, 40)
	b.cyl(Vector3(0, 6, 0), 116, 8, sand.darkened(0.04), true, 40)   # kaide: kapı noktası (-62) dışarıda kalsın
	b.sphere(Vector3(0, 52, 0), Vector3(114, 96, 114), sand.lightened(0.06), 36, true)
	for f in [-0.32, 0.02, 0.36, 0.62]:
		var ry = 57.0 * sqrt(maxf(0.0, 1.0 - f * f))
		var by = 52.0 + f * 48.0
		b.cyl(Vector3(0, by, 0), ry * 2.0 + 2.4, 2.2, sand.darkened(0.14), false, 36)
		var cnt = int(ry * 0.55)
		for k in cnt:
			var wa = 360.0 * k / cnt
			if absf(wrapf(wa - 180.0, -180.0, 180.0)) < 16.0 and f > -0.1 and f < 0.4:
				continue   # armanın önü boş
			var o = Builder.rot(0, ry + 1.3, wa)
			b.box(Vector3(o.x, by + 3.0, o.y), Vector3(2.6, 3.2, 0.4), LazyFx.g("VillageStyles").DARK, wa, false)
	for sx in [-1.0, 1.0]:
		b.cyl(Vector3(sx * 9.0, 101, 4.0), 6.0, 4.0, sand.darkened(0.04), false, 14)
		b.dome(Vector3(sx * 9.0, 103, 4.0), 6.0, 2.0, sand, 12)
	b.disc(Vector3(0, 56, -57.2), 30, 1.0, sand.darkened(0.2), 0, 28)
	b.disc(Vector3(0, 56, -57.8), 26, 0.6, Color(0.82, 0.8, 0.74), 0, 28)
	b.kanji(Vector3(0, 56, -58.3), "風", 19.0, Color(0.5, 0.16, 0.1), 0)
	b.box(Vector3(16.0, 56, -55.2), Vector3(2.2, 14.0, 1.0), sand.darkened(0.16), 0, false)
	b.box(Vector3(0, 3.5, -58), Vector3(12, 7, 6), LazyFx.g("VillageStyles").DARK, 0, false)
	# giriş revakı: kubbeli kemer, iki sütun, yeşil perde
	for sx in [-1.0, 1.0]:
		b.cyl(Vector3(sx * 8.0, 10.0, -62.0), 2.4, 12.0, sand.lightened(0.06), true, 12)
		b.cyl(Vector3(sx * 8.0, 16.4, -62.0), 3.0, 0.8, sand.darkened(0.15), false, 12)
	b.box(Vector3(0, 17.6, -60.0), Vector3(20.0, 2.0, 6.0), sand.darkened(0.06), 0, false)
	b.dome(Vector3(0, 18.6, -60.0), 12.0, 4.0, sand.lightened(0.1), 20)
	b.box(Vector3(0, 9.0, -58.6), Vector3(9.0, 9.0, 0.3), Color(0.16, 0.45, 0.38), 0, false)
	b.kanji(Vector3(0, 10.5, -58.9), "風影", 2.4, Color(0.98, 0.95, 0.88), 0)
	LazyFx.g("KageHall").door(b, 0, -62.0, 4.0, "suna", "[F] Gir: Kazekage Ofisi (Kazekage ile görüş, görevler)", 6.0)
	LazyFx.g("KageHall").plaza(b, {"vid": "suna", "front": -70.0, "hw": 34.0, "depth": 48.0, "climate": "desert", "stone": Color(0.86, 0.74, 0.56),
		"trim": Color(0.66, 0.52, 0.36), "acc": Color(0.16, 0.45, 0.38), "gate": Color(0.62, 0.48, 0.32), "kanji": "風",
		"terrace_h": 4.0, "terrace_w": 24.0, "terrace_d": 0.6})
	await _yield()
	# kubbeli kuleler halkası + aralarında yüksek geçitler
	var towers = []
	for k in 10:
		var a = TAU * k / 10
		var o = Vector2(sin(a), cos(a)) * 210
		var h = rng.randf_range(34, 52)
		b.cyl(Vector3(o.x, h * 0.5, o.y), 38, h, sand.darkened(0.05), true, 22)
		b.cyl(Vector3(o.x, h + 0.6, o.y), 40, 1.2, sand.darkened(0.15), false, 22)
		b.dome(Vector3(o.x, h + 1.2, o.y), 36, 14, sand, 22)
		for f in int(h / 9):
			for j in 8:
				var aa = 360.0 * j / 8.0 + f * 22.0
				var oo = Builder.rot(0, 19.1, aa)
				b.disc(Vector3(o.x + oo.x, 6 + f * 9, o.y + oo.y), 2.0, 0.3, LazyFx.g("VillageStyles").DARK, aa + 180.0, 10)
		towers.append(Vector3(o.x, h * 0.6, o.y))
	for k in 10:
		var p0: Vector3 = towers[k]
		var p1: Vector3 = towers[(k + 1) % 10]
		var y = minf(p0.y, p1.y)
		var d = Vector3(p1.x - p0.x, 0, p1.z - p0.z)
		b.box(Vector3((p0.x + p1.x) * 0.5, y, (p0.z + p1.z) * 0.5), Vector3(4.5, 1.2, d.length() - 36), sand.darkened(0.08), rad_to_deg(atan2(d.x, d.z)))
		# köprü korkulukları: iki yanda alçak duvar (eskiden yürüyüş yolunun üstünü kaplayan 1.6 m'lik çarpışmasız blok vardı -> köprüde gömülüyordun)
		var sd = Vector3(d.z, 0, -d.x).normalized()
		for sx in [-1.0, 1.0]:
			var rp = Vector3((p0.x + p1.x) * 0.5, y + 1.1, (p0.z + p1.z) * 0.5) + sd * sx * 2.1
			b.box(rp, Vector3(0.4, 1.0, d.length() - 36), sand.darkened(0.02), rad_to_deg(atan2(d.x, d.z)))
	await _yield()
	# pazar: tenteli tezgâhlar meydan çevresinde
	for k in 16:
		var a = 360.0 * k / 16.0
		if absf(a - 180.0) < 40.0:
			continue  # Kazekage meydanı
		var o = Builder.rot(0, 95, a)
		var aw = [Color(0.75, 0.25, 0.2), Color(0.25, 0.45, 0.6), Color(0.85, 0.65, 0.25), Color(0.55, 0.35, 0.55)][k % 4]
		b.box(Vector3(o.x, 0.6, o.y), Vector3(5, 1.2, 2.4), Color(0.55, 0.4, 0.26), a)
		b.box(Vector3(o.x, 3.4, o.y), Vector3(6, 0.15, 4), aw, a, false, Vector3(-10, 0, 0))
		for sx in [-1.0, 1.0]:
			var po = Builder.rot(2.6 * sx, 0, a)
			b.box(Vector3(o.x + po.x, 1.7, o.y + po.y), Vector3(0.15, 3.4, 0.15), LazyFx.g("VillageStyles").WOOD, a, false)
	b.interact(Vector3(0, 0, 95), 6, "shop_items", "[F] Suna Pazarı")
	# kum yığıntıları (duvar diplerinde, sokaklarda)
	for k in 70:
		var a = rng.randf() * TAU
		var rr = rng.randf_range(r * 0.3, r * 0.93)
		b.dome(Vector3(rr * sin(a), -0.2, rr * cos(a)), rng.randf_range(10, 30), rng.randf_range(0.8, 2.5), Color(0.9, 0.78, 0.56), 12)
	await _fill(b, r * 0.88, 140, 28, "suna", rng, _site_clear(v), 1900)
	await _streets(b, v, "suna", rng)
	_kage_garden(b, "suna", Vector2(0, 70.0), 0.0, true)
	b.finish()


## Akademi yerleşkesinin alanı (köy evleri buraya kurulmaz): [x, n, yarıçap] köy merkezine göre
## Kage binasının arkasına iklime göre bahçe (GardenKit "kage": Suna kum avlu, Kiri yosunlu gölet, Kumo kaya bahçesi,
## Iwa taş bahçe). wall: arka yüzün ortası (yerel), face: dışa bakan normal; door: kaide halkasına servis kapısı aç
static func _kage_garden(b: Builder, vid: String, wall: Vector2, face: float, door: bool, door_d := 0.0) -> void:
	if door and GardenKit.on() and FacadeKit.on():
		var gy = clampf(Game.terrain_height(b.origin.x + wall.x, b.origin.z - wall.y) - b.origin.y, 0.0, 1.0)
		FacadeKit.back_door(b, wall.x, wall.y, face, 0.0, gy, {"door_w": 2.4, "door_h": 3.0, "frame": Color(0.6, 0.46, 0.3),
			"door_col": Color(0.45, 0.32, 0.2), "awning": Color(0.7, 0.56, 0.38), "lamp": false})
	GardenKit.build(b, {"vid": vid, "name": "kage", "x": wall.x, "n": wall.y, "face": face, "w": 44.0, "side": 4.0,
		"doors": [Vector2(0.0, door_d)], "d0": 2.0, "dmax": 44.0, "skip": 8.0, "style": "kage"})


static func _site_clear(v: Dictionary) -> Array:
	# önemli yapıların her biri için boş alan: [[x, n, yarıçap], ...] köy merkezine göre
	var out = []
	var sites: Dictionary = LazyFx.g("BuildVillageStory")._sites(v)
	for k in sites:
		var s: Vector2 = sites[k]
		out.append([s.x - float(v["x"]), s.y - float(v["y"]), float(LazyFx.g("BuildVillageStory").CLEAR.get(k, 40.0))])
	if String(v.get("id", "")) == "taki":
		out.append([0.0, 0.0, Game.TAKI_LAKE + 22.0])   # dev ağacın gölü + kıyısı (dolgu evleri suya düşüyordu)
		out.append([-96.0, -262.0, 30.0])               # lider evi
	return out


## Kapılardan merkeze uzanan ana caddeler: fenerler, ağaçlar, tezgâhlar, bayraklar (köyün havasına göre)
static func _streets(b: Builder, v: Dictionary, style: String, rng: RandomNumberGenerator) -> void:
	var r = float(v["r"])
	var gates: Array = v.get("gates", [])
	if gates.is_empty():
		gates = [180.0, 0.0, 90.0, 270.0]
	var flag = {"suna": Color(0.55, 0.3, 0.2), "kiri": Color(0.25, 0.4, 0.6), "kumo": Color(0.85, 0.85, 0.82), "iwa": Color(0.6, 0.25, 0.18), "ame": Color(0.35, 0.36, 0.42), "taki": Color(0.2, 0.5, 0.5), "oto": Color(0.4, 0.28, 0.52), "yu": Color(0.16, 0.2, 0.36), "shimo": Color(0.3, 0.42, 0.56), "nami": Color(0.62, 0.28, 0.2)}.get(style, Color(0.6, 0.2, 0.2))
	var count = 0
	for ga in gates:
		var a = float(ga)
		var d = 140.0
		while d < r * 0.9:
			for sx in [-1.0, 1.0]:
				var o = Builder.rot(9.0 * sx, d, a)
				var g = b._ground_off(o.x, o.y, 1.0).x
				match int(d / 40.0) % 3:
					0:
						LazyFx.g("BuildFeatures")._build(b, {"t": "lantern", "x": o.x, "y": o.y, "g": g, "yaw": a}, rng)
					1:
						if style == "suna" or style == "ame":
							b.cyl(Vector3(o.x, g + 2.5, o.y), 0.25, 5.0, Color(0.35, 0.3, 0.25), false, 6)
							b.box(Vector3(o.x, g + 3.8, o.y), Vector3(0.05, 2.4, 1.4), flag, a + 90.0, false)
						elif style == "shimo":   # soğuk ülke: kırağı tutmuş köknar
							b.pack_mesh(AnimeTree.mesh("fir", "frost", rng.randi() % 4), Vector3(o.x, g, o.y), rng.randf() * 360.0, rng.randf_range(0.8, 1.1), 1.0)
						else:
							b.tree(o.x, o.y, rng.randf_range(0.8, 1.2), rng, g)
					2:
						b.box(Vector3(o.x, g + 0.5, o.y), Vector3(1.6, 1.0, 1.0), Color(0.5, 0.38, 0.25), a + rng.randf() * 30.0, false)
			count += 1
			if count % 20 == 0:
				await _yield()
				if not is_instance_valid(b.root):
					return
			d += 40.0


## Katmanlı kaya sütunlarından krater/uçurum duvarı (kapı açılarında boşluk)
static func _crag_ring(b: Builder, r: float, hmin: float, hmax: float, thick: float, col: Color, gates: Array, rng: RandomNumberGenerator, step := 4.0, gap := 8.0) -> void:
	var a = 0.0
	var i = 0
	while a < 360.0:
		var open = false
		for ga in gates:
			if absf(fmod(a - float(ga) + 540.0, 360.0) - 180.0) <= gap:
				open = true
		if not open:
			var rad = deg_to_rad(a)
			var rr = r + rng.randf_range(-thick * 0.15, thick * 0.15)
			var hh = rng.randf_range(hmin, hmax)
			var c = col.darkened(rng.randf_range(0.0, 0.14))
			var cx = rr * sin(rad)
			var cn = rr * cos(rad)
			var gl = minf(b._ground_off(cx, cn, thick * 0.5).x, 0.0) - 12.0  # dış yamaç alçaksa kaya oraya kadar insin
			b.crag(Vector3(cx, gl, cn), thick * rng.randf_range(0.95, 1.3), hh - 8.0 - gl, c, 100 + i, true, rng.randf() * 360.0)
			# önde alçak kayalar (taban kırığı)
			if i % 2 == 0:
				var r2 = rr - thick * 0.55
				b.crag(Vector3(r2 * sin(rad), -20, r2 * cos(rad)), thick * 0.55, hh * rng.randf_range(0.25, 0.45) + 16, c.lightened(0.05), i + 7, true, rng.randf() * 360.0)   # taban kırığı da katı (içinden geçiliyordu)
			i += 1
			if i % 12 == 0:
				await _yield()
				if not is_instance_valid(b.root):
					return
		a += step


# ------------------------------------------------------------------ Kirigakure: göl kıyısında sisli kule şehri, kanallar, iskeleler
static func kiri(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-04 gece: köy baştan elle 3B (kiri_b/village.gd: şehir planı, ekonomik bölgeler, binalar, arena); OLDB=1 eski köy
	if OS.get_environment("OLDB") == "" and ResourceLoader.exists("res://scripts/world/kiri_b/village.gd"):
		await load("res://scripts/world/kiri_b/village.gd").build(parent, v)
		return
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Kiri")
	b.view_dist = 6000.0
	var rng = _rng(3)
	var r = float(v["r"])
	await _crag_ring(b, r * 0.97, 70, 130, 90, Color(0.5, 0.56, 0.58), v.get("gates", []), rng, 4.0, 5.0)
	# kuzeyde göl + iskeleler
	LazyFx.g("VillageStyles").water(b, Vector3(0, -0.4, r * 0.55), Vector2(r * 1.5, r * 0.7))
	for k in 9:
		var x = -r * 0.55 + k * r * 0.14
		b.box(Vector3(x, 0.4, r * 0.24), Vector3(5, 0.5, 70), Color(0.42, 0.33, 0.24), 0)
		for j in 6:
			for sx in [-1.0, 1.0]:
				b.cyl(Vector3(x + 2.3 * sx, -1.0, r * 0.24 - 30 + j * 12), 0.6, 3.0, Color(0.3, 0.24, 0.18), false, 6)
		if k % 3 == 1:
			b.box(Vector3(x + 5, 0.0, r * 0.24 + 25), Vector3(3.2, 1.0, 9), Color(0.5, 0.36, 0.24), 0, false)  # tekne
	# Mizukage binası (anime/manga ref): geniş alçak silindir gövde, üstte pencereli kızıl-kahve taç bandı, düz bahçe çatı
	# (çalı/ağaç), önde taş kaide duvarına açılmış büyük kemerli kapı
	var kc = Color(0.74, 0.66, 0.64)
	var crown = Color(0.5, 0.27, 0.27)
	b.cyl(Vector3(0, 19, 0), 90, 38, kc, true, 36)
	for f in 3:
		b.cyl(Vector3(0, 8 + f * 10, 0), 90.6, 0.5, kc.darkened(0.16), false, 36)
	b.cyl(Vector3(0, 44, 0), 94, 12, crown, true, 36)
	b.cyl(Vector3(0, 38.2, 0), 96, 0.8, crown.darkened(0.25), false, 36)
	b.cyl(Vector3(0, 50.3, 0), 96, 0.8, crown.darkened(0.25), false, 36)
	for k in 36:   # taç bandında pencere sırası
		var wa = 360.0 * k / 36.0
		var wo = Builder.rot(0, 47.1, wa)
		b.box(Vector3(wo.x, 44, wo.y), Vector3(3.6, 3.2, 0.3), Color(0.16, 0.12, 0.13), wa, false)
	for k in 4:   # gövdede dikey pencere sütunları
		for f in 3:
			var wa = -60.0 + k * 40.0 + 180.0
			var wo = Builder.rot(0, 45.2, wa)
			b.box(Vector3(wo.x, 12 + f * 9, wo.y), Vector3(2.4, 3.6, 0.3), Color(0.2, 0.18, 0.2), wa, false)
	if FacadeKit.on():   # arka yarı (göl tarafı) da pencereli + arka servis kapısı (2026-11-25: arkası düz duvardı)
		for k in 5:
			for f in 3:
				var wa2 = -80.0 + k * 40.0
				var wo2 = Builder.rot(0, 45.2, wa2)
				b.box(Vector3(wo2.x, 12 + f * 9, wo2.y), Vector3(2.4, 3.6, 0.3), Color(0.2, 0.18, 0.2), wa2, false)
				var ws2 = Builder.rot(0, 45.35, wa2)
				b.box(Vector3(ws2.x, 12 + f * 9 - 2.0, ws2.y), Vector3(3.0, 0.3, 0.5), kc.darkened(0.2), wa2, false)
		var dq = Builder.rot(0, 45.0, 20.0)
		FacadeKit.back_door(b, dq.x, dq.y, 20.0, 0.0, 0.0,
			{"door_w": 2.6, "door_h": 3.4, "frame": crown.darkened(0.2), "door_col": Color(0.3, 0.24, 0.22), "awning": crown})
	b.cyl(Vector3(0, 50.6, 0), 90, 0.6, Color(0.36, 0.42, 0.3), false, 36)   # bahçe toprağı
	for k in 16:   # çatı bahçesi
		var ga = rng.randf() * 360.0
		var go = Builder.rot(0, rng.randf_range(0, 38), ga)
		b.sphere(Vector3(go.x, 53 + rng.randf_range(0, 2), go.y), Vector3(rng.randf_range(10, 18), rng.randf_range(6, 10), rng.randf_range(10, 18)), Color(0.28, 0.46, 0.27).lightened(rng.randf() * 0.12), 8)
	b.disc(Vector3(0, 30, -45.3), 14, 0.6, Color(0.92, 0.94, 0.96), 0, 24)
	b.kanji(Vector3(0, 30, -45.8), "水", 11.0, Color(0.15, 0.32, 0.55), 0)
	# kaide duvarı + büyük kemerli kapı
	var wallc = kc.darkened(0.08)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 16.0, 7.0, -47.0), Vector3(14.0, 14.0, 6.0), wallc, 0)
	b.box(Vector3(0, 15.5, -47.0), Vector3(46.0, 3.0, 6.4), wallc.darkened(0.1), 0, false)
	b.disc(Vector3(0, 8.2, -47.2), 18.0, 6.0, wallc, 0, 24)              # kemer taşı (yarım disk görünür)
	b.box(Vector3(0, 4.1, -48.4), Vector3(18.0, 8.2, 4.0), Color(0.12, 0.1, 0.11), 0, false)   # kemer boşluğu (karanlık)
	b.disc(Vector3(0, 8.2, -48.5), 16.6, 4.2, Color(0.12, 0.1, 0.11), 0, 24)
	b.box(Vector3(0, -1.0, -47.2), Vector3(18.4, 2.0, 6.6), Color(0.62, 0.6, 0.58), 0, false)   # kemer altı yolu (yarım diskin alt yarısını gizler)
	b.kanji(Vector3(0, 19.2, -50.3), "水影", 1.6, Color(0.95, 0.97, 1.0), 0)
	LazyFx.g("KageHall").door(b, 0, -50.0, 0.6, "kiri", "[F] Gir: Mizukage Ofisi (Mizukage ile görüş, görevler)", 6.0)
	LazyFx.g("KageHall").plaza(b, {"vid": "kiri", "front": -52.0, "hw": 36.0, "depth": 34.0, "climate": "mist", "stone": Color(0.68, 0.72, 0.74),
		"trim": Color(0.46, 0.5, 0.54), "acc": Color(0.18, 0.38, 0.72), "gate": Color(0.3, 0.36, 0.42), "kanji": "水", "terrace_h": 0.6, "terrace_w": 20.0, "terrace_d": 3.0})
	# köyü saran sisli sivri dağ sırası (ref: arka planda sıra sıra sivri zirveler)
	var peaks_mist = []
	for k in 46:
		var pa = 360.0 * k / 46.0 + rng.randf_range(-3, 3)
		var prr = r * rng.randf_range(1.25, 1.7)
		var po = Builder.rot(0, prr, pa)
		var ph = rng.randf_range(220, 480)
		var pd = ph * rng.randf_range(0.42, 0.6)
		b.crag(Vector3(po.x, -10, po.y), pd, ph, Color(0.6, 0.64, 0.66).darkened(rng.randf() * 0.12), 200 + k, true, rng.randf() * 360.0)   # tırmanılır: çarpışma kayanın kendi yüzeyi
		for j in 3:
			var mo = Builder.rot(rng.randf_range(-pd, pd) * 0.5, prr - pd * 0.4, pa)
			peaks_mist.append(Vector3(mo.x, ph * rng.randf_range(0.2, 0.45), mo.y))
	LazyFx.g("VillageStyles").mist_points(b, peaks_mist, 90.0, rng, 0.55)
	await _yield()
	# yüksek boru kuleleri
	for k in 16:
		var a = rng.randf() * TAU
		var rr = rng.randf_range(90, r * 0.7)
		var px = rr * sin(a)
		var pn = rr * cos(a)
		if pn > r * 0.2:
			continue
		LazyFx.g("VillageStyles").kiri_house(b, px, pn, rng.randf_range(14, 22), 14, rng.randi_range(5, 10), rng.randf() * 360.0, rng)
	# kanallar (radyal) + küçük köprüler
	for k in 6:
		var a = k * 60.0 + 30.0
		var o = Builder.rot(0, r * 0.4, a)
		LazyFx.g("VillageStyles").water(b, Vector3(o.x, 0.15, o.y), Vector2(7, r * 0.6), a)
		var bo = Builder.rot(0, r * 0.3, a)
		b.box(Vector3(bo.x, 0.8, bo.y), Vector3(10, 0.5, 4), LazyFx.g("VillageStyles").WOOD, a + 90.0)
	LazyFx.g("VillageStyles").mist(b, 90, 0, r * 0.95, 3, 28, 40, rng, 0.3)
	await _fill(b, r * 0.85, 60, 26, "kiri", rng, [[0, r * 0.55, r * 0.4], [0, -70, 40]] + _site_clear(v), 1600)
	await _streets(b, v, "kiri", rng)
	_kage_garden(b, "kiri", Builder.rot(0, 45.0, 20.0), 20.0, false)
	b.finish()


# ------------------------------------------------------------------ Kumogakure: bulutlar arasında katmanlı kaya sütunları, tepelerinde şehir
static func kumo(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-04 gece: köy baştan elle 3B (kumo_b/village.gd: şehir planı, ekonomik bölgeler, binalar, arena); OLDB=1 eski köy
	if OS.get_environment("OLDB") == "" and ResourceLoader.exists("res://scripts/world/kumo_b/village.gd"):
		await load("res://scripts/world/kumo_b/village.gd").build(parent, v)
		return
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Kumo")
	b.view_dist = 6000.0
	var rng = _rng(4)
	var rock = Color(0.6, 0.57, 0.52)   # ref: ılık gri-kahve kaya
	var mist_pts = []
	var r = float(v["r"])
	var pillars = []
	var site_cl: Array = _site_clear(v)
	for k in 40:
		var a = TAU * (k + rng.randf_range(-0.3, 0.3)) / 40.0 * 3.0
		var rr = lerpf(130, r * 0.9, sqrt(rng.randf()))
		var px = rr * sin(a)
		var pn = rr * cos(a)
		var d = rng.randf_range(55, 100)
		var h = rng.randf_range(110, 290)
		var c = rock.darkened(rng.randf_range(0.0, 0.14))
		# önemli yapıların (hastane, akademi, stadyum, ANBU, antrenman) alanına sütun dikme: hastane kayanın içinde kalıyordu
		var on_site = false
		for sc in site_cl:
			if Vector2(px - float(sc[0]), pn - float(sc[1])).length() < float(sc[2]) + d * 0.55 + 5.0:
				on_site = true
				break
		if on_site:
			continue
		# ref (anime Kumo panoraması): köyü saran kayaların çoğu ucu incelen sivri iğne; bir kısmı üstü evli mesa
		var spire = k % 5 == 1 or k % 5 == 3
		if spire:
			var H = h * 1.35
			b.crag(Vector3(px, -6, pn), d, H + 6, c, 200 + k, true, rng.randf() * 360.0)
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
			pillars.append([px, pn, d * 0.75, H * 0.5])
			if k % 4 == 3:
				await _yield()
				if not is_instance_valid(b.root):
					return
			continue
		b.crag(Vector3(px, -6, pn), d, h + 6, c, 100 + k, true, rng.randf() * 360.0)
		for j in 5:   # mesa belini saran bulut kuşağı
			var mo = Builder.rot(0, d * 0.48 + 6.0, j * 72.0 + rng.randf() * 30.0)
			mist_pts.append(Vector3(px + mo.x, h * rng.randf_range(0.35, 0.55), pn + mo.y))
		# yan kayalık çıkıntılar
		for j in 2:
			var oa = rng.randf() * 360.0
			var oo = Builder.rot(0, d * 0.35, oa)
			b.crag(Vector3(px + oo.x, -6, pn + oo.y), d * 0.45, h * rng.randf_range(0.3, 0.6), c.lightened(0.04), k + 20 + j, true, oa)
		var top_r = d * 0.34   # mesa tepe yarıçapı
		# tepe: taş platform + 2-4 beyaz kubbeli kule kümesi
		b.cyl(Vector3(px, h - 0.4, pn), top_r * 2.1, 1.6, Color(0.8, 0.8, 0.77), true, 18)
		var nh = rng.randi_range(2, 4)
		for j in nh:
			var ja = 360.0 * j / nh + rng.randf_range(-20, 20)
			var jo = Builder.rot(0, top_r * 0.5 if nh > 1 else 0.0, ja)
			var hd = top_r * rng.randf_range(0.55, 0.8)
			var yo = b.yoff
			b.yoff = h + 0.4
			LazyFx.g("VillageStyles").kumo_house(b, px + jo.x, pn + jo.y, hd, hd, rng.randi_range(2, 5), ja, rng)
			b.yoff = yo
		# yamaca tutunan ev (konsol platform + payandalar)
		if k % 2 == 0:
			var sa = rng.randf() * 360.0
			var sy = h * rng.randf_range(0.45, 0.75)
			var sr = d * (0.5 - 0.14 * pow(sy / h, 1.3)) + 6.0
			var so = Builder.rot(0, sr, sa)
			b.cyl(Vector3(px + so.x, sy, pn + so.y), 14, 1.2, Color(0.75, 0.75, 0.72), true, 12)
			for sx in [-1.0, 1.0]:
				var po = Builder.rot(4.0 * sx, sr - 4.0, sa)
				b.box(Vector3(px + po.x, sy - 4, pn + po.y), Vector3(0.6, 8, 0.6), LazyFx.g("VillageStyles").WOOD, sa, false, Vector3(30, 0, 0))
			var yo2 = b.yoff
			b.yoff = sy + 0.6
			LazyFx.g("VillageStyles").kumo_house(b, px + so.x, pn + so.y, 9, 9, 2, sa, rng)
			b.yoff = yo2
		pillars.append([px, pn, d, h])
		if k % 4 == 3:
			await _yield()
			if not is_instance_valid(b.root):
				return
	# yakın sütunlar arası asma köprüler
	for i in pillars.size():
		var p0: Array = pillars[i]
		for j in range(i + 1, pillars.size()):
			var p1: Array = pillars[j]
			var L = Vector2(p1[0] - p0[0], p1[1] - p0[1]).length()
			if L < 170 and L > 60:
				var y = minf(p0[3], p1[3]) * 0.92
				var dir = Vector3(p1[0] - p0[0], 0, p1[1] - p0[1]).normalized()
				var a0 = Vector3(p0[0], y, p0[1]) + dir * (p0[2] * 0.3)
				var a1 = Vector3(p1[0], y, p1[1]) - dir * (p1[2] * 0.3)
				LazyFx.g("VillageStyles").rope_bridge(b, a0, a1, 3.0, 4.0)
				break
	await _yield()
	# Raikage kulesi: en yüksek sütun, çevresinde sarmal merdiven, tepede beyaz kule + "雷"
	b.crag(Vector3(0, -6, 0), 120, 266, rock.darkened(0.06), 115, true, 0)
	for s in 140:
		var t = float(s) / 140.0
		var y = t * 250.0
		var rr = 60.0 * (1.0 - 0.28 * pow(t, 1.3)) + 4.0
		var a = t * 360.0 * 4.0
		var o = Builder.rot(0, rr, a)
		b.box(Vector3(o.x, y, o.y), Vector3(6, 0.6, 3.2), Color(0.72, 0.7, 0.66), a + 90.0)
	b.cyl(Vector3(0, 260.5, 0), 70, 2, Color(0.85, 0.85, 0.82), true, 24)
	# Raikage binası (anime ref): zirveye oturan dev mavi "ampul" gövde, sarı balkon bantları, cam pencere kuşağı,
	# önde sarı çerçeveli 雷 arması; üstünde yeşillikli kaya tepesi ve ince kule ucu
	var bc = 312.0
	var bR = 44.0
	var bH = 52.0
	var blue_b = Color(0.27, 0.46, 0.64)
	var yel = Color(0.93, 0.76, 0.18)
	b.sphere(Vector3(0, bc, 0), Vector3(bR * 2.0, bH * 2.0, bR * 2.0), blue_b, 28, true)
	for f in [-0.55, -0.12, 0.3, 0.62]:   # yatay sarı bantlar (balkon kenarı)
		var ry = bR * sqrt(maxf(0.0, 1.0 - f * f))
		b.cyl(Vector3(0, bc + f * bH, 0), ry * 2.0 + 2.2, 1.6 if f != -0.12 else 2.6, yel, false, 28)
	for k in 28:   # cam kuşağı: iki bant arası pencereler + dikmeler
		var a = 360.0 * k / 28.0
		for row in 3:
			var fy = 0.0 + row * 0.1
			var ry = bR * sqrt(1.0 - fy * fy)
			var o = Builder.rot(0, ry + 0.3, a)
			b.box(Vector3(o.x, bc + fy * bH + 3.0, o.y), Vector3(ry * TAU / 28.0 * 0.8, 4.6, 0.4), Color(0.55, 0.78, 0.86), a, false)
		var mo = Builder.rot(0, bR + 0.6, a + 180.0 / 28.0)
		b.box(Vector3(mo.x, bc + 9.0, mo.y), Vector3(0.6, 18.0, 0.6), yel.darkened(0.15), a, false)
	# arma: sarı çerçeve + beyaz disk + mavi 雷 (gövdenin önü, güneye bakar)
	var ez = -bR * sqrt(1.0 - 0.12 * 0.12) - 1.2
	b.disc(Vector3(0, bc - 0.12 * bH, ez + 0.4), 19, 1.0, yel, 0, 24)
	b.disc(Vector3(0, bc - 0.12 * bH, ez), 15, 0.6, Color(0.96, 0.96, 0.94), 0, 24)
	b.kanji(Vector3(0, bc - 0.12 * bH, ez - 0.45), "雷", 10.0, Color(0.12, 0.14, 0.2), 0)
	# tepe: kaya başlık + yeşillik + ince kule ucu (çatılı)
	b.crag(Vector3(0, bc + bH * 0.82, 0), 52, 40, rock.darkened(0.04), 205, true, 20)
	for k in 7:
		var go = Builder.rot(0, rng.randf_range(10, 22), k * 51.0)
		b.sphere(Vector3(go.x, bc + bH * 0.82 + rng.randf_range(4, 14), go.y), Vector3(12, 7, 12), Color(0.3, 0.52, 0.26).darkened(rng.randf() * 0.15), 8)
	var sy = bc + bH * 0.82 + 34.0
	b.cyl(Vector3(0, sy + 9, 0), 2.2, 18, Color(0.92, 0.92, 0.9), false, 10)
	b.cone(Vector3(0, sy + 18.5, 0), 7.0, 3.0, Color(0.62, 0.32, 0.22), 12)
	b.cyl(Vector3(0, sy + 24, 0), 0.5, 9, Color(0.85, 0.75, 0.3), false, 6)
	# ampulün dibinde platforma açılan kapı (yukarı tırmanan da Raikage ofisine girebilsin)
	b.box(Vector3(0, 265.0, -17.6), Vector3(5.0, 6.0, 1.2), Color(0.12, 0.16, 0.22), 0, false)
	b.box(Vector3(0, 268.4, -17.9), Vector3(6.2, 0.8, 1.4), yel, 0, false)
	LazyFx.g("KageHall").door(b, 0, -22.0, 261.5, "kumo", "[F] Gir: Raikage Ofisi (Raikage ile görüş, görevler)", 6.0)
	# kaya dibinde oyma giriş: beyaz revak, mavi saçak, sarı perde
	b.box(Vector3(0, 6.0, -58.0), Vector3(16.0, 12.0, 8.0), Color(0.9, 0.9, 0.88))
	b.box(Vector3(0, 12.4, -58.5), Vector3(18.0, 0.8, 9.0), Color(0.22, 0.45, 0.72), 0, false)
	b.box(Vector3(0, 4.0, -62.1), Vector3(7.0, 8.0, 0.3), Color(0.15, 0.15, 0.18), 0, false)
	b.box(Vector3(0, 7.2, -62.3), Vector3(7.4, 1.4, 0.1), Color(0.92, 0.74, 0.14), 0, false)
	b.kanji(Vector3(0, 9.9, -62.4), "雷影", 1.7, Color(0.2, 0.4, 0.66), 0)
	LazyFx.g("KageHall").door(b, 0, -64.0, 0.0, "kumo", "[F] Gir: Raikage Ofisi (Raikage ile görüş, görevler)", 6.0)
	LazyFx.g("KageHall").plaza(b, {"vid": "kumo", "front": -62.4, "hw": 34.0, "depth": 30.0, "climate": "cloud", "stone": Color(0.82, 0.82, 0.8),
		"trim": Color(0.55, 0.56, 0.6), "acc": Color(0.2, 0.42, 0.7), "gate": Color(0.92, 0.92, 0.9), "kanji": "雷", "terrace_h": 0.0})
	# bulutlar sütunlar arasında
	LazyFx.g("VillageStyles").mist(b, 70, 40, r * 0.9, 60, 200, 70, rng, 0.42)
	LazyFx.g("VillageStyles").mist_points(b, mist_pts, 46.0, rng, 0.6)
	if not _fx_done.has("kumo_falls"):
		_fx_done["kumo_falls"] = true
		for k in 2:
			var p: Array = pillars[k * 7]
			Waterfalls.add(b.w(Vector3(p[0], 0, p[1] - p[2] * 0.45)), p[3] * 0.7, 14.0, 0.0)
	await _fill(b, r * 0.85, 80, 34, "kumo", rng, [[0, -80, 34]] + _site_clear(v), 1100)
	await _streets(b, v, "kumo", rng)
	_kage_garden(b, "kumo", Vector2(0, 66.0), 0.0, false, -1.5)   # sarmal merdivenin dibi (kuzey) bahçe kapısı
	b.finish()


# ------------------------------------------------------------------ Iwagakure: kayaya oyulmuş kule şehir, asma köprüler
static func iwa(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-04 gece: köy baştan elle 3B (iwa_b/village.gd: şehir planı, ekonomik bölgeler, binalar, arena); OLDB=1 eski köy
	if OS.get_environment("OLDB") == "" and ResourceLoader.exists("res://scripts/world/iwa_b/village.gd"):
		await load("res://scripts/world/iwa_b/village.gd").build(parent, v)
		return
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Iwa")
	b.view_dist = 6000.0
	var rng = _rng(5)
	var r = float(v["r"])
	var stone = Color(0.56, 0.56, 0.57)   # ref (anime Iwa): soğuk gri taş
	var red = Color(0.58, 0.24, 0.17)
	var towers = []
	for k in 30:
		var a = TAU * (k + rng.randf_range(-0.3, 0.3)) / 30.0 * 2.0
		var rr = lerpf(150, r * 0.88, sqrt(rng.randf()))
		var px = rr * sin(a)
		var pn = rr * cos(a)
		var h = rng.randf_range(90, 230)
		var d = rng.randf_range(60, 110)
		var c = stone.darkened(rng.randf_range(0.0, 0.14))
		b.crag(Vector3(px, -4, pn), d, h + 4, c, 100 + k, true, rng.randf() * 360.0)
		# oyma pencereler ve balkonlar (yamaçta)
		for f in int(h / 14):
			var y = 8 + f * 14
			var rad_here = d * (0.5 - 0.14 * pow(y / h, 1.3)) * 0.92
			for j in 3:
				var wa = rng.randf() * 360.0
				var o = Builder.rot(0, rad_here, wa)
				b.box(Vector3(px + o.x, y, pn + o.y), Vector3(2.4, 3.2, 1.0), LazyFx.g("VillageStyles").DARK, wa, false)
				if j == 0:
					var bo = Builder.rot(0, rad_here + 1.5, wa)
					b.box(Vector3(px + bo.x, y - 1.8, pn + bo.y), Vector3(5, 0.5, 3), c.darkened(0.2), wa)
					b.box(Vector3(px + bo.x, y + 2.3, pn + bo.y), Vector3(5.6, 0.4, 3.4), red, wa, false)
		# tepede taş ev kümesi + kırmızı çatılar
		var tr = d * 0.34
		b.cyl(Vector3(px, h - 0.4, pn), tr * 2.0, 1.6, c.darkened(0.12), true, 12)
		for j in rng.randi_range(1, 3):
			var ja = rng.randf() * 360.0
			var jo = Builder.rot(0, tr * 0.45 * j / 2.0, ja)
			var yo = b.yoff
			b.yoff = h + 0.4
			LazyFx.g("VillageStyles").iwa_house(b, px + jo.x, pn + jo.y, tr * 0.7, tr * 0.6, rng.randi_range(1, 3), ja, rng)
			b.yoff = yo
		towers.append([px, pn, h, d])
		if k % 5 == 4:
			await _yield()
			if not is_instance_valid(b.root):
				return
	for i in towers.size():
		var t0: Array = towers[i]
		for j in range(i + 1, towers.size()):
			var t1: Array = towers[j]
			var L = Vector2(t1[0] - t0[0], t1[1] - t0[1]).length()
			if L < 160 and L > 50:
				var y = minf(t0[2], t1[2]) * 0.6
				var dir = Vector3(t1[0] - t0[0], 0, t1[1] - t0[1]).normalized()
				LazyFx.g("VillageStyles").rope_bridge(b, Vector3(t0[0], y, t0[1]) + dir * t0[3] * 0.32, Vector3(t1[0], y, t1[1]) - dir * t1[3] * 0.32, 3.0, 3.5)
				break
	await _yield()
	# Tsuchikage kulesi (ref): alçak kaya tepesi üstünde kat kat taş davul gövde, pencere kuşakları, basamaklı halka koni çatı,
	# tepede küçük fener başlık; önde "土" arması
	b.crag(Vector3(0, -4, 0), 130, 60, stone.darkened(0.08), 77, true, 0)
	var tw = stone.lightened(0.04)
	var ty = 50.0
	var tiers = [[60.0, 34.0], [50.0, 30.0], [40.0, 24.0]]
	for ti in tiers.size():
		var td: float = tiers[ti][0]
		var th: float = tiers[ti][1]
		b.cyl(Vector3(0, ty + th * 0.5, 0), td, th, tw.darkened(0.05 * ti), true, 24)
		b.cyl(Vector3(0, ty + th, 0), td + 3.0, 1.4, tw.darkened(0.22), true, 24)   # kademe saçağı
		var rows = int(th / 8.0)
		for f in rows:
			var cnt = int(td * 0.42)
			for k in cnt:
				var wa = 360.0 * k / cnt + f * 9.0
				var o = Builder.rot(0, td * 0.5 + 0.1, wa)
				b.box(Vector3(o.x, ty + 5.0 + f * 8.0, o.y), Vector3(2.0, 3.0, 0.3), LazyFx.g("VillageStyles").DARK, wa, false)
		ty += th + 1.4
	var cy = ty
	for k in 7:   # basamaklı halka koni çatı
		var rd = 44.0 * (1.0 - float(k) / 7.0 * 0.85)
		b.cyl(Vector3(0, cy + 1.3, 0), rd, 2.6, tw.lightened(0.03 * (k % 2)), true, 24)
		cy += 2.6
	b.cyl(Vector3(0, cy + 3.0, 0), 5.0, 6.0, tw, true, 12)
	b.cone(Vector3(0, cy + 6.0, 0), 8.0, 4.0, red, 12)
	b.cyl(Vector3(0, cy + 13.0, 0), 0.5, 10.0, Color(0.3, 0.3, 0.32), false, 6)
	b.disc(Vector3(0, 50 + 17, -30.6), 14, 0.6, Color(0.88, 0.86, 0.8), 0, 20)
	b.kanji(Vector3(0, 50 + 17, -31.1), "土", 10.0, Color(0.42, 0.18, 0.12), 0)
	# çevreyi saran dev sivri gri dağ duvarı + şelaleler + sis kuşakları (ref: köy kayalık dağ halkasının içinde)
	var wall_mist = []
	for k in 50:
		var pa = 360.0 * k / 50.0 + rng.randf_range(-2.5, 2.5)
		var prr = r * rng.randf_range(1.12, 1.45)
		var po = Builder.rot(0, prr, pa)
		var ph = rng.randf_range(240, 460)
		var pd = ph * rng.randf_range(0.45, 0.65)
		var near_gate = false
		for ga in v.get("gates", []):
			if absf(wrapf(pa - float(ga), -180.0, 180.0)) < 9.0:
				near_gate = true
		if near_gate:
			continue
		b.crag(Vector3(po.x, -10, po.y), pd, ph, stone.darkened(rng.randf_range(0.0, 0.16)), (200 + k) if k % 3 != 0 else (100 + k), true, rng.randf() * 360.0)   # tırmanılır
		for j in 2:
			var mo = Builder.rot(rng.randf_range(-pd, pd) * 0.4, prr - pd * 0.45, pa)
			wall_mist.append(Vector3(mo.x, ph * rng.randf_range(0.25, 0.5), mo.y))
		if k % 12 == 5 and not _fx_done.has("iwa_fall_%d" % k):
			_fx_done["iwa_fall_%d" % k] = true
			var fo = Builder.rot(0, prr - pd * 0.42, pa)
			Waterfalls.add(b.w(Vector3(fo.x, 0, fo.y)), ph * 0.55, 10.0, pa + 180.0)
	LazyFx.g("VillageStyles").mist_points(b, wall_mist, 80.0, rng, 0.5)
	b.box(Vector3(0, 54.5, -30.4), Vector3(8, 9, 1.0), LazyFx.g("VillageStyles").DARK, 0, false)   # kule kapısı
	b.box(Vector3(0, 49.5, -36.0), Vector3(16.0, 1.0, 10.0), stone.darkened(0.12))   # kule kapısı önünde taş sahanlık (yamaçtan kayılmasın)
	LazyFx.g("KageHall").door(b, 0, -34.0, 50.0, "iwa", "[F] Gir: Tsuchikage Ofisi (Tsuchikage ile görüş, görevler)", 6.0)
	# taş kapı: kalın sütunlar, kırmızı katlı saçak, kanji
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 9.0, 6.0, -68.0), Vector3(3.6, 12.0, 3.6), stone.darkened(0.12))
		b.box(Vector3(sx * 9.0, 12.4, -68.0), Vector3(4.4, 0.8, 4.4), stone.darkened(0.25), 0, false)
	b.box(Vector3(0, 13.4, -68.0), Vector3(24.0, 2.0, 5.0), stone.darkened(0.18), 0, false)
	b.roof(Vector3(0, 14.4, -68.0), Vector3(27.0, 3.0, 7.0), red)
	b.box(Vector3(0, 10.4, -70.6), Vector3(5.0, 2.2, 0.3), Color(0.9, 0.84, 0.72), 0, false)
	b.kanji(Vector3(0, 10.4, -70.8), "土影", 1.7, Color(0.42, 0.18, 0.12), 0)
	# kapı kanatları (2026-12-03 kullanıcı kapinerdepic: kemerin içi çıplak kaya, kapı görünmüyordu): koyu kasa + iki ağır ahşap kanat
	# + demir bantlar + halka tokmaklar + eşik
	var dkw := Color(0.24, 0.15, 0.1)
	b.box(Vector3(0, 6.2, -66.6), Vector3(14.6, 12.4, 0.8), stone.darkened(0.3), 0, true)            # kasa / arka dolgu
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 2.05, 4.0, -67.1), Vector3(4.0, 8.0, 0.3), dkw.lightened(0.06 * (sx + 1.0)), 0, false)   # kanat
		for q in 4:
			b.box(Vector3(sx * 2.05, 1.0 + q * 2.0, -67.28), Vector3(3.8, 0.18, 0.06), Color(0.18, 0.17, 0.16), 0, false)
		b.box(Vector3(sx * 0.55, 4.2, -67.3), Vector3(0.32, 0.32, 0.08), Color(0.55, 0.45, 0.3), 0, false, Vector3(0, 0, 45))   # tokmak
	b.box(Vector3(0, 8.35, -67.1), Vector3(8.6, 0.5, 0.4), dkw.darkened(0.2), 0, false)            # üst kiriş
	b.box(Vector3(0, 0.12, -67.9), Vector3(9.0, 0.24, 1.4), stone.darkened(0.2), 0, true)          # eşik
	LazyFx.g("KageHall").door(b, 0, -68.0, 0.0, "iwa", "[F] Gir: Tsuchikage Ofisi (Tsuchikage ile görüş, görevler)", 6.0)
	LazyFx.g("KageHall").plaza(b, {"vid": "iwa", "front": -71.0, "hw": 36.0, "depth": 32.0, "climate": "rock", "stone": Color(0.62, 0.52, 0.42),
		"trim": Color(0.44, 0.34, 0.26), "acc": Color(0.58, 0.24, 0.17), "gate": Color(0.5, 0.4, 0.32), "kanji": "土", "terrace_h": 0.0})
	await _fill(b, r * 0.85, 110, 30, "iwa", rng, [[0, -96, 34]] + _site_clear(v), 1400)
	await _streets(b, v, "iwa", rng)
	_kage_garden(b, "iwa", Vector2(0, 66.0), 0.0, false)
	b.finish()


# ------------------------------------------------------------------ Amegakure: göl üstünde koyu sanayi kuleleri, borular, yüzlü merkez kule
static func ame(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-05 gece: köy baştan elle 3B (ame_b/village.gd: boru demetli kuleler, Pain kulesi iblis başları, Ame evleri); OLDB=1 eski köy
	if OS.get_environment("OLDB") == "" and ResourceLoader.exists("res://scripts/world/ame_b/village.gd"):
		await load("res://scripts/world/ame_b/village.gd").build(parent, v)
		return
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Ame")
	b.view_dist = 6000.0
	var rng = _rng(6)
	var metal = Color(0.36, 0.38, 0.41)
	var r = float(v["r"])
	LazyFx.g("VillageStyles").water(b, Vector3(0, 0.45, 0), Vector2(r * 1.85, r * 1.85), 0.0, Color(0.12, 0.15, 0.17, 0.9))   # koyu ıslak sokak / göl suyu
	# merkez kule: basamaklı gövde, borular, tepede dikenli antenler, cephede yüz
	b.box(Vector3(0, 110, 0), Vector3(60, 220, 60), metal.darkened(0.12))
	b.box(Vector3(0, 250, 0), Vector3(46, 60, 46), metal.darkened(0.08))
	b.box(Vector3(0, 292, 0), Vector3(30, 24, 30), metal)
	for k in 6:
		b.cone(Vector3(-12 + k * 5, 312, 0), 2.5, 16 + (k % 3) * 6, metal.darkened(0.2), 6)
	for k in 4:
		var a = k * 90.0 + 45.0
		var o = Builder.rot(0, 34, a)
		b.cyl(Vector3(o.x, 120, o.y), 4.5, 240, metal.lightened(0.05), false, 10)
	# yüz (kule cephesi, güneye bakar): kaş, göz çukurları, burun, sivri dişli ağız, borudan piercingler
	var fz = -30.6
	for sx in [-1.0, 1.0]:
		b.box(Vector3(12 * sx, 200, fz), Vector3(14, 3, 2), metal.darkened(0.35), 0, false, Vector3(0, 0, -18 * sx))
		b.box(Vector3(12 * sx, 190, fz), Vector3(10, 6, 1.5), Color(0.05, 0.05, 0.06), 0, false)
		b.box(Vector3(12 * sx, 190, fz - 0.4), Vector3(3, 3, 1), Color(0.9, 0.75, 0.3), 0, false)
		for k in 3:
			b.cyl(Vector3(20 * sx, 175 - k * 5, fz - 1.5), 1.2, 1.2, Color(0.65, 0.67, 0.7), false, 8)
	b.box(Vector3(0, 178, fz - 1.5), Vector3(5, 14, 3), metal.darkened(0.2), 0, false)
	b.box(Vector3(0, 158, fz), Vector3(30, 12, 1.5), Color(0.04, 0.04, 0.05), 0, false)
	for k in 9:
		var tx = -13 + k * 3.25
		b.box(Vector3(tx, 163, fz - 0.6), Vector3(1.6, 3.5, 1.2), Color(0.85, 0.85, 0.8), 0, false, Vector3(0, 0, 180))
		b.box(Vector3(tx + 1.6, 153, fz - 0.6), Vector3(1.6, 3.5, 1.2), Color(0.85, 0.85, 0.8), 0, false)
	# kulenin giriş kapısı (2026-12-02 kullanıcı: "Amegakure'nin meclis kapısı yok" — giriş noktası düz beton duvardı): ön yüzde
	# koyu metal kasa + çift metal kanat + üstte saçaklı Ame arması (dört dikey çizgi), önde basamaklar, iki yanda soğuk lamba
	var dk := metal.darkened(0.35)
	b.box(Vector3(0, 4.6, -30.35), Vector3(9.0, 9.2, 0.7), dk, 0, false)                         # kasa
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 1.85, 4.0, -30.75), Vector3(3.5, 8.0, 0.12), metal.darkened(0.05), 0, false)   # kanat
		for q in 4:
			b.box(Vector3(sx * 1.85, 1.2 + q * 1.9, -30.83), Vector3(3.3, 0.14, 0.06), dk, 0, false)
		b.box(Vector3(sx * 0.35, 4.0, -30.86), Vector3(0.14, 1.2, 0.1), Color(0.65, 0.67, 0.7), 0, false)
		b.box(Vector3(sx * 5.2, 4.0, -30.6), Vector3(0.5, 8.0, 0.5), dk, 0, false)                  # yan dikme
		b.box(Vector3(sx * 5.2, 6.5, -31.0), Vector3(0.6, 0.9, 0.5), Color(0.3, 0.32, 0.36), 0, false)
		b.box(Vector3(sx * 5.2, 6.5, -31.27), Vector3(0.42, 0.65, 0.04), Color(0.85, 0.9, 1.0), 0, false)
	b.box(Vector3(0, 9.6, -32.0), Vector3(11.0, 0.5, 3.6), dk, 0, false, Vector3(8, 0, 0))          # saçak
	for k in 4:   # Ame arması (dört dikey çizgi)
		b.box(Vector3(-1.2 + k * 0.8, 11.6, -30.75), Vector3(0.3, 2.4, 0.15), Color(0.3, 0.36, 0.5), 0, false)
	for st in 3:
		b.box(Vector3(0, 0.15 + st * 0.0, -31.6 - st * 0.9), Vector3(10.0 - st * 0.8, 0.3 - st * 0.08, 0.9), metal.darkened(0.2 + st * 0.05), 0, true)
	# köyün meclisi = Ame Kulesi (liderin makamı kulenin içinde; görevler + oyuncu lider olunca köy yönetimi)
	LazyFx.g("KageHall").door(b, 0.0, -36.0, 0.0, "ame", "[F] Gir: Ame Kulesi (görevler, köy yönetimi)", 7.0)
	var st_ame: Dictionary = LazyFx.g("BuildVillageStory")._sites(v)
	var ame_clear := _site_clear(v)
	await _yield()
	var tw = []
	for k in 26:
		var a = rng.randf() * TAU
		var rr = rng.randf_range(80, r * 0.85)
		var px = rr * sin(a)
		var pn = rr * cos(a)
		var h = rng.randf_range(60, 200)
		var w = rng.randf_range(18, 34)
		var hit_site := false
		for q in ame_clear:   # akademi / hastane / antrenman alanlarına kule dikilmez
			if Vector2(px - float(q[0]), pn - float(q[1])).length() < float(q[2]) + w:
				hit_site = true
		if hit_site:
			continue
		b.box(Vector3(px, h * 0.5, pn), Vector3(w, h, w), metal.darkened(rng.randf_range(0, 0.15)))
		b.box(Vector3(px, h + 4, pn), Vector3(w * 0.6, 8, w * 0.6), metal.darkened(0.2))
		# ref (anime Ame): kule tepelerinde kademeli daralan gövde + sivri iğne tacı
		b.box(Vector3(px, h + 12, pn), Vector3(w * 0.36, 8, w * 0.36), metal.darkened(0.12))
		b.cone(Vector3(px, h + 16, pn), w * 0.3, rng.randf_range(22, 40), metal.darkened(0.25), 8)
		for j in rng.randi_range(2, 4):
			var so = Builder.rot((w * 0.26) * (1 if j % 2 == 0 else -1), (w * 0.26) * (1 if j < 2 else -1), 0)
			b.cone(Vector3(px + so.x, h + 8, pn + so.y), w * 0.1, rng.randf_range(8, 18), metal.darkened(0.3), 6)
		for f in int(h / 8):
			if rng.randf() < 0.5:
				var o = Builder.rot(rng.randf_range(-w * 0.35, w * 0.35), -w * 0.5 - 0.1, 0)
				b.box(Vector3(px + o.x, f * 8 + 5, pn + o.y), Vector3(2, 2.5, 0.2), Color(0.95, 0.8, 0.45) if rng.randf() < 0.35 else Color(0.12, 0.13, 0.16), 0, false)
		for j in 2:
			var po = Builder.rot((w * 0.5 + 1.5) * (1 if j == 0 else -1), 0, 0)
			b.cyl(Vector3(px + po.x, h * 0.45, pn + po.y), 3.0, h * 0.9, metal.lightened(0.04), false, 8)
		tw.append([px, pn, h, w])
		if k % 6 == 5:
			await _yield()
			if not is_instance_valid(b.root):
				return
	# kuleler arası yatay boru köprüleri
	for i in tw.size() - 1:
		var t0: Array = tw[i]
		var t1: Array = tw[i + 1]
		var d = Vector3(t1[0] - t0[0], 0, t1[1] - t0[1])
		if d.length() < 200:
			var y = minf(t0[2], t1[2]) * 0.55
			var mid = Vector3((t0[0] + t1[0]) * 0.5, y, (t0[1] + t1[1]) * 0.5)
			var wpm = b.w(mid)
			b._mb(wpm).add("cyl", wpm, Vector3(2.5, d.length(), 2.5), metal.lightened(0.08), Vector3(90, rad_to_deg(atan2(d.x, d.z)), 0), 8)
	# SOKAK HAYATI (ref ep 129: Jiraiya'nın girdiği Ame — kule diplerinde sıcak ışıklı dükkânlar, çörekçi buharı, neon tabelalar):
	# her kulenin dibinde 2-3 dükkân önü (yanık vitrin, tente, neon tabela + kanji), duvardan inen borular
	var neon := [Color(0.996, 0.302, 0.702), Color(0.302, 0.898, 0.996), Color(0.996, 0.898, 0.302)]
	var signs := ["饅頭", "酒", "居酒屋", "ラーメン", "質屋", "茶", "宿", "薬"]
	for t in tw:
		var tx: float = t[0]
		var tn: float = t[1]
		var tww: float = t[3]
		for q in rng.randi_range(2, 3):
			var ang := deg_to_rad(90.0 * float(rng.randi() % 4))   # kare kulenin bir yüzü
			var sx := sin(ang)
			var sn := cos(ang)
			var along := rng.randf_range(-tww * 0.25, tww * 0.25)
			var cx := tx + sx * (tww * 0.5 + 0.2) + cos(ang) * along
			var cn := tn + sn * (tww * 0.5 + 0.2) - sin(ang) * along
			var yaw := rad_to_deg(atan2(sx, sn))
			var gy := 0.0
			b.box(Vector3(cx, 1.6, cn), Vector3(6.0, 3.2, 0.3), Color(0.24, 0.25, 0.28), yaw, false)              # dükkân cephesi
			var fo := Builder.rot(0, 0.2, yaw)
			b.box(Vector3(cx + fo.x, 1.4, cn + fo.y), Vector3(4.6, 1.8, 0.1), Color(0.996, 0.749, 0.502), yaw, false)   # hep yanan sıcak vitrin (toon işareti)
			for qq in 3:   # vitrin kayıtları
				var mo := Builder.rot(-1.53 + qq * 1.53, 0.26, yaw)
				b.box(Vector3(cx + mo.x, 1.4, cn + mo.y), Vector3(0.08, 1.8, 0.06), Color(0.16, 0.16, 0.18), yaw, false)
			var to := Builder.rot(0, 1.0, yaw)
			b.box(Vector3(cx + to.x, 3.25, cn + to.y), Vector3(6.4, 0.12, 2.0), [Color(0.5, 0.15, 0.14), Color(0.2, 0.24, 0.3), Color(0.32, 0.3, 0.26)][q % 3], yaw, false, Vector3(14, 0, 0))   # tente
			var no := Builder.rot(0, 0.32, yaw)
			var nc: Color = neon[rng.randi() % neon.size()]
			b.box(Vector3(cx + no.x, 4.6, cn + no.y), Vector3(3.2, 1.1, 0.12), Color(0.1, 0.1, 0.12), yaw, false)      # tabela zemini
			b.box(Vector3(cx + no.x, 4.07, cn + no.y), Vector3(3.36, 0.08, 0.16), nc, yaw, false)                         # neon çerçeve (alt kenar)
			b.box(Vector3(cx + no.x, 5.14, cn + no.y), Vector3(3.36, 0.08, 0.16), nc, yaw, false)
			var ko := Builder.rot(0, 0.42, yaw)
			b.kanji(Vector3(cx + ko.x, 4.62, cn + ko.y), String(signs[rng.randi() % signs.size()]), 0.75, nc.lightened(0.3), yaw + 180.0)   # yazı sokağa dönük
			if rng.randf() < 0.6:   # duvara asılı dikey neon tabela (ref ep 129)
				var vo := Builder.rot(3.6, 0.5, yaw)
				var vc: Color = neon[rng.randi() % neon.size()]
				b.box(Vector3(cx + vo.x, 6.2, cn + vo.y), Vector3(1.0, 3.4, 0.14), Color(0.1, 0.1, 0.12), yaw, false)
				b.box(Vector3(cx + vo.x, 6.2, cn + vo.y), Vector3(1.12, 3.52, 0.1), vc, yaw, false)
				var vk := Builder.rot(3.6, 0.6, yaw)
				b.kanji(Vector3(cx + vk.x, 6.2, cn + vk.y), "
".join(PackedStringArray(Array(String(["酒場", "宿屋", "薬局", "質屋", "麺屋"][rng.randi() % 5]).split("")).filter(func(ch): return ch != ""))), 0.7, vc.lightened(0.35), yaw + 180.0)
		await _yield()
		if not is_instance_valid(b.root):
			return
	await _fill(b, r * 0.85, 90, 28, "ame", rng, ame_clear, 1100)
	await _streets(b, v, "ame", rng)
	b.finish()


# ------------------------------------------------------------------ Otogakure: kaya tepesine gizlenmiş yeraltı sığınağı
static func oto(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-02 YENİDEN (kaynak: Narutopedia Otogakure + refs/oto/*.png): "Oto aslında bir köy değil, Ses Ülkesine dağılmış
	# sığınak ve laboratuvarlar ağı". Kayalık sivri tepeler (ref Otogakure.png, Northern Hideout), aralarında asma köprüler,
	# uçuruma yaslanmış ahşap tapınak + yeşil bakır kubbeli yuvarlak kule; karargâh bir ağacın altında (ref Otogakure_Hideout:
	# eğimli kiremit kanatlı taş giriş, yılan işaretleri); yılan başı oyma giriş (ref Eastern Hideout). Sur yok.
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Oto")
	b.view_dist = 5000.0
	var rng = _rng(7)
	var r = float(v["r"])
	var keep := _site_clear(v)
	var rock = Color(0.52, 0.42, 0.34)
	# --- KARARGÂH: ağacın altındaki sığınak girişi (merkez, ön yüz güneye)
	var hy: float = b._ground_off(0, 0, 18.0).x
	var tm: ArrayMesh = AnimeTree.mesh("oto", "death", 0)
	var tmi := MeshInstance3D.new()
	tmi.mesh = tm
	tmi.visibility_range_end = 6000.0
	b.root.add_child(tmi)
	tmi.global_position = b.w(Vector3(0, hy - 0.3, 13.0))
	b.tree_limbs(tm, Vector3(0, hy - 0.3, 13.0), 0.0, 1.0)
	b._collide_cyl(b.w(Vector3(0, hy + 14.0, 17.0)), 7.5, 28.0)
	# giriş (ref Otogakure_Hideout.png): gri taş, öne bakan üçgen alınlıklı orta gövde; iki yanında yere kadar inen uzun eğimli
	# koyu kiremit kanatlar (altlarında alçak taş duvar), alınlıkta iki yılan işareti, ortada karanlık kare kapı, önde basamaklar
	var stn := Color(0.6, 0.6, 0.58)
	var tile := Color(0.2, 0.21, 0.25)
	b.box(Vector3(0, hy + 0.3, -2.0), Vector3(40.0, 0.6, 13.0), stn.darkened(0.15))                   # taban
	b.box(Vector3(0, hy + 5.0, -1.0), Vector3(11.0, 10.0, 10.0), stn)                                # orta gövde
	b.roof(Vector3(0, hy + 10.0, -1.0), Vector3(12.6, 5.0, 11.0), tile, 90.0)                         # alınlık çatısı
	for sx in [-1.0, 1.0]:
		# yere inen eğimli kanat: orta gövdenin saçağından (x 5.5, y 10) yere (x 19, y 0.6)
		var wx: float = sx * 12.3
		var ang := rad_to_deg(atan2(9.4, 13.5))
		b.box(Vector3(wx, hy + 5.4, -1.0), Vector3(16.6, 0.7, 10.6), tile, 0.0, true, Vector3(0, 0, -sx * ang))
		b.box(Vector3(wx, hy + 5.85, -6.3), Vector3(16.6, 0.25, 0.3), tile.lightened(0.08), 0.0, false, Vector3(0, 0, -sx * ang))   # saçak kenarı
		b.box(Vector3(sx * 9.0, hy + 2.4, -1.0), Vector3(7.0, 4.2, 9.0), stn.darkened(0.06))      # kanadın altındaki duvar
		b.box(Vector3(sx * 14.5, hy + 1.2, -1.0), Vector3(5.0, 1.8, 9.0), stn.darkened(0.1))
	b.box(Vector3(0, hy + 3.2, -6.05), Vector3(4.2, 5.6, 0.2), Color(0.06, 0.05, 0.07), 0, false)   # kapı karanlığı
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 2.3, hy + 3.2, -6.15), Vector3(0.4, 6.0, 0.3), stn.darkened(0.25), 0, false)
	b.box(Vector3(0, hy + 6.4, -6.15), Vector3(5.0, 0.5, 0.35), stn.darkened(0.25), 0, false)
	b.box(Vector3(0, hy + 8.2, -6.12), Vector3(5.6, 0.18, 0.08), stn.darkened(0.3), 0, false)        # alınlık çizgileri
	for sx in [-1.0, 1.0]:   # alınlıkta iki yılan işareti (S kıvrımı)
		for q in 7:
			var t := float(q) / 6.0
			b.box(Vector3(sx * 3.4 + sin(t * TAU) * 0.45, hy + 6.9 + t * 1.6, -6.12), Vector3(0.3, 0.3, 0.06), Color(0.28, 0.2, 0.34), 0, false)
	for st in 4:
		b.box(Vector3(0, hy + 0.5 - st * 0.12, -7.4 - st * 0.7), Vector3(6.0, 0.24, 0.7), stn.darkened(0.05 * st))
	LazyFx.g("KageHall").door(b, 0.0, -8.5, hy, "oto", "[F] Gir: Ses Sığınağı (lider, görevler)", 7.0)
	keep.append([0.0, 2.0, 40.0])
	await _yield()
	# --- SİVRİ KAYA TEPELERİ (ref: yosunlu, dikine katmanlı turuncu-kahve / gri kayalar)
	var spires: Array = []
	var tries := 0
	while spires.size() < 22 and tries < 400:
		tries += 1
		var a := rng.randf() * TAU
		var rr := rng.randf_range(90.0, r * 0.92)
		var q := Vector2(sin(a), cos(a)) * rr
		var d := rng.randf_range(16.0, 34.0)
		var ok := not _on_road(b, q.x, q.y, d * 0.6 + 6.0)
		for k in keep:
			if q.distance_to(Vector2(float(k[0]), float(k[1]))) < float(k[2]) + d * 0.6:
				ok = false
		for sp2 in spires:
			if q.distance_to(Vector2(sp2[0], sp2[1])) < (d + float(sp2[2])) * 0.55 + 10.0:
				ok = false
		if not ok:
			continue
		var h := rng.randf_range(35.0, 85.0)
		var gy: float = b._ground_off(q.x, q.y, d * 0.4).x
		var col := rock.lerp(Color(0.6, 0.44, 0.32), rng.randf()).lerp(Color(0.52, 0.5, 0.46), rng.randf() * 0.35).darkened(rng.randf() * 0.1)
		b.crag(Vector3(q.x, gy - 3.0, q.y), d, h, col, 70 + spires.size() % 12, true, rng.randf() * 360.0)
		b.crag(Vector3(q.x + rng.randf_range(-d, d) * 0.5, gy - 3.0, q.y + rng.randf_range(-d, d) * 0.5), d * 0.6, h * rng.randf_range(0.45, 0.7), col.darkened(0.08), 82 + spires.size() % 8, true, rng.randf() * 360.0)
		for m in 4:   # yosun / çalı öbekleri yamaçta
			var mo := Vector2(sin(rng.randf() * TAU), cos(rng.randf() * TAU)) * d * 0.42
			b.sphere(Vector3(q.x + mo.x, gy + rng.randf_range(0.2, 0.85) * h - 3.0, q.y + mo.y), Vector3(5, 2.6, 5) * rng.randf_range(0.6, 1.2), Color(0.24, 0.36, 0.2).darkened(rng.randf() * 0.15), 8)
		for m in 5:   # tepede ağaçlık / çalı (ref: sivri kayaların tepesi yeşil)
			var mo2 := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * d * 0.18
			var ms := rng.randf_range(4.0, 7.0)
			b.sphere(Vector3(q.x + mo2.x, gy + h - 3.5 + rng.randf_range(-1.5, 1.0), q.y + mo2.y), Vector3(ms, ms * 0.7, ms), Color(0.26, 0.42, 0.22).darkened(rng.randf() * 0.15), 8)
		spires.append([q.x, q.y, d, h, gy])
		keep.append([q.x, q.y, d * 0.6 + 4.0])
		if spires.size() % 6 == 0:
			await _yield()
	# --- ASMA KÖPRÜLER: yakın kaya çiftleri arasında, alçak olanın %70'inde; uçlarda ahşap sahanlık
	var bridges := 0
	for i2 in spires.size():
		for j2 in range(i2 + 1, spires.size()):
			var A: Array = spires[i2]
			var C: Array = spires[j2]
			var dd := Vector2(A[0], A[1]).distance_to(Vector2(C[0], C[1]))
			if dd > 95.0 or bridges >= 7:
				continue
			var by := minf(float(A[4]) + float(A[3]), float(C[4]) + float(C[3])) * 0.7 - 3.0
			var dirv := (Vector2(C[0], C[1]) - Vector2(A[0], A[1])).normalized()
			var pa := Vector2(A[0], A[1]) + dirv * float(A[2]) * 0.38
			var pc := Vector2(C[0], C[1]) - dirv * float(C[2]) * 0.38
			var yw := rad_to_deg(atan2(dirv.x, dirv.y))
			for e in [[pa, -1.0], [pc, 1.0]]:
				var ep: Vector2 = e[0]
				var eo := ep - dirv * 2.5 * float(e[1])
				b.box(Vector3(eo.x, by - 0.2, eo.y), Vector3(5.0, 0.4, 6.0), Color(0.45, 0.32, 0.2), yw)
				for sx in [-1.0, 1.0]:
					var po := Builder.rot(sx * 2.3, 0, yw)
					b.box(Vector3(eo.x + po.x, by - 4.0, eo.y + po.y), Vector3(0.35, 8.0, 0.35), Color(0.36, 0.25, 0.16), yw, false)
			LazyFx.g("VillageStyles").rope_bridge(b, Vector3(pa.x, by, pa.y), Vector3(pc.x, by, pc.y), 2.6, dd * 0.05)
			bridges += 1
	await _yield()
	# --- UÇURUM TAPINAĞI + KUBBELİ KULE (ref Otogakure.png): en yüksek kayanın güney yüzüne yaslanan iki katlı ahşap tapınak,
	# tepesinde yeşil bakır kubbeli yuvarlak kule
	var big: Array = []
	for sp3 in spires:
		if big.is_empty() or float(sp3[3]) > float(big[3]):
			big = sp3
	if not big.is_empty():
		var bx2: float = big[0]
		var bn2: float = big[1]
		var top: float = float(big[4]) + float(big[3]) - 3.0
		var to := Vector2(bx2, bn2).normalized() * -1.0   # merkeze bakan yüz
		var tp := Vector2(bx2, bn2) + to * (float(big[2]) * 0.45 + 5.0)
		var tyw := rad_to_deg(atan2(-to.x, -to.y))
		var ty: float = float(big[4]) + float(big[3]) * 0.45
		b.box(Vector3(tp.x, ty - 1.0, tp.y), Vector3(16.0, 2.0, 10.0), Color(0.42, 0.4, 0.38), tyw)
		for k in 4:   # kayadan çıkan payanda kirişler
			var po := Builder.rot(-6.0 + k * 4.0, 0, tyw)
			b.box(Vector3(tp.x + po.x, ty - 6.0, tp.y + po.y), Vector3(0.6, 10.0, 0.6), Color(0.36, 0.22, 0.13), tyw, false, Vector3(18, 0, 0))
		var yo = b.yoff
		b.yoff = ty
		LazyFx.g("VillageStyles").oto_house(b, tp.x, tp.y, 16.0, 11.0, 4, tyw, rng)
		b.yoff = yo
		b.cyl(Vector3(bx2, top + 4.0, bn2), 9.0, 8.0, Color(0.86, 0.82, 0.72), true, 16)
		for k in 8:
			var a3 := TAU * k / 8.0
			b.box(Vector3(bx2 + sin(a3) * 4.55, top + 4.0, bn2 + cos(a3) * 4.55), Vector3(0.3, 8.0, 0.3), Color(0.36, 0.22, 0.13), rad_to_deg(a3), false)
		b.cyl(Vector3(bx2, top + 8.2, bn2), 10.0, 0.5, Color(0.62, 0.24, 0.16), false, 16)
		b.dome(Vector3(bx2, top + 8.4, bn2), 9.4, 5.0, Color(0.38, 0.6, 0.52))
		b.cyl(Vector3(bx2, top + 14.6, bn2), 0.4, 3.0, Color(0.3, 0.5, 0.44), false, 6)
	# --- YILAN BAŞI OYMA GİRİŞ (ref Eastern Hideout): batıda bir kayanın dibinde, açık ağızlı taş yılan başı; içi karanlık
	var sk = Color(0.4, 0.43, 0.38)
	var sq := Vector2(-r * 0.55, r * 0.12)
	for t2 in 20:
		if not _on_road(b, sq.x, sq.y, 22.0):
			break
		sq = sq.rotated(0.12)
	var sgy: float = b._ground_off(sq.x, sq.y, 10.0).x
	var syaw := rad_to_deg(atan2(-sq.x, -sq.y))   # ağzı köy merkezine
	var SP := func(lx: float, ly: float, ln: float) -> Vector3:
		var o := Builder.rot(lx, ln, syaw)
		return Vector3(sq.x + o.x, sgy + ly, sq.y + o.y)
	b.crag(SP.call(0, -3.0, 14.0), 30.0, 26.0, rock.darkened(0.1), 91, true, syaw)
	b.sphere(SP.call(0, 6.0, 2.0), Vector3(13.0, 11.0, 16.0), sk, 12, true)                            # kafatası
	b.sphere(SP.call(0, 1.6, -4.0), Vector3(10.0, 3.0, 10.0), sk.darkened(0.12), 10)                     # alt çene
	b.box(SP.call(0, 3.4, -3.0), Vector3(6.0, 4.6, 6.0), Color(0.05, 0.04, 0.06), syaw, false)           # ağız içi karanlık
	for sx in [-1.0, 1.0]:
		var fp: Vector3 = SP.call(sx * 2.4, 4.6, -6.2)
		var fw = b.w(fp)
		b._mb(fw).add("cone", fw, Vector3(0.9, 3.0, 0.9), Color(0.9, 0.88, 0.8), Vector3(180, 0, 0), 6)   # diş
		b.sphere(SP.call(sx * 4.6, 8.6, -2.6), Vector3(2.2, 1.6, 2.6), Color(0.3, 0.32, 0.3), 8)            # göz çukuru
		b.box(SP.call(sx * 4.4, 9.6, -2.0), Vector3(3.4, 0.9, 4.0), sk.darkened(0.2), syaw, false, Vector3(0, 0, -18 * sx))
		for q2 in 8:   # pul sırası
			b.box(SP.call(sx * (3.0 + q2 * 0.2), 10.8 - q2 * 0.3, 0.0 + q2 * 1.6), Vector3(2.0, 0.4, 1.4), sk.darkened(0.15), syaw, false)
	keep.append([sq.x, sq.y, 26.0])
	await _yield()
	# --- köyün havası: alçak sis, mor fenerler yollarda (ref: kasvetli, gizli)
	LazyFx.g("VillageStyles").mist(b, 46, 40, r * 0.9, 1, 14, 36, rng, 0.2, Color(0.82, 0.8, 0.88))
	await _fill(b, r * 0.85, 70.0, 28, "oto", rng, keep, 90)
	await _streets(b, v, "oto", rng)
	b.finish()


# ------------------------------------------------------------------ Kusagakure: dev mantar ormanı + çimen köyü
## Kusa hastanesi (anime ref refs/kusa/Kusagakure.png): beton gri-kahve bloklar, kızıl-kahve kırma çatılar, önde "医" yuvarlak armalı
## kule, bloklar arası camlı köprü, kapıda "草隠れ" taş levhası. 2026-12-02: köy merkezinden hastane alanına taşındı (merkez = meclis).
## Kapı yerel -n (güney) yüzünde, (2, -7.5).
static func kusa_hospital(b: Builder) -> void:
	var con = Color(0.56, 0.52, 0.46)
	var rf = Color(0.48, 0.26, 0.22)
	# Kusa hastanesi (anime ref): beton gri-kahve bloklar, kızıl-kahve kırma çatılar, önde "医" yuvarlak armalı kule,
	# bloklar arası camlı köprü, kapıda "草隠れ病院" taş levhası
	b.box(Vector3(-16, 9, 4), Vector3(22, 18, 18), con)                      # sol blok (3 kat)
	b.box(Vector3(18, 7, 6), Vector3(20, 14, 16), con.darkened(0.05))         # sağ blok
	b.roof(Vector3(18, 14, 6), Vector3(22, 5, 18), rf)
	b.box(Vector3(-16, 18.4, 4), Vector3(22.6, 0.8, 18.6), con.darkened(0.2), 0, false)
	for f in 3:   # pencere sıraları
		for k in 4:
			b.box(Vector3(-24 + k * 5.4, 3.5 + f * 5.5, -5.1), Vector3(3.6, 2.4, 0.3), Color(0.24, 0.3, 0.36), 0, false)
	for k in 3:
		b.box(Vector3(11 + k * 6.5, 4.5, -2.1), Vector3(4.0, 2.6, 0.3), Color(0.24, 0.3, 0.36), 0, false)
	b.box(Vector3(2, 15, 6), Vector3(14, 4, 5), con.lightened(0.04), 0, false)   # camlı köprü
	b.box(Vector3(2, 15, 3.4), Vector3(13, 2.2, 0.3), Color(0.5, 0.62, 0.7), 0, false)
	b.box(Vector3(2, 12, -2), Vector3(7, 24, 7), con.darkened(0.08))          # arma kulesi
	b.roof(Vector3(2, 24, -2), Vector3(8.5, 3.0, 8.5), rf)
	b.disc(Vector3(2, 17, -5.8), 5.6, 0.5, Color(0.7, 0.32, 0.22), 0, 20)
	b.disc(Vector3(2, 17, -6.1), 4.4, 0.3, Color(0.92, 0.9, 0.84), 0, 20)
	b.kanji(Vector3(2, 17, -6.4), "医", 3.4, Color(0.2, 0.18, 0.16), 0)
	b.box(Vector3(2, 4, -5.7), Vector3(2.6, 8, 0.3), Color(0.4, 0.26, 0.2), 0, false)   # uzun dar kapı
	b.interact(Vector3(2, 0, -7.5), 4, "enter", "[F] Gir: Kusagakure Hastanesi", {"room": "hospital", "vid": "kusa", "out": b.w(Vector3(2, 0, -10.0))})
	b.box(Vector3(-6, 2.6, -14), Vector3(2.6, 5.2, 1.0), Color(0.6, 0.6, 0.58), 0)      # taş levha
	b.kanji(Vector3(-6, 3.4, -14.6), "草隠れ", 0.9, Color(0.2, 0.2, 0.2), 0)


## KUSA KÖY MECLİSİ (dış): köyün en büyük binası (2026-12-02 kullanıcı: "köyün en büyük binası, devleti oradan yönetiyoruz").
## Kaynakta görünmüyor: köyün kendi dili (hastane ref'i: beton bloklar, kızıl kırma çatı, camlı köprü, armalı kule) büyütülmüş.
## Ana blok 3 kat + önde 30 m giriş kulesi (büyük 草 arması) + iki yan kanat (camlı köprüyle bağlı) + geniş basamak + bayraklı meydan.
## Kapı güneye (-n) bakar; iç mekân Interiors._kusa_council.
static func _kusa_council_hall(b: Builder, con: Color, rf: Color) -> void:
	var lt = con.lightened(0.12)
	var glass = Color(0.24, 0.3, 0.36)
	var grn = Color(0.3, 0.46, 0.26)
	b.box(Vector3(0, 0.4, 12), Vector3(46, 0.8, 28), con.darkened(0.3))          # kaide
	b.box(Vector3(0, 8.4, 13), Vector3(44, 16, 26), lt)                            # ana blok
	b.roof(Vector3(0, 16.4, 13), Vector3(46, 6.0, 28), rf)
	b.box(Vector3(0, 16.5, 13), Vector3(44.6, 0.8, 26.6), con.darkened(0.2), 0, false)
	for f in 3:   # ön cephe pencere sıraları (kule önü hariç)
		for k in 8:
			var wx = -19.0 + k * 5.4
			if absf(wx) < 6.0:
				continue
			b.box(Vector3(wx, 3.4 + f * 4.6, -0.05), Vector3(3.4, 2.4, 0.3), glass, 0, false)
			b.box(Vector3(wx, 2.05 + f * 4.6, -0.2), Vector3(3.8, 0.25, 0.35), con.darkened(0.15), 0, false)
	for sx in [-1.0, 1.0]:   # yan cephe pencereleri
		for f in 3:
			for k in 4:
				b.box(Vector3(sx * 22.05, 3.4 + f * 4.6, 4.0 + k * 5.5), Vector3(0.3, 2.4, 3.0), glass, 0, false)
	# giriş kulesi
	b.box(Vector3(0, 15, -3.0), Vector3(11, 30, 9), con.darkened(0.06))
	b.roof(Vector3(0, 30.0, -3.0), Vector3(13, 4.0, 11), rf)
	b.box(Vector3(0, 30.1, -3.0), Vector3(11.6, 0.6, 9.6), con.darkened(0.22), 0, false)
	b.disc(Vector3(0, 21.5, -7.6), 8.0, 0.5, grn, 0, 24)
	b.disc(Vector3(0, 21.5, -7.9), 6.6, 0.3, Color(0.93, 0.91, 0.85), 0, 24)
	b.kanji(Vector3(0, 21.5, -8.2), "草", 5.0, Color(0.22, 0.36, 0.2), 0)
	for f in 2:   # kule pencereleri
		b.box(Vector3(0, 12.5 + f * 13.5, -7.55), Vector3(2.2, 2.6, 0.3), glass, 0, false)
	# giriş: çerçeveli geniş kapı + saçak + "草隠れ里 議会" levhası
	b.box(Vector3(0, 3.6, -7.55), Vector3(7.4, 7.2, 0.3), Color(0.62, 0.32, 0.22), 0, false)   # kızıl çerçeve (ref'teki kule kapısı gibi)
	b.box(Vector3(0, 2.9, -7.7), Vector3(5.6, 5.8, 0.3), Color(0.34, 0.23, 0.16), 0, false)    # çift kanat kapı
	b.box(Vector3(0, 2.9, -7.88), Vector3(0.14, 5.8, 0.1), Color(0.2, 0.14, 0.1), 0, false)
	b.roof(Vector3(0, 7.6, -9.6), Vector3(10.0, 1.6, 4.6), rf)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 4.4, 3.8, -11.2), Vector3(0.9, 7.6, 0.9), con.darkened(0.12))
	b.box(Vector3(0, 9.6, -7.75), Vector3(6.4, 1.3, 0.2), Color(0.42, 0.28, 0.18), 0, false)
	b.kanji(Vector3(0, 9.6, -7.9), "草隠れの里 議会", 0.85, Color(0.95, 0.9, 0.78), 0)
	for k in 3:   # geniş basamaklar
		b.box(Vector3(0, 0.25 + k * 0.25, -13.5 + k * 1.3), Vector3(14.0 - k * 1.6, 0.5 + k * 0.5, 1.3), con.darkened(0.25 - k * 0.04))
	# yan kanatlar + camlı köprüler
	for sx in [-1.0, 1.0]:
		var wx = sx * 31.0
		b.box(Vector3(wx, 5.4, 12), Vector3(14, 10.8, 18), con)
		b.roof(Vector3(wx, 10.8, 12), Vector3(16, 4.0, 20), rf)
		for f in 2:
			for k in 2:
				b.box(Vector3(wx - 3.2 + k * 6.4, 3.4 + f * 4.4, 2.95), Vector3(3.2, 2.3, 0.3), glass, 0, false)
		b.box(Vector3(sx * 23.0, 8.8, 8.0), Vector3(2.2, 3.4, 6.0), lt, 0, false)                 # köprü (iki bina arası 2 m boşluk)
		b.box(Vector3(sx * 23.0, 8.9, 4.95), Vector3(2.0, 2.0, 0.2), Color(0.5, 0.62, 0.7), 0, false)
		# meydan: bayrak direkleri + fener
		b.cyl(Vector3(sx * 9.0, 6.0, -20.0), 0.35, 12.0, Color(0.7, 0.7, 0.68), true, 8)
		b.box(Vector3(sx * 9.0 + sx * 1.6, 10.6, -20.0), Vector3(3.0, 2.0, 0.08), grn, 0, false)
		b.kanji(Vector3(sx * 9.0 + sx * 1.6, 10.6, -20.06), "草", 1.3, Color(0.95, 0.93, 0.86), 0)
		b.lantern(sx * 6.0, -15.0)
	# meydan zemini çimensiz + kapıya kadar
	LazyFx.g("KageHall").grass_mask(b, 0.0, -26.0, -6.0, 16.0)
	LazyFx.g("KageHall").door(b, 0.0, -12.0, 0.0, "kusa", "[F] Gir: Kusa Köy Meclisi (görevler, köy yönetimi)", 6.0)


static func kusa(parent: Node3D, v: Dictionary) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Kusa")
	var rng = _rng(8)
	var r = float(v["r"])
	# köyün yapı alanları (akademi, antrenman, kule, gizli birlik: BuildVillageStory, küçük köyde stadyum/hastane yok):
	# ev, mantar korusu, dev ağaç bu çemberlere girmez (2026-12-02 kullanıcı: "akademinin içinde bina var")
	var BVS = LazyFx.g("BuildVillageStory")
	var st_sites: Dictionary = BVS._sites(v)
	var kc := []
	for k in ["academy", "training", "lookout", "anbu", "hospital"]:
		kc.append([st_sites[k].x - float(v["x"]), st_sites[k].y - float(v["y"]), float(BVS.CLEAR[k])])
	kc.append([0.0, 2.0, 48.0])   # köy meclisi (merkez: ana blok, kanatlar, ön meydan)
	var in_site := func(x: float, n: float, pad: float) -> bool:
		for q in kc:
			if Vector2(x - float(q[0]), n - float(q[1])).length() < float(q[2]) + pad:
				return true
		return false
	# dev mantar koruları (Narutopedia: Çimen Ülkesi'nde dev mantar ormanları). 2026-12-01: tek tek dizilmiş beyaz boru + düz şemsiye
	# yerine 9 koru; her koruda bir büyük + 2-4 küçük mantar (kavisli şişkin gövde, etek halkası, yuvarlak kenarlı şapka, solungaç
	# halkası, kırmızılarda beyaz benek). Şapkanın altı katı disk: üstüne çıkılır, içinden geçilmez.
	for g in 9:
		var ga = TAU * g / 9.0 + rng.randf_range(-0.25, 0.25)
		var gr = rng.randf_range(r * 0.35, r * 0.85)
		var gx = gr * sin(ga)
		var gn = gr * cos(ga)
		var cnt = rng.randi_range(3, 5)
		for m in cnt:
			var big = m == 0
			var h = rng.randf_range(28, 46) if big else rng.randf_range(7, 20)
			var ma = rng.randf() * TAU
			var md = 0.0 if big else rng.randf_range(h * 0.6 + 5.0, h * 0.9 + 12.0)
			if in_site.call(gx + md * sin(ma), gn + md * cos(ma), h * 0.85 + 6.0):   # şapka çapı ~h + kavisli sapın kayması
				continue   # yapı alanına girmez (zar sırası korunur: diğer korular yerinde kalır)
			_giant_mushroom(b, gx + md * sin(ma), gn + md * cos(ma), h, rng)
		await _yield()
		if not is_instance_valid(b.root):
			return
	var con = Color(0.56, 0.52, 0.46)
	var rf = Color(0.48, 0.26, 0.22)
	_kusa_council_hall(b, con, rf)   # köyün en büyük binası: Osa'nın meclisi (merkez); hastane BuildVillageStory hastane alanında
	# dev ağaç gövdeleri + gövdeye raf gibi yapışmış kırmızı mantarlar (ref)
	for k in 14:
		var ta = rng.randf() * TAU
		var tr = rng.randf_range(70, r * 0.8)
		var tx = tr * sin(ta)
		var tn = tr * cos(ta)
		var th = rng.randf_range(40, 70)
		var td = rng.randf_range(9, 15)
		if in_site.call(tx, tn, td * 1.6 + 6.0):   # yaprak kümesi gövdenin ~1.5 katı yayılır
			continue
		b.crag(Vector3(tx, -2, tn), td, th, Color(0.48, 0.38, 0.28).darkened(rng.randf() * 0.15), 120 + k, true, rng.randf() * 360.0)
		var leaf = Color(0.28, 0.48, 0.24).darkened(rng.randf() * 0.12)
		for q in 7:   # tek top yerine yaprak kümeleri: ortada yüksek, çevrede sarkan
			var qa = TAU * q / 7.0 + rng.randf() * 0.5
			var qr = 0.0 if q == 0 else td * rng.randf_range(0.9, 1.5)
			var qs = td * (1.9 if q == 0 else rng.randf_range(1.2, 1.6))
			b.sphere(Vector3(tx + qr * sin(qa), th + (6.0 if q == 0 else rng.randf_range(-2.0, 3.0)), tn + qr * cos(qa)), Vector3(qs, qs * 0.62, qs), leaf.lightened(rng.randf() * 0.08), 14)
		for j in 7:
			var my = rng.randf_range(4, th * 0.85)
			var ma = rng.randf() * 360.0
			var mo = Builder.rot(0, td * 0.48 * (1.0 - 0.3 * my / th) + 1.2, ma)
			var md = rng.randf_range(3.0, 6.0)
			b.dome(Vector3(tx + mo.x, my, tn + mo.y), md, md * 0.32, Color(0.72, 0.2, 0.16).lightened(rng.randf() * 0.1), 10)
			b.cyl(Vector3(tx + mo.x, my - 0.1, tn + mo.y), md * 0.95, 0.25, Color(0.92, 0.88, 0.8), false, 10)
		if k % 5 == 4:
			await _yield()
			if not is_instance_valid(b.root):
				return
	# kapı taş levhaları (ref Kusagakure.png: kapı yanında "草隠れ" yazılı yıpranmış dik taş): her kapının iç yanında
	for ga in v.get("gates", []):
		var ar = deg_to_rad(float(ga))
		var out = Vector2(sin(ar), cos(ar))
		var side = Vector2(cos(ar), -sin(ar))
		var sp = out * (r * 0.95 - 16.0) + side * 22.0
		var yaw = rad_to_deg(ar) + 180.0
		var stone = Color(0.6, 0.6, 0.57).darkened(rng.randf() * 0.08)
		b.box(Vector3(sp.x, 0.4, sp.y), Vector3(3.4, 0.8, 2.2), stone.darkened(0.25), yaw)
		b.box(Vector3(sp.x, 3.6, sp.y), Vector3(2.4, 6.0, 1.2), stone, yaw)
		var fo = Builder.rot(0, -0.64, yaw)
		b.kanji(Vector3(sp.x + fo.x, 3.7, sp.y + fo.y), "草\n隠\nれ\nの\n里", 0.95, Color(0.18, 0.17, 0.16), yaw)   # dikey yazı
	# KÖY ORMANIN İÇİNDE (kusa-card, ep 431: evlerin arasında yaşlı ağaçlar, çalı; ülke bambu ormanlarıyla dolu): evlerden önce ağaç
	# ve bambu yerleri seçilir, evler bunların yerine kurulmaz (kc). Yol / yapı alanı üstüne konmaz.
	var vrng := RandomNumberGenerator.new()
	vrng.seed = 9113
	var road_free := func(lx: float, ln: float, pad: float) -> bool:
		var wp: Vector3 = b.w(Vector3(lx, 0, ln))
		return Game.road_dist(wp.x, wp.z) > pad
	var placed := 0
	var tries := 0
	while placed < 200 and tries < 2400:   # orta boy yaşlı ağaçlar: köyün içinde (evler ağaçların arasında)
		tries += 1
		var ta := vrng.randf() * TAU
		var tr := vrng.randf_range(60.0, r * 0.82)
		var tx := tr * sin(ta)
		var tn := tr * cos(ta)
		if in_site.call(tx, tn, 6.0) or not road_free.call(tx, tn, 9.0):
			continue
		var gy: float = Game.terrain_height(b.origin.x + tx, b.origin.z - tn) - b.origin.y
		b.pack_mesh(AnimeTree.mesh("broad", "forest", vrng.randi() % 6), Vector3(tx, gy, tn), vrng.randf() * 360.0, vrng.randf_range(1.1, 1.6), 1.0)
		b._collide_cyl(b.w(Vector3(tx, gy + 3.0, tn)), 0.45, 6.0)
		kc.append([tx, tn, 6.5])
		placed += 1
	placed = 0
	tries = 0
	while placed < 34 and tries < 900:   # bambu kümeleri: köyün dış halkası
		tries += 1
		var ba := vrng.randf() * TAU
		var br := vrng.randf_range(r * 0.6, r * 0.9)
		var bx0 := br * sin(ba)
		var bn0 := br * cos(ba)
		if in_site.call(bx0, bn0, 8.0) or not road_free.call(bx0, bn0, 10.0):
			continue
		for q in vrng.randi_range(4, 8):
			var qx := bx0 + vrng.randf_range(-5.0, 5.0)
			var qn := bn0 + vrng.randf_range(-5.0, 5.0)
			var gy2: float = Game.terrain_height(b.origin.x + qx, b.origin.z - qn) - b.origin.y
			b.pack_mesh(AnimeTree.mesh("bamboo", "bamboo", vrng.randi() % 4), Vector3(qx, gy2, qn), vrng.randf() * 360.0, vrng.randf_range(0.9, 1.3), 1.0)
			b._collide_cyl(b.w(Vector3(qx, gy2 + 3.0, qn)), 0.2, 6.0)
		kc.append([bx0, bn0, 9.0])
		placed += 1
	placed = 0
	tries = 0
	while placed < 160 and tries < 1600:   # çalı öbekleri (otlu alanlarda)
		tries += 1
		var ca := vrng.randf() * TAU
		var cr := vrng.randf_range(40.0, r * 0.9)
		var cx := cr * sin(ca)
		var cn := cr * cos(ca)
		if in_site.call(cx, cn, 3.0) or not road_free.call(cx, cn, 6.0):
			continue
		var gy3: float = Game.terrain_height(b.origin.x + cx, b.origin.z - cn) - b.origin.y
		var bs := vrng.randf_range(1.2, 2.4)
		var bc := Color(0.23, 0.33, 0.16).darkened(vrng.randf() * 0.15)
		for q in vrng.randi_range(2, 4):
			var qo := Vector2(vrng.randf_range(-1.2, 1.2), vrng.randf_range(-1.2, 1.2)) * bs
			var qs := bs * vrng.randf_range(0.6, 1.0)
			b.sphere(Vector3(cx + qo.x, gy3 + qs * 0.32, cn + qo.y), Vector3(qs * 1.4, qs * 0.85, qs * 1.3), bc.lightened(vrng.randf() * 0.08), 8)
		kc.append([cx, cn, 3.0])
		placed += 1
	await _fill(b, r * 0.8, 50, 22, "kusa", rng, kc, 200)
	b.finish()


## Dev mantar: p taban, h boy. Şişkin taban + tek parça gövde, etek halkası, kubbe şapka + yuvarlak kenar + solungaç diski (katı)
static func _giant_mushroom(b: Builder, x: float, n: float, h: float, rng: RandomNumberGenerator) -> void:
	var stem = Color(0.9, 0.86, 0.76).darkened(rng.randf() * 0.08)
	var caps = [Color(0.72, 0.2, 0.15), Color(0.62, 0.3, 0.18), Color(0.78, 0.48, 0.24), Color(0.55, 0.36, 0.26)]
	var cap: Color = caps[rng.randi() % caps.size()]
	var sd = h * 0.11
	b.sphere(Vector3(x, sd * 0.5, n), Vector3(sd * 2.0, sd * 1.4, sd * 2.0), stem.darkened(0.08), 10, true)   # şişkin taban
	b.cyl(Vector3(x, h * 0.5, n), sd * 1.1, h, stem, true, 14)   # tek parça gövde (Builder.cyl "top" verilince sivri koni olur)
	var tx = x
	var tn = n
	var cd = h * rng.randf_range(0.85, 1.05)
	b.cyl(Vector3(tx, h * 0.8, tn), sd * 2.2, 0.5, stem.darkened(0.05), false, 14)                       # etek halkası
	b.cyl(Vector3(tx, h * 0.8 - 0.6, tn), sd * 1.9, 0.9, stem.darkened(0.12), false, 14)
	b.cyl(Vector3(tx, h - 0.2, tn), cd * 0.96, 0.6, Color(0.82, 0.72, 0.6), true, 20)                   # solungaç diski (katı)
	b.cyl(Vector3(tx, h - 0.05, tn), cd * 0.6, 0.3, Color(0.62, 0.5, 0.4), false, 16)
	b.sphere(Vector3(tx, h + 0.3, tn), Vector3(cd, cd * 0.14, cd), cap.darkened(0.1), 18)               # yuvarlak kenar
	b.dome(Vector3(tx, h + 0.2, tn), cd * 0.98, cd * 0.32, cap, 18)
	if cap.r > 0.65 and cap.g < 0.3:   # kırmızı şapka: beyaz benekler
		for k in int(cd * 0.5):
			var sa = rng.randf() * TAU
			var sr = rng.randf_range(0.1, 0.42) * cd
			var sy = h + 0.2 + cd * 0.32 * sqrt(maxf(0.0, 1.0 - pow(sr / (cd * 0.49), 2.0)))
			var ss = rng.randf_range(0.04, 0.08) * cd
			b.sphere(Vector3(tx + sr * sin(sa), sy, tn + sr * cos(sa)), Vector3(ss, ss * 0.35, ss), Color(0.95, 0.93, 0.86), 8)


# ------------------------------------------------------------------ Takigakure: göl ortasında dev ağaç, arkada şelaleli uçurumlar
static func taki(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-02 YENİDEN (kaynak kartı: refs/taki/*.png, Narutopedia Takigakure; anime ep 54-56 + Shippuden Fū sahneleri):
	# köy, ortadaki gölün kök adasında yükselen dev ağacın çevresine kurulu; ağacın taçı göle taşar, aralarından ışık huzmeleri
	# iner, su yüzü parıldar. Köyü yüksek uçurumlar ve şelaleler saklar (Narutopedia: hiç işgal edilmemiş; giriş şelale
	# mağaralarından). Evler ahşap, pembe-kızıl kiremit çatılı, verandalı (lider evi ref). Kahraman Suyu kök adasındaki köşkte.
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Taki")
	b.view_dist = 6000.0
	var rng = _rng(9)
	var r = float(v["r"])
	var LR: float = Game.TAKI_LAKE
	var IR: float = Game.TAKI_ISLAND
	var wy: float = Game.taki_water - b.origin.y
	LazyFx.g("VillageStyles").water(b, Vector3(0, wy, 0), Vector2(LR * 2.0 + 20.0, LR * 2.0 + 20.0), 0.0, Color(0.16, 0.42, 0.42, 0.86))
	# dev ağaç (AnimeTree "taki": ormandaki ağaçlarla aynı yaprak kartı tekniği, gerçek boyutta)
	var gy: float = Game.terrain_height(b.origin.x, b.origin.z) - b.origin.y
	var tm: ArrayMesh = AnimeTree.mesh("taki", "forest", 0)
	var tmi := MeshInstance3D.new()
	tmi.mesh = tm
	tmi.visibility_range_end = 9000.0
	b.root.add_child(tmi)
	tmi.global_position = b.w(Vector3(0, gy - 0.5, 0))
	b.tree_limbs(tm, Vector3(0, gy - 0.5, 0), 0.0, 1.0)
	for sg in [[0.0, 22.0, 18.0], [22.0, 26.0, 13.5], [48.0, 24.0, 11.0], [72.0, 20.0, 8.5]]:   # gövde katı (parça parça silindir)
		b._collide_cyl(b.w(Vector3(0, gy + sg[0] + sg[1] * 0.5, 0)), sg[2], sg[1])
	await _yield()
	# gövdeye sarılan merdiven-platformlar (ağaç köyü): gövdenin kalınlığına göre dışında, yukarı döner; bazılarında ağaç evi
	var plank := Color(0.55, 0.4, 0.26)
	for k in 16:
		var a = k * 32.0
		var hy: float = 10.0 + k * 4.6
		var tr: float = lerpf(19.0, 10.0, clampf(hy / 92.0, 0.0, 1.0))
		var o = Builder.rot(0, tr + 4.0, a)
		b.box(Vector3(o.x, gy + hy, o.y), Vector3(9.0, 0.5, 7.0), plank.darkened(0.05 * float(k % 2)), a)
		var ro = Builder.rot(0, tr + 7.4, a)
		b.box(Vector3(ro.x, gy + hy + 0.6, ro.y), Vector3(9.0, 0.1, 0.1), plank.darkened(0.3), a, false)
		if k % 4 == 2:
			var ho = Builder.rot(0, tr + 9.0, a)
			b.box(Vector3(ho.x, gy + hy - 0.25, ho.y), Vector3(10, 0.5, 9), plank.darkened(0.1), a)
			var yo = b.yoff
			b.yoff = gy + hy
			LazyFx.g("VillageStyles").taki_house(b, ho.x, ho.y, 9.0, 8.0, 3, a + 180.0, rng)
			b.yoff = yo
	# KAHRAMAN SUYU KÖŞKÜ (Narutopedia: "ağacın köklerinin derininde küçük bir köşk"): kök adasının güneyinde, köklerin arasında
	var sp := Vector2(0, -34.0)
	var sy: float = Game.terrain_height(b.w(Vector3(sp.x, 0, sp.y)).x, b.w(Vector3(sp.x, 0, sp.y)).z) - b.origin.y
	var shw := Color(0.5, 0.36, 0.24)
	b.box(Vector3(sp.x, sy + 0.4, sp.y), Vector3(6.0, 0.8, 6.0), Color(0.55, 0.55, 0.5))
	for cx in [-1.0, 1.0]:
		for cn in [-1.0, 1.0]:
			b.box(Vector3(sp.x + cx * 2.4, sy + 2.2, sp.y + cn * 2.4), Vector3(0.35, 2.8, 0.35), shw.darkened(0.2))
	b.roof(Vector3(sp.x, sy + 3.6, sp.y), Vector3(7.0, 2.2, 7.0), Color(0.7, 0.36, 0.34))
	b.cyl(Vector3(sp.x, sy + 1.25, sp.y), 1.6, 0.9, Color(0.6, 0.6, 0.56), true, 12)
	b.cyl(Vector3(sp.x, sy + 1.72, sp.y), 1.3, 0.06, Color(0.5, 0.85, 0.9), false, 12)
	b.box(Vector3(sp.x, sy + 3.25, sp.y - 3.6), Vector3(2.6, 0.7, 0.12), Color(0.92, 0.88, 0.76), 0, false)
	b.kanji(Vector3(sp.x, sy + 3.25, sp.y - 3.68), "英雄の水", 0.5, Color(0.15, 0.12, 0.1), 0)
	b.interact(Vector3(sp.x, sy, sp.y - 4.5), 4, "plaque", "[F] Eiyū no Mizu köşkü", {"title": "Eiyū no Mizu", "text": "Eiyū no Mizu (Kahraman Suyu): yüz yılda bir bu ağacın köklerinde birikir. İçen kişinin chakrası on katına çıkar; ama bedeni bunu kaldıramazsa ölür. Köyün en büyük sırrı."})
	# yollar gölü alçak set üstündeki ahşap güverteyle geçer (set Game._taki_patch'te)
	var cmap := Vector2(float(v["x"]), float(v["y"]))
	for rd in Game.roads:
		var pts: PackedVector2Array = rd["pts"]
		for si in pts.size() - 1:
			var pa: Vector2 = pts[si]
			var pb: Vector2 = pts[si + 1]
			if pa.distance_to(cmap) > LR + 60.0 and pb.distance_to(cmap) > LR + 60.0:
				continue
			var L := pa.distance_to(pb)
			var dir := (pb - pa) / maxf(L, 0.01)
			var yaw := rad_to_deg(atan2(dir.x, dir.y))
			var t := 0.0
			while t < L:
				var q := pa + dir * t
				var rr := q.distance_to(cmap)
				if rr > IR - 8.0 and rr < LR + 6.0:
					var lx: float = q.x - b.origin.x
					var ln: float = q.y + b.origin.z
					b.box(Vector3(lx, wy + 1.05, ln), Vector3(6.4, 0.3, 2.1), plank.darkened(0.04 * float(int(t / 2.0) % 2)), yaw)
					var tn := int(t / 2.0)
					if tn % 3 == 0:
						for sx in [-1.0, 1.0]:
							var po := Builder.rot(sx * 3.0, 0, yaw)
							b.box(Vector3(lx + po.x, wy + 0.2, ln + po.y), Vector3(0.3, 2.4, 0.3), plank.darkened(0.3), yaw, false)
							b.box(Vector3(lx + po.x, wy + 2.0, ln + po.y), Vector3(0.18, 1.2, 0.18), plank.darkened(0.25), yaw, false)
					for sx in [-1.0, 1.0]:
						var po2 := Builder.rot(sx * 3.0, 0, yaw)
						b.box(Vector3(lx + po2.x, wy + 2.4, ln + po2.y), Vector3(0.12, 0.1, 2.1), plank.darkened(0.2), yaw)
				t += 2.0
	await _yield()
	# kıyı: sazlık + yosunlu kaya + nilüfer
	for k in 90:
		var a = rng.randf() * TAU
		var rr = LR + rng.randf_range(-6.0, 4.0)
		var q = Vector2(sin(a), cos(a)) * rr
		if _on_road(b, q.x, q.y, 6.0):
			continue
		var qy: float = Game.terrain_height(b.w(Vector3(q.x, 0, q.y)).x, b.w(Vector3(q.x, 0, q.y)).z) - b.origin.y
		if k % 3 == 0:
			b.crag(Vector3(q.x, maxf(qy, wy) - 0.8, q.y), rng.randf_range(2.0, 4.5), rng.randf_range(1.2, 2.6), Color(0.4, 0.42, 0.36), 60 + k % 8, true, rng.randf() * 360.0)
		else:
			for q2 in 7:   # saz öbeği: açık yeşil yaprak şeritleri (dışa eğik) + kahve püskül
				var rh := rng.randf_range(1.0, 1.9)
				var rx: float = q.x + rng.randf_range(-1.0, 1.0)
				var rz: float = q.y + rng.randf_range(-1.0, 1.0)
				b.box(Vector3(rx, maxf(qy, wy) + rh * 0.5 - 0.1, rz), Vector3(0.12, rh, 0.03), Color(0.5, 0.62, 0.3).darkened(rng.randf() * 0.15), rng.randf() * 360.0, false, Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(-16, 16)))
				if q2 % 3 == 0:
					b.box(Vector3(rx, maxf(qy, wy) + rh + 0.05, rz), Vector3(0.09, 0.3, 0.09), Color(0.42, 0.3, 0.18), 0.0, false)
	for k in 40:
		var a = rng.randf() * TAU
		var q = Vector2(sin(a), cos(a)) * rng.randf_range(IR + 6.0, LR - 10.0)
		for q3 in rng.randi_range(2, 5):   # nilüfer yaprak öbeği (yuvarlak, koyu yeşil), bazen beyaz-pembe çiçek
			var lq: Vector2 = q + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0))
			b.cyl(Vector3(lq.x, wy + 0.03, lq.y), rng.randf_range(0.7, 1.3), 0.03, Color(0.2, 0.4, 0.22).lightened(rng.randf() * 0.1), false, 10)
		if rng.randf() < 0.4:
			b.sphere(Vector3(q.x, wy + 0.12, q.y), Vector3(0.3, 0.2, 0.3), Color(0.95, 0.82, 0.86), 6)
	# uçurumlar + şelaleler (köyü saklayan, ref 'Takigakure's Waterfall')
	for k in 3:
		var a = k * 120.0 + 30.0
		var o = Builder.rot(0, r * 0.8, a)
		b.crag(Vector3(o.x, -6, o.y), 150, 140, Color(0.42, 0.44, 0.38), 30 + k, true, a)
		b.crag(Vector3(o.x + 60, -6, o.y + 20), 110, 110, Color(0.4, 0.42, 0.37), 33 + k, true, a + 40)
		if not _fx_done.has("taki_%d" % k):
			_fx_done["taki_%d" % k] = true
			var fo = Builder.rot(0, r * 0.8 - 62, a)
			Waterfalls.add(b.w(Vector3(fo.x, 0, fo.y)), 120.0, 40.0, a)
	LazyFx.g("VillageStyles").mist(b, 40, 60, r * 0.8, 2, 24, 44, rng, 0.22, Color(0.85, 0.97, 0.95))
	# ref: tacın arasından göle inen ışık huzmeleri + suyun yüzünde parıltılar
	var shafts = []
	for k in 26:
		var so = Builder.rot(0, rng.randf_range(30, 170), rng.randf() * 360.0)
		shafts.append(Vector3(so.x, rng.randf_range(70, 110), so.y))
	LazyFx.g("VillageStyles").light_shafts(b, shafts, 190.0, 14.0, rng, Color(0.82, 1.0, 0.92, 0.2))
	var glints = []
	for k in 220:
		var go = Builder.rot(0, rng.randf_range(IR + 2.0, LR - 4.0), rng.randf() * 360.0)
		glints.append(Vector3(go.x, wy + 0.25, go.y))
	LazyFx.g("VillageStyles").mist_points(b, glints, 2.0, rng, 0.75, Color(0.8, 1.0, 0.95))
	# lider evi (anime ref 'Village Head's Residence'): ahşap iki katlı, sivri pembe-kızıl çatılı kuleler, cephede 滝 levhası,
	# merdivenli çimenli tepe. Köy meclisi bu evde (KageHall.door).
	var hx = -96.0
	var hn = -262.0
	var hy = b._ground_off(hx, hn, 20.0).x
	b.box(Vector3(hx, hy + 1.0, hn), Vector3(30, 2.0, 20), Color(0.5, 0.47, 0.42))
	# 2026-12-05: kutu gövde + yapıştırma çatılar yerine elle 3B konak (taki_b/houses.gd head, ref'ten)
	load("res://scripts/world/taki_b/houses.gd").head(b, hx, hn, hy + 2.0)
	b.kanji(Vector3(hx, hy + 2.0 + 6.79, hn - 6.06), "滝", 1.3, Color(0.12, 0.12, 0.16), 0)
	for st in 4:   # ön merdiven
		b.box(Vector3(hx, hy + 1.6 - st * 0.5, hn - 11.0 - st * 0.8), Vector3(5.0, 0.3, 0.8), Color(0.62, 0.6, 0.56))
	LazyFx.g("KageHall").door(b, hx, hn - 12.0, hy, "taki", "[F] Gir: Lider Evi (görevler, köy yönetimi)", 7.0)
	var keep := _site_clear(v)
	keep.append([hx, hn, 30.0])
	await _fill(b, r * 0.8, LR + 42.0, 26, "taki", rng, keep, 160)
	await _streets(b, v, "taki", rng)
	b.finish()


# ------------------------------------------------------------------ Yugakure: kaplıca kasabası, kayalarla çevrili havuzlar, fenerler
static func yu(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-02 YENİDEN (kaynak: Narutopedia Yugakure / Land of Hot Water + refs/yu/Yugakure.PNG): "savaşı unutmuş köy" —
	# her yanı kaplıca, köyün üstünde kalın buhar, her yerde kaplıca otelleri; giriş: yeşil, boynuz süslemeli kemer + "hoş geldiniz"
	# tabelası, kırmızı fenerler, yanında hediyelik dükkânı. Ülkenin iki ürünü: şifalı kaplıca suyu + patates (Konoha Shinden).
	# Köyün görmezden geldiği karanlık: kenarda gizli Jashin sunağı (Hidan buradan çıktı). Sur yok (barışçı köy).
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Yu")
	b.view_dist = 5000.0
	var rng = _rng(10)
	var r = float(v["r"])
	var keep := _site_clear(v)
	# --- MECLİS: büyük hamam-otel (Yu Yakuba), merkezde; uzun baca, ♨ levhası
	var hy: float = b._ground_off(0, 0, 18.0).x
	var yo0 = b.yoff
	b.yoff = hy
	LazyFx.g("VillageStyles").yu_house(b, 0, 0, 30.0, 20.0, 4, 0.0, rng)
	b.yoff = yo0
	b.cyl(Vector3(9.0, hy + 16.0, 4.0), 2.2, 22.0, Color(0.55, 0.32, 0.24), false, 12)
	b.box(Vector3(0, hy + 9.2, -8.6), Vector3(6.0, 2.4, 0.3), Color(0.95, 0.92, 0.84), 0, false)
	b.kanji(Vector3(0, hy + 9.2, -8.8), "湯ノ里", 1.4, Color(0.6, 0.12, 0.1), 0)
	if not _fx_done.has("yu_baca"):
		_fx_done["yu_baca"] = true
		Steam.add(b.w(Vector3(9.0, hy + 27.5, 4.0)))
	LazyFx.g("KageHall").door(b, 0.0, -9.5, hy, "yu", "[F] Gir: Yu Meclisi (lider, görevler)", 7.0)
	keep.append([0.0, 0.0, 34.0])
	# --- KAPLICA HAVUZLARI: taş kenarlı yükseltilmiş havuzlar (taban taşı çimeni örter), süt turkuaz su, bambu paravan, fener, buhar
	var pools := 0
	var tries := 0
	var milky := Color(0.5, 0.74, 0.72, 0.88)
	while pools < 12 and tries < 300:
		tries += 1
		var a := rng.randf() * TAU
		var rr := rng.randf_range(60.0, r * 0.7)
		var q := Vector2(sin(a), cos(a)) * rr
		var pr := rng.randf_range(7.0, 12.0)
		var ok := not _on_road(b, q.x, q.y, pr + 6.0)
		for k in keep:
			if q.distance_to(Vector2(float(k[0]), float(k[1]))) < float(k[2]) + pr + 4.0:
				ok = false
		if not ok:
			continue
		var gy: float = b._ground_off(q.x, q.y, pr).x
		var pa := rng.randf() * 360.0
		b.cyl(Vector3(q.x, gy + 0.2, q.y), pr * 2.0, 0.4, Color(0.32, 0.3, 0.28), true, 20)          # havuz tabanı
		LazyFx.g("VillageStyles").water(b, Vector3(q.x, gy + 0.62, q.y), Vector2(pr * 1.9, pr * 1.9), pa, milky)
		var nst := int(pr * 2.6)
		for j in nst:   # taş kenar (dışı yükseltilmiş): suyun kare kenarını örter
			var ja := TAU * j / nst
			var jo := Vector2(sin(ja), cos(ja)) * pr
			b.boulder(Vector3(q.x + jo.x, gy + 0.55, q.y + jo.y), Vector3(rng.randf_range(2.2, 3.6), rng.randf_range(1.2, 1.9), rng.randf_range(2.0, 3.2)), Color(0.5, 0.48, 0.45).darkened(rng.randf() * 0.18), j, true)
		for cx in [-1.0, 1.0]:   # su yüzeyinin kare köşelerini dış taş halkası örter
			for cz in [-1.0, 1.0]:
				var co := Vector2(cx, cz).rotated(deg_to_rad(-pa)) * pr * 0.85
				b.boulder(Vector3(q.x + co.x, gy + 0.5, q.y + co.y), Vector3(3.2, 1.4, 3.2), Color(0.46, 0.44, 0.42), 7, true)
		var so := Builder.rot(0, pr + 2.5, pa)   # bambu paravan (bir yanda)
		b.box(Vector3(q.x + so.x, gy + 1.3, q.y + so.y), Vector3(pr * 1.8, 2.6, 0.25), Color(0.66, 0.58, 0.34), pa)
		var k3 := -pr * 0.9
		while k3 < pr * 0.9:
			var bo := Builder.rot(k3, pr + 2.35, pa)
			b.box(Vector3(q.x + bo.x, gy + 1.3, q.y + bo.y), Vector3(0.12, 2.7, 0.3), Color(0.55, 0.48, 0.26), pa, false)
			k3 += 0.5
		for sx in [-1.0, 1.0]:
			var lo := Builder.rot(sx * (pr + 1.5), -1.0, pa)
			LazyFx.g("BuildFeatures")._build(b, {"t": "lantern", "x": q.x + lo.x, "y": q.y + lo.y, "g": gy, "yaw": pa}, rng)
		var key := "yu_p%d" % pools
		if not _fx_done.has(key):
			_fx_done[key] = true
			Steam.add(b.w(Vector3(q.x, gy + 0.8, q.y)))
		var mp := []
		for m in 10:
			var mo := Vector2(sin(rng.randf() * TAU), cos(rng.randf() * TAU)) * rng.randf() * pr * 0.8
			mp.append(Vector3(q.x + mo.x, gy + 1.4 + rng.randf() * 2.0, q.y + mo.y))
		LazyFx.g("VillageStyles").mist_points(b, mp, 5.0, rng, 0.3, Color(1.0, 1.0, 1.0))
		if pools == 0:
			b.interact(Vector3(q.x, gy, q.y - pr - 1.5), 6, "onsen", "[F] Kaplıcaya gir (tam iyileşme)")
		keep.append([q.x, q.y, pr + 5.0])
		pools += 1
		if pools % 4 == 0:
			await _yield()
	# --- GİRİŞ KEMERLERİ (ref): her kapı yolunda köyün girişinde; yeşil kemer, kıvrık boynuz süsleri, "ようこそ!! 温泉郷へ" tabelası,
	# iki yanda kırmızı fenerler; ilk kapının yanında hediyelik dükkânı (おみやげ, kırmızı bez afişler)
	var gates: Array = v.get("gates", [])
	var grn := Color(0.26, 0.4, 0.3)
	for gi in gates.size():
		var ga := float(gates[gi])
		var gd: float = r * 0.9
		var gp := Builder.rot(0, gd, ga)
		var gy2: float = b._ground_off(gp.x, gp.y, 6.0).x
		var gyaw := ga + 180.0
		var GP := func(lx: float, ly: float, ln: float) -> Vector3:
			var o := Builder.rot(lx, ln, gyaw)
			return Vector3(gp.x + o.x, gy2 + ly, gp.y + o.y)
		for sx in [-1.0, 1.0]:
			b.box(GP.call(sx * 6.0, 4.5, 0), Vector3(1.1, 9.0, 1.1), grn.darkened(0.15), gyaw)
			b.box(GP.call(sx * 6.0, 0.3, 0), Vector3(1.8, 0.6, 1.8), Color(0.45, 0.42, 0.38), gyaw)
			for q4 in 4:   # kıvrık boynuz süsü (yukarı-dışa kıvrılan dilimler)
				var t4 := float(q4) / 3.0
				b.box(GP.call(sx * (7.2 + t4 * 1.2), 10.4 + t4 * 1.8, 0), Vector3(0.5, 1.2, 0.4), grn.lightened(0.1), gyaw, false, Vector3(0, 0, -sx * (20.0 + t4 * 40.0)))
			var lp: Vector3 = GP.call(sx * 4.6, 7.2, -0.6)
			b.sphere(lp, Vector3(0.7, 1.0, 0.7), Color(0.996, 0.302, 0.302), 8)
		b.box(GP.call(0, 9.4, 0), Vector3(15.0, 0.9, 1.6), grn, gyaw, false, Vector3(0, 0, 0))     # üst kiriş (kemer)
		b.box(GP.call(0, 10.2, 0), Vector3(13.0, 0.6, 1.2), grn.darkened(0.1), gyaw, false)
		for q5 in 7:   # tepe dikenleri
			b.box(GP.call(-3.0 + q5 * 1.0, 10.9, 0), Vector3(0.2, 0.9, 0.2), grn.lightened(0.15), gyaw, false)
		b.box(GP.call(0, 7.6, -0.2), Vector3(7.6, 2.4, 0.3), Color(0.55, 0.44, 0.3), gyaw, false)   # tabela
		b.kanji(GP.call(0, 8.2, -0.4), "ようこそ温泉郷へ", 0.55, Color(0.15, 0.1, 0.06), gyaw)
		b.kanji(GP.call(0, 7.2, -0.4), "隠れ湯の里", 0.7, Color(0.15, 0.1, 0.06), gyaw)
		if gi == 0:   # hediyelik dükkânı
			var sp2: Vector3 = GP.call(10.0, 0, 6.0)
			var syo = b.yoff
			b.yoff = gy2
			LazyFx.g("VillageStyles").yu_house(b, sp2.x, sp2.z, 10.0, 8.0, 3, gyaw + 90.0, rng)
			b.yoff = syo
			for q6 in 3:
				b.box(GP.call(8.2, 1.6, 2.0 + q6 * 1.2), Vector3(0.1, 2.4, 0.7), Color(0.8, 0.14, 0.12), gyaw, false)
		keep.append([gp.x, gp.y, 12.0])
	await _yield()
	# --- PATATES TARLALARI (köy kenarı): sıra sıra tümsekler + yeşil yapraklar
	for f in 3:
		var fa := rng.randf() * TAU
		var fq: Vector2 = Vector2(sin(fa), cos(fa)) * r * rng.randf_range(0.72, 0.84)
		if _on_road(b, fq.x, fq.y, 22.0):
			continue
		var fy: float = b._ground_off(fq.x, fq.y, 14.0).x
		var fyaw := rng.randf() * 180.0
		for row in 10:
			var ro := Builder.rot(-12.0 + row * 2.6, 0, fyaw)
			b.box(Vector3(fq.x + ro.x, fy + 0.2, fq.y + ro.y), Vector3(1.2, 0.4, 22.0), Color(0.42, 0.3, 0.2), fyaw)
			for pl in 9:
				var po := Builder.rot(-12.0 + row * 2.6, -10.0 + pl * 2.5, fyaw)
				b.sphere(Vector3(fq.x + po.x, fy + 0.55, fq.y + po.y), Vector3(0.9, 0.5, 0.9), Color(0.3, 0.5, 0.24), 6)
		keep.append([fq.x, fq.y, 20.0])
	# --- GİZLİ JASHIN SUNAĞI (Narutopedia / Sasuke Shinden: köy Jashin'cileri görmezden geldi; Hidan Yugakure'den): köyün en
	# kenarında kayaların arasında taş levha, üstünde kan kırmızısı daire + ters üçgen, önünde kurumuş kan lekesi
	var ja := float(gates[0]) + 120.0 if not gates.is_empty() else 300.0
	var jq := Builder.rot(0, r * 0.9, ja)
	var jy: float = b._ground_off(jq.x, jq.y, 6.0).x
	var jyaw := ja + 180.0
	for k4 in 6:
		var co := Builder.rot(rng.randf_range(-7.0, 7.0), rng.randf_range(2.0, 7.0), jyaw)
		b.boulder(Vector3(jq.x + co.x, jy + 1.0, jq.y + co.y), Vector3(rng.randf_range(4.0, 7.0), rng.randf_range(3.0, 5.0), rng.randf_range(4.0, 6.0)), Color(0.4, 0.38, 0.36), 20 + k4, true)
	var JP := func(lx: float, ly: float, ln: float) -> Vector3:
		var o := Builder.rot(lx, ln, jyaw)
		return Vector3(jq.x + o.x, jy + ly, jq.y + o.y)
	b.box(JP.call(0, 1.4, 0), Vector3(3.0, 2.8, 0.5), Color(0.36, 0.35, 0.34), jyaw)
	var red := Color(0.5, 0.06, 0.06)
	for q7 in 20:   # daire
		var aa := TAU * q7 / 20.0
		b.box(JP.call(sin(aa) * 1.0, 1.5 + cos(aa) * 1.0, -0.27), Vector3(0.22, 0.22, 0.04), red, jyaw, false, Vector3(0, 0, -rad_to_deg(aa)))
	for e in [[Vector2(-0.85, 2.0), Vector2(0.85, 2.0)], [Vector2(0.85, 2.0), Vector2(0, 0.55)], [Vector2(0, 0.55), Vector2(-0.85, 2.0)]]:   # ters üçgen
		var m: Vector2 = (e[0] + e[1]) * 0.5
		var dv: Vector2 = e[1] - e[0]
		b.box(JP.call(m.x, m.y, -0.28), Vector3(dv.length(), 0.16, 0.04), red, jyaw, false, Vector3(0, 0, rad_to_deg(atan2(dv.y, dv.x))))
	b.box(JP.call(0.3, 0.03, -1.6), Vector3(2.2, 0.02, 1.6), Color(0.32, 0.05, 0.05), jyaw + 20.0, false)
	b.interact(JP.call(0, 0, -2.0), 3.5, "plaque", "[F] Kayaların arasındaki sunak", {"title": "Jashin Sunağı", "text": "Taşa kanla çizilmiş bir daire ve ters üçgen. Yugakure savaşı unuttuğunu söyler; ama bazı köylüler geceleri buraya gelir. Köyün bunu görmezden geldiği söylenir: zor konulardan kaçmak, bu köyün eski huyu."})
	keep.append([jq.x, jq.y, 14.0])
	# --- köyün havası: alçak, kalın buhar (köyün her yanında)
	LazyFx.g("VillageStyles").mist(b, 70, 20, r * 0.85, 1, 6, 30, rng, 0.26, Color(1.0, 0.98, 0.95))
	await _fill(b, r * 0.85, 46.0, 26, "yu", rng, keep, 150)
	await _streets(b, v, "yu", rng)
	b.finish()


## ------------------------------------------------------------------ Shimogakure (2026-12-02; kaynak yok — Narutopedia: Ayaz Ülkesi,
## Shimogakure no Jutsu = havayı dondurup kırağı sisinde görünmez olma; Itachi Shinden: Konoha ile ittifak görüşmesi kanla bitti):
## kırağılı ova üstünde taş-ahşap evler, köyün ortasında liderin uzun meclis evi + önünde kırık antlaşma taşı, doğuda donmuş gölet
## (çatlak buz + kırağı kristalleri), kırağı tutmuş çam ve köknarlar, yerde süzülen soğuk mavi-beyaz kırağı sisi. Sur yok.
static func shimo(parent: Node3D, v: Dictionary) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Shimo")
	b.view_dist = 5000.0
	var rng = _rng(hash("shimo"))
	var r = float(v["r"])
	var keep := _site_clear(v)
	# --- MECLİS UZUN EVİ: taş kaide, koyu ahşap, iki kademeli kırağılı çatı, önünde sundurma; KageHall kapısı
	var hy: float = b._ground_off(0, 0, 20.0).x
	var tar := Color(0.24, 0.2, 0.18)
	var stone := Color(0.5, 0.52, 0.55)
	var frost := Color(0.86, 0.92, 0.98)
	b.box(Vector3(0, hy + 0.6, 0), Vector3(36, 1.2, 20), stone.darkened(0.1))
	b.box(Vector3(0, hy + 4.2, 0), Vector3(32, 6.0, 16), tar)
	for sx in [-1.0, 1.0]:
		var k := -15.0
		while k <= 15.0:
			b.box(Vector3(k, hy + 4.2, sx * 8.05), Vector3(0.3, 6.0, 0.12), tar.darkened(0.3), 0, false)
			k += 2.5
	b.roof(Vector3(0, hy + 7.2, 0), Vector3(35, 6.0, 19), Color(0.22, 0.24, 0.28))
	b.roof(Vector3(0, hy + 7.4, 0), Vector3(35.2, 6.0, 19.2), frost)
	b.box(Vector3(0, hy + 13.6, 0), Vector3(14, 3.0, 8), tar)
	b.roof(Vector3(0, hy + 15.1, 0), Vector3(16, 3.2, 10), frost)
	b.box(Vector3(0, hy + 3.4, -10.4), Vector3(12, 0.3, 4.6), tar, 0, false)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 5.6, hy + 1.7, -12.4), Vector3(0.5, 3.4, 0.5), tar.darkened(0.2))
	b.box(Vector3(0, hy + 3.7, -10.4), Vector3(12.4, 0.1, 4.8), frost, 0, false)
	b.box(Vector3(0, hy + 5.6, -8.15), Vector3(4.0, 1.4, 0.2), Color(0.9, 0.92, 0.95), 0, false)
	b.kanji(Vector3(0, hy + 5.6, -8.3), "霜", 1.2, Color(0.2, 0.3, 0.42), 0)
	for k2 in 8:   # sundurma saçağı buz sarkıtları
		var wi = b.w(Vector3(-5.2 + k2 * 1.5, hy + 3.0, -12.6))
		b._mb(wi).add("cone", wi, Vector3(0.2, 0.9, 0.2), Color(0.8, 0.9, 1.0), Vector3(180, 0, 0), 5)
	LazyFx.g("KageHall").door(b, 0.0, -13.5, hy, "shimo", "[F] Gir: Shimo Meclisi (lider, görevler)", 7.0)
	# kırık antlaşma taşı (Itachi Shinden): ikiye çatlamış dikili taş, üstünde silinmiş iki köy işareti
	var tq := Vector2(-12.0, -22.0)
	var ty: float = b._ground_off(tq.x, tq.y, 3.0).x
	b.box(Vector3(tq.x - 0.5, ty + 1.2, tq.y), Vector3(1.0, 2.4, 0.6), stone.darkened(0.15), 0, true, Vector3(0, 0, 6))
	b.box(Vector3(tq.x + 0.55, ty + 0.9, tq.y), Vector3(1.0, 1.8, 0.6), stone.darkened(0.2), 0, true, Vector3(0, 0, -9))
	b.box(Vector3(tq.x + 1.6, ty + 0.25, tq.y - 0.4), Vector3(0.9, 0.5, 0.7), stone.darkened(0.2), 30)
	b.kanji(Vector3(tq.x - 0.5, ty + 1.7, tq.y - 0.32), "盟", 0.55, Color(0.25, 0.25, 0.28), 0)
	b.interact(Vector3(tq.x, ty, tq.y - 1.6), 3.0, "plaque", "[F] Çatlak taş", {"title": "Kırık Antlaşma Taşı", "text": "Bir zamanlar Ateş Ülkesi ile ittifak için dikilmiş taş. Görüşme yapılamadı; elçiler birbirine kılıç çekti, kar kanla kırmızıya döndü. Taşı kimse onarmadı. Shimo halkı der ki: kırağı her şeyi örter, ama hiçbir şeyi unutturmaz."})
	keep.append([0.0, 0.0, 36.0])
	keep.append([tq.x, tq.y, 6.0])
	await _yield()
	# --- DONMUŞ GÖLET: çatlak buz yüzeyi, kenarda kar, buz kristali kümeleri
	var pa := deg_to_rad(float((v.get("gates", [90.0]) as Array)[0]) + 100.0)
	var pq: Vector2 = Vector2(sin(pa), cos(pa)) * r * 0.42
	for t2 in 16:
		if not _on_road(b, pq.x, pq.y, 46.0):
			break
		pq = pq.rotated(0.18)
	var py: float = b._ground_off(pq.x, pq.y, 30.0).x
	b.cyl(Vector3(pq.x, py + 0.08, pq.y), 64.0, 0.16, Color(0.72, 0.84, 0.9), true, 28)
	b.cyl(Vector3(pq.x, py + 0.12, pq.y), 56.0, 0.04, Color(0.82, 0.9, 0.96), false, 28)
	for k3 in 22:   # çatlaklar
		var ca := rng.randf() * TAU
		var cl := rng.randf_range(4.0, 14.0)
		var cc := Vector2(sin(ca), cos(ca)) * rng.randf_range(0.0, 22.0)
		b.box(Vector3(pq.x + cc.x, py + 0.17, pq.y + cc.y), Vector3(0.08, 0.02, cl), Color(0.55, 0.68, 0.76), rng.randf() * 180.0, false)
	for k4 in 34:   # kenar karı
		var ea := TAU * k4 / 34.0
		var eo := Vector2(sin(ea), cos(ea)) * rng.randf_range(31.0, 34.0)
		b.dome(Vector3(pq.x + eo.x, py, pq.y + eo.y), rng.randf_range(3.0, 6.0), rng.randf_range(0.5, 1.2), Color(0.93, 0.96, 1.0), 10)
	for k5 in 7:   # buz kristali kümeleri (kırağı: altıgen dikenler)
		var xa := rng.randf() * TAU
		var xo := Vector2(sin(xa), cos(xa)) * rng.randf_range(8.0, 26.0)
		for q in 5:
			var hh := rng.randf_range(1.0, 3.4)
			var wi2 = b.w(Vector3(pq.x + xo.x + rng.randf_range(-0.8, 0.8), py + hh * 0.5, pq.y + xo.y + rng.randf_range(-0.8, 0.8)))
			b._mb(wi2).add("cone", wi2, Vector3(0.6, hh, 0.6), Color(0.78, 0.9, 1.0), Vector3(rng.randf_range(-25, 25), rng.randf() * 360.0, rng.randf_range(-25, 25)), 6)
	keep.append([pq.x, pq.y, 40.0])
	# --- köyün havası: yerde süzülen kırağı sisi (Shimogakure no Jutsu), uçuşan buz parıltısı
	LazyFx.g("VillageStyles").mist(b, 90, 10, r * 0.95, 0, 4, 34, rng, 0.3, Color(0.86, 0.92, 1.0))
	var gl := []
	for k7 in 160:
		var ga := rng.randf() * TAU
		var gq: Vector2 = Vector2(sin(ga), cos(ga)) * rng.randf_range(10.0, r * 0.9)
		gl.append(Vector3(gq.x, b._ground_off(gq.x, gq.y, 1.0).x + rng.randf_range(0.5, 6.0), gq.y))
	LazyFx.g("VillageStyles").mist_points(b, gl, 0.4, rng, 0.8, Color(0.9, 0.96, 1.0))
	await _fill(b, r * 0.85, 48.0, 26, "shimo", rng, keep, 130)
	await _streets(b, v, "shimo", rng)
	# --- KIRAĞILI ÇAM / KÖKNAR korusu (köy içinde, yol ve yapı dışı)
	var trees := 0
	var tt := 0
	while trees < 140 and tt < 900:
		tt += 1
		var a6 := rng.randf() * TAU
		var q6: Vector2 = Vector2(sin(a6), cos(a6)) * rng.randf_range(40.0, r * 0.95)
		if _on_road(b, q6.x, q6.y, 6.0):
			continue
		var bad := false
		for k in keep:
			if q6.distance_to(Vector2(float(k[0]), float(k[1]))) < float(k[2]) + 4.0:
				bad = true
				break
		for gx in range(-1, 2):   # evlerin içine / çatısına dikilmesin (Builder.tree ile aynı ızgara denetimi)
			for gz in range(-1, 2):
				for h in b.house_grid.get(Vector2i(floori(q6.x / 32.0) + gx, floori(q6.y / 32.0) + gz), []):
					if Vector2(q6.x - float(h[0]), q6.y - float(h[1])).length() < maxf(float(h[2]), float(h[3])) * 0.5 + 3.5:
						bad = true
		if bad:
			continue
		var g6: float = b._ground_off(q6.x, q6.y, 2.0).x
		b.pack_mesh(AnimeTree.mesh("fir" if rng.randf() < 0.6 else "pine", "frost", rng.randi() % 4), Vector3(q6.x, g6, q6.y), rng.randf() * 360.0, rng.randf_range(0.9, 1.4), 1.0)
		trees += 1
	await _yield()
	b.finish()


static func small_town(parent: Node3D, v: Dictionary, style: String) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], v["id"])
	var rng = _rng(hash(v["id"]))
	b.house(0, 0, 30, 20, 2, 0, style, rng)
	b.interact(Vector3(0, 0, -16), 7, "mission_board", "[F] Köy Meclisi (görevler)")
	if style == "snow":
		for k in 40:
			var a = rng.randf() * TAU
			var rr = rng.randf_range(20, float(v["r"]) * 0.8)
			b.dome(Vector3(rr * sin(a), -0.2, rr * cos(a)), rng.randf_range(4, 12), rng.randf_range(0.6, 1.6), Color(0.95, 0.97, 1.0), 10)
	await _fill(b, float(v["r"]) * 0.8, 40, 22, style, rng, [[0, 0, 25]], 200)
	b.finish()


# ------------------------------------------------------------------ Tanigakure: dev kanyon duvarlarına oyulmuş
static func tani(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-02 YENİDEN (Narutopedia: Nehirler Ülkesi'nin "vadilerde gizlenen" köyü; ateşkesten iki hafta sonra Kagerō köyünü
	# pusuya düşürüp yok etti — kaynak görseli yok): iki yanda kumtaşı kanyon duvarları ve duvarlara oyulmuş kat kat evler (ahşap
	# yürüme yolları + merdivenlerle bağlı), vadinin tabanında nehir (Game._tani_patch), ahşap köprüler, su çarkları, toprak renkli
	# vadi evleri; batı duvarına oyulmuş meclis cephesi; girişte Kagerō baskınını anlatan "zafer" taşı. Sur yok (kanyon korur).
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Tani")
	b.view_dist = 5000.0
	var rng = _rng(11)
	var L: float = float(v["r"]) * 1.6
	var RX: float = Game.TANI_RIVER_X
	var RW: float = Game.TANI_RIVER_HW
	var wy: float = Game.tani_water - b.origin.y
	var tim := Color(0.36, 0.25, 0.16)
	var sand := Color(0.62, 0.48, 0.35)
	# --- kanyon (2026-12-05 baştan, elle 3B): katmanlı kumtaşı duvar, kat kat kaya sekileri, sekilerde kaya evleri, oyma merdivenler
	await load("res://scripts/world/tani_b/canyon.gd").build(b, L)
	if not is_instance_valid(b.root):
		return
	await _yield()
	# --- nehir: su yüzeyi, kıyıda taşlar, ahşap köprüler (yollar setle geçer), su çarkları
	LazyFx.g("VillageStyles").water(b, Vector3(RX, wy, 0), Vector2(RW * 2.0 + 2.0, L * 0.92), 0.0, Color(0.26, 0.46, 0.5, 0.86))
	for side in [-1.0, 1.0]:
		var q2 := -L * 0.45
		while q2 < L * 0.45:
			if not _on_road(b, RX + side * (RW + 1.0), q2, 5.0):
				b.boulder(Vector3(RX + side * (RW + rng.randf_range(0.0, 1.5)), wy + 0.3, q2), Vector3(rng.randf_range(1.5, 3.0), rng.randf_range(0.8, 1.6), rng.randf_range(1.5, 3.0)), Color(0.5, 0.47, 0.42).darkened(rng.randf() * 0.15), int(q2) % 12, true)
			q2 += rng.randf_range(3.0, 7.0)
	var bn := -L * 0.4
	while bn < L * 0.42:
		if not _on_road(b, RX, bn, 10.0):
			for k3 in 9:   # hafif kemerli ahşap köprü
				var t3 := float(k3) / 8.0
				var bx3 := RX - RW - 2.0 + t3 * (RW * 2.0 + 4.0)
				b.box(Vector3(bx3, wy + 1.3 + sin(t3 * PI) * 1.0, bn), Vector3((RW * 2.0 + 4.0) / 8.0 + 0.1, 0.3, 3.0), tim.lightened(0.08), 0, true, Vector3(0, 0, -cos(t3 * PI) * 14.0))
			for sz in [-1.0, 1.0]:
				b.box(Vector3(RX, wy + 2.8, bn + sz * 1.45), Vector3(RW * 2.0 + 2.0, 0.12, 0.12), tim, 0)
				for k4 in 6:
					b.box(Vector3(RX - RW + k4 * RW * 0.4, wy + 2.2, bn + sz * 1.45), Vector3(0.12, 1.2, 0.12), tim, 0, false)
		bn += 110.0
	for k5 in 4:   # su çarkı: nehir kıyısında, çarkın alt kanatları suda
		var wn := -L * 0.33 + k5 * L * 0.22
		if _on_road(b, RX + RW + 2.0, wn, 10.0):
			continue
		var wx := RX + RW - 0.5
		var c0 := Vector3(wx, wy + 2.6, wn)
		b.disc(c0 + Vector3(-0.6, 0, 0), 6.0, 0.25, tim, 90.0, 18)
		b.disc(c0 + Vector3(0.6, 0, 0), 6.0, 0.25, tim, 90.0, 18)
		for k6 in 12:
			var aa := TAU * k6 / 12.0
			b.box(c0 + Vector3(0, sin(aa) * 2.8, cos(aa) * 2.8), Vector3(1.4, 0.12, 0.9), tim.lightened(0.1), 0, false, Vector3(rad_to_deg(aa), 0, 0))
		b.cyl(c0 + Vector3(2.0, 0, 0), 0.5, 4.0, tim.darkened(0.2), false, 8, -1.0)
		var yo2 = b.yoff
		b.yoff = b._ground_off(wx + 9.0, wn, 6.0).x
		LazyFx.g("VillageStyles").tani_house(b, wx + 9.0, wn, 10.0, 9.0, 2, 90.0, rng)
		b.yoff = yo2
	await _yield()
	# --- MECLİS: batı kanyon duvarına oyulmuş cephe (kalın taş sütunlar, ahşap balkon, büyük kapı), önünde basamaklar
	var hx := -88.0
	var hy: float = b._ground_off(hx + 10.0, 0.0, 6.0).x
	b.box(Vector3(hx - 8.0, hy + 11.0, 0), Vector3(16.0, 22.0, 34.0), sand.darkened(0.05))
	for cn in [-13.0, -8.3, -3.7, 3.7, 8.3, 13.0]:   # kapı (n ±2.5) önü boş (2026-12-05 yarov.png: ortadaki sütun kapıyı ikiye bölüyordu)
		b.box(Vector3(hx + 0.4, hy + 7.0, cn), Vector3(2.0, 14.0, 2.0), sand.lightened(0.08))
		b.box(Vector3(hx + 0.4, hy + 14.3, cn), Vector3(2.6, 0.6, 2.6), sand.darkened(0.12))
	b.box(Vector3(hx + 0.6, hy + 15.0, 0), Vector3(2.4, 1.2, 30.0), sand.darkened(0.08))
	b.box(Vector3(hx - 0.1, hy + 3.6, 0), Vector3(0.4, 7.2, 5.0), LazyFx.g("VillageStyles").DARK, 0, false)
	b.box(Vector3(hx + 2.0, hy + 9.0, 0), Vector3(3.0, 0.3, 26.0), tim)       # balkon
	b.box(Vector3(hx + 3.4, hy + 9.8, 0), Vector3(0.14, 0.14, 26.0), tim.lightened(0.1), 0, false)
	b.box(Vector3(hx + 0.8, hy + 18.0, 0), Vector3(0.3, 3.0, 6.0), Color(0.92, 0.88, 0.76), 0, false)
	b.kanji(Vector3(hx + 1.0, hy + 18.0, 0), "谷", 2.2, Color(0.3, 0.16, 0.1), 270.0)
	for st in 4:
		b.box(Vector3(hx + 2.0 + st * 0.8, hy + 0.15 - st * 0.0, 0), Vector3(0.8, 0.3 + (3 - st) * 0.3, 10.0), sand.darkened(0.1))
	LazyFx.g("KageHall").door(b, hx + 4.5, 0.0, hy, "tani", "[F] Gir: Tani Meclisi (lider, görevler)", 7.0)
	# --- KAGERŌ TAŞI (Narutopedia): girişte dikili taş; Tani'nin gözünde zafer, okuyanın gözünde ihanet
	var gq := Vector2(-22.0, -L * 0.4)
	var gy: float = b._ground_off(gq.x, gq.y, 3.0).x
	b.box(Vector3(gq.x, gy + 1.8, gq.y), Vector3(1.4, 3.6, 0.7), Color(0.45, 0.42, 0.38))
	b.box(Vector3(gq.x, gy + 0.2, gq.y), Vector3(2.4, 0.4, 1.6), Color(0.4, 0.38, 0.35))
	b.kanji(Vector3(gq.x, gy + 2.2, gq.y - 0.37), "陽\n炎", 0.6, Color(0.2, 0.16, 0.14), 0)
	b.interact(Vector3(gq.x, gy, gq.y - 1.8), 3.0, "plaque", "[F] Dikili taş", {"title": "Kagerō Taşı", "text": "\"Kagerō köyü burada sona erdi.\" Tani'nin yaşlıları bu taşı zafer diye diker. Ama herkes bilir: Kagerō, Konoha ile ateşkes imzalayalı iki hafta olmuştu; baskın gece yapıldı. Kurtulan tek kişi o gün Konoha'daydı."})
	await _yield()
	_shop_row(b, "tani", rng, 40.0)   # dükkânlar + oyuncu evi (vadi ekseni boyunca)
	# --- vadi tabanında evler: caddenin iki yanında (nehir, meclis ve köy yapılarının avlusu dışında)
	var tsites := {}
	var bsites: Dictionary = LazyFx.g("BuildVillageStory")._sites(v)
	for sk in bsites:
		tsites[sk] = (bsites[sk] as Vector2) - Vector2(float(v["x"]), float(v["y"]))
	var k2 = 0
	for sx in [-1.0, 1.0]:
		for row in 2:
			var nn = -L * 0.42
			while nn < L * 0.42:
				var hx2 = sx * (34.0 + row * 24.0) + rng.randf_range(-2.0, 2.0)
				var ww = rng.randf_range(10.0, 14.0)
				var near_river: bool = absf(hx2 - RX) < RW + 10.0
				var near_hall: bool = sx < 0.0 and absf(nn) < 30.0
				var near_site := false   # akademi / hastane / antrenman... avlusuna ev girmez (2026-12-05: akademi ve hastane kapısının önünde ev)
				for sk in tsites:
					if Vector2(hx2, nn).distance_to(tsites[sk]) < float(LazyFx.g("BuildVillageStory").CLEAR[sk]) * 0.75 + ww * 0.5:
						near_site = true
				if not near_river and not near_hall and not near_site:
					b.house(hx2, nn, ww, rng.randf_range(8.0, 11.0), [2, 2, 3].pick_random(), 90.0 * sx, "tani", rng)
					k2 += 1
					if k2 % 10 == 0:
						await _yield()
						if not is_instance_valid(b.root):
							return
				nn += ww + rng.randf_range(4.0, 9.0) + (8.0 if rng.randf() < 0.18 else 0.0)
	# vadi havası: nehirden yükselen alçak sis, toz
	LazyFx.g("VillageStyles").mist(b, 40, 10, L * 0.45, 0, 4, 30, rng, 0.18, Color(0.95, 0.92, 0.86))
	b.finish()


# ------------------------------------------------------------------ Dalga Ülkesi kasabası: denize uzanan kazık evler, iskeleler, Büyük Köprü
static func nami(parent: Node3D, v: Dictionary) -> void:
	# 2026-12-02 YENİDEN (ref refs/nami/*.png + Narutopedia Land of Waves): Dalga Ülkesi'nin ninja köyü YOKTUR (kanon) — sıradan,
	# Gatō'nun deniz yolunu kesmesiyle yoksullaşmış, Büyük Naruto Köprüsü ile kurtulmuş balıkçı kasabası. Sık, pas kırmızısı kiremit
	# çatılı tahta evler, ortada çok katlı pagoda kulesi, kıyıda kazık evler + iskeleler, limanda balıkçı tekneleri, balık kurutma
	# sehpaları, iskele ucunda deniz feneri, Gatō Şirketi'nin terk edilmiş deposu, köprünün başında levhalı kapı, denizden gelen sis.
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Nami")
	b.view_dist = 5000.0
	var rng = _rng(12)
	var r = float(v["r"])
	var keep := []
	# denizin olduğu yönü bul (en alçak kıyı)
	var sea_a: float = 0.0
	var lowest = 1e9
	for k in 24:
		var a = 360.0 * k / 24.0
		for dd in [r * 1.2, r * 2.0, r * 3.0, r * 4.5, r * 6.0]:
			var o = Builder.rot(0, dd, a)
			var g = b._ground_off(o.x, o.y, 1.0).x
			if g < lowest:
				lowest = g
				sea_a = a
	var shore: float = -1.0
	for k in 140:
		var o = Builder.rot(0, r * 0.6 + k * 30.0, sea_a)
		if b._ground_off(o.x, o.y, 1.0).x < -1.5:
			shore = r * 0.6 + k * 30.0 - 30.0
			break
	if OS.has_environment("DBG_NAMI"):
		print("NAMI shore=%.0f sea_a=%.0f" % [shore, sea_a])
	var tim := Color(0.36, 0.28, 0.22)
	var red := Color(0.62, 0.28, 0.2)
	# --- PAGODA KULESİ (ref): kasabanın ortasında beş katlı, kat kat kızıl saçaklı, tepede direk
	var py: float = b._ground_off(0, -40.0, 10.0).x
	for t in 5:
		var w := 11.0 - t * 1.6
		var ty := py + t * 5.2
		b.box(Vector3(0, ty + 2.2, -40.0), Vector3(w, 4.4, w), Color(0.82, 0.76, 0.64) if t % 2 == 0 else Color(0.74, 0.66, 0.54))
		b.roof(Vector3(0, ty + 4.4, -40.0), Vector3(w + 3.2, 1.6, w + 3.2), red)
		b.roof(Vector3(0, ty + 4.4, -40.0), Vector3(w + 3.2, 1.6, w + 3.2), red, 90.0)
	b.cyl(Vector3(0, py + 30.0, -40.0), 0.5, 6.0, Color(0.6, 0.5, 0.2), false, 6)
	for q in 5:
		b.disc(Vector3(0, py + 28.0 + q * 0.9, -40.0), 1.4 - q * 0.15, 0.12, Color(0.6, 0.5, 0.2), 0.0, 10)
	keep.append([0.0, -40.0, 14.0])
	# --- yoksul pazar sokağı: kasaba meydanında boş tezgâhlar, eğreti gölgelikler, boş kasalar
	b.interact(Vector3(0, 0, 0), 7, "mission_board", "[F] Kasaba Halkı (görevler)")
	for k in 10:
		var sa2 := TAU * k / 10.0
		var sp := Vector2(sin(sa2), cos(sa2)) * 22.0
		if _on_road(b, sp.x, sp.y, 4.0):
			continue
		var gy: float = b._ground_off(sp.x, sp.y, 3.0).x
		var syaw := rad_to_deg(sa2) + 180.0
		b.box(Vector3(sp.x, gy + 0.5, sp.y), Vector3(3.0, 1.0, 1.4), tim, syaw)
		for sx in [-1.0, 1.0]:
			var po := Builder.rot(sx * 1.4, 0.6, syaw)
			b.box(Vector3(sp.x + po.x, gy + 1.2, sp.y + po.y), Vector3(0.1, 2.4, 0.1), tim, syaw, false)
		b.box(Vector3(sp.x, gy + 2.4, sp.y), Vector3(3.4, 0.06, 2.0), [Color(0.7, 0.66, 0.56), Color(0.5, 0.56, 0.6), Color(0.62, 0.5, 0.4)][k % 3], syaw, false, Vector3(8, 0, 0))
		if k % 3 == 0:   # tezgâhta birkaç balık / boş kasalar
			for q in 3:
				var fo2 := Builder.rot(-0.8 + q * 0.8, 0, syaw)
				b.box(Vector3(sp.x + fo2.x, gy + 1.05, sp.y + fo2.y), Vector3(0.5, 0.08, 0.16), Color(0.66, 0.66, 0.62), syaw + 10.0 * q, false)
		else:
			b.box(Vector3(sp.x, gy + 1.15, sp.y), Vector3(0.8, 0.3, 0.6), Color(0.6, 0.48, 0.3), syaw, false)
	keep.append([0.0, 0.0, 28.0])
	await _fill(b, r * 0.6, 34.0, 20, "nami", rng, keep, 160)
	await _streets(b, v, "nami", rng)
	# kasaba üstünde denizden gelen sis (ref: ilk bölümler)
	LazyFx.g("VillageStyles").mist(b, 50, 10, r * 0.9, 1, 8, 34, rng, 0.22, Color(0.9, 0.94, 0.96))
	if shore < 0.0 or shore > 4400.0:
		b.finish()   # yakında deniz yok: kazık evler ve köprü kurulmaz
		return
	# --- kıyıda ve suyun üstünde kazık evler + yürüme iskeleleri
	for k in 30:
		var lx = -150.0 + (k % 10) * 32.0
		var ln = shore + 10.0 + int(k / 10) * 28.0
		var o = Builder.rot(lx, ln, sea_a)
		var g = b._ground_off(o.x, o.y, 6.0).y
		var deck = maxf(g, -1.0) + 2.6
		b.box(Vector3(o.x, deck, o.y), Vector3(13, 0.6, 13), Color(0.45, 0.38, 0.3), sea_a)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var po = Builder.rot(lx + 5.5 * sx, ln + 5.5 * sz, sea_a)
				b.cyl(Vector3(po.x, deck - 6.0, po.y), 0.7, 12.0, Color(0.32, 0.26, 0.2), false, 6)
		var yo = b.yoff
		b.yoff = deck + 0.3
		LazyFx.g("VillageStyles").nami_house(b, o.x, o.y, 10, 9, 2, sea_a + 180.0, rng)
		b.yoff = yo
		var wo = Builder.rot(lx, ln - 12.0, sea_a)
		b.box(Vector3(wo.x, deck, wo.y), Vector3(3, 0.4, 12), Color(0.45, 0.38, 0.3), sea_a)
		if k % 10 == 9:
			await _yield()
			if not is_instance_valid(b.root):
				return
	# --- LİMAN: balıkçı tekneleri (iskele dibinde), balık kurutma sehpaları, ağ yığınları
	for k in 12:
		var lx2 := 180.0 + (k % 6) * 14.0 - 40.0 + rng.randf_range(-3.0, 3.0)
		var ln2 := shore + 18.0 + float(k / 6) * 16.0
		var o2 := Builder.rot(lx2, ln2, sea_a)
		var byaw: float = sea_a + rng.randf_range(-20.0, 20.0)
		b.box(Vector3(o2.x, -0.1, o2.y), Vector3(2.6, 0.9, 8.0), Color(0.42, 0.34, 0.26), byaw)
		b.box(Vector3(o2.x, 0.4, o2.y), Vector3(2.2, 0.15, 7.2), Color(0.52, 0.42, 0.3), byaw, false)
		var bo := Builder.rot(0, 4.2, byaw)
		var bw2 = b.w(Vector3(o2.x + bo.x, 0.0, o2.y + bo.y))
		b._mb(bw2).add("cone", bw2, Vector3(2.6, 1.6, 2.6), Color(0.42, 0.34, 0.26), Vector3(90, -byaw, 0), 4)
		if k % 3 == 0:
			b.box(Vector3(o2.x, 2.6, o2.y), Vector3(0.15, 4.8, 0.15), tim, byaw, false)
	for k in 6:
		var o3 := Builder.rot(-60.0 + k * 22.0, shore - 14.0, sea_a)
		var gy3: float = b._ground_off(o3.x, o3.y, 3.0).x
		for sx in [-1.0, 1.0]:
			var po3 := Builder.rot(sx * 2.0, 0, sea_a)
			b.box(Vector3(o3.x + po3.x, gy3 + 1.0, o3.y + po3.y), Vector3(0.14, 2.0, 0.14), tim, sea_a, false)
		b.box(Vector3(o3.x, gy3 + 1.9, o3.y), Vector3(4.2, 0.08, 0.08), tim, sea_a, false)
		for q in 8:
			var fo3 := Builder.rot(-1.8 + q * 0.5, 0, sea_a)
			b.box(Vector3(o3.x + fo3.x, gy3 + 1.5, o3.y + fo3.y), Vector3(0.14, 0.7, 0.05), Color(0.7, 0.66, 0.58), sea_a, false)
	# --- GATŌ ŞİRKETİ'NİN TERK EDİLMİŞ DEPOSU (kanon: deniz ticaretini ele geçiren şirket): kıyıda büyük, kırık camlı depo
	var gq := Builder.rot(-260.0, shore - 30.0, sea_a)
	var gg: float = b._ground_off(gq.x, gq.y, 14.0).x
	b.box(Vector3(gq.x, gg + 5.0, gq.y), Vector3(30.0, 10.0, 18.0), Color(0.46, 0.44, 0.42), sea_a)
	b.roof(Vector3(gq.x, gg + 10.0, gq.y), Vector3(32.0, 3.5, 20.0), Color(0.34, 0.32, 0.32), sea_a)
	for q in 6:
		var wq := Builder.rot(-12.0 + q * 4.8, -9.05, sea_a)
		b.box(Vector3(gq.x + wq.x, gg + 6.5, gq.y + wq.y), Vector3(2.4, 1.6, 0.05), Color(0.14, 0.14, 0.15), sea_a, false)
		if q % 2 == 0:
			b.box(Vector3(gq.x + wq.x + 0.3, gg + 6.2, gq.y + wq.y), Vector3(0.8, 0.9, 0.06), Color(0.6, 0.66, 0.7), sea_a, false, Vector3(0, 0, 30))
	var dq := Builder.rot(0, -9.1, sea_a)
	b.box(Vector3(gq.x + dq.x, gg + 3.0, gq.y + dq.y), Vector3(6.0, 6.0, 0.1), Color(0.3, 0.26, 0.22), sea_a, false, Vector3(0, 0, 4))
	b.box(Vector3(gq.x + dq.x, gg + 8.6, gq.y + dq.y), Vector3(8.0, 1.2, 0.1), Color(0.8, 0.78, 0.7), sea_a, false)
	b.kanji(Vector3(gq.x + dq.x * 1.01, gg + 8.6, gq.y + dq.y * 1.01), "ガトーカンパニー", 0.7, Color(0.3, 0.1, 0.1), sea_a)
	var pq := Builder.rot(4.0, -12.0, sea_a)
	b.interact(Vector3(gq.x + pq.x, gg, gq.y + pq.y), 4.0, "plaque", "[F] Terk edilmiş depo", {"title": "Gatō Şirketi Deposu", "text": "Bir zamanlar bu kasabanın bütün deniz yolunu elinde tutan şirketin deposu. Gemiler yalnız onun izniyle çıkar, balıkçılar borca batardı; kasaba açlıktan kırılırken depo dolu dururdu. Köprü bitince ada nefes aldı. Şimdi kapısı kırık, içi fare dolu."})
	# --- Büyük Köprü: kıyıdan denize uzanan geniş köprü, ayaklar, kemer kirişleri; başında levhalı kapı (ref)
	var bl = 900.0
	var bs = shore - 40.0
	var mid = Builder.rot(180.0, bs + bl * 0.5, sea_a)
	b.box(Vector3(mid.x, 8, mid.y), Vector3(16, 1.6, bl), Color(0.62, 0.6, 0.57), sea_a)
	for sx in [-1.0, 1.0]:
		var ro = Builder.rot(180.0 + 7.6 * sx, bs + bl * 0.5, sea_a)
		b.box(Vector3(ro.x, 9.4, ro.y), Vector3(0.6, 1.4, bl), Color(0.5, 0.48, 0.45), sea_a, false)
	for k in 16:
		var po = Builder.rot(180.0, bs + k * bl / 15.0, sea_a)
		b.box(Vector3(po.x, -6, po.y), Vector3(12, 28, 6), Color(0.55, 0.53, 0.5), sea_a)
		if k % 3 == 0:
			for sx in [-1.0, 1.0]:
				var to = Builder.rot(180.0 + 8 * sx, bs + k * bl / 15.0, sea_a)
				b.box(Vector3(to.x, 15, to.y), Vector3(1.2, 12, 1.2), Color(0.45, 0.32, 0.22), sea_a, false)
			b.box(Vector3(po.x, 21, po.y), Vector3(20, 1.2, 1.6), Color(0.45, 0.32, 0.22), sea_a, false)
	var gate := Builder.rot(180.0, bs + 6.0, sea_a)
	for sx in [-1.0, 1.0]:
		var gp := Builder.rot(180.0 + 9.0 * sx, bs + 6.0, sea_a)
		b.box(Vector3(gp.x, 14.0, gp.y), Vector3(1.6, 12.0, 1.6), Color(0.5, 0.36, 0.24), sea_a)
	b.box(Vector3(gate.x, 20.4, gate.y), Vector3(21.0, 1.4, 2.0), Color(0.5, 0.36, 0.24), sea_a)
	b.roof(Vector3(gate.x, 21.1, gate.y), Vector3(23.0, 1.8, 3.0), red, sea_a)
	b.box(Vector3(gate.x, 18.6, gate.y), Vector3(9.0, 1.8, 0.3), Color(0.9, 0.86, 0.74), sea_a, false)
	b.kanji(Vector3(gate.x, 18.6, gate.y), "ナルト大橋", 1.1, Color(0.2, 0.12, 0.1), sea_a + 180.0)
	b.interact(Vector3(gate.x, 8.8, gate.y), 5.0, "plaque", "[F] Köprünün levhası", {"title": "Naruto Ōhashi", "text": "Adayı karaya bağlayan büyük köprü. Kasaba onu yapan yaşlı ustanın inadı ve onu koruyan ninjaların cesaretiyle bitirdi; adını da kasabaya umut getiren bir çocuktan aldı. Köprü bitince deniz yolunun zinciri koptu."})
	# iskele ucunda deniz feneri (ref)
	var lq := Builder.rot(60.0, shore + 120.0, sea_a)
	b.box(Vector3(lq.x, 1.6, lq.y), Vector3(8.0, 1.0, 8.0), Color(0.5, 0.48, 0.45), sea_a)
	b.cyl(Vector3(lq.x, 9.0, lq.y), 3.2, 14.0, Color(0.92, 0.9, 0.86), true, 12)
	b.cyl(Vector3(lq.x, 16.6, lq.y), 3.8, 1.0, red, false, 12)
	b.cyl(Vector3(lq.x, 18.0, lq.y), 2.4, 2.0, Color(1.0, 0.85, 0.5), false, 10)
	b.cone(Vector3(lq.x, 20.0, lq.y), 3.4, 2.2, red, 12)
	var lw := Builder.rot(60.0, shore + 60.0, sea_a)
	b.box(Vector3(lw.x, 1.4, lw.y), Vector3(3.0, 0.4, 120.0), Color(0.45, 0.38, 0.3), sea_a)
	b.finish()


static func uzushio(parent: Node3D, v: Dictionary) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Uzushio")
	var rng = _rng(13)
	var r = float(v["r"])
	# ref (anime Uzushio harabeleri): yıkık bina kabukları (kırık üst kenarlı duvarlar), devrik sütunlar ve yüzüne
	# girdap (渦) oyulmuş dev eğik taş levhalar
	var ruin = Color(0.6, 0.5, 0.42)
	for k in 46:
		var a = rng.randf() * TAU
		var rr = rng.randf_range(30, r * 0.85)
		var cx = rr * sin(a)
		var cn = rr * cos(a)
		var yaw = rng.randf() * 180.0
		var ww = rng.randf_range(10, 22)
		var dd = rng.randf_range(8, 16)
		var hh = rng.randf_range(6, 16)
		var col = ruin.darkened(rng.randf_range(0.0, 0.18))
		for side in 4:   # dört duvar, her biri kırık parçalardan (bazıları tamamen yıkık)
			if rng.randf() < 0.3:
				continue
			var along = ww if side % 2 == 0 else dd
			var segs = int(along / 2.5)
			for j in segs:
				var sh = hh * rng.randf_range(0.25, 1.0) * (1.0 - 0.5 * absf(float(j) / segs - 0.5))
				var lx = -along * 0.5 + (j + 0.5) * along / segs
				var o = Builder.rot(lx, (dd if side % 2 == 0 else ww) * 0.5 * (1 if side < 2 else -1), yaw + (0.0 if side % 2 == 0 else 90.0))
				b.box(Vector3(cx + o.x, sh * 0.5, cn + o.y), Vector3(along / segs + 0.05, sh, 1.2), col, yaw + (0.0 if side % 2 == 0 else 90.0), j % 2 == 0)
		if k % 3 == 0:   # devrik sütun
			var po = Builder.rot(rng.randf_range(-8, 8), rng.randf_range(-8, 8), yaw)
			var pc = b.w(Vector3(cx + po.x, 1.2, cn + po.y))
			b._mb(pc).add("cyl", pc, Vector3(2.4, rng.randf_range(8, 14), 2.4), col.lightened(0.05), Vector3(90, yaw, rng.randf_range(-10, 10)), 10)
		if k % 5 == 0:
			b.boulder(Vector3(cx + 4, 1, cn), Vector3(5, 3, 4), ruin.darkened(0.1), k)
		if k % 8 == 7:
			await _yield()
			if not is_instance_valid(b.root):
				return
	for k in 9:   # girdap oymalı eğik levhalar
		var a = 360.0 * k / 9.0 + rng.randf_range(-15, 15)
		var o = Builder.rot(0, rng.randf_range(60, r * 0.75), a)
		var sz = rng.randf_range(10, 18)
		var tilt = rng.randf_range(-24, 24)
		var yaw = a + rng.randf_range(-40, 40)
		b.box(Vector3(o.x, sz * 0.45, o.y), Vector3(sz, sz, 2.4), ruin.darkened(0.08), yaw, true, Vector3(0, 0, tilt))
		var face = Builder.rot(0, -1.25, yaw)
		var ctr = Vector3(o.x + face.x, sz * 0.45, o.y + face.y)
		for j in 34:   # sarmal: dışa açılan nokta dizisi (levhanın ön yüzünde)
			var t = float(j) / 33.0
			var sa = t * TAU * 2.2
			var sr = 0.6 + t * sz * 0.38
			var lx = cos(sa) * sr
			var ly = sin(sa) * sr
			var rz = deg_to_rad(tilt)
			var px = lx * cos(rz) - ly * sin(rz)
			var py = lx * sin(rz) + ly * cos(rz)
			var so = Builder.rot(px, 0, yaw)
			b.box(Vector3(ctr.x + so.x, ctr.y + py, ctr.z + so.y), Vector3(1.0, 1.0, 0.4), ruin.darkened(0.42), yaw, false, Vector3(0, 0, tilt))
	# Uzumaki sarmalı (yerde kırmızı halka + sarmal)
	b.cyl(Vector3(0, 0.6, 0), 40, 1.2, Color(0.6, 0.25, 0.22), false, 24)
	for k in 40:
		var t = float(k) / 40.0
		var a = t * 720.0
		var o = Builder.rot(0, 4 + t * 14, a)
		b.box(Vector3(o.x, 1.3, o.y), Vector3(2.4, 0.3, 1.2), Color(0.85, 0.82, 0.75), a, false)
	b.interact(Vector3(0, 0, 0), 10, "ruins", "[F] Harabeleri incele")
	# Uzumaki maske tapınağı (kanon: Uzumaki klanının maske iblisi odası — Shinigami maskesi burada saklanır)
	var sx = 60.0
	var wood = Color(0.42, 0.18, 0.14)
	b.box(Vector3(sx, 0.4, 0), Vector3(14, 0.8, 12), Color(0.5, 0.47, 0.42))
	b.box(Vector3(sx, 3.6, 1.5), Vector3(11, 5.6, 8), Color(0.62, 0.3, 0.26))
	b.box(Vector3(sx, 6.9, 1.5), Vector3(13.5, 0.8, 10.5), Color(0.25, 0.22, 0.24))
	b.box(Vector3(sx, 7.6, 1.5), Vector3(9, 0.7, 6), Color(0.25, 0.22, 0.24))
	for tx in [-3.2, 3.2]:   # kırmızı torii
		b.box(Vector3(sx + tx, 3.5, -7.5), Vector3(0.6, 7, 0.6), wood)
	b.box(Vector3(sx, 7.2, -7.5), Vector3(9, 0.6, 0.8), wood)
	b.box(Vector3(sx, 6.2, -7.5), Vector3(7.5, 0.4, 0.5), wood)
	b.cyl(Vector3(sx, 4.2, -2.55), 1.4, 0.15, Color(0.6, 0.25, 0.22), false, 20)   # kapının üstünde Uzumaki sarmalı arması
	b.interact(Vector3(sx, 0, -4), 4, "uzumaki_shrine", "[F] Uzumaki maske tapınağı")
	b.finish()


# ------------------------------------------------------------------ Demir Ülkesi: karlı dağlarda samuray şatosu
static func tetsu(parent: Node3D, v: Dictionary) -> void:
	var b = Builder.new(parent, v["x"], v["y"], v["base"], "Tetsu")
	b.view_dist = 6000.0
	var rng = _rng(14)
	var stone = Color(0.55, 0.55, 0.57)
	var white = Color(0.95, 0.95, 0.95)
	var roofc = Color(0.22, 0.26, 0.3)
	var snow = Color(0.95, 0.97, 1.0)
	# 2026-12-02 KANONA UYDURULDU (ref refs/tetsu/LandofIron.png, Samurai.png): Demir Ülkesi'nin zirve yapısı Japon şatosu DEĞİL —
	# karlı dağların ortasında, gövdesi kaya-buz sütun, tepesi kırılan bir dalga / mantar gibi öne kıvrılan, kenarından dev buz
	# sarkıtları sarkan üç büyük kar kulesi (ortadaki en büyük). Önde samurayların taş giriş salonu (zirve kapısı burada).
	var ice := Color(0.86, 0.9, 0.95)
	var shade := Color(0.6, 0.66, 0.74)
	for tw in [[0.0, 10.0, 150.0, 1.0], [-78.0, 34.0, 118.0, 0.8], [78.0, 34.0, 118.0, 0.8]]:
		var tx: float = tw[0]
		var tn: float = tw[1]
		var th: float = tw[2]
		var sc: float = tw[3]
		b.crag(Vector3(tx, -8.0, tn), 46.0 * sc, th * 0.8, shade.darkened(0.15), 140 + int(tx) % 7, true, tx)   # gövde
		b.cyl(Vector3(tx, th * 0.45, tn), 30.0 * sc, th * 0.9, shade.darkened(0.05), true, 18)
		var cy0: float = th * 0.86
		b.sphere(Vector3(tx, cy0, tn + 4.0), Vector3(110.0, 44.0, 96.0) * sc, ice, 16, true)                    # kar şapka
		b.sphere(Vector3(tx, cy0 - 12.0 * sc, tn - 30.0 * sc), Vector3(96.0, 30.0, 40.0) * sc, ice.darkened(0.04), 14)   # öne kıvrılan dudak
		b.sphere(Vector3(tx, cy0 + 14.0 * sc, tn + 10.0), Vector3(70.0, 22.0, 60.0) * sc, ice.lightened(0.04), 12)
		for k in 34:   # kenar boyunca dev buz sarkıtları (şapkanın altından)
			var a := TAU * k / 34.0
			var rx := sin(a) * 52.0 * sc
			var rz := cos(a) * 44.0 * sc + 2.0 - (14.0 * sc if cos(a) < 0.0 else 0.0)
			var ln := rng.randf_range(8.0, 26.0) * sc
			var wi = b.w(Vector3(tx + rx, cy0 - 14.0 * sc - ln * 0.5, tn + rz))
			b._mb(wi).add("cone", wi, Vector3(rng.randf_range(4.0, 8.0) * sc, ln, rng.randf_range(4.0, 8.0) * sc), shade.lightened(0.15), Vector3(180, rng.randf() * 360.0, 0), 6)
	# giriş salonu (zirve kapısı): kalın gri taş, karlı çatı, iki yanda samuray sancakları
	b.box(Vector3(0, 8.0, -70.0), Vector3(30.0, 16.0, 30.0), Color(0.42, 0.42, 0.45))
	b.box(Vector3(0, 16.4, -70.0), Vector3(32.0, 1.0, 32.0), snow, 0, false)
	b.roof(Vector3(0, 16.6, -70.0), Vector3(34.0, 6.0, 34.0), roofc)
	b.roof(Vector3(0, 17.0, -70.0), Vector3(33.4, 5.6, 33.4), snow)
	b.box(Vector3(0, 12.6, -85.3), Vector3(10.0, 3.0, 0.4), white, 0, false)
	b.kanji(Vector3(0, 12.6, -85.55), "鉄の国", 2.0, Color(0.12, 0.12, 0.14), 0)
	for sx in [-1.0, 1.0]:
		for k in 4:
			var bn := -96.0 - k * 14.0
			b.cyl(Vector3(sx * 16.0, 4.0, bn), 0.3, 8.0, Color(0.3, 0.3, 0.32), false, 6)
			b.box(Vector3(sx * 16.0 + sx * 0.8, 5.4, bn), Vector3(1.4, 4.4, 0.06), Color(0.82, 0.8, 0.78), 90.0, false)
			b.kanji(Vector3(sx * 16.0 + sx * 0.84, 5.6, bn), "侍", 0.9, Color(0.15, 0.15, 0.18), 90.0 if sx < 0.0 else 270.0)
	# kalenin önündeki açık zirve köşkü (2026-12-05 elle 3B; kullanıcı bunehamina.png: "kutu, adam gibi 3D yap"). Samuray yapı dili:
	# taş kaide + basamak, taş ayaklı kare cilalı direkler, iki kat yatay kiriş (nuki), direk başında konsol blokları, ALÇAK kırma çatı
	# (sivri yok): kat kat incelen saçak levhaları + mertek uçları, üstünde kar örtüsü ve saçakta buz sarkıtları; çerçeveli 五影
	# levhası, köşelerde demir fenerler. Zemin yerle aynı hiza, çarpışmasız (NPC'ler gömülmesin); arka açık (kale kapısı).
	var hn = -101.0
	var plat = Color(0.62, 0.62, 0.64)
	var lac := Color(0.2, 0.12, 0.1)      # cilalı koyu ahşap
	var beam := Color(0.28, 0.18, 0.12)
	var iron := Color(0.2, 0.21, 0.23)
	b.box(Vector3(0, 0.02, hn), Vector3(44, 0.5, 22), plat, 0, false)
	for sz in [-1.0, 1.0]:   # kaide kenar taşları (ön / arka şerit) + yanlarda
		b.box(Vector3(0, 0.18, hn + sz * 11.4), Vector3(45.6, 0.36, 0.8), stone.darkened(0.1), 0, false)
	for sx0 in [-1.0, 1.0]:
		b.box(Vector3(sx0 * 22.4, 0.18, hn), Vector3(0.8, 0.36, 23.6), stone.darkened(0.1), 0, false)
	for k in 10:
		var x = -20.0 + (k % 5) * 10.0
		var n = hn + (9.0 if k < 5 else -9.0)
		b.box(Vector3(x, 0.35, n), Vector3(1.6, 0.7, 1.6), stone.darkened(0.05), 0, false)     # taş ayak
		b.box(Vector3(x, 5.0, n), Vector3(0.9, 8.6, 0.9), lac, 0, true)                      # direk
		b.box(Vector3(x, 9.5, n), Vector3(1.5, 0.5, 1.5), beam, 0, false)                     # direk başı bloğu
		for sd2 in [-1.0, 1.0]:   # konsol kolları (saçağa doğru)
			b.box(Vector3(x, 9.95, n + sd2 * 0.9), Vector3(0.7, 0.4, 1.4), beam.lightened(0.05), 0, false)
	for sz in [-1.0, 1.0]:   # ön / arka kirişler: üst kuşak + alçak nuki
		b.box(Vector3(0, 9.0, hn + sz * 9.0), Vector3(41.0, 0.7, 0.6), beam, 0, false)
		b.box(Vector3(0, 7.2, hn + sz * 9.0), Vector3(41.0, 0.35, 0.4), beam, 0, false)
	for sx0 in [-1.0, 1.0]:
		b.box(Vector3(sx0 * 20.0, 9.0, hn), Vector3(0.6, 0.7, 18.6), beam, 0, false)
		b.box(Vector3(sx0 * 20.0, 7.2, hn), Vector3(0.4, 0.35, 18.6), beam, 0, false)
	for k in 5:   # enine tavan kirişleri
		b.box(Vector3(-20.0 + k * 10.0, 9.8, hn), Vector3(0.5, 0.6, 19.0), beam.darkened(0.1), 0, false)
	# alçak kırma çatı (sivri yok, 16°): dört eğik yüz köşelerde üst üste biner, üstte kar katmanı, tepede düz kar sırtı
	var rw := 50.0
	var rd := 28.0
	var ra := 16.0
	var ry0 := 10.3
	for sz in [-1.0, 1.0]:   # ön / arka yüz
		var L := rd * 0.5 / cos(deg_to_rad(ra))
		var cz: float = hn + sz * rd * 0.25
		var cy := ry0 + rd * 0.25 * tan(deg_to_rad(ra))
		b.box(Vector3(0, cy, cz), Vector3(rw, 0.45, L), roofc, 0, false, Vector3(sz * ra, 0, 0))
		b.box(Vector3(0, cy + 0.3, cz), Vector3(rw - 1.2, 0.18, L - 0.8), snow, 0, false, Vector3(sz * ra, 0, 0))
	for sx0 in [-1.0, 1.0]:   # yan yüzler (kısa, köşelerde ön/arka yüzün altına girer)
		var L2 := rd * 0.5 / cos(deg_to_rad(ra))
		var cx: float = sx0 * (rw * 0.5 - rd * 0.25)
		var cy2 := ry0 + rd * 0.25 * tan(deg_to_rad(ra)) - 0.05
		b.box(Vector3(cx, cy2, hn), Vector3(L2, 0.45, rd), roofc, 0, false, Vector3(0, 0, -sx0 * ra))
		b.box(Vector3(cx, cy2 + 0.3, hn), Vector3(L2 - 0.8, 0.18, rd - 1.2), snow, 0, false, Vector3(0, 0, -sx0 * ra))
	var ridge_y := ry0 + rd * 0.5 * tan(deg_to_rad(ra))
	b.box(Vector3(0, ridge_y + 0.1, hn), Vector3(rw - rd + 1.0, 0.8, 1.6), roofc.darkened(0.15), 0, false)   # mahya
	b.box(Vector3(0, ridge_y + 0.6, hn), Vector3(rw - rd + 0.6, 0.35, 1.9), snow, 0, false)
	for sx0 in [-1.0, 1.0]:   # mahya uçlarında demir süs (onigawara yerine düz demir levha)
		b.box(Vector3(sx0 * (rw - rd) * 0.5, ridge_y + 0.7, hn), Vector3(0.5, 1.4, 2.2), iron, 0, false)
	var rq := 0
	while rq < 24:   # mertek uçları (ön + arka saçak altı)
		var x2 := -23.0 + rq * 2.0
		for sz in [-1.0, 1.0]:
			b.box(Vector3(x2, 10.05, hn + sz * 13.4), Vector3(0.3, 0.3, 1.2), beam.darkened(0.15), 0, false)
		rq += 1
	for k in 12:   # yan saçak mertekleri
		var n2: float = hn - 11.0 + k * 2.0
		for sx0 in [-1.0, 1.0]:
			b.box(Vector3(sx0 * 24.4, 10.05, n2), Vector3(1.2, 0.3, 0.3), beam.darkened(0.15), 0, false)
	for k in 26:   # saçaktan buz sarkıtları
		var a3 := float(k) / 26.0
		var ex := -24.0 + a3 * 48.0
		var en: float = hn + (13.9 if k % 2 == 0 else -13.9)
		var ln := rng.randf_range(0.6, 1.8)
		var wi = b.w(Vector3(ex, 10.0 - ln * 0.5, en))
		b._mb(wi).add("cone", wi, Vector3(0.35, ln, 0.35), ice, Vector3(180, 0, 0), 5)
	# çerçeveli 五影 levhası (ön kirişten asılı)
	b.box(Vector3(0, 8.0, hn - 9.25), Vector3(9.6, 3.0, 0.25), lac, 0, false)
	b.box(Vector3(0, 8.0, hn - 9.4), Vector3(9.0, 2.5, 0.12), white, 0, false)
	b.kanji(Vector3(0, 8.0, hn - 9.5), "五影", 2.1, Color(0.12, 0.12, 0.14), 0)
	for sx0 in [-1.0, 1.0]:   # levha askıları
		b.box(Vector3(sx0 * 4.2, 8.95, hn - 9.25), Vector3(0.12, 0.6, 0.12), iron, 0, false)
	# köşelerde demir fenerler (taş kaide + demir kafes + sıcak ışık)
	for q4 in [[-23.5, hn - 12.6], [23.5, hn - 12.6], [-23.5, hn + 12.6], [23.5, hn + 12.6]]:
		var lx: float = q4[0]
		var lnn: float = q4[1]
		b.box(Vector3(lx, 0.5, lnn), Vector3(1.0, 1.0, 1.0), stone.darkened(0.1), 0, true)
		b.box(Vector3(lx, 1.6, lnn), Vector3(0.3, 1.2, 0.3), iron, 0, false)
		b.box(Vector3(lx, 2.6, lnn), Vector3(1.1, 1.0, 1.1), iron, 0, false)
		b.box(Vector3(lx, 2.6, lnn), Vector3(1.14, 0.7, 0.7), Color(1.0, 0.82, 0.5), 0, false)
		b.box(Vector3(lx, 2.6, lnn), Vector3(0.7, 0.7, 1.14), Color(1.0, 0.82, 0.5), 0, false)
		b.box(Vector3(lx, 3.25, lnn), Vector3(1.5, 0.25, 1.5), iron, 0, false)
		b.box(Vector3(lx, 3.42, lnn), Vector3(1.3, 0.12, 1.3), snow, 0, false)
	b.cyl(Vector3(0, 1.3, hn), 12.0, 0.25, stone.darkened(0.15), true, 24)   # yuvarlak taş masa
	b.cyl(Vector3(0, 1.0, hn), 10.8, 0.6, stone.darkened(0.3), true, 24)
	var kcol = [Color(0.85, 0.3, 0.15), Color(0.25, 0.55, 0.85), Color(0.85, 0.8, 0.25), Color(0.55, 0.4, 0.25), Color(0.4, 0.75, 0.55)]
	for i in 5:
		var a = TAU * i / 5.0
		var x = sin(a) * 7.8
		var n = hn + cos(a) * 7.8
		b.box(Vector3(x, 1.25, n), Vector3(1.6, 0.25, 1.6), Color(0.35, 0.24, 0.15))
		b.box(Vector3(x, 4.0, n + cos(a) * 1.6), Vector3(1.8, 3.0, 0.08), kcol[i], rad_to_deg(a), false)   # köy sancağı
	b.interact(Vector3(0, 0, -112), 6, "mission_board", "[F] Samuray Generali (görevler)")
	# kalenin kendi kapısı: içeride Beş Kage Zirve Salonu (iç mekân)
	b.box(Vector3(0, 3.5, -85.6), Vector3(6, 7, 0.6), Color(0.3, 0.2, 0.12), 0, false)
	b.box(Vector3(0, 7.4, -85.8), Vector3(7.6, 0.8, 0.8), roofc, 0, false)
	b.interact(Vector3(0, 0, -88.5), 4, "enter", "[F] Gir: Demir Kalesi — Zirve Salonu", {"room": "summit", "out": b.w(Vector3(0, 0, -90.5))})
	for k in 60:
		var a = rng.randf() * TAU
		var rr = rng.randf_range(130, float(v["r"]) * 0.85)
		b.dome(Vector3(rr * sin(a), -0.2, rr * cos(a)), rng.randf_range(6, 16), rng.randf_range(0.8, 2.0), snow, 10)
	await _fill(b, float(v["r"]) * 0.8, 150, 26, "snow", rng, [[0.0, -100.0, 50.0], [0.0, 10.0, 75.0], [-78.0, 34.0, 50.0], [78.0, 34.0, 50.0]], 200)   # zirve meydanı + kar kulelerinin dibi boş
	b.finish()


# ------------------------------------------------------------------ Sonun Vadisi: 130 m kanyon, 99 m şelale, 100 m'lik iki heykel
static func valley_end(parent: Node3D, l: Dictionary) -> void:
	var spec: Dictionary = l.get("spec", {"rim": 130.0, "river": -3.0, "upper": 96.0, "fall_dy": 520.0, "half": 95.0})
	var b = Builder.new(parent, l["x"], l["y"], 0.0, "SonunVadisi")
	b.view_dist = 30000.0
	var rock = Color(0.6, 0.57, 0.53)
	var fall_n: float = spec["fall_dy"]
	var rim: float = spec["rim"]
	if not _fx_done.has("valley"):
		_fx_done["valley"] = true
		# destansı şelale: kavisli perde, sis, gökkuşağı, yan sızıntılar, akan nehir, uğultu
		Waterfalls.add_epic(b.w(Vector3(0, spec["river"], fall_n - 4.0)), float(spec["upper"]) - float(spec["river"]) + 2.0, 120.0,
			{"throw": 16.0, "arch": 7.0, "back": 4.0, "river_len": 600.0, "river_w": float(spec["half"]) * 1.6, "upper_len": 900.0, "upper_w": 124.0,
			"trickles": [[-72.0, 5.0, 0.75], [-86.0, 3.0, 0.45], [70.0, 4.0, 0.6], [84.0, 3.5, 0.85]]})
	# kanyon: organik katmanlı kaya yarları (ValleyCliffs: sütunlar + levhalar + yosun, kendi şeklinden çarpışma); iki dev heykel şelalenin iki yanında, birbirine bakıyor (ref: refs/valley_end)
	preload("res://scripts/world/valley_cliffs.gd").build(b, spec)
	_valley_statues(b, float(spec["half"]), fall_n - 75.0, float(spec["river"]))
	b.interact(Vector3(0, spec["river"] + 0.5, fall_n - 160.0), 20, "valley", "[F] Sonun Vadisi'nde meditasyon yap")
	b.finish()


## Sonun Vadisi heykelleri (ref: refs/valley_end/Valley_of_the_End.png): oyunun kendi ninja modeli taşa oyulur, ~138 m.
## Sengoku zırhı, yere inen etek; bir el yüz hizasında iki parmak mührü (Tai no In), öbür el belde kılıç kabzasında.
## Yüzler kanon karakter değil: kendi iki kurucu ninjamız (biri sakin, biri öfkeli rakip). İkinci heykel aynadır.
const VALLEY_H := 138.0   # ref: heykel başları yar tepesinin üstünde (yar 133 m)
const VALLEY_STATUE := [
	{"gender": "m", "hair_style": "uzun", "face_id": 0, "band": Color.WHITE, "band_style": "head"},     # sakin kurucu: ref'teki uzun düz saç
	{"gender": "m", "hair_style": "yele", "face_id": 1, "band": null},                                 # öfkeli rakip: ref'teki kabarık diken yele
]
## [kemik, model uzayında yön (+Z önü, +X modelin solu)] — sağ el mühürde, sol el belde (ikinci heykelde x ve taraf aynalanır)
const VALLEY_POSE := [
	["RightUpperArm", Vector3(-0.6, -0.42, 0.68)], ["RightLowerArm", Vector3(0.12, 0.97, 0.2)], ["RightHand", Vector3(0.0, 1.0, 0.12)],
	["LeftUpperArm", Vector3(0.28, -0.88, 0.3)], ["LeftLowerArm", Vector3(-0.45, -0.25, 0.85)], ["LeftHand", Vector3(-0.7, -0.2, 0.68)],
]


static func _valley_statues(b: Builder, half: float, n: float, g: float) -> void:
	var rock = Color(0.52, 0.58, 0.5)
	var sh = load("res://shaders/stone_head.gdshader")
	for i in 2:
		var sx = -1.0 if i == 0 else 1.0
		# kaide: nehirden yükselen kaya blok (heykel suyun içinden yükselir), üstü düz
		var px = half * 0.7 * sx
		var ped_top = g + 7.0
		b.cyl(Vector3(px, (g - 6.0 + ped_top) * 0.5, n), 44.0, ped_top - g + 6.0, rock.darkened(0.12), true, 14)
		b.cyl(Vector3(px, ped_top - 0.4, n), 40.0, 0.8, rock.darkened(0.05), false, 14)
		var feet_l = Vector3(px, ped_top, n)
		var hm = CharacterModel.new()
		b.root.add_child(hm)
		hm.setup(_valley_look(VALLEY_STATUE[i]))
		hm.anim.stop()
		hm.set_process(false)
		# taş: saç / kumaş sarkıtları ve poz katmanı çalışmasın (heykel kıpırdamaz)
		for c in hm.find_children("*", "", true, false):
			c.set_process(false)
			c.set_physics_process(false)
			if c is SkeletonModifier3D:
				c.active = false
		var sk: Skeleton3D = hm.skel
		for bp in VALLEY_POSE:
			var bn = String(bp[0])
			var d: Vector3 = bp[1]
			if i == 1:   # ayna: taraf ve x değişir
				bn = bn.replace("Right", "#").replace("Left", "Right").replace("#", "Left")
				d.x = -d.x
			_bone_dir(sk, bn, d)
		# mühür eli: işaret + orta parmak dik, yüzük + serçe katlı (Tai no In); bel eli kabzayı kavrar
		var seal_side = "Right" if i == 0 else "Left"
		var grip_side = "Left" if i == 0 else "Right"
		_fingers(sk, seal_side, [0.0, 0.0, 1.5, 1.5, 0.4])
		_fingers(sk, grip_side, [1.3, 1.3, 1.3, 1.3, 0.8])
		var top_y = sk.get_bone_global_rest(sk.find_bone("Head")).origin.y + 0.2
		var sc = VALLEY_H / maxf(top_y, 1.0)
		hm.scale = Vector3.ONE * sc
		# yüz öbür heykele ve biraz aşağı akışa (izleyene) dönük; model -Z'ye bakar, yerel n arttıkça dünya z azalır
		var yaw = atan2(sx, -0.6)
		hm.rotation.y = yaw
		hm.global_position = b.w(feet_l)
		var m = ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("stone", rock)
		for mi in hm.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mi.visibility_range_end = 30000.0
			mi.extra_cull_margin = 40.0
			if mi.mesh == null:
				continue
			# her yüzey kendi dokusuyla taşa oyulur: göz, kaş, zırh dikişleri ve saç telleri çizgi olarak okunur
			for si in mi.mesh.get_surface_count():
				var src = mi.get_surface_override_material(si)
				if src == null:
					src = mi.mesh.surface_get_material(si)
				if src == null and mi.material_override != null:
					src = mi.material_override
				var t: Texture2D = null
				if src is ShaderMaterial:
					t = src.get_shader_parameter("tex")
				elif src is BaseMaterial3D:
					if src.albedo_color.a < 0.05:
						continue
					t = src.albedo_texture
				var smat = m.duplicate()
				if t != null:
					smat.set_shader_parameter("tex", t)
					smat.set_shader_parameter("use_tex", true)
				mi.set_surface_override_material(si, smat)
			mi.material_override = null
		# çarpışma: gövde sütunu (omuzlara çıkılabilir); mühür kolu ayrı blok
		var body = StaticBody3D.new()
		b.root.add_child(body)
		var cs = CollisionShape3D.new()
		var bx = BoxShape3D.new()
		bx.size = Vector3(VALLEY_H * 0.26, VALLEY_H * 0.8, VALLEY_H * 0.18)
		cs.shape = bx
		body.add_child(cs)
		body.global_position = b.w(feet_l) + Vector3(0, VALLEY_H * 0.4, 0)
		body.rotation.y = yaw


## Heykel görünümü: Sengoku Musha seti (zırh + hakama) sahte profile giydirilip görünüme çevrilir
static func _valley_look(extra: Dictionary) -> Dictionary:
	var look = {"gender": "m", "age": "adult", "top_style": "uzun", "vest": null, "skin": Color(0.9, 0.8, 0.7), "hair": Color(0.2, 0.2, 0.2)}
	look.merge(extra, true)
	var fake = {"gear": [], "equip": {}, "gear_uid": 0, "look": look}
	if LazyFx.g("Gear").grant(fake, "set_sengoku", "set") >= 0:
		LazyFx.g("Gear").apply_look(fake)
	return fake["look"]


## Kemiği model uzayında verilen yöne çevirir (kemiğin +Y ekseni = doğrultusu; PoseOverlay._rot_model ile aynı)
static func _bone_dir(sk: Skeleton3D, bone: String, dir_model: Vector3) -> void:
	var bi = sk.find_bone(bone)
	if bi < 0:
		return
	var gp = sk.get_bone_global_pose(bi)
	var q = Quaternion(gp.basis.y.normalized(), dir_model.normalized())
	var parent = sk.get_bone_parent(bi)
	var pb = sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(bi, (pb.inverse() * (Basis(q) * gp.basis)).get_rotation_quaternion())


## Parmak katlama (PoseOverlay._apply_cast ile aynı ölçü): f = [işaret, orta, yüzük, serçe, başparmak]
static func _fingers(sk: Skeleton3D, side: String, f: Array) -> void:
	var sgn = 1.0 if side == "Left" else -1.0
	for k in 4:
		for seg in PoseOverlay.FINGER_SEG:
			var bi = sk.find_bone(side + PoseOverlay.FINGERS[k] + seg)
			if bi >= 0:
				sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi) * Quaternion.from_euler(Vector3(f[k] * 0.55 * sgn, 0, 0)))
	for seg in PoseOverlay.THUMB_SEG:
		var bi = sk.find_bone(side + "Thumb" + seg)
		if bi >= 0:
			sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi) * Quaternion.from_euler(Vector3(f[4] * 0.4 * sgn, 0, -f[4] * 0.3)))


## 100 m'lik dev shinobi heykeli: kaide, hakama etekli bacaklar, zırhlı gövde, saç, mühür yapan el
static func _statue(b: Builder, x: float, n: float, g: float, face_yaw: float, rock: Color, spiky: bool) -> void:
	var f = Builder.rot(0, -1.0, face_yaw)   # yüz yönü (yerel)
	var s = Builder.rot(1.0, 0, face_yaw)    # yan
	var P = func(dx: float, dy: float, dn: float) -> Vector3:
		return Vector3(x + s.x * dx + f.x * dn, g + dy, n + s.y * dx + f.y * dn)
	b.box(P.call(0, 6, 0), Vector3(46, 12, 46), rock.darkened(0.12), face_yaw)
	b.box(P.call(0, 13, 0), Vector3(40, 3, 40), rock.darkened(0.05), face_yaw)
	# bacaklar + hakama
	for sd in [-1.0, 1.0]:
		b.box(P.call(7 * sd, 26, 0), Vector3(10, 24, 11), rock, face_yaw)
	b.box(P.call(0, 32, 0), Vector3(28, 16, 18), rock.darkened(0.05), face_yaw)
	b.box(P.call(0, 25, -2), Vector3(30, 4, 20), rock.darkened(0.1), face_yaw)
	# gövde, zırh plakaları, omuzlar
	b.box(P.call(0, 52, 0), Vector3(24, 28, 15), rock.lightened(0.03), face_yaw)
	for k in 3:
		b.box(P.call(0, 44 + k * 7, 7.8), Vector3(22, 5, 1.6), rock.darkened(0.08), face_yaw)
	for sd in [-1.0, 1.0]:
		b.box(P.call(15 * sd, 64, 0), Vector3(10, 7, 17), rock.lightened(0.05), face_yaw)
	# kollar: biri göğüste mühür, diğeri yanda
	b.box(P.call(-14, 50, 2), Vector3(7, 22, 7), rock, face_yaw)
	b.box(P.call(8, 58, 9), Vector3(7, 7, 14), rock, face_yaw)
	b.box(P.call(2, 64, 14), Vector3(5, 12, 5), rock.lightened(0.05), face_yaw)
	# boyun, kafa, saç
	b.box(P.call(0, 69, 0), Vector3(7, 5, 7), rock, face_yaw)
	b.box(P.call(0, 78, 1), Vector3(13, 15, 13), rock.lightened(0.06), face_yaw)
	b.box(P.call(0, 77, 7.8), Vector3(9, 3, 1), rock.darkened(0.15), face_yaw)
	if spiky:
		for k in 7:
			var a = -60.0 + k * 20.0
			var o = Builder.rot(0, -1.0, a)
			b.cone(P.call(o.x * 5.0, 88 + absf(o.y) * 2.0, -o.y * 5.0 - 2.0), 5.0, 9.0, rock.darkened(0.04), 5)
	else:
		b.box(P.call(0, 86, -1), Vector3(15, 5, 15), rock.darkened(0.06), face_yaw)
		b.box(P.call(0, 70, -8), Vector3(14, 30, 4), rock.darkened(0.06), face_yaw)  # uzun saç
	b.box(P.call(0, 82.5, 7.0), Vector3(14, 2.2, 1.5), rock.darkened(0.2), face_yaw)    # alın bandı


# ------------------------------------------------------------------ Ölüm Ormanı: 1.4 km çitli alan + merkez kule
static func forest_death(parent: Node3D, l: Dictionary) -> void:
	var b = Builder.new(parent, l["x"], l["y"], l["base"], "OlumOrmani")
	b.view_dist = 4000.0
	var r = float(l["r"])
	Roadside._add_clear(float(l["x"]), float(l["y"]), 70.0)   # kulenin çevresi açıklık (ağaçlar kuleyi ve kapıyı örtmesin)
	b.wall_ring_at(0, 0, r, 12.0, Color(0.35, 0.3, 0.25), [[270.0, 2.0]], 1.5)
	b.box(Vector3(-r, 14, 0), Vector3(3, 3, 20), Color(0.6, 0.15, 0.12), 0, false)
	exam_tower(b, Color(0.62, 0.24, 0.18), Color(0.9, 0.84, 0.66), "天")
	b.interact(Vector3(-r + 6, 0, 0), 8, "fod_gate", "[F] 44. Alan Kapısı")
	b.finish()


## Chūnin Sınavı 2. aşama kulesi (referans: Ölüm Ormanı kulesi): yukarı daralan katlar, aralarda saçak kuşakları, pencere sıraları,
## dışa taşan odacıklar, tepede gözlem kulübesi; önünde çatılı, fenerli kapı (levha: köyün karakteri). Builder yerel (0,0) merkezde.
static func exam_tower(b: Builder, red: Color, cream: Color, sign: String) -> void:
	var y = 0.0
	for t in 7:
		var rr = 22.0 - t * 1.4
		var hh = 10.0
		b.cyl(Vector3(0, y + hh * 0.5, 0), rr * 2.0, hh, red if t % 2 == 0 else red.darkened(0.08), true, 28)
		for k in 14:   # pencere sırası
			var a = TAU * k / 14.0
			b.box(Vector3(sin(a) * (rr + 0.05), y + hh * 0.55, cos(a) * (rr + 0.05)), Vector3(1.6, 1.8, 0.3), Color(0.24, 0.16, 0.12), rad_to_deg(a), false)
		b.frustum(Vector3(0, y + hh + 0.6, 0), (rr + 3.0) * 2.0, 1.4, cream, false, 28)   # saçak kuşağı
		for q in 3:   # dışa taşan odacıklar
			var aq = deg_to_rad(40.0 + t * 53.0 + q * 120.0)
			var pq = Vector3(sin(aq) * (rr + 1.4), y + hh * 0.45, cos(aq) * (rr + 1.4))
			b.box(pq, Vector3(4.4, 4.2, 3.2), red.darkened(0.05), rad_to_deg(aq), false)
			b.roof(pq + Vector3(0, 2.8, 0), Vector3(5.2, 1.4, 4.0), cream, rad_to_deg(aq))
			b.box(pq + Vector3(sin(aq) * 1.65, 0.2, cos(aq) * 1.65), Vector3(1.6, 1.4, 0.2), Color(0.24, 0.16, 0.12), rad_to_deg(aq), false)
		y += hh + 1.2
	b.cyl(Vector3(0, y + 3.0, 0), 12.0, 6.0, red.darkened(0.15), true, 16)   # gözlem kulübesi
	b.cone(Vector3(0, y + 8.0, 0), 16.0, 5.0, cream, 16, true)
	b.cyl(Vector3(0, y + 12.0, 0), 0.4, 4.0, Color(0.3, 0.3, 0.32), false, 6)   # anten
	var dn = -22.6
	b.box(Vector3(0, 3.2, dn), Vector3(6.0, 6.4, 1.0), Color(0.12, 0.08, 0.06), 0, false)   # kapı boşluğu
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 3.6, 4.0, dn - 0.6), Vector3(0.9, 8.0, 0.9), Color(0.75, 0.15, 0.12))
		b.cyl(Vector3(sx * 5.2, 5.4, dn - 1.4), 1.0, 1.6, Color(1.0, 0.85, 0.55), false, 10)   # fener
	b.box(Vector3(0, 8.4, dn - 0.6), Vector3(9.6, 0.8, 1.2), Color(0.75, 0.15, 0.12))
	b.roof(Vector3(0, 9.6, dn - 1.0), Vector3(11.0, 1.8, 3.6), cream, 0.0)
	b.kanji(Vector3(0, 7.0, dn - 0.62), sign, 1.4, Color(0.95, 0.9, 0.8), 0.0)
	for k in 6:   # kapıya giden taş yol
		b.box(Vector3(0, 0.1, dn - 4.0 - k * 5.0), Vector3(5.0, 0.2, 4.4), Color(0.6, 0.58, 0.52), 0, false)
	b.interact(Vector3(0, 0, dn - 2.0), 6, "fod_tower", "[F] Merkez Kule")


static func sage_falls(parent: Node3D, l: Dictionary) -> void:
	var b = Builder.new(parent, l["x"], l["y"], 0.0, "GizliSelale")
	if not _fx_done.has("sage"):
		_fx_done["sage"] = true
		Waterfalls.add(b.w(Vector3(0, -2, 138)), 108.0, 40.0, 0.0)
	for k in 9:
		b.box(Vector3(-45 + k * 11, 0.5, 0 + (k % 2) * 8), Vector3(6, 1.5 + (k % 3), 6), Color(0.5, 0.5, 0.48))
	b.interact(Vector3(0, 0.5, 40), 14, "sage", "[F] Doğa enerjisini hisset (Sennin eğitimi)")
	b.finish()


## Büyük Naruto Köprüsü: Ateş kıyısından Dalga adasına, iki yakayı bulana kadar uzar
static func naruto_bridge(parent: Node3D, l: Dictionary) -> void:
	var b = Builder.new(parent, l["x"], l["y"], 0.0, "NarutoKoprusu")
	b.view_dist = 12000.0
	var cx = float(l["x"])
	var cy = float(l["y"])
	var n0 = 0.0
	var n1 = 0.0
	while n1 < 6000.0 and Game.terrain_height(cx, -(cy + n1)) < 2.0:
		n1 += 20.0
	while n0 > -6000.0 and Game.terrain_height(cx, -(cy + n0)) < 2.0:
		n0 -= 20.0
	n0 -= 40.0
	n1 += 40.0
	var L = n1 - n0
	var mid = (n0 + n1) * 0.5
	var k = n0
	while k < n1:
		var seg = minf(60.0, n1 - k)
		b.box(Vector3(0, 9, k + seg * 0.5), Vector3(16, 1.4, seg + 0.2), Color(0.72, 0.68, 0.6))
		for sx in [-1.0, 1.0]:
			b.box(Vector3(7.8 * sx, 10.4, k + seg * 0.5), Vector3(0.5, 1.6, seg + 0.2), Color(0.6, 0.55, 0.48), 0, false)
		b.box(Vector3(0, -12, k), Vector3(5, 42, 5), Color(0.6, 0.57, 0.5), 0, false)
		k += 60.0
	b.interact(Vector3(0, 9.6, n0 + 30), 10, "bridge", "[F] Büyük Naruto Köprüsü (%.1f km)" % (L / 1000.0))
	b.finish()


static func hideout(parent: Node3D, l: Dictionary) -> void:
	var b = Builder.new(parent, l["x"], l["y"], l["base"], "Siginak")
	b.box(Vector3(0, 60, 50), Vector3(180, 120, 100), Color(0.42, 0.4, 0.38))
	b.box(Vector3(0, 14, -1), Vector3(26, 28, 2), Color(0.3, 0.29, 0.28))
	b.box(Vector3(0, 22, -2.2), Vector3(7, 2, 0.3), Color(0.7, 0.1, 0.12), 0, false)
	b.interact(Vector3(0, 0, -8), 8, "hideout", "[F] Mühürlü taş kapı")
	b.finish()


## Haydut kampı: sivri kazık çit, kapı + gözcü kuleleri, bez çadırlar, ateş, ganimet (scripts/world/bandit_camp.gd)
static func camp(parent: Node3D, l: Dictionary, kind: String) -> void:
	load("res://scripts/world/bandit_camp.gd").build(parent, l, kind)


static func outpost(parent: Node3D, l: Dictionary) -> void:
	var b = Builder.new(parent, l["x"], l["y"], l["base"], "Karakol")
	b.wall_rect(0, 0, 90, 90, 8.0, Color(0.55, 0.45, 0.32))
	for sx in [-1.0, 1.0]:
		for sn in [-1.0, 1.0]:
			b.box(Vector3(45 * sx, 11, 45 * sn), Vector3(8, 22, 8), Color(0.5, 0.4, 0.28))
	b.interact(Vector3(0, 0, -36), 7, "mission_board", "[F] Sınır Komutanı (görevler)")
	b.finish()


static func storm_canyon(parent: Node3D, l: Dictionary) -> void:
	var b = Builder.new(parent, l["x"], l["y"], l["base"], "FirtinaKanyonu")
	b.view_dist = 8000.0
	var rng = _rng(31)
	var r = float(l["r"]) * 0.5
	for k in 24:
		var a = k * 15.0
		var o = Builder.rot(0, r, a)
		var h = rng.randf_range(120, 220)
		b.box(Vector3(o.x, h * 0.5, o.y), Vector3(TAU * r / 24 + 10, h, 60), Color(0.4, 0.42, 0.45), a)
	b.interact(Vector3(0, 0, 0), 14, "raiju", "[F] Fırtınanın kalbi... (S-rank)")
	b.finish()

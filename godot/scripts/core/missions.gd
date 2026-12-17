extends Node
const WH = preload("res://scripts/core/weapon_holders.gd")
## Görev sistemi (autoload "Missions"). Rank: D C B A S.
## Görevler çok adımlıdır: her adımın türü (goto, talk, kill, collect, escort, stealth, chase, defend, track, points, babysit, cat, boss),
## kendi hedef işareti (pusula/ışık sütunu/mini harita) ve metni vardır. Konumlar procedural: görev masasının köyü çevresinden seçilir.
## Ayrıca Bingo Kitabı (Aranıyor listesi): ödüllü kaçak ninjalar, saklandıkları bölge, muhbirler.

const REWARD := {"D": [80, 110], "C": [240, 260], "B": [600, 380], "A": [1600, 900], "S": [6000, 2500]}
const RANK_FOR := {0: ["D"], 1: ["D", "C"], 2: ["C", "B"], 3: ["B", "A", "S"], 4: ["A", "S"], 5: ["A", "S"], 6: ["A", "S"]}
const RANK_IDX := {"D": 0, "C": 1, "B": 2, "A": 3, "S": 4}
const REP_GAIN := {"D": 2, "C": 5, "B": 10, "A": 20, "S": 40}
const GEAR_CHANCE := {"D": 0.15, "C": 0.35, "B": 0.6, "A": 0.9, "S": 1.0}

var board: Array = []
var board_village = ""
var pickups: Array = []       # görev boyunca yaşayan düğümler
var step_nodes: Array = []    # yalnız bu adımın düğümleri
var npcs := {}                # görev NPC'leri: id -> QuestNPC
var st := {}                  # adımın çalışma durumu (sayaçlar)
var target_marker = Vector3.ZERO
var has_marker = false
var target_name = ""          # hedef okunun yanında yazan isim
var story_target = false      # hedef görevden değil hikâye adımından geliyor

## Hikâye adımı -> hedef: [etkileşim türü | "village" | "story_camp", "", gösterilen isim]
const STORY_TARGETS := {
	0: ["academy", "", "Ninja Akademisi"], 1: ["academy", "", "Akademi Avlusu"], 2: ["academy", "", "Akademi Hocası"],
	3: ["academy", "", "Akademi Avlusu"], 4: ["lookout", "", "Gözetleme Yeri (tırman)"], 5: ["training", "", "Antrenman Alanı"],
	6: ["mission_board", "", "Görev Masası"], 7: ["mission_board", "", "Kage Kulesi"], 8: ["story_camp", "", "Haydut Kampı"],
	9: ["chunin_exam", "", "Stadyum — Chunin Sınavı"], 10: ["chunin_exam", "", "Chunin Sınavı"], 11: ["sage", "", "Gizli Şelale"],
	12: ["mission_board", "", "Görev Masası (A-rank)"], 13: ["anbu", "", "ANBU Karargâhı"],
}
var _story_cache := {}


func active() -> Dictionary:
	return Game.profile.get("active_mission", {})


## KURAL: oyuncu bir işin ortasındayken (görev, yol antrenmanı, sınav, boss) dünya araya kimseyi sokmaz —
## av-ninjaları, Akatsuki çifti, yol olayları, tanıyan köy takımları, köy baskını bekler
func quiet() -> bool:
	if Game.has_meta("arena"):
		return true   # arena deneme sürümü: araya olay / doğuş girmez
	if Game.has_meta("kamui_space"):
		return true   # oyuncu Kamui boyutunda: dünyada olay / doğuş yok
	if Game.profile.is_empty():
		return false
	if not active().is_empty() or (is_instance_valid(LegendPaths._node) and not LegendPaths._node.drill.is_empty()):
		return true
	if int(ChuninExam.stage) != 0 or Exams.cur != "":
		return true
	if Game.player and Game.player.get("scene_hold") and float(Game.player.input_locked) > 0.0:
		return true   # ara sahne (miras, son nefes, son düello, tören): ulak / olay araya girmez
	_bb_prune()   # ölen / silinen hedefin bayat kaydı sessizliği sonsuza dek açık tutmasın (#78/#79)
	if not _bb_spawned.is_empty():   # Bingo Kitabı hedefi (jinchūriki dahil) sahnede: av sürüyor
		return true
	return Hud.boss != null and is_instance_valid(Hud.boss)


func _vpos(id: String, dx := 0.0, dy := 0.0) -> Vector3:
	var v = Game.village(id)
	return Game.from_map(Vector2(float(v["x"]) + dx, float(v["y"]) + dy))


## [x, y] harita noktası -> dünya
func _w(p) -> Vector3:
	return Game.from_map(Vector2(float(p[0]), float(p[1])))


static func _hex(c: Color) -> String:
	return c.to_html(false)


# ------------------------------------------------------------------ konum seçimi
## Köyün dışında karada, başka köyün içinde olmayan rastgele bir nokta (harita [x, y])
func _spot(vid: String, dmin: float, dmax: float) -> Array:
	var v = Game.village(vid)
	if v.is_empty():
		v = Game.village("konoha")
	var c = Vector2(float(v["x"]), float(v["y"]))
	var r = float(v.get("r", 200))
	var wr: Vector4 = Game.world_rect()
	# en yakın uzaklık: köy sınırının (r * 1.1) ve kayalık surun (Suna, Kiri) dış kenarının ötesi. Suna'da r+10..40 bandının tamamı
	# surun içindeydi: 30 deneme de reddedilip yedek nokta (r + dmin) surun ORTASINA düşüyordu (eskort kaya duvarında başlıyordu)
	var r0: float = r * 1.1 + 6.0
	var cw = Game.CRAG_WALLS.get(String(v.get("id", vid)))
	if cw != null:
		r0 = maxf(r0, r * float(cw[0]) + float(cw[1]) + 15.0)
	for i in 30:
		var a = randf() * TAU
		var q = c + Vector2(cos(a), sin(a)) * maxf(r + randf_range(dmin, dmax), r0 + randf_range(0.0, dmax - dmin))
		if q.x < wr.x + 50 or q.x > wr.x + wr.z - 50 or -q.y < wr.y + 50 or -q.y > wr.y + wr.w - 50:
			continue
		if Game.terrain_height(q.x, -q.y) < 0.8 or Game.in_village_wall(q.x, -q.y):
			continue
		if i < 26 and not _open_ground(q.x, -q.y):
			continue   # dağın / kayanın içi ya da dik yamaç (Iwa'nın dış kaya dağları köy sınırının ötesine taşıyor; görevler dağın içine düşüyordu)
		var bad = false
		for o in Game.world_info["villages"]:
			if q.distance_to(Vector2(o["x"], o["y"])) < float(o["r"]) * 1.1:
				bad = true
		if not bad:
			return [q.x, q.y]
	return [c.x + maxf(r + dmin, r0), c.y]


## Nokta açık zeminde mi: yamaç dik değil (6 m'de 5 m'den az fark) ve üstünde katı yapı / kaya yok (yüklü çarpışmaya yukarıdan ışın)
func _open_ground(x: float, z: float) -> bool:
	var h0: float = Game.terrain_height(x, z)
	for k in 8:
		var a := TAU * k / 8.0
		if absf(Game.terrain_height(x + cos(a) * 6.0, z + sin(a) * 6.0) - h0) > 5.0:
			return false
	var pl = Game.player
	if pl == null or not is_instance_valid(pl) or not pl.is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, h0 + 600.0, z), Vector3(x, h0 - 2.0, z), 1)
	var hit: Dictionary = pl.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or float(hit["position"].y) < h0 + 2.5


## Köy içinde (sokakta) bir nokta
func _inside(vid: String, frac_min := 0.25, frac_max := 0.7) -> Array:
	var v = Game.village(vid)
	var c = Vector2(float(v["x"]), float(v["y"]))
	var r = float(v.get("r", 200))
	for i in 20:
		var a = randf() * TAU
		var d = r * randf_range(frac_min, frac_max)
		var q = [c.x + cos(a) * d, c.y + sin(a) * d]
		if not Game.in_village_wall(q[0], -q[1]):
			return q
	return [c.x + r * frac_min, c.y]


## Dünyada adı belli türden bir yer (hamlet, camp, inn, ruin ...) — yoksa null
const POI_ALIAS := {"hamlet": "hamlet farm paddy town settlement", "dock": "dock harbor port", "checkpoint": "checkpoint border outpost", "inn": "inn"}


## Yer bir köyün içinde ya da kayalık surunda değil (köy dışı görev hedefi köyün kendi içine düşüyordu: Suna eskortu surdan içeri dönüyordu)
func _poi_outside(q: Vector2) -> bool:
	if Game.in_village_wall(q.x, -q.y):
		return false
	for o in Game.world_info["villages"]:
		if q.distance_to(Vector2(o["x"], o["y"])) < float(o["r"]) * 1.05:
			return false
	return true


func _poi(words: Array, near: Array, maxd: float):
	var best = null
	var bd = maxd
	var c = Vector2(near[0], near[1])
	# dünyadaki gerçek yerler (mezra/han/iskele/karakol/harabe...) — eskiden yalnız 14 landmark aranıyordu, çoğu görev rastgele noktaya düşüyordu
	for p in Game.pois:
		var tid = String(POI_ALIAS.get(String(p.get("t", "")), String(p.get("t", ""))))
		if not words.any(func(w): return tid.contains(w)):
			continue
		var d = c.distance_to(Vector2(float(p["x"]), float(p["y"])))
		if d < bd and d > 60.0 and _poi_outside(Vector2(float(p["x"]), float(p["y"]))):
			bd = d
			best = [float(p["x"]) + randf_range(-10, 10), float(p["y"]) + randf_range(-10, 10)]
	if best != null:
		return best
	for l in Game.world_info.get("landmarks", []):
		var id = String(l.get("id", "")) + " " + String(l.get("type", ""))
		var ok = false
		for w in words:
			if id.contains(w):
				ok = true
		if not ok:
			continue
		var d = c.distance_to(Vector2(l["x"], l["y"]))
		if d < bd:
			bd = d
			best = [float(l["x"]) + randf_range(-10, 10), float(l["y"]) + randf_range(-10, 10)]
	return best


## Görev metnindeki yer: çiftlik görevi çiftlikte (tarlalı mezra), han görevi handa, tapınak/iskele/kaplıca/harabe/karakol
## gerçek POI'de; nehir işi su kenarında, ormandaki iş ağaçlık yerde, dağ/maden işi kayalık yükseklikte.
const PLACE_WORDS := [
	[["çiftçi", "çiftlik", "tarla", "pirinç", "hasat", "kümes", "tavuk", "ambar", "arıcı", "kovan", "mezra", "değirmen"], "hamlet"],
	[["hana ", "handa", "han ", "han sahibi", "yolcu", "kervan durağı"], "inn"],
	[["tapınak", "rahip", "kutsal", "emanet", "sunak"], "shrine"],
	[["liman", "rıhtım", "balıkçı", "gemi", "iskele", "balık ağı"], "dock"],
	[["kaplıca", "onsen"], "onsen"],
	[["harabe", "eski kale", "yıkık", "kalıntı", "savaş alanı"], "ruin"],
	[["sınır kapısı", "karakol", "kontrol noktası", "gümrük"], "checkpoint"],
	[["gözetleme kulesi", "kule"], "tower"],
	[["anıt"], "monument"],
]


func _place_kind(txt: String) -> String:
	txt = txt.to_lower()
	for pw in PLACE_WORDS:
		for w in pw[0]:
			if w in txt:
				return pw[1]
	for w in ["nehir", "dere", "su kenarı", "kıyı", "göl"]:
		if w in txt:
			return "water"
	for w in ["dağ", "maden", "yamaç", "kaya", "uçurum"]:
		if w in txt:
			return "mountain"
	for w in ["orman", "şifalı ot", "mantar", "odun", "bambu", "ağaç"]:
		if w in txt:
			return "forest"
	return ""


## Türüne uygun en yakın gerçek yer (harita [x, y]). Yakında yoksa görev noktasına o yer kurulur
## (_gen_site: çiftlik tarlası, iskele, küçük tapınak, yol hanı, kaplıca, harabe, gözetleme kulesi).
var _gen_site := {}


func _place(kind: String, here: String, maxd := -1.0):
	var v = Game.village(here)
	var c = Vector2(float(v["x"]), float(v["y"]))
	if maxd < 0.0:
		maxd = float(v["r"]) + 1000.0
	match kind:
		"", null:
			return null
		"water", "mountain", "forest":
			var best = null
			var bs = -1e9
			for i in 60:
				var a = randf() * TAU
				var q = c + Vector2(cos(a), sin(a)) * (float(v["r"]) + randf_range(120.0, 700.0))
				if Game.terrain_height(q.x, -q.y) < 0.8 or Game.in_village_wall(q.x, -q.y):
					continue
				var w = Game.from_map(q)
				var sc = 0.0
				match kind:
					"water":
						var wt = Game.wet_at(w.x, w.z)
						sc = -absf(wt - 0.35) * 10.0 if wt > 0.15 and wt < 0.7 else -99.0
					"mountain":
						sc = Game.terrain_height(q.x, -q.y)
					"forest":
						sc = 0.0 if not glade(w.x, w.z) else -5.0
						if Game.road_dist(w.x, w.z) < 40.0:
							sc -= 1.0
				if sc > bs:
					bs = sc
					best = [q.x, q.y]
			return best if bs > -50.0 else null
	var best2 = null
	var bd = maxd
	for p in Game.pois:
		if String(p.get("t", "")) != kind:
			continue
		var d = c.distance_to(Vector2(float(p["x"]), float(p["y"])))
		if d < bd and d > float(v["r"]):
			bd = d
			best2 = [float(p["x"]) + randf_range(-12, 12), float(p["y"]) + randf_range(-12, 12)]
	if best2 == null:
		# yakında yok: köyün dışında uygun bir yere kurulur (iskele su kenarına, çiftlik açıklığa)
		var at = _place("water", here) if kind == "dock" else null
		if at == null:
			for i in 30:
				var q = _spot(here, 150, 500)
				var w = Game.from_map(Vector2(q[0], q[1]))
				if Game.road_dist(w.x, w.z) > 25.0 and (kind != "hamlet" or glade(w.x, w.z)):
					at = q
					break
			if at == null:
				at = _spot(here, 150, 500)
		best2 = at
		_gen_site = {"kind": kind, "at": at}
	return best2


## outside: köy dışında olmalı (eskort hedefi: Suna'nın yanında başlayan eskort köyün içine dönüyordu)
func _near_spot(p: Array, dmin: float, dmax: float, outside := false) -> Array:
	for i in (40 if outside else 20):
		var a = randf() * TAU
		var d = randf_range(dmin, dmax)
		var q = [p[0] + cos(a) * d, p[1] + sin(a) * d]
		if Game.terrain_height(q[0], -q[1]) > 0.5 and not Game.in_village_wall(q[0], -q[1]) and (not outside or _poi_outside(Vector2(q[0], q[1]))):
			return q
	return [p[0] + dmin, p[1]]


# ------------------------------------------------------------------ görev şablonları
func _npc(id: String, name: String, kind := "civ", vid := "") -> Dictionary:
	var tops = [Color(0.6, 0.45, 0.3), Color(0.5, 0.6, 0.45), Color(0.45, 0.4, 0.6), Color(0.7, 0.55, 0.4), Color(0.6, 0.35, 0.35)]
	var t: Color = tops.pick_random()
	var lk = {"gender": ["m", "f"].pick_random(), "top": _hex(t), "top2": _hex(t.darkened(0.15)), "pants": _hex(Color(0.32, 0.28, 0.25)),
		"pants_style": "sivil", "hair_style": ["kısa", "uzun", "kase", "atkuyruğu"].pick_random(),
		"hair": _hex([Color(0.1, 0.08, 0.06), Color(0.35, 0.22, 0.12), Color(0.6, 0.6, 0.62)].pick_random()), "age": "adult"}
	match kind:
		"merchant":
			lk.merge({"top": _hex(Color(0.55, 0.42, 0.25)), "top_style": "uzun", "beard": true, "gender": "m"}, true)
		"elder":
			lk.merge({"hair": _hex(Color(0.85, 0.85, 0.85)), "face_mark": "kırışık"}, true)
		"kid":
			lk["age"] = "child"
		"ninja":
			lk.merge({"top": _hex(Color(0.18, 0.22, 0.3)), "top2": _hex(Color(0.18, 0.22, 0.3)), "pants": _hex(Color(0.18, 0.22, 0.3)),
				"pants_style": "ninja", "vest": _hex(Color(0.38, 0.48, 0.28)), "band": _hex(Color(0.15, 0.22, 0.55))}, true)
		"vip":
			lk.merge({"top": _hex(Color(0.55, 0.12, 0.15)), "top2": _hex(Color(0.85, 0.7, 0.3)), "top_style": "uzun", "pants": _hex(Color(0.2, 0.15, 0.2))}, true)
		"hostage":
			lk.merge({"top": _hex(Color(0.75, 0.72, 0.65))}, true)
	if kind == "ninja" and vid != "":
		return {"id": id, "name": name, "look": _uniform_hex(lk, vid)}
	# kıyafet seti (tüccar, yaşlı, çocuk, ninja, soylu, sivil)
	lk.merge(LazyFx.g("Outfits").roll_hex({"merchant": "merchant", "elder": "elder", "kid": "kid", "ninja": "chunin", "vip": "noble"}.get(kind, "civ"), Progress.home()), true)
	return {"id": id, "name": name, "look": lk}


## Görev yerindeki köyün ninjası: o köyün gerçek üniforma seti (köy ninjalarını giydiren Outfits.village_set); kimliği (cinsiyet,
## saç, yaş) korunur. Uzushio topraklarında (kendi üniforması yok) Uzumaki'nin Uzushio zırhı. Renkler kayda girsin diye html dizesi.
func _uniform_hex(lk: Dictionary, vid: String) -> Dictionary:
	var L := _uniform(lk, vid)
	for k in L:
		if L[k] is Color:
			L[k] = (L[k] as Color).to_html(false)
	return L


## _uniform_hex'in Color'lı hali (sahneye çıkan düşmanın look'u): korucu dövüşünde gelenler korucuyla aynı üniformayı giyer
func _uniform(lk: Dictionary, vid: String) -> Dictionary:
	var O = LazyFx.g("Outfits")
	var L: Dictionary = lk.duplicate()
	L.merge(O.roll("chunin", vid), true)
	var av := String(O.annexed_by(vid))
	if av == "uzushio":
		L = O.wear_set(L, "set_uzushio")
	else:
		O.village_set(L, av)
	return L


func _templates(rank: String, here: String) -> Array:
	var t: Array = []
	var vn: String = Game.village(here)["name"]
	var kage = Progress.kage_title(here)
	match rank:
		"D":
			t.append(_q_cat(here))
			t.append(_q_weeds(here))
			t.append(_q_fence(here))
			t.append(_q_babysit(here))
			t.append(_q_herbs(here, false))
			t.append(_q_guard(here))
			t.append(_q_fish(here))
			t.append(_q_repair(here))
			t.append(_q_teach(here))
		"C":
			t.append(_q_escort(here, "C"))
			t.append(_q_investigate(here))
			t.append(_q_herbs(here, true))
			t.append(_q_track(here, "C"))
			t.append(_q_border(here))
			t.append(_q_hunt(here))
			t.append(_q_relay(here))
			t.append(_q_build(here))
		"B":
			t.append(_q_stealth(here))
			t.append(_q_chase(here))
			t.append(_q_defend(here, "B"))
			t.append(_q_rescue(here))
			t.append(_q_sabotage(here))
		"A":
			t.append(_q_track(here, "A"))
			t.append(_q_escort(here, "A"))
			t.append(_q_defend(here, "A"))
		"S":
			# kanondaki "dev yılan çağıran kaçak Sannin" tipi S-rank tehdit (kanon karakter değil: kendi kaçağımız)
			var snake_spot = _spot(["oto", "kusa", "konoha"].filter(func(x): return not Game.village(x).is_empty()).pick_random(), 600, 1500)
			var mom = _npc("anne", "Dokumacı Sayo", "civ")
			mom["look"]["gender"] = "f"
			var boy = _npc("rehine", "Kaçırılan Çocuk Daichi", "kid")
			var mom_at = _inside(here, 0.15, 0.5)
			t.append({"title": "Yılan İninin Efendisi", "giver": kage, "rank": "S", "brief": "Yasak jutsular üzerinde deney yapan kaçak bir Sannin adayı, ininde dev yılan hükümdarıyla sözleşme yapmış. Köylerden kaybolan çocukların izi oraya çıkıyor. Son kaçırılan çocuğun annesini dinle, izi sür, ini bas ve çocuğu sağ getir.",
				"steps": [
					{"kind": "talk", "at": mom_at, "npc": mom, "busy": "fret", "site": "notice", "text": "Oğlu kaçırılan Sayo ile konuş.", "say": "Oğlum Daichi üç gece önce yatağından kayboldu. Pencerenin altında pul pul, soluk bir şey vardı... İlan astım, kimse bir şey görmemiş. Ne olur onu bul!"},
					{"kind": "collect", "at": _near_spot(snake_spot, 70, 110), "item": "ipucu", "n": 3, "spread": 18, "work": "clue", "label": "[F] İzi incele", "clues": ["sandal", "skin", "prints"],
						"finds": [MissionWork.clue_find("sandal"), MissionWork.clue_find("skin"), "Ayak izleri... üç yetişkin, biri çok hafif basıyor. İn bu yönde."], "text": "İne giden izleri incele (3)."},
					{"kind": "kill", "at": snake_spot, "enemy": "rogue", "n": 3, "camp": true, "night": true, "hostage": boy,
						"boss": {"name": "Kaçak Sannin Adayı Jakotsu", "hp": 5200.0, "level": 58, "power": 3.2, "style": "kuchiyose", "contract": "yılan", "contract_tier": 2},
						"text": "Yılan inini bas: efendiyi ve dev yılanını yen."},
					{"kind": "talk", "npc_id": "rehine", "text": "Daichi'nin iplerini çöz.", "say": "Yılan... yılan gitti mi? Annemi istiyorum!", "then": "follow"},
					{"kind": "talk", "npc_id": "anne", "followers": true, "reunion": "rehine", "reunion_say": ["Anne!", "Daichi! Yavrum... sağsın, sağsın!"], "pay": "pouch",
						"text": "Daichi'yi annesine götür (seni takip ediyor).", "say": "Onu bana geri getirdin... Tezgâhımdan biriktirdiğim bu kadar, al. Adını her duamda anacağım."}]})
			var pup_spot = _spot("suna", 250, 600)
			var surv = _npc("tanik", "Kervancı Bahir", "merchant")
			t.append({"title": "Kuklacı Mukuro", "giver": kage, "brief": "Rüzgar Ülkesi'nde kervanları yağmalayan efsanevi kuklacı. Sağ kalan tek kervancıyı bul, yağma yerindeki izlerden ne ile dövüşeceğini öğren ve onu durdur.",
				"steps": [
					{"kind": "talk", "at": _near_spot(pup_spot, 150, 220), "npc": surv, "busy": "fret", "text": "Yağmadan sağ kurtulan kervancıyı bul.", "say": "İnsan değildi onlar... tahtadan, gıcırdayan şeyler. İpleri tutan adam kum tepesinin ardından hiç çıkmadı. Arkadaşlarım iğneler değer değmez yere yığıldı."},
					{"kind": "collect", "at": _near_spot(pup_spot, 60, 90), "item": "ipucu", "n": 3, "spread": 16, "work": "clue", "label": "[F] İzi incele", "clues": ["puppet", "needle", "prints"],
						"finds": [MissionWork.clue_find("puppet"), MissionWork.clue_find("needle"), "Tek bir kişinin izi... ama çevresinde düzinelerce tahta ayak izi. Kuklalarını yanında yürütüyor."], "text": "Yağma yerindeki izleri incele (3)."},
					{"kind": "boss", "boss": "puppeteer", "at": pup_spot, "text": "Kuklacı Mukuro'yu yen."},
					{"kind": "talk", "npc_id": "tanik", "pay": "pouch", "text": "Kervancı Bahir'e haber ver.", "say": "Bitti mi? Gerçekten bitti mi... Çöl yolları yeniden açılır artık. Al, kervandan kurtarabildiğim bu."}]})
	var out = []
	for x in t:
		if x.is_empty():
			continue
		x["rank"] = rank
		x["village"] = here
		x["type"] = "quest"
		if not x.has("giver"):
			x["giver"] = "%s Görev Masası" % vn
		out.append(x)
	return out


func _q_cat(here: String) -> Dictionary:
	var lady = _npc("leydi", "Leydi Sumire", "vip")
	lady["look"]["gender"] = "f"
	var at = _inside(here, 0.1, 0.35)
	return {"title": "Kayıp Kedi Mikan", "brief": "Daimyo'nun eşinin kedisi Mikan yine kaçtı! Köyde bul ve yakala. Dikkat: tırmalar.",
		"steps": [
			{"kind": "talk", "at": at, "npc": lady, "text": "Leydi Sumire ile konuş.", "say": "Mikan'cığım! Kurdelesi kırmızı, kulağı yırtık... Kucağımdan fırlayıp çatılara kaçtı. Onu bana getir, ne olur!"},
			{"kind": "cat", "village": here, "text": "Kedi Mikan'ı bul ve yakala [F]."},
			{"kind": "talk", "npc_id": "leydi", "give": "cat", "text": "Mikan'ı Leydi Sumire'ye götür.", "say": "MİKAN! Gel anneciğine! ...Ah, yüzün çizik içinde. Mikan seni sevmiş demek."}]}


func _q_weeds(here: String) -> Dictionary:
	_gen_site = {}
	var farm = _place("hamlet", here)
	var site = _gen_site
	_gen_site = {}
	var n = _npc("ciftci", "Çiftçi Tagosaku", "elder")
	var q = {"title": "Tarla Temizliği", "brief": "Yaşlı çiftçinin tarlasını yabani otlar bastı. Belinden şikâyetçi; yardım et.",
		"steps": [
			{"kind": "talk", "at": farm, "npc": n, "busy": "hoe", "text": "Çiftçi Tagosaku ile konuş.", "say": "Ahh belim... Şu otlar her yeri sardı. 8 tanesini kökünden sök, sepete at; sana dango ısmarlarım!"},
			{"kind": "collect", "at": farm, "item": "yabani ot", "n": 8, "spread": 14, "work": "weed", "pile": "weeds", "label": "[F] Otu kökünden sök", "text": "Tarladaki yabani otları sök (8)."},
			{"kind": "talk", "npc_id": "ciftci", "pay": "dango", "text": "Çiftçiye dön.", "say": "Vay be, ninja dediğin böyle olur! Al bakalım, söz verdiğim dango."}]}
	if not site.is_empty():
		q["site"] = site
	return q


func _q_fence(here: String) -> Dictionary:
	var at = _inside(here, 0.3, 0.75)
	var n = _npc("teyze", "Hana Teyze", "elder")
	n["look"]["gender"] = "f"
	return {"title": "Çit Boyama", "brief": "Hana Teyze'nin bahçe çiti boyanacak. Ninja işi değil mi? Değil. Ama görev görevdir.",
		"steps": [
			{"kind": "talk", "at": at, "npc": n, "busy": "sweep", "text": "Hana Teyze ile konuş.", "say": "Sen mi geldin? Çok küçüksün ama neyse... Bahçe çitinin altı paneli boyanacak. Kova orada, damlatmadan!"},
			{"kind": "points", "at": at, "n": 6, "spread": 9, "label": "[F] Çit panelini boya", "work": "paint", "text": "Çit panellerini boya (6)."},
			{"kind": "talk", "npc_id": "teyze", "text": "Hana Teyze'ye göster.", "say": "Hmm... Şurası biraz eğri ama idare eder. Al bu da senin, aferin evladım."}]}


func _q_babysit(here: String) -> Dictionary:
	var at = _inside(here, 0.2, 0.6)
	var mom = _npc("anne", "Endişeli Anne Sayo", "civ")
	mom["look"]["gender"] = "f"
	var kid = _npc("cocuk", "Küçük Tetsu", "kid")
	kid["look"].merge({"gender": "m", "hair_style": "diken", "hair": _hex([Color(0.1, 0.08, 0.06), Color(0.35, 0.22, 0.12), Color(0.55, 0.3, 0.14)].pick_random())}, true)
	return {"title": "Bebek Bakıcılığı", "brief": "Pazara giden annenin yaramaz oğluna göz kulak ol. Kolay mı? Göreceğiz.",
		"steps": [
			{"kind": "talk", "at": at, "npc": mom, "then": "leave", "text": "Sayo ile konuş.", "say": "Çok teşekkürler! Tetsu çok hareketlidir, topuyla oynar; gözünü ayırma. Pazara gidip hemen dönerim!"},
			{"kind": "babysit", "at": at, "npc": kid, "time": 60.0, "text": "Küçük Tetsu ile oyna, gözden kaçırma."},
			{"kind": "talk", "npc_id": "anne", "text": "Sayo'ya çocuğu teslim et.", "say": "Tetsu, ninjayı yordun mu yine? Sağ ol, al bu senin."}]}


func _q_herbs(here: String, dangerous: bool) -> Dictionary:
	var area = _spot(here, 200 if dangerous else 80, 650 if dangerous else 300)
	var hosp = _inside(here, 0.05, 0.3)
	var nurse = _npc("hemsire", "Hemşire Kiyo", "civ")
	nurse["look"].merge({"gender": "f", "top": _hex(Color(0.96, 0.96, 0.97)), "top2": _hex(Color(0.96, 0.96, 0.97)), "pants": _hex(Color(0.9, 0.9, 0.92)), "top_style": "uzun"}, true)
	var s = [{"kind": "goto", "at": area, "r": 25.0, "name": "Şifalı Ot Vadisi" if dangerous else "Orman Kenarı", "text": "Şifalı otların yetiştiği yere git."},
		{"kind": "collect", "at": area, "item": "herb", "n": 6, "spread": 26, "work": "herb", "label": "[F] Şifalı otu kes", "text": "Şifalı ot topla (6).", "guard": {"enemy": "bandit", "n": 3} if dangerous else {}},
		{"kind": "talk", "at": hosp, "npc": nurse, "give": "herb_basket", "text": "Otları hastanedeki hemşireye teslim et.", "say": "Tam zamanında! Panzehir stoğu dün gece bitmişti. Ver bakayım... taze kesilmiş, kökü yerinde bırakılmış. Eline sağlık."}]
	return {"title": "Tehlikeli Vadide Şifalı Ot" if dangerous else "Şifalı Ot Toplama",
		"brief": ("Kaçak avcıların cirit attığı vadiden zehir panzehiri için ot lazım." if dangerous else "Hastane için ormandan şifalı ot topla."), "steps": s}


func _q_escort(here: String, rank: String) -> Dictionary:
	var vip = rank == "A"
	var start = _spot(here, 10, 40)
	var dest = _poi(["hamlet", "inn", "town", "settlement"], start, 2500.0)
	if dest == null or Vector2(dest[0], dest[1]).distance_to(Vector2(start[0], start[1])) < 250:
		dest = _near_spot(start, 450 if not vip else 800, 800 if not vip else 1300, true)
	var n = _npc("eskort", "Daimyo Elçisi Kanemori" if vip else "Tüccar Gonzō", "vip" if vip else "merchant")
	var amb = [[0.35, "bandit", 3], [0.75, "bandit", 3]]
	if vip:
		amb = [[0.25, "rogue", 3], [0.55, ["kiri", "iwa", "kumo"].pick_random(), 2], [0.85, "samurai", 2]]
	return {"title": "Elçiye Koruma" if vip else "Tüccar Kervanı Eskortu",
		"brief": ("Daimyo'nun elçisini güvenle karşı köye ulaştır. Kiralık suikastçılar peşinde." if vip else "Tüccar Gonzō malıyla birlikte yola çıkacak. Yolda haydut pususu bekleniyor."),
		"steps": [
			{"kind": "talk", "at": start, "npc": n, "cart": not vip, "text": "%s ile buluş." % n["name"], "say": ("Bu belgeler hayati önemde. Ben yürürüm, sen etrafı kolla. Benden 15 metreden uzaklaşma!" if vip else "Ah, ninja geldi! Yollar artık güvenli değil. Sen önden bak, ben öküzümle arkandan gelirim.")},
			{"kind": "escort", "npc_id": "eskort", "from": start, "to": dest, "ambush": amb, "text": "%s'i hedefe kadar koru." % n["name"]},
			{"kind": "talk", "npc_id": "eskort", "pay": "pouch", "text": "Teslimi tamamla.", "say": "Sağ salim vardık! Bu yolculuğu unutmayacağım. Al, bu da yol harçlığın; ücretin köyüne ayrıca gidecek."}]}


func _q_investigate(here: String) -> Dictionary:
	var victim = _npc("magdur", "Dükkân Sahibi Jubei", "merchant")
	var w1 = _npc("tanik1", "Fırıncı Oharu", "civ")
	w1["look"]["gender"] = "f"
	var w2 = _npc("tanik2", "Bekçi Daisuke", "civ")
	var camp = _spot(here, 120, 500)
	var culprits = [["Sınır dışından gelen haydutlar", true], ["Geceleri çalışan fırıncı", false], ["Köyün bekçisi", false]]
	culprits.shuffle()
	var choices = []
	for c in culprits:
		choices.append({"label": c[0], "ok": c[1], "reply": "Çamurlu sandal izleri ve kamp ateşi kokusu... Mantıklı! Kamplarına baskın yap." if c[1] else "Hmm, ipuçları buna uymuyor ama... madem öyle diyorsun. (Yanlış şüphe!)"})
	return {"title": "Pazar Hırsızlıkları", "brief": "Son haftalarda pazardaki dükkânlar geceleri soyuluyor. Tanıkları dinle, ipuçlarını topla, suçluyu bul.",
		"steps": [
			{"kind": "talk", "at": _inside(here, 0.15, 0.5), "npc": victim, "busy": "fret", "site": "stall_wrecked", "text": "Dükkân sahibi Jubei ile konuş.", "say": "Üçüncü kez! Bak şu hâle: tentem yırtık, sandıklar devrilmiş, kasam bomboş. Fırıncı Oharu gece bir şey görmüş, bekçi Daisuke de devriyedeydi."},
			{"kind": "talk", "at": _inside(here, 0.2, 0.6), "npc": w1, "busy": "knead", "site": "bakery", "text": "Tanık: Fırıncı Oharu.", "say": "Gece hamur yoğururken üç gölge gördüm. Kokuları... duman ve at gübresi gibiydi. Köyün dışına doğru koştular."},
			{"kind": "talk", "at": _inside(here, 0.2, 0.6), "npc": w2, "busy": "fold", "text": "Tanık: Bekçi Daisuke.", "say": "O gece güney yolunda çamurlu ayak izleri vardı, köyden çıkıyordu. Peşlerine düşemedim, yalnızdım."},
			{"kind": "collect", "at": _near_spot(camp, 60, 90), "item": "ipucu", "n": 3, "spread": 16, "work": "clue", "label": "[F] İzi incele", "text": "Köy dışındaki izleri incele (3).",
				"finds": ["Çamurlu sandal izleri... üç kişi, yükleri ağır. Köyden uzaklaşıyorlar.", "Sönmüş ateş, kül daha ılık. Dün gece burada kamp kurmuşlar.", "Yırtık kızıl bir bandana. Bu, haydut çetelerinin işareti."]},
			{"kind": "talk", "npc_id": "magdur", "text": "Jubei'ye bulduklarını anlat.", "say": "Çamurlu sandal izi, yanmış odun, yırtık bir haydut bandanası... Sence suçlu kim?", "choices": choices},
			{"kind": "kill", "at": camp, "enemy": "bandit", "n": 4, "camp": true, "text": "Haydut kampına baskın yap (4)."},
			{"kind": "collect", "at": camp, "item": "ganimet", "n": 1, "spread": 4, "work": "sack", "label": "[F] Çalınan malları omuzla", "text": "Kamptaki çalıntı çuvalı al (1)."},
			{"kind": "talk", "npc_id": "magdur", "give": "sack", "pay": "pouch", "text": "Çalınan malları Jubei'ye geri götür.", "say": "Paralarım! Mallarım! Sen gerçek bir dedektif-ninjasın. Al, bunu hak ettin."}]}


func _q_track(here: String, rank: String) -> Dictionary:
	var hunt = rank == "A"
	var start = _spot(here, 20, 80)
	var hide = _near_spot(start, 380 if not hunt else 700, 600 if not hunt else 1100, true)   # kaçak kampı köy içine düşmesin (2026-12-16 Discord: Otogakure'nin ortasındaydı)
	var n = _npc("izci", "İzci Ninja Kobu", "ninja")
	var boss = {}
	var name = ""
	if hunt:
		name = ["Kurogiri", "Hisame", "Garyu", "Akagane"].pick_random()
		boss = {"name": "Kaçak Jonin %s" % name, "hp": 900.0, "level": 30, "power": 2.6, "flee": true}
	return {"title": "Kaçak Jonin Avı: %s" % name if hunt else "Ninken ile İz Sürme",
		"brief": ("Köyün sırlarını satıp kaçan bir Jonin sınırda görüldü. İz sür ve onu durdur. Yakalanmamak için her şeyi yapar." if hunt else "Kaçak ninjalar bir çiftliği basmış. Ninken izcisiyle izlerini takip et."),
		"steps": [
			{"kind": "talk", "at": start, "npc": n, "text": "İzci Kobu ile buluş.", "say": "Köpeklerim kokuyu aldı. Köpeğim önden koşar, sen peşinden git. Çamurdaki sandal izleri de onların. Ben arkadan gelirim."},
			{"kind": "track", "from": start, "to": hide, "text": "Ayak izlerini takip et."},
			{"kind": "kill", "at": hide, "enemy": "rogue", "n": 3 if hunt else 2, "camp": true, "boss": boss, "text": ("%s'i yen!" % boss["name"]) if hunt else "Kaçak ninjaları yen."},
			{"kind": "goto", "at": _inside(here, 0.0, 0.2), "r": 18.0, "name": "Köy", "text": "Köye dön ve rapor ver."}]}


func _q_border(here: String) -> Dictionary:
	var others = ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki"].filter(func(x): return x != here and not Game.village(x).is_empty())
	var to: String = others.pick_random()
	var a = Vector2(Game.village(here)["x"], Game.village(here)["y"])
	var b = Vector2(Game.village(to)["x"], Game.village(to)["y"])
	var mid = a.lerp(b, 0.45)
	var cp = _near_spot([mid.x, mid.y], 0, 40)
	var g = _npc("nobetci", "Sınır Nöbetçisi", "ninja")
	var clerk = _npc("katip", "Kâtip Tomoe", "civ")
	var pw = [["Kızıl ay ağaçları yakmaz", true], ["Rüzgar kumları taşır", false], ["Su taşı deler", false]]
	pw.shuffle()
	var choices = []
	for p in pw:
		choices.append({"label": "\"%s\"" % p[0], "ok": p[1], "reply": "Doğru parola. Geçebilirsin, yolun açık olsun." if p[1] else "YANLIŞ! Casus! Yakalayın onu!", "wrong": "ambush"})
	return {"title": "Gizli Mektup: %s" % Game.village(to)["name"], "brief": "Mühürlü mektubu %s'e ulaştır. Sınır karakolunda parola sorulacak: 'Kızıl ay ağaçları yakmaz'. Unutma!" % Game.village(to)["name"],
		"steps": [
			{"kind": "talk", "at": cp, "npc": g, "busy": "fold", "site": "checkpoint", "on_ok": "barrier", "text": "Sınır karakoluna git, parolayı söyle.", "say": "Dur! Buradan öteye mühürlü izin olmadan geçilmez. Parola?", "choices": choices},
			{"kind": "talk", "at": _inside(to, 0.05, 0.3), "npc": clerk, "give": "letter", "text": "Mektubu %s kâtibine elden teslim et." % Game.village(to)["name"], "say": "Mühür sağlam, kimse açmamış. %s'den haber bekliyorduk. Görevini tamamladın, ninja." % Game.village(here)["name"]}]}


## Av: avcının kampı, ormanda gerçek hayvanlar (vurulur, omuzlanır, askıya asılır)
func _q_hunt(here: String) -> Dictionary:
	var camp = _spot(here, 220, 460)
	var h = _npc("avci", ["Avcı Gonta", "Avcı Matagi", "Avcı Tetsuo", "Avcı Ushio"].pick_random(), "elder")
	return {"title": "Av Mevsimi", "brief": "Köyün kasabına et getiren yaşlı avcının dizleri artık tutmuyor. Kampına git, onun yerine ava çık: hayvanı vur, omuzla, askıya as.",
		"steps": [
			{"kind": "talk", "at": camp, "npc": h, "busy": "fold", "site": "hunt_camp", "text": "Avcıyla kampında konuş.", "say": "Dizlerim bu yıl beni yarı yolda bıraktı evlat. Sürü şu ilerideki açıklıkta otluyor. Rüzgârı arkana alma, koşma: önünü görür, ayak sesini duyar. Arkasından sokul ya da uzaktan vur. İki tane yeter; vurduğunu omuzla, şu askıya as."},
			{"kind": "points", "at": _near_spot(camp, 45, 70), "n": 2, "work": "hunt", "label": "[F] Avı askıya as", "text": "Avı vur, omuzla ve kamptaki askıya as (2)."},
			{"kind": "talk", "npc_id": "avci", "pay": "pouch", "text": "Avcıya dön.", "say": "Temiz iş. Postu yırtmamışsın bile. Kasaba bu akşam et çıkar; bu da senin payın."}]}


## Kapı nöbeti: fenerleri yak, gelen yolcuların yükünü denetle; biri kaçakçı
func _q_guard(here: String) -> Dictionary:
	var v = Game.village(here)
	var gl: Array = v.get("gates", [])
	var ang = deg_to_rad(float(gl[0]) if not gl.is_empty() else 180.0)
	var out = Vector2(sin(ang), cos(ang))
	var gm = Vector2(v["x"], v["y"]) + out * (float(v["r"]) + 24.0)
	var side = Vector2(out.y, -out.x)
	var post = gm + side * 7.0
	var g = _npc("nobetci", ["Nöbetçi Hayate", "Nöbetçi Kotetsu", "Nöbetçi Daisuke", "Nöbetçi Mozuku"].pick_random(), "ninja")
	var others = ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki"].filter(func(x): return x != here and not Game.village(x).is_empty())
	others.shuffle()
	var from_v: String = Game.village(others[0])["name"]
	var folk = [
		{"name": "Pirinç Tüccarı Heita", "kind": "merchant", "goods": "rice", "say": "İyi akşamlar ninja. %s yolundan geliyorum, yarınki pazara pirinç yetiştireceğim. Sırtım koptu zaten." % from_v, "open": "Buyur bak, pirinçten başka ne olacak? Elini çabuk tut da karanlığa kalmayayım.", "pass": "Sağ ol evlat, eline sağlık."},
		{"name": "Kumaşçı Orie", "kind": "civ", "goods": "cloth", "f": true, "say": "Aman, kapı kapanmadan yetiştim! Terziye kumaş getiriyorum; düğün varmış diyorlar.", "open": "Dikkat et, ipek o! Kirli elle tutma sakın.", "pass": "Çok naziksin."},
		{"name": "Balıkçı Sazae", "kind": "elder", "goods": "fish", "say": "Hah, nöbet değişmiş bakıyorum. Kurutulmuş balık, her hafta getiririm; eski nöbetçi tanırdı beni.", "open": "Kokusundan belli değil mi? Aç, aç, bak.", "pass": "Hadi kolay gelsin."}]
	folk.shuffle()
	folk = folk.slice(0, 2)
	folk.insert(randi_range(0, 2), {"name": "Yolcu Jirobei", "kind": "civ", "goods": "tags", "bad": true, "say": "Akşam akşam ne nöbeti canım... Dayımı görmeye geldim, bohçada çamaşırdan başka bir şey yok. Hadi geçeyim, yorgunum.", "open": "Dur, ona dokunma! ...Tamam. Madem gördün, bu kapıdan sağ çıkamazsın!", "pass": "He he... Sağ ol ninja. Çok sağ ol."})
	var steps = [
		{"kind": "talk", "at": [post.x, post.y], "npc": g, "busy": "fold", "site": "guard_post", "text": "Kapıdaki nöbetçiden nöbeti devral.", "say": "Sonunda geldin! Çocuğum ateşler içinde, eve gitmem şart. Hava kararıyor: önce yol fenerlerini yak. Sonra kapıya gelen herkesi durdur, yükünü açtır. Son günlerde köye patlayıcı mühür sokmaya çalışan biri varmış, gözünü dört aç."},
		{"kind": "points", "at": [gm.x + out.x * 8.0, gm.y + out.y * 8.0], "n": 3, "work": "lamp", "night": true, "label": "[F] Feneri yak", "text": "Kapı yolundaki fenerleri yak (3)."}]
	for i in folk.size():
		var f: Dictionary = folk[i]
		var n = _npc("yolcu%d" % i, f["name"], f["kind"])
		if f.get("f", false):
			n["look"]["gender"] = "f"
		var stop = gm + out * 10.0 + side * (1.5 - i)
		var bad: bool = f.get("bad", false)
		var st0 = {"kind": "talk", "at": [stop.x, stop.y], "from": [gm.x + out.x * 42.0, gm.y + out.y * 42.0], "npc": n, "then": "leave", "text": "Yoldan biri geliyor: durdur ve denetle.", "say": f["say"],
			"choices": [
				{"label": "Yükünü aç, bakacağım.", "search": f["goods"], "reply": f["open"], "flag": "caught" if bad else "checked%d" % i},
				{"label": "Geçebilirsin.", "reply": f["pass"], "ok": not bad, "flag": "passed" if bad else "waved%d" % i}]}
		if bad:
			st0["leave_if"] = "passed"
		steps.append(st0)
		if bad:
			steps.append({"kind": "kill", "at": [stop.x, stop.y], "at_npc": "yolcu%d" % i, "enemy": "bandit", "n": 1, "boss": {"name": "Kaçakçı Jirobei", "hp": 700.0, "level": 7, "power": 1.0}, "skip_if": "passed", "text": "Kaçakçıyı etkisiz hale getir."})
	steps.append({"kind": "talk", "npc_id": "nobetci", "pay": "pouch", "text": "Nöbeti teslim et.", "say": "Mühürleri kapıda yakalamışsın! Köy bu gece rahat uyur. Ateşi de düştü küçüğün... Borcum olsun.",
		"say_if": ["passed", "Biri bohçası açılmadan geçmiş diyorlar; depoda patlama oldu, şükür ki ölen yok. Nöbet böyle tutulmaz... Yine de geldiğin için sağ ol."]})
	return {"title": "Kapı Nöbeti", "brief": "Kapı nöbetçisinin çocuğu hasta; akşam nöbetini sen devralacaksın. Fenerleri yak, gelen yolcuların yükünü denetle.", "steps": steps}


## Haber zinciri: köyün çevresindeki işaret ateşi kulelerine haberi ulaştır; her kule ateşini yakar
func _q_relay(here: String) -> Dictionary:
	var vn: String = Game.village(here)["name"]
	var nw: Array = LazyFx.g("WorldNews").recent()
	var news = String(nw[nw.size() - 1]) if not nw.is_empty() else "Sınır boyunda yabancı ninja izleri görüldü"
	var names = ["Gaku", "Tobio", "Renji", "Isamu", "Hokuto", "Shinpei"]
	names.shuffle()
	var steps = []
	var a0 = randf() * TAU
	var v = Game.village(here)
	for i in 3:
		var rr = float(v["r"]) + randf_range(170.0, 300.0)
		var a = a0 + i * 280.0 / rr   # sınır boyunca dizili: kuleler birbirinin dumanını görür
		var at = _near_spot([float(v["x"]) + cos(a) * rr, float(v["y"]) + sin(a) * rr], 0, 60)
		var n = _npc("isaret%d" % i, "İşaret Nöbetçisi %s" % names[i], "ninja")
		var st0 = {"kind": "talk", "at": at, "npc": n, "busy": "fold", "site": "beacon%d" % i, "on_ok": "beacon", "early": true,
			"text": "%d. işaret kulesine haberi ulaştır." % (i + 1),
			"say": ["%s'den ulak mı? Oku bakalım... \"%s.\" Anlaşıldı, ateşi yakıyorum. Öteki kuleler dumanı görünce hazır olur." % [vn, news],
				"Duman gördüm, bir şeyler olduğunu anlamıştım. \"%s\" ha... Ateşi yakıyorum, sen yoluna devam et." % news,
				"Son kule burası. Parşömeni ben alayım, kayda geçsin. Üç ateş de yandı: bütün sınır haberi aldı."][i]}
		if i == 2:
			st0["give"] = "scroll"
			st0["pay"] = "pouch"
		steps.append(st0)
	return {"title": "Ateş Zinciri", "brief": "Haberci şahini yaralandı. Haberi köyün çevresindeki üç işaret kulesine sen taşıyacaksın: \"%s.\" Her kule ateşini yakınca sınır boyu alarma geçer." % news, "steps": steps}


## Köyün çevresinde kıyı: suyun kenarındaki kara noktası (harita koordinatı). Su yoksa boş: o köyde balık görevi çıkmaz.
var _shores := {}   # köy -> bulunan kıyı noktaları (oturum boyunca bir kez aranır)
func _shore(here: String) -> Array:
	if not _shores.has(here):
		var found = []
		var v = Game.village(here)
		var c = _w([v["x"], v["y"]])
		var r0 = float(v["r"])
		var rr = r0 * 1.03
		# nehirler ince: halkaları ~35 m yay adımıyla tara, yakından uzağa
		while rr < r0 * 2.1 and found.size() < 8:
			var n = int(TAU * rr / 35.0)
			var a0 = randf() * TAU
			for k in n:
				var a = a0 + TAU * k / float(n)
				var dv = Vector3(cos(a), 0, sin(a))
				var p = c + dv * rr
				if Game.terrain_height(p.x, p.z) > -0.9:
					continue
				# sudan köye doğru yürü: ilk kuru nokta kıyıdır
				for b in range(1, 24):
					var q = p - dv * b * 1.5
					var h = Game.terrain_height(q.x, q.z)
					if h < 0.3:
						continue
					if h < 1.6 and Game.road_at(q.x, q.z) <= 0.0 and not Game.in_village_wall(q.x, q.z) and Game.terrain_height(q.x + dv.x * 8.0, q.z + dv.z * 8.0) < -0.5:
						var mp = Game.to_map(q)
						if found.all(func(f): return Vector2(f[0], f[1]).distance_to(mp) > 120.0):
							found.append([mp.x, mp.y])
					break
				if found.size() >= 8:
					break
			rr += 70.0
		_shores[here] = found
	var lst: Array = _shores[here]
	return lst.pick_random() if not lst.is_empty() else []


## Balık: kıyıda iskele, şamandıra batınca çek
func _q_fish(here: String) -> Dictionary:
	var sh = _shore(here)
	if sh.is_empty():
		return {}
	var f = _npc("balikci", ["Balıkçı Urashima", "Balıkçı Kajiki", "Balıkçı Tomozo"].pick_random(), "elder")
	return {"title": "Akşam Balığı", "brief": "Yaşlı balıkçının eli titriyor, oltayı tutamıyor. İskelesinden onun yerine üç balık tut: şamandıra batınca çek, erken davranırsan balık ürker.",
		"steps": [
			{"kind": "talk", "at": sh, "npc": f, "busy": "fold", "site": "fish_dock", "text": "Balıkçıyla iskelesinde konuş.", "say": "Elim artık oltayı tutmuyor evlat. İskelenin ucuna geç, oltayı halkaların üstüne at. Şamandıra oynaşır, aldırma; dibe battığı an asıl. Erken çekersen kaçar, geç kalırsan yemi yer gider. Üç balık çorbaya yeter."},
			{"kind": "points", "at": sh, "n": 3, "work": "fish", "label": "[F] Oltayı at", "text": "İskeleden balık tut (3)."},
			{"kind": "talk", "npc_id": "balikci", "pay": "pouch", "text": "Balıkçıya dön.", "say": "Sepet dolmuş! Şu irisi tam çorbalık. Bileğin sağlam, sabrın da var; ikisi bir arada az bulunur."}]}


## Onarım: fırtınanın kırdığı duvar tahtalarını yenile
func _q_repair(here: String) -> Dictionary:
	var at = _spot(here, 110, 320)
	var o = _npc("evsahibi", ["Dul Kadın Ohana", "Değirmenci Gonpachi", "Yaşlı Shizu"].pick_random(), "elder")
	return {"title": "Fırtına Hasarı", "brief": "Geçen geceki fırtına köy dışındaki bir kulübenin ön duvarını kırmış. İstiften tahta taşı, boşluklara yerleştir, çak.",
		"steps": [
			{"kind": "talk", "at": at, "npc": o, "busy": "fret", "site": "repair_house", "text": "Kulübenin sahibiyle konuş.", "say": "Rüzgâr duvarı kâğıt gibi yırttı! Kereste şurada istifli ama bu yaşta ben çekiç sallayamam. Dört tahta kırık; yenisini yerine koy, sağlamca çak. Gece yine yağmur gelecekmiş."},
			{"kind": "points", "at": at, "n": 4, "work": "plank", "label": "[F] Tahta getir ve çak", "text": "Kırık tahtaları yenile (4)."},
			{"kind": "talk", "npc_id": "evsahibi", "pay": "pouch", "text": "Ev sahibine haber ver.", "say": "Eskisinden sağlam oldu! Bu gece rahat uyurum artık. Al şunu, az ama gönülden."}]}


## İnşaat: ustayla birlikte ambarı temelden çatıya kur
func _q_build(here: String) -> Dictionary:
	var at = _spot(here, 100, 300)
	var u = _npc("usta", ["Marangoz Usta Daiku", "Marangoz Usta Kanna", "Marangoz Usta Genzo"].pick_random(), "merchant")
	return {"title": "Yeni Ambar", "brief": "Köyün kış erzağı için yeni bir ambar kurulacak. Marangoz ustanın çırağı hasta; tomrukları sen taşıyacak, usta çakarken sen tutacaksın. Yapı dört aşamada yükselir.",
		"steps": [
			{"kind": "talk", "at": at, "npc": u, "busy": "fold", "site": "build_lot", "text": "Marangoz ustayla inşaat alanında konuş.", "say": "Çırağım yatağa düştü, kış da kapıda. Temel taşları yerinde. Sen tomruğu omuzla getir, yerine oturt; ben çakarım. Önce direkler, sonra kirişler, duvarlar, en son çatı."},
			{"kind": "points", "at": at, "n": 4, "work": "build", "label": "[F] Tomruk getir", "text": "Ambarı kur: direk, kiriş, duvar, çatı (4)."},
			{"kind": "talk", "npc_id": "usta", "pay": "pouch", "text": "Ustayla işi bitir.", "say": "Bir günde ambar! Ninja dediğin iki çırak eder. Kapısını yarın takarım; bu senin yevmiyen."}]}


## Ders: akademi öğrencilerine kunai atışı öğret
func _q_teach(here: String) -> Dictionary:
	var at = _inside(here, 0.25, 0.6)
	var s = _npc("sensei", ["Akademi Hocası Funeno", "Akademi Hocası Daikoku", "Akademi Hocası Suzume"].pick_random(), "ninja")
	return {"title": "Atış Dersi", "brief": "Akademi hocası rapora çağrıldı; kunai dersini sen vereceksin. Önce kendin at, sonra öğrencinin duruşunu düzelt.",
		"steps": [
			{"kind": "talk", "at": at, "npc": s, "busy": "fold", "site": "class_yard", "text": "Akademi hocasıyla konuş.", "say": "Rapora çağrıldım, sınıf sana emanet. Üçü de hevesli ama kunaiyi taş atar gibi atıyorlar. Önce sen göster, sonra tek tek duruşlarını düzelt."},
			{"kind": "points", "at": at, "n": 3, "work": "teach", "label": "[F] Öğrenciye göster", "text": "Öğrencilere kunai atışını öğret (3)."},
			{"kind": "talk", "npc_id": "sensei", "pay": "pouch", "text": "Hocaya dersi anlat.", "say": "Üçü de hedefi tutturmuş! Bana haftalardır yapamadığımı bir derste yapmışsın. Belki bir gün bu kürsü senin olur."}]}


func _q_stealth(here: String) -> Dictionary:
	var camp = _spot(here, 250, 700)
	return {"title": "Gece Sızması", "brief": "Kaçakçılar köyden çalınan şifre kitabını kamplarında saklıyor. Gece sız, kitabı al. Fark edilirsen alarm çalar!",
		"steps": [
			{"kind": "goto", "at": _near_spot(camp, 70, 90), "r": 10.0, "name": "Kamp Yakını", "night": true, "text": "Gece olunca kampın yakınına git."},
			{"kind": "stealth", "at": camp, "enemy": "rogue", "n": 4, "text": "Fark edilmeden şifre kitabını al [F] (kırmızı görüş alanlarından uzak dur)."},
			{"kind": "talk", "at": _inside(here, 0.0, 0.25), "npc": _npc("sifreci", "Şifre Subayı Kōsuke", "ninja"), "give": "book", "text": "Kitabı şifre subayına elden teslim et.", "say": "Sayfalar tam, mühür yerinde. Kaçakçılar hâlâ şifreyi çözdüklerini sanıyor olmalı. Temiz iş."}]}


func _q_chase(here: String) -> Dictionary:
	var market = _inside(here, 0.15, 0.55)
	return {"title": "Çalınan Parşömen", "brief": "Pazarda bir hırsız tapınaktan çalınan mühür parşömenini kaçırıyor! Kaçmadan yakala.",
		"steps": [
			{"kind": "goto", "at": market, "r": 10.0, "name": "Pazar", "text": "Pazara git."},
			{"kind": "chase", "at": market, "time": 75.0, "drop": "scroll", "text": "Hırsızı yakala! (yakına gel / vur)"},
			{"kind": "talk", "at": _inside(here, 0.0, 0.25), "npc": _npc("rahip", "Rahip Jikai", "elder"), "give": "scroll", "text": "Parşömeni Rahip Jikai'ye elden teslim et.", "say": "Mühür bozulmamış... Tapınağın yüz yıllık emaneti. Tanrılar adımlarını korusun, genç ninja."}]}


func _q_defend(here: String, rank: String) -> Dictionary:
	var a = rank == "A"
	var spot = _poi(["hamlet", "farm", "border", "outpost"], _inside(here), 1500.0)
	if spot == null:
		spot = _spot(here, 200, 600)
	var e = _npc("muhtar", "Köy Muhtarı Genzo" if not a else "Karakol Komutanı Iwao", "elder" if not a else "ninja")
	var enemy = "bandit" if not a else ["kiri", "iwa", "kumo", "suna"].filter(func(x): return x != here).pick_random()
	return {"title": "Sınır Karakolu Savunması" if a else "Köy Savunması",
		"brief": ("Düşman köyün öncü birlikleri karakola saldıracak. Dalgaları geri püskürt, komutanlarını yen." if a else "Bir haydut çetesi küçük bir köyü yağmalamak üzere. Köylüleri koru!"),
		"steps": [
			{"kind": "talk", "at": spot, "npc": e, "text": "%s ile konuş." % e["name"], "say": ("Gözcülerimiz üç birlik gördü. Hazırlan, geliyorlar!" if a else "Ninja! Tanrılara şükür. Haydutlar gün batmadan saldıracak, lütfen bize yardım et!")},
			{"kind": "defend", "at": spot, "enemy": enemy, "waves": [3, 4, 4] if a else [3, 3, 4], "barricade": true, "text": "Saldırı dalgalarını püskürt."},
			{"kind": "talk", "npc_id": "muhtar", "pay": "pouch", "text": "%s ile konuş." % e["name"], "say": "Başardın! Bu köy sana minnettar. Hikâyeni çocuklarımıza anlatacağız. Köylüler aralarında topladı, kabul et."}]}


func _q_rescue(here: String) -> Dictionary:
	var camp = _spot(here, 250, 700)
	var h = _npc("rehine", "Kaçırılan Tüccar Kızı Ume", "hostage")
	h["look"]["gender"] = "f"
	return {"title": "Rehine Kurtarma", "brief": "Bir tüccarın kızı fidye için kaçırıldı. Kampı bul, muhafızları etkisiz hale getir ve kızı sağ salim köye getir.",
		"steps": [
			{"kind": "kill", "at": camp, "enemy": "bandit", "n": 5, "camp": true, "night": true, "hostage": h, "text": "Kamptaki muhafızları yen (5)."},
			{"kind": "talk", "npc_id": "rehine", "text": "Rehineyi çöz.", "say": "Kurtarıcım! Bacağım uyuştu ama yürüyebilirim, beni buradan çıkar!", "then": "follow"},
			{"kind": "talk", "at": _inside(here, 0.0, 0.3), "npc": _npc("baba", "Tüccar Hachirō", "merchant"), "followers": true, "reunion": "rehine", "pay": "pouch", "text": "Ume'yi köyde bekleyen babasına götür (seni takip ediyor).", "say": "Ume! Kızım... Ninja, sana borcumu ödeyemem. Bunu al, lütfen."}]}


func _q_sabotage(here: String) -> Dictionary:
	var camp = _spot(here, 300, 750)
	var safe = _near_spot(camp, 70, 90)
	return {"title": "İkmal Sabotajı", "brief": "Düşman casusların ikmal kampındaki sandıklara patlayıcı mühür yerleştir, uzaklaş ve ateşle.",
		"steps": [
			{"kind": "points", "at": camp, "n": 4, "spread": 14, "label": "[F] Patlayıcı mühür yapıştır", "fx": "tag", "work": "tag", "camp": true, "guards": {"enemy": "rogue", "n": 3}, "text": "Sandıklara patlayıcı mühür yerleştir (4)."},
			{"kind": "goto", "at": safe, "r": 10.0, "name": "Güvenli Mesafe", "boom": camp, "text": "Güvenli mesafeye çekil ve mühürleri ateşle!"},
			{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "Köy", "text": "Köye dön ve rapor ver."}]}


## Soruşturmanın olay yeri (mağdurun başında beklediği yer): metindeki olaya göre
func _crime_site(txt: String) -> String:
	var t = txt.to_lower()
	for pair in [["kuyu", "well_poisoned"], ["ambar", "barn_robbed"], ["ahır", "stable_burnt"], ["atölye", "workbench"], ["fabrika", "workbench"], ["kaybol", "notice"], ["kayıp", "notice"]]:
		if String(pair[0]) in t:
			return String(pair[1])
	return ""


# ------------------------------------------------------------------ köye özgü görevler (MissionLocal.POOL)
func _from_spec(here: String, sp: Dictionary) -> Dictionary:
	var r: String = sp["r"]
	var e: String = sp.get("e", "bandit")
	var en: String = sp.get("en", "")
	var giver = _npc("veren", sp.get("g", "Köylü"), "elder" if r == "D" else "civ")
	var steps = []
	match sp["p"]:
		"escort":
			var start = _spot(here, 10, 40)
			var dest = _poi(["hamlet", "inn", "town", "oasis", "harbor", "port"], start, 2500.0)
			if dest == null or Vector2(dest[0], dest[1]).distance_to(Vector2(start[0], start[1])) < 250:
				dest = _near_spot(start, 450, 900, true)
			var n = _npc("eskort", sp["npc"], "merchant")
			var amb = [[0.35, e, 3, en], [0.75, e, 3, en]]
			if r in ["A", "S"]:
				amb.append([0.9, e, 3, en])
			steps = [{"kind": "talk", "at": start, "npc": n, "text": "%s ile buluş." % sp["npc"], "say": sp.get("s1", "")},
				{"kind": "escort", "npc_id": "eskort", "from": start, "to": dest, "ambush": amb, "text": "%s'i hedefe kadar koru." % sp["npc"]},
				{"kind": "talk", "npc_id": "eskort", "text": "Teslimi tamamla.", "say": sp.get("s2", "")}]
		"camp":
			var at = _inside(here, 0.2, 0.6)
			var camp = _spot(here, 200, 700)
			var boss = {}
			if sp.has("boss"):
				boss = {"name": sp["boss"], "hp": 500.0 + RANK_IDX[r] * 250.0, "level": 8 + RANK_IDX[r] * 8, "power": 1.6 + RANK_IDX[r] * 0.3, "flee": r in ["A", "S"]}
			steps = [{"kind": "talk", "at": at, "npc": giver, "text": "%s ile konuş." % giver["name"], "say": sp.get("s1", "")},
				{"kind": "kill", "at": camp, "enemy": e, "ename": en, "n": int(sp.get("n", 4)) + (1 if not boss.is_empty() else 0), "camp": true, "boss": boss, "text": "%s kampını dağıt." % (en if en != "" else "Düşman")},
				{"kind": "talk", "npc_id": "veren", "text": "%s'e dön." % giver["name"], "say": sp.get("s2", "")}]
		"collect":
			var pk = _place_kind("%s %s %s %s" % [sp.get("t", ""), sp.get("b", ""), sp.get("item", ""), sp.get("g", "")])
			var area = _place(pk, here)
			if area == null:
				area = _spot(here, 120, 600)
			var g = {"enemy": sp["ge"], "n": int(sp.get("gn", 2)), "ename": en} if sp.has("ge") else {}
			var g_at = _near_spot(area, 10, 25) if pk in ["hamlet", "inn", "shrine", "dock", "onsen"] else _inside(here, 0.2, 0.6)
			steps = [{"kind": "talk", "at": g_at, "npc": giver, "text": "%s ile konuş." % giver["name"], "say": sp.get("s1", "")},
				{"kind": "collect", "at": area, "item": sp["item"], "n": int(sp["n"]), "spread": 30, "guard": g, "text": Lang.t("%s topla (%d).") % [Lang.t(String(sp["item"])).capitalize(), int(sp["n"])]},
				{"kind": "talk", "npc_id": "veren", "text": "%s'e götür." % giver["name"], "say": sp.get("s2", "")}]
		"defend":
			var dk = _place_kind("%s %s" % [sp.get("t", ""), sp.get("b", "")])
			var spot = _place(dk if dk != "" else "hamlet", here)
			if spot == null:
				spot = _spot(here, 150, 600)
			steps = [{"kind": "talk", "at": spot, "npc": giver, "text": "%s ile konuş." % giver["name"], "say": sp.get("s1", "")},
				{"kind": "defend", "at": spot, "enemy": e, "ename": en, "waves": sp.get("w", [3, 3]), "barricade": ["Baskın", "Kuşatma", "Savunma"].any(func(k): return k in String(sp.get("t", ""))), "text": "Saldırıları püskürt."},
				{"kind": "talk", "npc_id": "veren", "text": "%s ile konuş." % giver["name"], "say": sp.get("s2", "")}]
		"rescue":
			var camp = _spot(here, 200, 650)
			var h = _npc("rehine", sp["hostage"], "hostage")
			steps = [{"kind": "kill", "at": camp, "enemy": e, "ename": en, "n": int(sp.get("n", 4)), "camp": true, "hostage": h, "text": "Muhafızları yen (%d)." % int(sp.get("n", 4))},
				{"kind": "talk", "npc_id": "rehine", "text": "%s'i çöz." % sp["hostage"], "say": sp.get("s", ""), "then": "follow"},
				{"kind": "talk", "at": _inside(here, 0.0, 0.3), "npc": _npc("yakin", sp.get("kin", "Bekleyen Yakını"), "civ"), "followers": true, "reunion": "rehine",
					"reunion_say": [sp.get("k1", "Döndüm!"), sp.get("k2", "Sağsın! Şükürler olsun...")], "pay": "pouch",
					"text": "%s seni takip ediyor: köyde bekleyen %s ile buluştur." % [sp["hostage"], sp.get("kin", "yakını")],
					"say": sp.get("s2", "Onu sağ salim getirdin. Bu iyiliği unutmayacağız; al, lütfen kabul et.")}]
		"patrol":
			var w1 = _spot(here, 120, 300)
			var w2 = _near_spot(w1, 200, 320)
			var w3 = _near_spot(w2, 200, 320)
			steps = [{"kind": "goto", "at": w1, "r": 12.0, "name": "Devriye Noktası 1", "text": "Devriye noktası 1."},
				{"kind": "goto", "at": w2, "r": 12.0, "name": "Devriye Noktası 2", "text": "Devriye noktası 2."},
				{"kind": "kill", "at": w3, "enemy": e, "ename": en, "n": int(sp.get("n", 2)), "text": "Son noktadaki şüphelileri yakala."},
				{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "Köy", "text": "Köye dön ve rapor ver."}]
		"duel":
			var at = _spot(here, 30, 150)
			var opp = _npc("rakip", sp.get("g", en), "ninja")
			steps = [{"kind": "talk", "at": at, "npc": opp, "text": "%s ile buluş." % opp["name"], "say": sp.get("s1", "")},
				{"kind": "kill", "at": at, "at_npc": "rakip", "enemy": e, "n": 1, "boss": {"name": en, "hp": float(sp.get("hp", 700.0)), "level": int(sp.get("lv", 22)), "power": 2.0 + RANK_IDX[r] * 0.3}, "text": "Düelloyu kazan: %s" % en},
				{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "Köy", "say": [en, sp.get("s2", "")], "text": "Köye dön."}]
		"investigate":
			var v = _npc("veren", sp.get("g", "Mağdur"), "merchant")
			var w1 = _npc("tanik1", sp["w1"], "civ")
			var w2 = _npc("tanik2", sp["w2"], "civ")
			var camp = _spot(here, 150, 550)
			var choices = []
			for c in sp["c"]:
				choices.append({"label": c[0], "ok": c[1], "reply": "İpuçları bunu gösteriyor. Peşlerine düş!" if c[1] else "Hmm... ipuçları buna uymuyor ama madem öyle diyorsun. (Yanlış şüphe!)"})
			choices.shuffle()
			var s0 = {"kind": "talk", "at": _inside(here, 0.15, 0.5), "npc": v, "busy": "fret", "text": "%s ile konuş." % v["name"], "say": sp["b"]}
			var crime = _crime_site("%s %s" % [sp["t"], sp["b"]])
			if crime != "":
				s0["site"] = crime
			var trail = ["prints", MissionWork.clue_kind(String(sp["item"])), "ash"]
			steps = [s0,
				{"kind": "talk", "at": _inside(here, 0.2, 0.6), "npc": w1, "text": "Tanık: %s." % sp["w1"], "say": sp["w1s"]},
				{"kind": "talk", "at": _inside(here, 0.2, 0.6), "npc": w2, "text": "Tanık: %s." % sp["w2"], "say": sp["w2s"]},
				{"kind": "collect", "at": _near_spot(camp, 60, 90), "item": sp["item"], "n": 3, "spread": 16, "work": "clue", "label": "[F] İzi incele", "clues": trail,
					"finds": trail.map(func(k): return MissionWork.clue_find(k, int(sp.get("n", 3)))), "text": "Köy dışındaki izleri incele (3)."},
				{"kind": "talk", "npc_id": "veren", "text": "%s'e anlat." % v["name"], "say": "Bulduklarına göre suçlu kim?", "choices": choices},
				{"kind": "kill", "at": camp, "enemy": e, "ename": en, "n": int(sp.get("n", 3)), "camp": true, "text": "Suçluları yakala."},
				{"kind": "talk", "npc_id": "veren", "text": "%s'e dön." % v["name"], "say": "Gerçek ortaya çıktı. Köy sana minnettar."}]
			giver = v
		"chase":
			# olay yeri açık zeminde: rastgele nokta bir binanın (ör. hastane) içine düşünce işaret orayı gösteriyor, oyuncu yaklaşamıyor, kaçak da içeride doğuyordu
			var mw = open_ground(_w(_inside(here, 0.15, 0.55)), 40.0)
			var mm = Game.to_map(mw)
			var market = [mm.x, mm.y]
			steps = [{"kind": "goto", "at": market, "r": 10.0, "name": "Olay Yeri", "text": "Olay yerine git."},
				{"kind": "chase", "at": market, "time": 75.0, "thief": sp.get("en", "Kaçak"), "text": "Kaçağı yakala!"},
				{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "Köy", "text": "Köye dön ve teslim et."}]
		"stealth":
			var camp = _spot(here, 250, 700)
			steps = [{"kind": "goto", "at": _near_spot(camp, 70, 90), "r": 10.0, "name": "Hedef Yakını", "night": true, "text": "Gece olunca hedefin yakınına git."},
				{"kind": "stealth", "at": camp, "enemy": e, "ename": en, "n": 4, "goal": Lang.t(String(sp.get("item", "belge"))).capitalize(), "text": Lang.t("Fark edilmeden %s al [F].") % Lang.t(String(sp.get("item", "belgeyi")))},
				{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "Köy", "text": "Köye dön."}]
	if steps.is_empty():
		_gen_site = {}
		return {}
	var out = {"title": sp["t"], "brief": sp["b"], "giver": giver["name"] if sp.has("g") else "%s Görev Masası" % Game.village(here).get("name", here),
		"steps": steps, "rank": r, "village": here, "type": "quest", "local": true}
	if not _gen_site.is_empty():
		out["site"] = _gen_site
		_gen_site = {}
	return out


# ------------------------------------------------------------------ görev masası (veri API'si + varsayılan diyalog)
var _boards := {}   # köy -> {"t": msec, "list": [...], "rank": int}
var _board_seq := 0


func rep(vid: String) -> int:
	return int(Game.profile.get("rep", {}).get(vid, 0))


## Köy dışından gelenler itibar kazanana kadar az ve düşük rütbeli görev görür
func board_limits(vid: String) -> Dictionary:
	var ranks: Array = RANK_FOR[int(Game.profile["rank"])].duplicate()
	var note = ""
	# chūnin: jōnin terfisi 6 B-rank + 4 A-rank görev ister; Güç 60'tan itibaren panoda A-rank görevler de çıkar
	if int(Game.profile["rank"]) == 2:
		if int(Game.profile.get("level", 1)) >= 60:
			ranks.append("A")
		else:
			note = "A-rank görevler Güç 60'ta açılır (jōnin terfisi için Güç 90 + 6 B-rank + 4 A-rank gerekli)."
	# genin takımı olan hoca: takımına D/C görevleri de verilir (kanon: Kakashi ve Takım 7)
	if int(Game.profile["rank"]) >= 3 and String(Game.profile.get("pupils", {}).get("state", "")) == "active":
		for r in ["C", "D"]:
			if not r in ranks:
				ranks.push_front(r)
	if vid == Progress.home():
		return {"ranks": ranks, "max": 6, "note": note}
	var rp = rep(vid)
	if rp < 20:
		var low = ranks.filter(func(x): return x in ["D", "C"])
		return {"ranks": low if not low.is_empty() else ["C"], "max": 2, "note": "Yabancısın: itibar 20 olunca daha fazla görev açılır (şu an %d)." % rp}
	if rp < 60:
		return {"ranks": ranks.filter(func(x): return x != "S"), "max": 4, "note": "Tanınıyorsun: itibar 60 olunca S-rank dahil tüm görevler açılır (şu an %d)." % rp}
	return {"ranks": ranks, "max": 6, "note": ""}


## Görev masası verisi: [{id, title, rank, village, giver, brief, objectives, rewards{ryo,xp,gear_chance,rep}, local, steps}]
func board_missions(vid: String, refresh := false) -> Array:
	if vid == LazyFx.g("RogueJobs").BOARD:
		return LazyFx.g("RogueJobs").board(refresh)   # yeraltı panosu
	var now = Time.get_ticks_msec()
	if not refresh and _boards.has(vid) and now - int(_boards[vid]["t"]) < 600000 and int(_boards[vid]["rank"]) == int(Game.profile["rank"]) and _boards[vid].get("ranks", []) == board_limits(vid)["ranks"] and int(_boards[vid].get("stamp", 0)) == LazyFx.g("WorldNews").stamp(vid):
		# en yüksek rütbeli görev alındıysa (terfi şartı: ör. 3 A-rank) pano beklemeden yenilenir
		var rk: Array = _boards[vid]["ranks"]
		var top0 = rk[rk.size() - 1]
		if rk.size() <= 1 or (_boards[vid]["list"] as Array).any(func(x): return x["rank"] == top0):
			return _boards[vid]["list"]
	var lim = board_limits(vid)
	var ranks: Array = lim["ranks"]
	var out = []
	# dünyada olanlardan doğan ilanlar (WorldNews): kayıp ninja, soyulan kervan, firari, son yadigâr, yangın
	var st_news = LazyFx.g("WorldNews").stamp(vid)
	for inc in LazyFx.g("WorldNews").open_for(vid):
		if not LazyFx.g("WorldNews").rank_of(inc) in ranks and String(inc["kind"]) != "fire":
			continue   # rütbene göre değil: başka takım gider (yangına herkes koşar)
		var dm = LazyFx.g("WorldNews").mission_for(inc)
		if dm.is_empty():
			inc["left"] = 0.0   # geçersiz (kişi öldü vb.): bir sonraki turda kapanır
		else:
			out.append(dm)
	var local = (LazyFx.g("MissionLocal").POOL.get(vid, []) as Array).filter(func(x): return x["r"] in ranks)
	local = local.duplicate()
	local.shuffle()
	for sp in local.slice(0, 3):
		var m = _from_spec(vid, sp)
		if not m.is_empty():
			out.append(m)
	var gen = []
	var recent: Array = Game.profile.get("mis_recent", [])
	for r in ranks:
		var ts = _templates(r, vid).filter(func(x): return not x["title"] in recent)
		ts.shuffle()
		gen.append_array(ts.slice(0, 1))
	# rastgele üretilen görevler: her panoda farklı işveren, hedef, eşya, düşman (MissionGen)
	for sp in LazyFx.g("MissionGen").specs(vid, ranks, 5 + ranks.size()):
		var gm = _from_spec(vid, sp)
		if not gm.is_empty():
			gen.append(gm)
	gen.shuffle()
	# önce sınır uygulanır: garanti kontrolü oyuncunun göreceği liste üzerinde yapılsın (yerel ilanlar sınırı aşabilir)
	out = out.slice(0, int(lim["max"]))
	# panoda en yüksek rütbeden en az bir görev hep olsun (terfi şartı görevleri kaybolmasın)
	var top = ranks[ranks.size() - 1]
	var want_top = 2 if top == "A" and int(Game.profile["rank"]) == 2 else 1   # chūnin: jōnin için A-rank'lar hep panoda
	if ranks.size() > 1:
		for _k in want_top:
			if out.filter(func(x): return x["rank"] == top).size() >= want_top:
				break
			var ti = gen.find_custom(func(x): return x["rank"] == top)
			if ti < 0:
				var extra = _templates(top, vid)
				if extra.is_empty():
					break
				gen.append(extra.pick_random())
				ti = gen.size() - 1
			var tm = gen.pop_at(ti)
			if out.size() >= int(lim["max"]):
				var ri = out.find_custom(func(x): return x["rank"] != top)
				if ri >= 0:
					out[ri] = tm
			else:
				out.append(tm)
	for m in gen:
		if out.size() >= int(lim["max"]):
			break
		out.append(m)
	out = out.slice(0, int(lim["max"]))
	for m in out:
		_board_seq += 1
		m["id"] = "b%d" % _board_seq
		m["objectives"] = m["steps"].map(func(x): return x["text"])
		var rw: Array = REWARD[m["rank"]]
		m["rewards"] = {"ryo": rw[0], "xp": rw[1], "gear_chance": GEAR_CHANCE[m["rank"]], "rep": REP_GAIN[m["rank"]]}
	_boards[vid] = {"t": now, "list": out, "rank": int(Game.profile["rank"]), "ranks": ranks, "stamp": st_news}
	return out


static func _script_has(scr, method: String) -> bool:
	if scr == null:
		return false
	for m in scr.get_script_method_list():
		if m["name"] == method:
			return true
	return false


func open_board(it: Dictionary) -> void:
	var here = Progress.home()
	var best = 1e9
	for v in Game.world_info["villages"]:
		var d: float = Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"]))
		if d < best:
			best = d; here = v["id"]
	board_village = here
	var cur = active()
	if not cur.is_empty():
		var opts = [{"label": "Görevi bırak (itibar -%d)" % REP_GAIN.get(cur.get("rank", "D"), 2), "cb": func(): abandon()}]
		Hud.dialog("Görev Masası", "Aktif görevin: %s (%s)\n%s\nAdım: %d/%d" % [cur["title"], cur["rank"], cur["desc"], int(cur.get("progress", 0)) + 1, cur["count"]], opts)
		return
	if Hud.has_method("show_mission_board"):
		Hud.call("show_mission_board", here)
		return
	board = board_missions(here)
	var opts = []
	for m in board:
		var rw: Dictionary = m["rewards"]
		opts.append({"label": "[%s] %s%s — %d Ryō%s" % [m["rank"], "★ " if m.get("local", false) else "", m["title"], rw["ryo"], "  ✦ekipman" if rw["gear_chance"] >= 0.5 else ""],
			"cb": _brief.bind(m), "tip": m["brief"]})
	var lim = board_limits(here)
	Hud.dialog("Görev Masası — %s" % Game.village(here)["name"], "Rütben: %s   •   %s itibarın: %d%s\n★ = köye özgü görev" % [Data.RANKS[int(Game.profile["rank"])], Game.village(here)["name"], rep(here), ("\n" + lim["note"]) if lim["note"] != "" else ""], opts)


func _brief(m: Dictionary) -> void:
	var lines = []
	for i in m["steps"].size():
		lines.append("%d. %s" % [i + 1, m["steps"][i]["text"]])
	Hud.dialog("[%s] %s" % [m["rank"], m["title"]], "%s\n\nGörevi veren: %s\n\n%s" % [m["brief"], m["giver"], "\n".join(lines)],
		[{"label": "Kabul et", "cb": accept.bind(m)}, {"label": "Diğer görevlere bak", "cb": func(): open_board({"pos": _vpos(board_village)})}])


## m: görev sözlüğü ya da board_missions'tan gelen id
func accept(m) -> void:
	if not m is Dictionary:
		var found = {}
		for vid in _boards:
			for x in _boards[vid]["list"]:
				if String(x.get("id", "")) == String(m):
					found = x
		if found.is_empty():
			return
		m = found
	for vid in _boards:
		_boards[vid]["list"] = (_boards[vid]["list"] as Array).filter(func(x): return x.get("id", "") != m.get("id", "?"))
	m = m.duplicate(true)
	if m.has("title"):
		LazyFx.g("MissionGen").remember(String(m["title"]))
	if not m.has("steps"):
		m["steps"] = [{"kind": "goto", "at": [0, 0], "text": m.get("desc", "")}]
	_skip_middleman(m)
	m["id"] = "q%d" % Time.get_ticks_msec()
	m["step"] = 0
	m["progress"] = 0
	m["count"] = m["steps"].size()
	m["flags"] = {}
	m["type"] = "quest"
	Game.profile["active_mission"] = m
	Game.profile["track"] = ""   # yeni görev alınınca ok ona dönsün
	Hud.banner("GÖREV: %s" % m["title"], "%s-rank" % m["rank"], Color(1, 0.75, 0.35))
	_setup(m)


## Panodan/Kage'den alınan görevde köy içindeki aracıya uğramak yok: ilk "git konuş" adımı köyün içindeyse
## atlanır, sözü görev açıklamasına eklenir; aracı görev sonunda rapor verilecek kişi olarak bekler.
func _skip_middleman(m: Dictionary) -> void:
	var steps: Array = m.get("steps", [])
	if steps.size() < 2:
		return
	var s0: Dictionary = steps[0]
	if s0.get("kind", "") != "talk" or not s0.has("npc") or not s0.has("at") or s0.has("choices") or s0.has("then"):
		return
	var v = Game.village(String(m.get("village", Progress.home())))
	if v.is_empty():
		return
	if Vector2(float(s0["at"][0]), float(s0["at"][1])).distance_to(Vector2(float(v["x"]), float(v["y"]))) > float(v.get("r", 200)):
		return   # müşteri görev yerinde bekliyor (savunma, eskort...) -> o gerçek görev adımı
	var spec: Dictionary = s0["npc"]
	var id = String(spec.get("id", ""))
	if String(s0.get("say", "")) != "":
		m["brief"] = "%s

%s: \"%s\"" % [m.get("brief", ""), spec.get("name", ""), s0["say"]]
	steps.remove_at(0)
	for st2 in steps:
		if st2.get("npc_id", "") == id and not st2.has("npc"):
			st2.erase("npc_id")
			st2["npc"] = spec
			st2["at"] = s0["at"]
			st2["early"] = true   # görev veren baştan beri yerinde (işiyle meşgul), sonunda ona dönülür
			if s0.has("busy"):
				st2["busy"] = s0["busy"]
			if s0.has("site"):
				st2["site"] = s0["site"]
			break

func abandon() -> void:
	var m = active()
	if not m.is_empty():
		_rep(m.get("village", Progress.home()), -REP_GAIN.get(m.get("rank", "D"), 2))
	if String(m.get("exam", "")) == "chunin":
		ChuninExam.withdraw()   # sınav aşaması da sıfırlanır: yoksa Hokage yeni sınav vermiyordu
	_cleanup()
	Game.profile["active_mission"] = {}
	Hud.objective_changed()


func fail(reason: String) -> void:
	var m = active()
	if m.is_empty():
		return
	Hud.banner("GÖREV BAŞARISIZ", reason, Color(1, 0.4, 0.35))
	Sfx.play("hurt", null, 0.7)
	_call_hook(String(m.get("hook", "")), m.duplicate(true), false)
	_rep(m.get("village", Progress.home()), -REP_GAIN.get(m.get("rank", "D"), 2) * 2)
	_cleanup()
	Game.profile["active_mission"] = {}
	Hud.objective_changed()


func _rep(vid: String, n: int) -> void:
	if not Game.profile.has("rep"):
		Game.profile["rep"] = {}
	if n > 0:
		n = int(round(n * (1.0 + LazyFx.g("Stats").skill(Game.profile, "rep"))))
	Game.profile["rep"][vid] = int(Game.profile["rep"].get(vid, 0)) + n


## Kayıttan yüklenen ya da yeni kabul edilen görevin mevcut adımını kurar
func _setup(m: Dictionary) -> void:
	if m.get("type", "") != "quest":
		_setup_legacy(m)
		return
	_cleanup_nodes()
	_begin_step()


func _cur() -> Dictionary:
	var m = active()
	if m.is_empty() or m.get("type", "") != "quest":
		return {}
	var i = int(m["step"])
	return m["steps"][i] if i < m["steps"].size() else {}


func _key() -> String:
	var m = active()
	return "%s:%d" % [m.get("id", ""), int(m.get("step", 0))]


# ------------------------------------------------------------------ adım başlatma
var site_node: Node3D = null


func _begin_step() -> void:
	var m = active()
	if String(m.get("hook", "")) == "Kage.summit_done":
		Kage.fix_summit_steps(m)   # eski kayıt: adımlar kalenin içi dolu merkezini gösteriyordu
	if m.has("site") and (site_node == null or not is_instance_valid(site_node)):
		site_node = _build_site(String(m["site"]["kind"]), _w(m["site"]["at"]))
		pickups.append(site_node)   # görev bitince kalkar
	var s = _cur()
	if s.is_empty():
		return
	if s.has("skip_if") and m.get("flags", {}).get(String(s["skip_if"]), false):
		m["step"] = int(m["step"]) + 1
		if int(m["step"]) >= m["steps"].size():
			complete()
		else:
			_begin_step()
		return
	for n in step_nodes:
		if is_instance_valid(n):
			if n.has_meta("lair_mouth") and m.has("lair_h"):
				pickups.append(n)   # rehine hâlâ inde: mağara ağzı görev sonuna kadar kalır (çıkınca geri girilemiyordu, Discord 2026-12-06)
				continue
			_retire(n)   # adım değişince kamp / cesetler gözünün önünde yok olmaz
	step_nodes.clear()
	_lair_mouth_ensure(m)
	# iş yerleri görev başından beri kurulu (tarla, bahçe); görev veren orada işiyle meşgul
	for es in m["steps"]:
		if String(es.get("work", "")) == "paint":
			MissionWork.I().garden(_w(es["at"]), int(es.get("n0", es["n"])))
		elif String(es.get("work", "")) == "weed":
			MissionWork.I().field(_w(es["at"]))
		if es.has("site") and es.has("at"):
			MissionWork.I().site(String(es["site"]), _w(es["at"]))
	for es in m["steps"]:
		if es.get("early", false) and es.has("npc"):
			_work_npc(_ensure_npc(es), es)
	st = {"n": 0, "t": 0.0}
	m["progress"] = int(m["step"])
	m["desc"] = s["text"]
	_track_base = null   # başka hedef takip edilirken saklanan eski görev değerleri yeni adımın adını ezmesin
	has_marker = true
	target_name = s.get("name", m["title"])
	Hud.objective_changed()
	Hud.objective_progress("")
	if s.get("night", false) and Game.world:
		var tod: float = Game.world.env.time_of_day
		if tod > 0.25 and tod < 0.78:
			Game.world.env.time_of_day = 0.86
			Hud.msg("Gece çökmesini bekledin...", Color(0.7, 0.8, 1.0))
	if s.has("setup"):
		MissionWork.I().call_deferred("step_setup", String(s["setup"]), s)
	var root = get_tree().current_scene
	match s["kind"]:
		"goto":
			target_marker = _w(s["at"])
		"talk":
			var npc = _ensure_npc(s)
			if npc:
				target_marker = npc.global_position
				target_name = npc.display
				_work_npc(npc, s)
				target_marker = npc.global_position
				if s.has("at"):
					var nm0 = Game.to_map(npc.global_position)
					s["at"] = [nm0.x, nm0.y]
					for later in m["steps"]:
						if later != s and later.get("kind", "") == "talk" and later.has("at") and String(later.get("npc", {}).get("id", "")) == npc.quest_tag:
							later["at"] = [nm0.x, nm0.y]
				if s.get("cart", false):
					MissionWork.I().cart_begin(npc)
				if s.has("from") and not npc.has_meta("arrived"):
					# yolun ucundan yürüyerek gelir
					npc.set_meta("arrived", true)
					var stop_at = npc.global_position
					npc.global_position = open_ground(_w(s["from"]), 10.0)
					npc.mode = "march"
					npc.goal = stop_at
					npc.speed = 2.6
				if not npc.visible:
					MissionWork.I().walk_back(npc)
		"kill":
			var c = _w(s["at"])
			if s.has("at_npc") and npcs.has(s["at_npc"]) and is_instance_valid(npcs[s["at_npc"]]):
				c = npcs[s["at_npc"]].global_position
				npcs[s["at_npc"]].queue_free()
				npcs.erase(s["at_npc"])
			if s.get("camp", false):
				# yerleşke: düşman tipine ve göreve göre (haydut kampı, kale, karakol, mağara sığınağı, deney ini);
				# yoldan uzak, ormanın/kayalığın içinde
				c = _lair_site(c)
				s["at"] = [Game.to_map(c).x, Game.to_map(c).y]
				st["lair"] = _lair_kind(s)
				step_nodes.append(_camp(c, String(st["lair"])))
			target_marker = c
			s["n0"] = int(s.get("n0", s["n"]))
			var es = []
			if String(st.get("lair", "")) in ["cave", "lab"]:
				s["n"] = 1   # düşman içeride: mağaraya girince karşına çıkar
			else:
				es = _spawn_kill(s, c)
			if s.has("hostage") and String(st.get("lair", "")) in ["cave", "lab"]:
				m["lair_h"] = String(s["hostage"].get("id", ""))   # rehine inin dibinde (lair_room kurar)
				m["lair_kind"] = String(st["lair"])
				m["lair_at"] = s["at"]
			elif s.has("hostage"):
				var hp = c + Vector3(3, 0, 3)
				var h = _make_npc(s["hostage"], hp)
				h.mode = "cower"
				MissionWork.I().bind(h)   # kazığa bağlı
		"collect":
			var c = _w(s["at"])
			target_marker = c
			var wk = String(s.get("work", ""))
			if wk == "" and MissionWork.item_class(String(s["item"])) != "":
				wk = "item"   # rastgele havuz eşyası: kendi modeli, elle alınır / küfeye yüklenir
				if MissionWork.item_act(String(s["item"])) == "back":
					MissionWork.I().load_begin()
			var fld = {}
			if wk == "weed":
				fld = MissionWork.I().field(c)
				(fld["spots"] as Array).shuffle()
				target_marker = fld["root"].global_position
			for i in (int(s["n"]) + 1 if wk != "" else 0):
				var wq = c + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * float(s.get("spread", 20))
				var extra = {}
				if s.has("pile"):
					extra = {"pile": String(s["pile"]), "pile_at": fld["pile_at"] if not fld.is_empty() else c + Vector3(2.5, 0, 1.5)}
				if not fld.is_empty():
					wq = fld["spots"][i % fld["spots"].size()]
				else:
					wq = open_ground(wq, 12.0)
				if wk == "clue":
					if i >= int(s["n"]):
						continue   # ipuçlarının yedeği olmaz
					var clks: Array = s.get("clues", [])
					var clk = String(clks[i]) if i < clks.size() else String(["prints", "ash", "bandana"][i % 3])
					extra = {"clue": i, "ck": clk, "find": String((s.get("finds", []) as Array)[i]) if i < (s.get("finds", []) as Array).size() else MissionWork.clue_find(clk)}
				elif wk == "sack" and i >= int(s["n"]):
					continue
				if wk == "item":
					extra = {"item": String(s["item"]), "act": MissionWork.item_act(String(s["item"])), "reach": 0.6}
					MissionWork.I().make(wk, wq, randf() * TAU, i, MissionWork.item_label(String(s["item"])), extra)
					continue
				MissionWork.I().make(wk, wq, randf() * TAU, i, String(s.get("label", "[F] Topla")), extra)
			for i in (int(s["n"]) + 2 if wk == "" else 0):
				var pk = Pickup.new()
				pk.item = s["item"]
				root.add_child(pk)
				var q = c + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * float(s.get("spread", 20))
				pk.global_position = open_ground(q, 12.0)   # ağaç gövdesi/kökü, bina, kaya içine düşmesin (eskiden hiç bakılmıyordu)
				step_nodes.append(pk)
			var g: Dictionary = s.get("guard", {})
			if not g.is_empty():
				_spawn(g["enemy"], c, int(g["n"]), 25.0, g.get("ename", ""))   # tek güçlü bekçi
		"escort":
			var npc: QuestNPC = npcs.get(s["npc_id"])
			if npc == null or not is_instance_valid(npc):
				npc = _make_npc(_npc(s["npc_id"], "Eskort"), _w(s["from"]))
			npc.team = "player"
			if not npc.is_in_group("fighters"):
				npc.add_to_group("fighters")
			npc.max_hp = 260.0
			npc.hp = npc.max_hp
			npc.mode = "escort"
			npc.path = _path(_w(s["from"]), _w(s["to"]), 30.0)
			# yol noktası bina / kaya içine düşmesin (son nokta yapının içindeyken eskort %97'de kalıyordu)
			for pi in npc.path.size():
				npc.path[pi] = open_ground(npc.path[pi], 12.0)
			npc.path_i = 0
			st["amb"] = 0
			target_marker = npc.global_position
			target_name = npc.display
		"stealth":
			var c = _w(s["at"])
			target_marker = c
			step_nodes.append(_camp(c))
			var gs = _spawn(s["enemy"], c, int(s["n"]), 16.0, s.get("ename", ""), false)
			st["guards"] = gs
			st["cones"] = []
			for e in gs:
				e.blind_t = 1e9
				var cone = _cone_mesh()
				root.add_child(cone)
				step_nodes.append(cone)
				st["cones"].append(cone)
			st["detect"] = 0.0
			st["alarm"] = false
			if s.has("vip"):
				# ANBU suikast emri (2026-12-10): hedef nöbetçilerin ortasında; fark edilmeden arkasından indirilir. Alarm çalarsa hedef kaçar.
				var vp: Enemy = _spawn_boss(s["vip"], String(s["enemy"]), open_ground(c + Vector3(1.5, 0, -2.0), 6.0))
				vp.blind_t = 1e9
				vp.set_meta("q", _key())
				vp.set_meta("silent_kill", true)
				step_nodes.append(vp)
				gs.append(vp)
				var vcone = _cone_mesh()
				root.add_child(vcone)
				step_nodes.append(vcone)
				st["cones"].append(vcone)
				st["vip"] = vp
				target_marker = vp.global_position
			else:
				MissionWork.I().make("book", open_ground(c + Vector3(2.6, 0, 1.4), 6.0), randf() * TAU, 0, "[F] %s" % s.get("goal", "Şifre kitabını al"), {"look": String(s.get("goal", ""))})
		"tail":
			_setup_tail(s)
		"chase":
			var c = _w(s["at"])
			var a = Enemy.archetype("bandit", 1)
			a["name"] = s.get("thief", "Parşömen Hırsızı Nezumi")
			a["speed"] = 9.4
			a["hp"] = 160.0
			a["level"] = 14
			a["respawn"] = false
			var e = Enemy.new()
			e.setup(a)
			e.set_meta("q", _key())
			root.add_child(e)
			var p = open_ground(c + Vector3(8, 0, 0), 20.0)
			p.y = Game.ground_height(p.x, p.z)
			e.global_position = p
			e.home = p
			step_nodes.append(e)
			st["thief"] = e
			st["caught"] = false
			Hud.banner("HIRSIZ!", "Peşine düş — %d sn" % int(s["time"]), Color(1, 0.6, 0.3))
		"defend":
			var c = _w(s["at"])
			target_marker = c
			# köy içi savunma: köyün muhafızları da yanında savaşır (tek başına dalgalara karşı kalma)
			var dv = Game.village_at(c) if Game.has_method("village_at") else ""
			if dv == "":
				for vv in Game.world_info["villages"]:
					if Game.to_map(c).distance_to(Vector2(vv["x"], vv["y"])) < float(vv["r"]) * 1.1:
						dv = String(vv["id"])
						break
			if dv != "" and not Orgs.is_rogue():
				var lv = int(Game.profile.get("level", 1))
				for i in 3:
					var g = Kage._ninja_of(dv, i, lv + randi_range(-2, 2), "player")
					get_tree().current_scene.add_child(g)
					var q = open_ground(c + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 6.0, 15.0)
					g.global_position = q
					g.home = q
					FX.smoke_puff(q + Vector3.UP, 0.8, 10)
					step_nodes.append(g)
				Hud.msg("Köyün muhafızları savunmaya katıldı.", Color(0.7, 0.9, 1.0))
			# barikat kurulu, köylüler saman balyalarının ardına sinmiş
			var hid = []
			var bs: Dictionary = MissionWork.I().barricade(c) if s.get("barricade", false) else {}
			for i in (3 if not bs.is_empty() else 0):
				var vn = _make_npc(_npc("koylu%d" % i, "Köylü", "civ"), bs["hide"][i])
				vn.global_position = Vector3(bs["hide"][i].x, Game.ground_height(bs["hide"][i].x, bs["hide"][i].z), bs["hide"][i].z)
				vn.home = vn.global_position
				vn.mode = "cower"
				hid.append(vn)
			st["hid"] = hid
			st["wave"] = -1
			st["alive"] = []
			st["next_t"] = 2.0
		"track":
			st["prints"] = _path(_w(s["from"]), _w(s["to"]), 7.0)
			st["idx"] = 0
			st["shown"] = 0
			target_marker = st["prints"][0]
			MissionWork.I().dog_begin(st["prints"])
			Hud.msg("Ninken kokuyu aldı! Peşinden git; çamurdaki sandal izleri de aynı yöne gidiyor.", Color(0.8, 0.95, 1.0))
		"points":
			var c = _w(s["at"])
			target_marker = c
			if s.get("camp", false):
				step_nodes.append(_camp(c))
			var gd: Dictionary = s.get("guards", {})
			if not gd.is_empty():
				var gs = _spawn(gd["enemy"], c, int(gd["n"]), 16.0, "", false)
				st["guards"] = gs
				st["cones"] = []
				for e in gs:
					e.blind_t = 1e9
					var cone = _cone_mesh()
					root.add_child(cone)
					step_nodes.append(cone)
					st["cones"].append(cone)
				st["detect"] = 0.0
				st["alarm"] = false
			if String(s.get("work", "")) == "paint":
				var gdn = MissionWork.I().garden(c, int(s["n"]))
				s["n0"] = int(s.get("n0", s["n"]))
				s["n"] = MissionWork.I().arm_garden(s["label"])
				target_marker = gdn["root"].global_position
			if String(s.get("work", "")) == "douse":
				var fd2: Dictionary = MissionWork.I().fire_site(c, s["label"])
				s["n0"] = int(s.get("n0", s["n"]))
				s["n"] = (fd2["flames"] as Array).filter(func(x): return is_instance_valid(x)).size()
				target_marker = fd2["root"].global_position + Vector3.UP * 2.0
				var dmap = Game.to_map(fd2["door"])
				var omap = Game.to_map(fd2["npc_at"])
				var si = int(m["step"])
				if si + 2 < m["steps"].size():
					m["steps"][si + 1]["at"] = [dmap.x, dmap.y]
					m["steps"][si + 2]["at"] = [omap.x, omap.y]
					var own = _ensure_npc({"at": [omap.x, omap.y], "npc": m["steps"][si + 2].get("npc", {})})
					if own and not own.has_meta("was_busy"):
						own.set_meta("was_busy", true)
						MissionWork.I().place_worker(own, fd2["npc_at"], fd2["face"])
						MissionWork.I().busy(own, "fret")
						MissionWork.I()._say(own, "Yardım edin! Çocuğum içeride!", 4.0)
			if String(s.get("work", "")) in ["fish", "plank", "build", "teach", "block", "stash", "cage", "pack", "decoy", "rob"]:
				s["n0"] = int(s.get("n0", s["n"]))
				s["n"] = MissionWork.I().job_begin(String(s["work"]), int(s["n0"]), s["label"])
				if is_instance_valid(MissionWork.inst.job_d.get("root")):
					target_marker = MissionWork.inst.job_d["root"].global_position
			if String(s.get("work", "")) == "haul":
				MissionWork.I().haul_begin(s["label"])
			if String(s.get("work", "")) == "hunt":
				MissionWork.I().hunt_begin(c, int(s["n"]), s["label"], String(s.get("prey", "")))
			if String(s.get("work", "")) == "lamp":
				var lv = Game.village(String(m.get("village", Progress.home())))
				var lout = c - _w([lv["x"], lv["y"]])
				lout.y = 0
				lout = lout.normalized()
				var lside = Vector3(lout.z, 0, -lout.x)
				for i in int(s["n"]):
					var sgn = 1.0 if i % 2 == 0 else -1.0
					var lq = MissionWork.I().clear_spot(c + lout * (3.0 + i * 7.0) + lside * 3.6 * sgn, 0.4, 0.4, 8.0)
					var arm = -lside * sgn
					MissionWork.I().make("lamp", lq, atan2(-arm.z, arm.x), i, s["label"], {"keep": true})
			if String(s.get("work", "")) == "tag":
				for i in int(s["n"]):
					var a2 = TAU * float(i) / float(s["n"]) + randf_range(-0.3, 0.3)
					var q2 = MissionWork.I().clear_spot(c + Vector3(cos(a2), 0, sin(a2)) * float(s.get("spread", 10)) * randf_range(0.6, 1.0), 1.6, 1.0, 16.0)
					MissionWork.I().make("crate", q2, randf() * TAU, i, s["label"], {"keep": true})
			for i in (int(s["n"]) if not s.has("work") else 0):
				var a = TAU * float(i) / float(s["n"]) + randf_range(-0.3, 0.3)
				var q = c + Vector3(cos(a), 0, sin(a)) * float(s.get("spread", 10)) * randf_range(0.6, 1.0)
				var sk = MissionWork.spot_class(String(s["label"]))
				if sk != "":
					# gerçek nesne: mühür taşı / sandık / parşömen kaidesi (yüzü merkeze dönük)
					var sq = open_ground(q, 15.0)
					var tc = c - sq
					MissionWork.I().make("spot", sq, atan2(tc.x, tc.z) if Vector2(tc.x, tc.z).length() > 0.5 else randf() * TAU, i, s["label"], {"style": sk, "keep": true})
				else:
					_quest_point(open_ground(q, 15.0), s["label"], i)
		"babysit":
			var kid = _ensure_npc({"at": s["at"], "npc": s["npc"]})
			kid.mode = "kid"
			kid.home = kid.global_position
			MissionWork.I().kid_begin(kid)
			st["t"] = 0.0
			st["lost"] = 0.0
			target_marker = kid.global_position
			target_name = kid.display
		"cat":
			var c = LazyFx.g("CatNPC").new()
			root.add_child(c)
			var at = _inside(s.get("village", Progress.home()), 0.2, 0.8)
			c.global_position = _w(at)
			step_nodes.append(c)
			st["cat"] = c
			target_marker = c.global_position
			target_name = "Kedi Mikan"
		"boss":
			# köy merkezine (kage binasının içine / yerin altına) değil: köyün dışında açık arazi, yer kayda yazılır
			if not s.has("at"):
				s["at"] = _spot(s["near"], 250, 600)
			var c = open_ground(_w(s["at"]), 40.0)
			var b = Boss.new()
			b.setup(Boss.make(s["boss"]))
			root.add_child(b)
			b.global_position = c
			b.home = c
			step_nodes.append(b)
			target_marker = c


func _next_step() -> void:
	var m = active()
	if m.is_empty():
		return
	Sfx.play("levelup", null, 1.6, 0.35)
	m["step"] = int(m["step"]) + 1
	if int(m["step"]) >= m["steps"].size():
		complete()
	else:
		_begin_step()
		Game.save_game()


# ------------------------------------------------------------------ yardımcılar
func _ensure_npc(s: Dictionary) -> QuestNPC:
	var spec: Dictionary = s.get("npc", {})
	var id: String = s.get("npc_id", spec.get("id", ""))
	if npcs.has(id) and is_instance_valid(npcs[id]) and not npcs[id].dead:
		return npcs[id]
	if spec.is_empty():
		spec = _npc(id, id.capitalize())
	var at = s.get("at", [Game.to_map(Game.player.global_position).x + 6, Game.to_map(Game.player.global_position).y])
	return _make_npc(spec, _w(at))


## Binaların üstüne/içine düşmeyen açık zemin noktası: p'den başlayıp dışa sarmal arar (çatı = zemin yüksekliği araziden çok yüksek)
static var _og_q: PhysicsShapeQueryParameters3D = _make_og_q()


static func _make_og_q() -> PhysicsShapeQueryParameters3D:
	var sq = PhysicsShapeQueryParameters3D.new()
	var sph = SphereShape3D.new()
	sph.radius = 0.6
	sq.shape = sph
	sq.collision_mask = 1
	return sq


## avoid: [[harita merkezi Vector2, yarıçap], ...] — bu dairelere düşen noktalar dolu sayılır (arena / akademi sahası düz ve boş olduğu için seçiliyordu)
## Görev noktası / eşyası uzakta kurulurken oradaki kayalar, kayalık sütunlar henüz yüklenmemiş olur (çarpışma yok):
## open_ground boş sanıp kayanın içine koyuyordu (Kiri devriye noktası, Kayıp Kunai). Oyuncu 110 m'ye girince (bölge yüklü)
## nokta ve eşyalar bir kez daha denetlenir; dolu yerdekiler en yakın açık zemine taşınır.
func _resettle(s: Dictionary, pl: Node3D) -> void:
	if s.get("_settled", false) or not s.has("at") or pl == null:
		return
	var c: Vector3 = _w(s["at"])
	if Vector2(pl.global_position.x - c.x, pl.global_position.z - c.z).length() > 110.0:
		return
	s["_settled"] = true
	var space = Game.world.get_world_3d().direct_space_state if Game.world and Game.world.is_inside_tree() else null
	if space == null:
		return
	if String(s.get("kind", "")) in ["goto", "collect"] and not _og_ok(c, space):
		var q := open_ground(c, 20.0)
		var mq = Game.to_map(q)
		s["at"] = [mq.x, mq.y]
		if String(s.get("kind", "")) == "goto":
			target_marker = q
	for n in step_nodes:
		if is_instance_valid(n) and (n is Pickup or (n is Node3D and n.has_meta("it"))):   # toplanacak eşya / iş nesnesi
			var np: Vector3 = (n as Node3D).global_position
			if not _og_ok(np, space):
				var q2 := open_ground(np, 12.0)
				(n as Node3D).global_position = q2 + (Vector3.UP * (np.y - Game.ground_height(np.x, np.z)) if n is Pickup else Vector3.ZERO)
				if n.has_meta("it"):
					n.get_meta("it")["pos"] = q2 + Vector3.UP * 0.2


static func open_ground(p: Vector3, max_r := 60.0, avoid := []) -> Vector3:
	p = Game.out_of_wall(p)
	var space = Game.world.get_world_3d().direct_space_state if Game.world and Game.world.is_inside_tree() else null
	# halka halka sık arama: her 1.5 m'de 12 yön (eskiden 12 m'de toplam 9 nokta vardı; dev ağaç gövdesi / sık binalar
	# hepsini kapatınca İÇERİDEKİ ilk nokta dönüyordu -> eşyalar ağacın/binanın içine düşüyordu). Bulunamazsa menzil 3 katına kadar büyür.
	var r = 0.0
	var lim = max_r * 3.0
	while r <= lim:
		var n = 1 if r == 0.0 else 12
		var off = randf() * TAU
		for i in n:
			var a = off + TAU * i / n
			var q = p + Vector3(cos(a) * r, 0, sin(a) * r)
			if _og_ok(q, space) and not _in_avoid(q, avoid):
				q.y = Game.ground_height(q.x, q.z)
				return q
		r += 1.5
	p.y = Game.ground_height(p.x, p.z)
	return p


## Tören / sahne alanı (düğün, klan töreni, festival, düello, okul ziyareti — 2026-12-07 kullanıcı: düğün Hokage kayalığına
## kurulmuştu, harita değişince eski yer seçimi kayaya / binaya / suya düşüyordu): alanın TAMAMI (yarı genişlik half) denetlenir —
## düz (yükseklik farkı <= 1.2 m), her ızgara noktası açık zemin (bina / çatı / duvar / kaya / ağaç gövdesi yok), su yok.
## Yükseklik farkı döner (engel / su varsa INF).
static func site_score(q: Vector3, half := 12.0) -> float:
	var lo := 1e9
	var hi := -1e9
	var space = Game.world.get_world_3d().direct_space_state if Game.world and Game.world.is_inside_tree() else null
	var n := 3
	for ix in range(-n, n + 1):
		for iz in range(-n, n + 1):
			var x: float = q.x + half * float(ix) / n
			var z: float = q.z + half * float(iz) / n
			var h = Game.ground_height(x, z)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			if hi - lo > 3.0:
				return INF
			if Game.water_level(x, z, h) > h - 0.05:
				return INF
			if not _og_ok(Vector3(x, h, z), space):
				return INF
	return hi - lo


## base çevresinde halka halka ilk düz, boş alan; yoksa (Ame gölü gibi) max_r içinde en düz boş alan
static func ceremony_site(base: Vector3, half := 12.0, max_r := 600.0) -> Vector3:
	var r := 0.0
	var best := Vector3.INF
	var best_s := INF
	while r <= max_r:
		var n := 1 if r == 0.0 else clampi(int(r / 9.0), 14, 40)
		for i in n:
			var a := TAU * float(i) / float(n)
			var q = open_ground(base + Vector3(cos(a) * r, 0, sin(a) * r), 6.0)
			if q.distance_to(base) > r + 12.0:
				continue
			var sc := site_score(q, half)
			if sc <= 1.2:
				return q
			if sc < best_s:
				best_s = sc
				best = q
		r += 12.0
	return best if best != Vector3.INF else open_ground(base, 60.0)


static func _in_avoid(q: Vector3, avoid: Array) -> bool:
	for av in avoid:
		if Vector2(q.x, -q.z).distance_to(av[0]) < float(av[1]):
			return true
	return false


## Bu nokta boş zemin mi: köy suru, ağaç gövdesi/kökü, bina/çatı/kaya (ışın + gövde boyu çakışma)
static func _og_ok(q: Vector3, space) -> bool:
	var gh = Game.ground_height(q.x, q.z)
	if Game.in_village_wall(q.x, q.z):  # Suna/Kiri kayalık suru: içine/üstüne görev noktası düşmesin
		return false
	if Game.world and Game.world.vegetation and Game.world.vegetation.trunk_near(q.x, q.z, 2.5):
		return false   # ağaç gövdesinin içine görev / düşman / NPC / eşya konmasın
	if space == null:
		return true
	# yukarıdan aşağı ışın: zeminden yüksek bir şeye çarparsa (bina, çatı, duvar) burası dolu
	var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, gh + 60.0, q.z), Vector3(q.x, gh - 1.0, q.z), 1))
	# üstte 25 m'ye kadar bir şey varsa dolu (bina, kubbe ev, çatı, kaya); içi boş binalarda gövde testi
	# çakışma bulamaz, o yüzden yüksek kubbe çatılar (Suna 12-18 m) da dolu sayılır
	# (2026-11-16: sınır 25 m idi -> Kazekage kubbesi / Mizukage binası (38 m) gibi yüksek, içi boş kabukların içi "açık
	# zemin" sayılıyordu: görev noktası / doğuş / oyuncu kabuğun içine düşüyordu. Işının başladığı 60 m'ye dek her şey dolu.)
	if not hit.is_empty() and float(hit["position"].y) > gh + 1.0:
		return false
	# içeriden yukarı ışın: tek yüzlü kabuk binalar (Kazekage / Mizukage, pişmiş köy gövdesi) yukarıdan inen ışına görünmez,
	# içerisi "açık" sanılıyordu (köy merkezi Suna'da 2 m, Kiri'de 38 m tavanın altı). Üstü 60 m içinde kapalıysa dolu.
	var up = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, gh + 0.6, q.z), Vector3(q.x, gh + 60.0, q.z), 1))
	if not up.is_empty() and not (up["collider"] is CharacterBody3D):
		return false
	# gövde boyunda çakışma (yandan değen kaya/duvar/ağaç gövdesi, ışının ıskaladığı içbükey kaya)
	if _og_q == null:   # statik ilk değer bazı açılışlarda henüz kurulmamış oluyordu (binlerce hata, zemin araması hep başarısız)
		_og_q = _make_og_q()
	for hy in [0.7, 1.5]:
		_og_q.transform = Transform3D(Basis.IDENTITY, Vector3(q.x, gh + hy, q.z))
		for h in space.intersect_shape(_og_q, 4):
			if not (h["collider"] is CharacterBody3D):   # oyuncu/NPC'nin yanı "dolu" sayılmaz
				return false
	return true


func _make_npc(spec: Dictionary, pos: Vector3) -> QuestNPC:
	var npc = QuestNPC.new()
	var lk = {}
	for k in spec.get("look", {}):
		var v = spec["look"][k]
		lk[k] = Color.html(v) if v is String and v.length() == 6 and v.is_valid_hex_number() else v
	npc.look = lk
	npc.display = spec.get("name", "Köylü")
	npc.team = "neutral"
	npc.quest_tag = spec.get("id", "")
	get_tree().current_scene.add_child(npc)
	pos = open_ground(pos)
	npc.global_position = pos
	npc.home = pos
	npcs[npc.quest_tag] = npc
	pickups.append(npc)
	return npc


## Görev düşmanları 1v1 ağırlıklı: n kişilik grup yerine n'nin gücünü toplayan TEK ninja doğar
## (çok kişilik grup yalnız gizlilik nöbetçilerinde: solo=false)
## Rütbeye göre düşman (B ve üstü): kanonda B rütbe chūnin, A jōnin, S kage seviyesi rakip ister. Eskiden görev rütbesi düşmanı
## hiç etkilemiyordu (B rütbe haydut = 70 can, seviye 2) ve gruplar tek düşmana indirgeniyordu: "bir haydut çıktı, tek attım".
## Seviye rütbeden; can/güç NPC eğrisinden (Stats.ninja_hp, missions güç eğrisi 1.3 + lv x 0.035). En az B 3, A 4, S 5 düşman.
const RANK_LV := {"B": 55, "A": 95, "S": 150}   # 2026-11-10 yeni güç sistemi (Kage 200, jōnin 90): "S rank bile çok basit" -> B chūnin, A jōnin, S Kage yolunun dengi
const C_LV := 28   # C-rank: genin/chūnin arası rakip (eskiden ölçeksizdi)
const RANK_MIN_N := {"B": 3, "A": 3, "S": 4}
const RANK_MAX_N := {"B": 4, "A": 4, "S": 5}   # 8 kişilik S grupları 7 sn'de öldürüyordu


func _mission_rank() -> String:
	return String(active().get("rank", "C")) if not active().is_empty() else "C"


func _rank_scale(a: Dictionary, rank: String) -> void:
	if not RANK_LV.has(rank) and rank != "C":
		return
	var base = int(RANK_LV[rank]) if RANK_LV.has(rank) else C_LV
	var lv = base + randi_range(-base / 12, base / 12)
	var kf = 0.75 if String(a.get("kind", "")) == "bandit" else 1.0   # haydut ninjadan biraz zayıf
	a["level"] = maxi(int(a.get("level", 1)), lv)
	a["hp"] = maxf(float(a.get("hp", 70.0)), (180.0 + lv * 18.0) * kf)   # Enemy.setup ayrıca x(0.75 + lv x 0.004)
	a["power"] = maxf(float(a.get("power", 1.0)), LazyFx.g("Stats").npc_power(lv) * kf * 0.85)
	a["npc_curve"] = true   # grup üyesi: birlikte vurdukları için %15 hafif (boss değil)
	a["guard"] = maxf(float(a.get("guard", 0.15)), 0.3)
	a["sub"] = maxf(float(a.get("sub", 0.0)), 0.2)
	a["xp"] = int(float(a.get("xp", 20)) * (1.0 + lv * 0.05))
	a["ryo"] = int(float(a.get("ryo", 10)) * (1.0 + lv * 0.05))


func _spawn(kind: String, at: Vector3, n: int, spread: float, nm := "", solo := true, uniform := "") -> Array:
	if kind == "samurai":
		kind = "rogue"   # görevlerde samuray yok: karşına çıkan ninjadır
	var out = []
	var rk = _mission_rank()
	if RANK_LV.has(rk):
		solo = false   # B+ görevler gerçek grup
		n = clampi(n, int(RANK_MIN_N[rk]), int(RANK_MAX_N[rk]))
	var cnt = n
	if solo and n > 1:
		cnt = 1
	if not kind in ["bandit", "genin_rival", "wolf", "bear", "boar", "animal"]:   # zayıflar (haydut, genin) kalabalık gelebilir
		cnt = mini(cnt, Combat.foe_count(cnt))   # ninja grubu takımın kadar (yalnızken 1); eksik kalan güç tek tek düşmana biner
	for i in cnt:
		var e = Enemy.new()
		var a = Enemy.archetype(kind, i)
		if not kind in ["wolf", "bear", "boar", "animal"]:
			Enemy.arm(a)
		a["respawn"] = false
		if nm != "":
			a["name"] = nm
		if uniform != "":   # köyün görevlisi (korucu...): kaçak kıyafeti değil o yerin köy üniforması
			a["look"] = _uniform(a["look"], uniform)
			a["no_clan"] = true
		if cnt < n:
			Enemy.toughen(a, ceili(float(n) / cnt), String(active().get("rank", "C")) if not active().is_empty() else "C")
		_rank_scale(a, rk)
		e.setup(a)
		e.set_meta("mission", true)
		e.set_meta("q", _key())
		get_tree().current_scene.add_child(e)
		# kaya/duvar/ev içinde doğmasın (öldürülemeyen düşman görevi kilitliyordu)
		var p = open_ground(at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * spread, 30.0)
		e.global_position = p
		e.home = p
		e.wander_to = p
		step_nodes.append(e)
		out.append(e)
	return out


func _spawn_boss(b: Dictionary, kind: String, at: Vector3) -> Enemy:
	var e = Enemy.new()
	var wp = WorldPeople.get_p(String(b.get("person", "")))
	if not wp.is_empty():
		# dünyadan gerçek biri (dinamik pano): kendi Güç'ü, klanı, gözü, jutsuları
		var pa = WorldPeople.arch_of(wp)
		pa["respawn"] = false
		e.setup(pa)
		e.set_meta("mission", true)
		e.set_meta("q", _key())
		e.set_meta("flee", b.get("flee", false))
		e.set_meta("boss_q", true)
		get_tree().current_scene.add_child(e)
		var pp = open_ground(at, 30.0)
		e.global_position = pp
		e.home = pp
		step_nodes.append(e)
		# kanon: Akatsuki üyeleri ikili gezer — avlanan üyenin ortağı (hayattaysa ve sen değilsen) yanındadır
		# (2026-12-16 Discord: peşlerine düşünce hep tek başına çıkıyorlardı)
		if WorldAkatsuki.is_member(wp):
			var mid := WorldAkatsuki.partner_of(String(wp["id"]))
			if WorldAkatsuki._ok(mid):
				var ma = WorldPeople.arch_of(WorldPeople.get_p(mid))
				ma["respawn"] = false
				var m2 = Enemy.new()
				m2.setup(ma)
				m2.set_meta("mission", true)
				m2.set_meta("q", _key())
				m2.set_meta("akatsuki", String(WorldPeople.get_p(mid).get("name", "")))
				get_tree().current_scene.add_child(m2)
				var mp = open_ground(pp + Vector3(randf_range(-4, 4), 0, randf_range(3, 6)), 20.0)
				m2.global_position = mp
				m2.home = mp
				step_nodes.append(m2)
		return e
	if kind == "samurai":
		kind = "rogue"
	var a = Enemy.archetype(kind, 0)
	a["respawn"] = false
	a["name"] = b.get("name", a["name"])
	# görev verisindeki can/güç, oyuncu yakın dövüşü güçlüyken yazılmıştı: denge sonrası ~8-12 kombo / ölümcül ama ani değil
	a["hp"] = float(b.get("hp", 600.0)) * 0.42
	a["level"] = int(b.get("level", 20))
	a["power"] = float(b.get("power", 2.0)) * 0.85
	a["guard"] = 0.35
	a["sub"] = 0.3
	Enemy.arm(a)
	var rk = _mission_rank()
	if RANK_LV.has(rk):   # B+ boss: rütbesinin adamlarından belirgin güçlü (taban)
		var blv = int(round(int(RANK_LV[rk]) * 1.12))   # boss: grubunun %12 üstü
		a["level"] = maxi(int(a["level"]), blv)
		a["hp"] = maxf(float(a["hp"]), (180.0 + blv * 18.0) * 2.5)
		a["power"] = maxf(float(a["power"]), LazyFx.g("Stats").npc_power(blv) * 1.15)
		a["npc_curve"] = true
	a["xp"] = int(b.get("level", 20)) * 25
	a["ryo"] = int(b.get("level", 20)) * 20
	if b.has("look"):
		a["look"] = b["look"]
	# tarz + rütbeye göre dövüş ustalığı: her boss farklı dövüşür (aynı görev hep aynı tarz)
	var mr = String(active().get("rank", "B"))
	LazyFx.g("BossStyles").dress(a, String(b.get("rank", mr)), hash(String(a["name"]) + String(active().get("title", ""))), String(b.get("style", "")))
	e.setup(a)
	if b.has("contract"):
		e.set_meta("contract", b["contract"])
		e.set_meta("contract_tier", int(b.get("contract_tier", 1)))
	e.set_meta("mission", true)
	e.set_meta("q", _key())
	e.set_meta("flee", b.get("flee", false))
	e.set_meta("boss_q", true)
	get_tree().current_scene.add_child(e)
	var p = open_ground(at, 30.0)
	e.global_position = p
	e.home = p
	step_nodes.append(e)
	return e


## İki nokta arası zeminde yürünebilir yol noktaları
func _path(a: Vector3, b: Vector3, step: float) -> Array:
	# kayalık surlu köy (Suna, Kiri): içeriden dışarı (ya da tersi) giden rota surun geçidinden geçer. Düz çizgi kaya duvarına
	# dayanıyordu: eskort duvarın dibinde %4'te kalıyordu (Discord 2026-12-06, AYAYAYA.png)
	var wps: Array = Game.wall_waypoints(a, b)
	if not wps.is_empty():
		var all := []
		var pts := [a] + wps + [b]
		for k in pts.size() - 1:
			var seg: Array = _path_leg(pts[k], pts[k + 1], step)
			if k > 0:
				seg.pop_front()
			all.append_array(seg)
		return all
	return _path_leg(a, b, step)


func _path_leg(a: Vector3, b: Vector3, step: float) -> Array:
	var out = []
	var d = a.distance_to(b)
	var n = maxi(2, int(d / step))
	var side = (b - a).cross(Vector3.UP).normalized()
	var ph = randf() * TAU
	for i in n + 1:
		var t = float(i) / n
		var p = a.lerp(b, t) + side * sin(t * 9.0 + ph) * minf(6.0, d * 0.02) * (1.0 - absf(t * 2.0 - 1.0))
		# iz ağaç gövdesinin içine düşmesin: yana kaydır (dev orman ağaçları)
		var veg = Game.world.vegetation if Game.world else null
		if veg:
			for o in [0.0, 4.0, -4.0, 8.0, -8.0, 12.0, -12.0]:
				var q = p + side * o
				if not veg.trunk_near(q.x, q.z, 1.0):
					p = q
					break
		p.y = Game.ground_height(p.x, p.z)
		out.append(p)
	return out


## Basit haydut kampı: çadırlar, kamp ateşi, sandıklar, kazık çit
## Kill adımının düşmanları: 1v1 ağırlıklı (boss varsa yalnız o, adamlarının gücü ona eklenir)
func _spawn_kill(s: Dictionary, c: Vector3) -> Array:
	var n = int(s.get("n0", s["n"]))
	var boss: Dictionary = s.get("boss", {})
	var es = []
	if not boss.is_empty():
		var b2 = boss.duplicate()
		b2["hp"] = float(b2.get("hp", 600.0)) * (1.0 + 0.12 * maxi(0, n - 1))
		b2["power"] = float(b2.get("power", 2.0)) * (1.0 + 0.03 * maxi(0, n - 1))
		es.append(_spawn_boss(b2, s["enemy"], c))
		if RANK_LV.has(_mission_rank()) and n > 1:   # B+: boss adamlarıyla gelir (eskiden "3 baskıncı ve örgüt üyesi" yalnız üyeydi)
			var mrk = _mission_rank()
			es.append_array(_spawn(s["enemy"], c, clampi(n - 1, 2, int(RANK_MAX_N[mrk]) - 1), 14.0, s.get("ename", ""), false, String(s.get("uniform", ""))))
	else:
		es = _spawn(s["enemy"], c, n, 14.0, s.get("ename", ""), true, String(s.get("uniform", "")))
	s["n"] = es.size()
	return es


## Yerleşke türü: kim, ne iş yapıyor
func _lair_kind(s: Dictionary) -> String:
	var m = active()
	var txt = (String(m.get("title", "")) + " " + String(m.get("brief", "")) + " " + String(s.get("text", ""))).to_lower()
	var e = String(s.get("enemy", ""))
	for w in ["deney", "laboratuvar", "kaçır", " in", "inini", "ses ninja", "zehir", "panzehir"]:
		if w in txt:
			return "lab"
	if e == "oto":
		return "lab"
	if e == "samurai" or "kale" in txt or "paralı" in txt:
		return "fort"
	if e in ["kiri", "kumo", "iwa", "suna", "konoha"]:
		return "outpost"
	if e == "bandit" or "haydut" in txt or "kervan" in txt:
		return "bandit"
	return "cave"


## Orman açıklığı: bitki örtüsünün "açıklık" gürültüsü düşükse ağaç çıkmaz (vegetation.gd ile aynı formül)
static func glade(x: float, z: float) -> bool:
	for o in [Vector2.ZERO, Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
		var cl = Game._wh_vn((x + o.x) / 260.0, (z + o.y) / 260.0, 11) * 0.6 + Game._wh_vn((x + o.x) / 130.0, (z + o.y) / 130.0, 12) * 0.4
		if cl > 0.3:
			return false
	return true


## Yoldan uzak (en az 70 m), köy dışında, karada, tercihen orman açıklığında bir nokta; bulunamazsa olduğu yer
## Dev ağaçlı özel ormanlar (Ölüm Ormanı, Nara ormanı): glade() yalnız sıradan ormanın gürültüsüne bakar, bunları görmez —
## in ağzı dev bir gövdenin içine düşüyordu (işaretçi ağacı gösteriyor, giriş yok, görev ilerlemiyordu)
static func in_special_forest(q: Vector3, pad := 40.0) -> bool:
	var m = Game.to_map(q)
	for l in Game.world_info.get("landmarks", []):
		if String(l.get("id", "")) in ["forest_death", "nara_forest"]:
			if Vector2(m.x - float(l["x"]), m.y - float(l["y"])).length() < float(l.get("r", 300)) + pad:
				return true
	return false


func _lair_site(c: Vector3) -> Vector3:
	var q0 = _lair_site_pick(c)
	var mm = Game.to_map(q0)
	Roadside._add_clear(mm.x, mm.y, 24.0)   # in ağzının çevresinde ağaç çıkmasın
	return q0


func _lair_site_pick(c: Vector3) -> Vector3:
	# özel ormanın içindeyse önce ormanın kenarının dışına (merkezden uzaklaşan yönde) taşı
	var m0 = Game.to_map(c)
	for l in Game.world_info.get("landmarks", []):
		if String(l.get("id", "")) in ["forest_death", "nara_forest"]:
			var lc = Vector2(float(l["x"]), float(l["y"]))
			var dv = m0 - lc
			if dv.length() < float(l.get("r", 300)) + 40.0:
				var dir = dv.normalized() if dv.length() > 1.0 else Vector2.RIGHT.rotated(randf() * TAU)
				m0 = lc + dir * (float(l.get("r", 300)) + 60.0)
				c = Game.from_map(m0)
	var fallback = c
	var have_fb = Game.road_dist(c.x, c.z) > 70.0 and not in_special_forest(c)
	if have_fb and glade(c.x, c.z):
		return c
	for i in 120:
		var a = randf() * TAU
		var q = c + Vector3(cos(a), 0, sin(a)) * randf_range(40.0, 260.0)
		var m = Game.to_map(q)
		if Game.road_dist(q.x, q.z) < 70.0 or Game.terrain_height(m.x, -m.y) < 0.8 or Game.in_village_wall(m.x, -m.y) or in_special_forest(q):
			continue
		q.y = Game.ground_height(q.x, q.z)
		if glade(q.x, q.z):
			return q
		if not have_fb:
			fallback = q
			have_fb = true
	return fallback


func _camp(c: Vector3, kind := "bandit") -> Node3D:
	match kind:
		"fort":
			return _lair_fort(c)
		"outpost":
			return _lair_outpost(c)
		"cave", "lab":
			return _lair_mouth(c, kind == "lab")
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	var b = MB.new()
	var rng = RandomNumberGenerator.new()
	rng.seed = int(c.x * 7 + c.z * 13)
	# haydut kampı: çalıntı mal, at arabası, kurutulan av, devrilmiş fıçılar
	for i in 3:
		var a = rng.randf() * TAU
		var p = Vector3(cos(a), 0, sin(a)) * rng.randf_range(4, 7)
		p.y = Game.ground_height(c.x + p.x, c.z + p.z) - c.y
		b.add("cyl", p + Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.8), Color(0.5, 0.36, 0.22), Vector3(0 if i else 90, 0, 0), 8)
	var wg = Vector3(-6, 0, 6)
	wg.y = Game.ground_height(c.x + wg.x, c.z + wg.z) - c.y
	b.add("box", wg + Vector3(0, 0.9, 0), Vector3(2.6, 0.5, 1.5), Color(0.45, 0.32, 0.2), Vector3(0, 30, 0))
	b.add("box", wg + Vector3(0, 1.4, 0), Vector3(2.0, 0.6, 1.2), Color(0.62, 0.55, 0.42), Vector3(0, 30, 0))
	for k in 4:
		b.add("cyl", wg + Vector3((k % 2 - 0.5) * 2.0, 0.45, (k / 2 - 0.5) * 1.6).rotated(Vector3.UP, deg_to_rad(30)), Vector3(0.9, 0.12, 0.9), Color(0.3, 0.22, 0.14), Vector3(90, 30, 0), 10)
	for k in 3:
		b.add("box", Vector3(5 + k * 0.6, 1.6, -5), Vector3(0.08, 1.2, 0.08), Color(0.4, 0.3, 0.2))
		b.add("box", Vector3(5 + k * 0.6, 1.0, -5), Vector3(0.4, 0.6, 0.15), Color(0.55, 0.3, 0.25))
	for i in 4:
		var a = TAU * i / 4.0 + 0.4
		var p = Vector3(cos(a), 0, sin(a)) * 9.0
		p.y = Game.ground_height(c.x + p.x, c.z + p.z) - c.y
		LazyFx.g("CampKit").tent(b, Transform3D(Basis(Vector3.UP, -a - PI * 0.5), p), Color(0.55, 0.47, 0.35).darkened(rng.randf() * 0.2), 3.2, 2.3, 3.8, rng)   # önü ateşe dönük
	for i in 5:
		var a = rng.randf() * TAU
		var p = Vector3(cos(a), 0, sin(a)) * rng.randf_range(3, 6)
		p.y = Game.ground_height(c.x + p.x, c.z + p.z) - c.y
		b.add("box", p + Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), Color(0.45, 0.32, 0.2), Vector3(0, rng.randf() * 90, 0))
	for i in 28:
		var a = TAU * i / 28.0
		if i % 7 == 0:
			continue
		var p = Vector3(cos(a), 0, sin(a)) * 15.0
		p.y = Game.ground_height(c.x + p.x, c.z + p.z) - c.y
		b.add("cyl", p + Vector3(0, 1.2, 0), Vector3(0.35, 2.4, 0.35), Color(0.4, 0.3, 0.2), Vector3.ZERO, 6)
	LazyFx.g("CampKit").campfire(b, Transform3D.IDENTITY)
	var mi = MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	LazyFx.g("CampKit").fire_fx(root, c)
	return root


## Kale (samuray / paralı asker): kare ahşap çit, kapı, iki gözetleme kulesi, ortada salon, sancaklar
func _lair_fort(c: Vector3) -> Node3D:
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	var b = MB.new()
	var body = StaticBody3D.new()
	root.add_child(body)
	var wood = Color(0.42, 0.3, 0.19)
	var R = 16.0
	for side in 4:
		var rot = side * 90.0
		for k in 17:
			var t = -R + k * 2.0
			if side == 0 and absf(t) < 3.0:
				continue   # kapı
			var p = Vector3(t, 0, R).rotated(Vector3.UP, deg_to_rad(rot))
			p.y = Game.ground_height(c.x + p.x, c.z + p.z) - c.y
			b.add("cyl", p + Vector3(0, 1.8, 0), Vector3(0.45, 3.6, 0.45), wood.darkened(0.1 * (k % 2)), Vector3.ZERO, 6)
			b.add("cone", p + Vector3(0, 3.8, 0), Vector3(0.45, 0.5, 0.45), wood, Vector3.ZERO, 6)
		var wc = CollisionShape3D.new()
		var sh = BoxShape3D.new()
		sh.size = Vector3(R * 2.0, 4.0, 0.6)
		wc.shape = sh
		wc.position = Vector3(0, 2.0, R).rotated(Vector3.UP, deg_to_rad(rot))
		wc.rotation.y = deg_to_rad(rot)
		if side != 0:
			body.add_child(wc)
	for sx in [-1.0, 1.0]:
		var tp = Vector3(sx * 4.5, 0, R - 1.0)
		tp.y = Game.ground_height(c.x + tp.x, c.z + tp.z) - c.y
		for q in 4:
			b.add("cyl", tp + Vector3((q % 2 - 0.5) * 2.0, 3.0, (q / 2 - 0.5) * 2.0), Vector3(0.3, 6.0, 0.3), wood, Vector3.ZERO, 6)
		b.add("box", tp + Vector3(0, 5.2, 0), Vector3(2.8, 0.25, 2.8), wood)
		b.add("prism", tp + Vector3(0, 6.6, 0), Vector3(3.2, 1.2, 3.2), Color(0.3, 0.2, 0.15))
		b.add("box", tp + Vector3(0, 4.0, 1.5), Vector3(0.05, 1.6, 0.9), Color(0.75, 0.12, 0.1))
	var hp = Vector3(0, Game.ground_height(c.x, c.z - 6) - c.y, -6)
	b.add("box", hp + Vector3(0, 0.3, 0), Vector3(10.5, 0.6, 7.5), Color(0.5, 0.48, 0.45))
	b.add("box", hp + Vector3(0, 2.1, 0), Vector3(9.5, 3.0, 6.5), Color(0.82, 0.76, 0.62))
	b.add("prism", hp + Vector3(0, 4.6, 0), Vector3(11.5, 2.2, 8.5), Color(0.22, 0.2, 0.22))
	var hc = CollisionShape3D.new()
	var hs = BoxShape3D.new()
	hs.size = Vector3(9.5, 4.0, 6.5)
	hc.shape = hs
	hc.position = hp + Vector3(0, 2.0, 0)
	body.add_child(hc)
	for k in 3:
		b.add("box", Vector3(-6 + k * 6, 1.2, 3), Vector3(1.6, 0.9, 0.6), Color(0.35, 0.33, 0.32))   # zırh askısı / talim kuklası
		b.add("sphere", Vector3(-6 + k * 6, 1.9, 3), Vector3(0.5, 0.5, 0.5), Color(0.6, 0.5, 0.35))
	var mi = MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	return root


## Köy karakolu (Kiri/Kumo/Iwa/Suna öncüleri): alçak taş sur, köy renginde sancaklar ve çadırlar, gözetleme platformu
func _lair_outpost(c: Vector3) -> Node3D:
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	var b = MB.new()
	var stone = Color(0.55, 0.53, 0.5)
	var col = Color(0.3, 0.45, 0.75)
	for i in 22:
		var a = TAU * i / 22.0
		if i % 11 == 0:
			continue
		var p = Vector3(cos(a), 0, sin(a)) * 14.0
		p.y = Game.ground_height(c.x + p.x, c.z + p.z) - c.y
		b.add("box", p + Vector3(0, 0.6, 0), Vector3(4.2, 1.2, 1.1), stone.darkened(0.08 * (i % 3)), Vector3(0, rad_to_deg(-a) + 90, 0))
	for i in 3:
		var a = TAU * i / 3.0 + 0.5
		var p = Vector3(cos(a), 0, sin(a)) * 7.0
		p.y = Game.ground_height(c.x + p.x, c.z + p.z) - c.y
		b.add("prism", p + Vector3(0, 1.4, 0), Vector3(4.0, 2.8, 4.6), col.lerp(Color(0.85, 0.82, 0.75), 0.5), Vector3(0, rad_to_deg(-a), 0))
		b.add("cyl", p + Vector3(2.8, 2.5, 0), Vector3(0.12, 5.0, 0.12), Color(0.35, 0.28, 0.2), Vector3.ZERO, 5)
		b.add("box", p + Vector3(2.8, 4.1, 0.45), Vector3(0.05, 1.6, 0.9), col)
	var tp = Vector3(0, Game.ground_height(c.x, c.z) - c.y, 0)
	for q in 4:
		b.add("cyl", tp + Vector3((q % 2 - 0.5) * 2.4, 2.0, (q / 2 - 0.5) * 2.4), Vector3(0.25, 4.0, 0.25), Color(0.4, 0.3, 0.2), Vector3.ZERO, 6)
	b.add("box", tp + Vector3(0, 4.0, 0), Vector3(3.2, 0.2, 3.2), Color(0.42, 0.3, 0.19))
	b.add("cone", tp + Vector3(0, 0.5, 4.5), Vector3(0.7, 1.0, 0.7), Color(1.0, 0.55, 0.15), Vector3.ZERO, 7)
	var mi = MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	return root


## Mağara / in girişi: kaya yığını, karanlık ağız, iki meşale; [F] ile içeri (Interiors "lair_cave"/"lair_lab")
func _lair_mouth(c: Vector3, lab: bool, room := "", label := "") -> Node3D:
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	var b = MB.new()
	var rng = RandomNumberGenerator.new()
	rng.seed = int(c.x * 3 + c.z * 5)
	var rock = Color(0.46, 0.43, 0.39)
	var cols: Array = LazyFx.g("CampKit").cave_mouth(b, rng, rock, lab)   # düzensiz kaya tepe, kaya kemer, kararan geçit, iskele, meşaleler
	var mi = MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	var hv = Game.village(String(active().get("village", Progress.home())))
	var face = Vector3(0, 0, 1)
	if not hv.is_empty():
		face = Game.from_map(Vector2(float(hv["x"]), float(hv["y"]))) - c
		face.y = 0.0
		face = face.normalized() if face.length() > 1.0 else Vector3(0, 0, 1)
	root.rotation.y = atan2(face.x, face.z)
	var body = StaticBody3D.new()
	root.add_child(body)
	for cc in cols:   # çarpışma görünen kaya kütlelerinden
		var cs = CollisionShape3D.new()
		var sh = SphereShape3D.new()
		sh.radius = float(cc[1])
		cs.shape = sh
		cs.position = cc[0]
		body.add_child(cs)
	for sx in [-1.0, 1.0]:   # meşale alevleri
		LazyFx.g("CampKit").fire_fx(root, root.global_transform * Vector3(sx * 2.6, 2.3, 0.6), 0.45)
	root.set_meta("lair_mouth", true)
	var door = {"pos": c + face * 0.6 + Vector3(0, 0.4, 0), "radius": 2.6, "kind": "enter", "label": label if label != "" else "[F] %s" % ("İne gir" if lab else "Mağaraya gir"),
		"room": room if room != "" else ("lair_lab" if lab else "lair_cave"), "out": c + face * 3.0 + Vector3(0, 0.2, 0), "seed": int(c.x),
		"node": root.get_instance_id()}   # her mağaranın kapısı ayrı: aynı yere yeniden kurulan mağaranın kapısı eskisiyle karışmaz
	Interact.add(door)
	# kapı kimliğiyle silinir: içerik eşitliğiyle silince, aynı yere yeniden kurulan sığınağın (kaçak sığınağı) YENİ kapısı da
	# eskisi sahneden kalkarken siliniyordu, sığınağa girilemiyordu (Discord 2026-12-17)
	root.tree_exiting.connect(func(): Interact.items = Interact.items.filter(func(it): return not is_same(it, door)))
	# düğüm sahneden çıkarılıp geri konunca (uzak nesne ayıklama / iç mekân) kapı da geri gelsin: içerideyken kapı siliniyor,
	# çıkınca mağaraya bir daha girilemiyordu (Discord 2026-12-06, kaçırma görevi)
	root.tree_entered.connect(func(): if not Interact.items.any(func(it): return is_same(it, door)): Interact.add(door))
	root.set_meta("lair_door", door)
	return root


## Rehine indeyken (kayıttan dönüş, ya da adım değişti) mağara ağzı yoksa yeniden kurar: içeri girilemeyen rehine görevi kilitliyordu
func _lair_mouth_ensure(m: Dictionary) -> void:
	if not m.has("lair_h"):
		return
	if not m.has("lair_at"):   # eski kayıt: rehineli öldürme adımının yeri kampın yeri
		for x in m.get("steps", []):
			if x.get("kind", "") == "kill" and x.has("hostage") and x.has("at"):
				m["lair_at"] = x["at"]
		if not m.has("lair_at"):
			return
	for x in pickups + step_nodes:
		if is_instance_valid(x) and x is Node and x.has_meta("lair_mouth"):
			return
	var h = npcs.get(String(m["lair_h"]))
	if h != null and is_instance_valid(h) and h.mode == "follow" and not h.has_meta("lair_in"):
		return   # rehine çözülmüş, dışarıda seninle
	var c: Vector3 = _w(m["lair_at"])
	pickups.append(_lair_mouth(c, String(m.get("lair_kind", "cave")) == "lab"))


## Mağara ağzının [F] kapısı etkileşim listesinde yoksa geri koyar (içerideyken siliniyordu; çıkınca geri girilemiyordu)
func _lair_door_fix() -> void:
	for x in pickups + step_nodes:
		if is_instance_valid(x) and x is Node and x.has_meta("lair_door") and x.is_inside_tree():
			var d: Dictionary = x.get_meta("lair_door")
			if not Interact.items.any(func(it): return is_same(it, d)):
				Interact.add(d)


## İç mekân ini kuruldu: bu adımın düşmanı (ya da daha önce doğmuş olan) odanın dibinde
func lair_room(origin: Vector3) -> void:
	_lair_hostage_in(origin)
	var s = _cur()
	if s.is_empty() or s.get("kind", "") != "kill" or not String(st.get("lair", "")) in ["cave", "lab"]:
		return
	var at = origin + Vector3(0, 0.1, -42.0)   # büyük salonun dibi
	var alive = step_nodes.filter(func(e): return is_instance_valid(e) and e is Enemy and not e.dead)
	if st.get("lair_spawned", false):
		for e in alive:
			e.global_position = at + Vector3(randf_range(-6, 6), 0, randf_range(-3, 3))
			e.home = e.global_position
			e.wander_to = e.global_position
		return
	st["lair_spawned"] = true
	var es = _spawn_kill(s, at)
	for e in es:
		e.global_position = at + Vector3(randf_range(-6, 6), 0, randf_range(-3, 3))
		e.home = e.global_position
		e.wander_to = e.global_position
	target_marker = at


## İndeki rehine: mağaranın dibinde kazığa bağlı bekler. Oda her girişte yeniden kurulur; rehine çıkışta saklanır,
## girişte gösterilir. Çözülmüşse (takipte) seninle birlikte girer çıkar.
func _lair_hostage_spec() -> Dictionary:
	var m = active()
	if m.is_empty() or not m.has("steps") or not m.has("lair_h"):
		return {}
	var i = int(m.get("step", 0))
	for k in [i, i - 1]:
		if k >= 0 and k < m["steps"].size():
			var x: Dictionary = m["steps"][k]
			if x.get("kind", "") == "kill" and x.has("hostage"):
				return x["hostage"]
	return {}


func _lair_hostage_in(origin: Vector3) -> void:
	var m = active()
	if m.is_empty() or not m.has("lair_h"):
		return
	var id = String(m["lair_h"])
	var h = npcs.get(id)
	var W = MissionWork.I()
	if h != null and is_instance_valid(h) and not h.dead:
		if W.bound_d.has(h):
			h.visible = true
			W.bound_d[h]["post"].visible = true
		elif h.mode == "follow":
			h.global_position = origin + Vector3(1.5, 0.1, -5.0)
	else:
		var hs = _lair_hostage_spec()
		if hs.is_empty():
			return
		h = _make_npc(hs, Vector3(origin.x, 0, origin.z))
		var hp = origin + Vector3(9.0, 0.1, -38.0)
		h.global_position = hp
		h.home = hp
		h.set_meta("lair_in", true)
		W._look_at(h, origin + Vector3(0, 0.1, -20.0))
		h.mode = "cower"
		W.bind(h, true)
	var s = _cur()
	if s.get("kind", "") == "talk" and String(s.get("npc_id", "")) == id:
		target_marker = h.global_position


func _lair_hostage_out(out: Vector3) -> void:
	var m = active()
	if m.is_empty() or not m.has("lair_h"):
		return
	var h = npcs.get(String(m["lair_h"]))
	if h == null or not is_instance_valid(h):
		return
	h.set_meta("lair_out", out)
	var W = MissionWork.I()
	if W.bound_d.has(h):
		h.visible = false
		W.bound_d[h]["post"].visible = false
	elif h.mode == "follow":
		h.remove_meta("lair_in")
		h.global_position = open_ground(out + Vector3(1.5, 0, 2.5), 8.0)
		h.home = h.global_position


## İnde yenildin: düşman inde kalır, yeniden girince tam canla karşına çıkar
func lair_reset() -> void:
	_lair_door_fix()
	if Game.player:
		_lair_hostage_out(Game.player.global_position)
	if not String(st.get("lair", "")) in ["cave", "lab"]:
		return
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy:
			e.queue_free()
	step_nodes = step_nodes.filter(func(e): return is_instance_valid(e) and not e is Enemy)
	st["lair_spawned"] = false


## İnden çıkınca düşman peşinden dışarı gelir (havada asılı kalmasın)
func lair_left(out: Vector3) -> void:
	_lair_hostage_out(out)
	_lair_door_fix()
	if not String(st.get("lair", "")) in ["cave", "lab"]:
		return
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy and not e.dead:
			e.global_position = open_ground(out + Vector3(randf_range(-4, 4), 0, randf_range(3, 6)), 12.0)
			e.home = e.global_position
			e.wander_to = e.global_position
	target_marker = out


## Görevin geçtiği yer (yakında gerçeği yoksa): çiftlik, iskele, tapınak, yol hanı, kaplıca, harabe, kule
func _build_site(kind: String, c: Vector3) -> Node3D:
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	var b = MB.new()
	var body = StaticBody3D.new()
	root.add_child(body)
	var wood = Color(0.45, 0.32, 0.2)
	var gy = func(x: float, z: float) -> float: return Game.ground_height(c.x + x, c.z + z) - c.y
	var solid = func(p: Vector3, size: Vector3) -> void:
		var cs = CollisionShape3D.new()
		var sh = BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.position = p
		body.add_child(cs)
	match kind:
		"hamlet":
			# pirinç tarlası: çitli, sıra sıra ekin; çiftlik evi, korkuluk, saman yığını, kuyu
			for k in 7:
				var x = -12.0 + k * 4.0
				b.add("box", Vector3(x, gy.call(x, 8.0) + 0.3, 8.0), Vector3(1.2, 0.6, 16.0), Color(0.42, 0.62, 0.25))
				b.add("box", Vector3(x + 2.0, gy.call(x + 2.0, 8.0) + 0.04, 8.0), Vector3(2.6, 0.08, 16.0), Color(0.36, 0.3, 0.2))
			for i in 30:
				var t = float(i) / 30.0
				var p = Vector3(lerpf(-15.0, 15.0, t), 0, -0.5) if i < 10 else (Vector3(lerpf(-15.0, 15.0, t * 3.0 - 1.0), 0, 16.5) if i < 20 else Vector3(-15.0 if i < 25 else 15.0, 0, lerpf(0.0, 16.0, float(i % 5) / 4.0)))
				b.add("cyl", p + Vector3(0, gy.call(p.x, p.z) + 0.6, 0), Vector3(0.14, 1.2, 0.14), wood, Vector3.ZERO, 5)
			b.add("cyl", Vector3(2, gy.call(2, 9) + 1.1, 9), Vector3(0.1, 2.2, 0.1), wood, Vector3.ZERO, 5)
			b.add("box", Vector3(2, gy.call(2, 9) + 1.6, 9), Vector3(1.4, 0.1, 0.1), wood)
			b.add("sphere", Vector3(2, gy.call(2, 9) + 2.3, 9), Vector3(0.5, 0.5, 0.5), Color(0.85, 0.75, 0.5), Vector3.ZERO, 8)
			b.add("cone", Vector3(2, gy.call(2, 9) + 2.6, 9), Vector3(0.9, 0.35, 0.9), Color(0.8, 0.68, 0.35), Vector3.ZERO, 8)
			var hp = Vector3(-6, gy.call(-6, -8), -8)
			b.add("box", hp + Vector3(0, 1.4, 0), Vector3(6.0, 2.8, 4.5), Color(0.85, 0.78, 0.62))
			b.add("prism", hp + Vector3(0, 3.5, 0), Vector3(7.0, 1.6, 5.5), Color(0.55, 0.45, 0.3))
			b.add("box", hp + Vector3(0, 0.9, 2.26), Vector3(1.0, 1.8, 0.05), wood.darkened(0.3))
			solid.call(hp + Vector3(0, 1.4, 0), Vector3(6.0, 2.8, 4.5))
			b.add("cone", Vector3(5, gy.call(5, -6) + 1.0, -6), Vector3(2.6, 2.0, 2.6), Color(0.85, 0.72, 0.38), Vector3.ZERO, 9)
			b.add("cyl", Vector3(8, gy.call(8, -9) + 0.5, -9), Vector3(1.6, 1.0, 1.6), Color(0.55, 0.53, 0.5), Vector3.ZERO, 10)
		"dock":
			# iskele: suya uzanan tahta yol, kazıklar, tekne, kurutulan ağlar
			var dirv = Vector3(1, 0, 0)
			for a in 12:
				var tv = Vector3(cos(a * TAU / 12.0), 0, sin(a * TAU / 12.0))
				var w = c + tv * 14.0
				if Game.wet_at(w.x, w.z) > Game.wet_at(c.x + dirv.x * 14.0, c.z + dirv.z * 14.0):
					dirv = tv
			root.rotation.y = atan2(dirv.x, dirv.z)
			for k in 8:
				b.add("box", Vector3(0, 0.6, k * 2.0), Vector3(2.4, 0.15, 1.9), wood.lightened(0.05 * (k % 2)))
				for sx in [-1.0, 1.0]:
					b.add("cyl", Vector3(sx * 1.1, -0.4, k * 2.0), Vector3(0.2, 2.2, 0.2), wood.darkened(0.2), Vector3.ZERO, 5)
			b.add("box", Vector3(2.6, 0.3, 10.0), Vector3(1.2, 0.5, 4.0), wood.darkened(0.1))
			for k in 3:
				b.add("cyl", Vector3(-3.0 + k * 1.5, 1.0, -2.0), Vector3(0.08, 2.0, 0.08), wood, Vector3.ZERO, 4)
			b.add("box", Vector3(-1.5, 1.4, -2.0), Vector3(3.2, 1.0, 0.03), Color(0.75, 0.72, 0.6, 0.8))
		"shrine":
			b.add("cyl", Vector3(-1.6, 1.8, 3), Vector3(0.3, 3.6, 0.3), Color(0.8, 0.15, 0.1), Vector3.ZERO, 8)
			b.add("cyl", Vector3(1.6, 1.8, 3), Vector3(0.3, 3.6, 0.3), Color(0.8, 0.15, 0.1), Vector3.ZERO, 8)
			b.add("box", Vector3(0, 3.6, 3), Vector3(4.4, 0.3, 0.4), Color(0.15, 0.12, 0.1))
			b.add("box", Vector3(0, 3.1, 3), Vector3(3.6, 0.2, 0.25), Color(0.8, 0.15, 0.1))
			b.add("box", Vector3(0, 0.25, -3), Vector3(3.4, 0.5, 2.8), Color(0.6, 0.58, 0.55))
			b.add("box", Vector3(0, 1.3, -3), Vector3(2.4, 1.6, 2.0), Color(0.55, 0.38, 0.22))
			b.add("prism", Vector3(0, 2.5, -3), Vector3(3.2, 1.0, 2.8), Color(0.25, 0.22, 0.24))
			solid.call(Vector3(0, 1.0, -3), Vector3(3.4, 2.0, 2.8))
		"inn":
			b.add("box", Vector3(0, 1.6, -4), Vector3(8.0, 3.2, 5.0), Color(0.82, 0.74, 0.58))
			b.add("prism", Vector3(0, 3.9, -4), Vector3(9.0, 1.6, 6.0), Color(0.3, 0.25, 0.22))
			b.add("box", Vector3(0, 2.6, -1.45), Vector3(2.4, 0.6, 0.08), Color(0.65, 0.15, 0.12))
			solid.call(Vector3(0, 1.6, -4), Vector3(8.0, 3.2, 5.0))
			for k in 2:
				b.add("box", Vector3(-2.5 + k * 5.0, 0.45, 1.0), Vector3(2.0, 0.12, 0.6), wood)
		"onsen":
			b.add("cyl", Vector3(0, 0.15, 0), Vector3(7.0, 0.3, 7.0), Color(0.55, 0.53, 0.5), Vector3.ZERO, 14)
			b.add("cyl", Vector3(0, 0.25, 0), Vector3(6.0, 0.1, 6.0), Color(0.55, 0.8, 0.85), Vector3.ZERO, 14)
			for k in 10:
				var a = TAU * k / 10.0
				b.add("sphere", Vector3(cos(a) * 3.6, 0.4, sin(a) * 3.6), Vector3(1.1, 0.8, 1.1), Color(0.5, 0.48, 0.45), Vector3.ZERO, 7)
		"ruin", "checkpoint", "tower", "monument":
			for k in 6:
				var a = TAU * k / 6.0
				var h = 1.0 + (k % 3) * 1.2
				b.add("box", Vector3(cos(a) * 6.0, gy.call(cos(a) * 6.0, sin(a) * 6.0) + h * 0.5, sin(a) * 6.0), Vector3(3.0, h, 0.8), Color(0.55, 0.53, 0.5).darkened(0.05 * k), Vector3(0, rad_to_deg(-a) + 90, 0))
			if kind in ["tower", "checkpoint"]:
				for q in 4:
					b.add("cyl", Vector3((q % 2 - 0.5) * 2.4, gy.call(0, 0) + 3.0, (q / 2 - 0.5) * 2.4), Vector3(0.28, 6.0, 0.28), wood, Vector3.ZERO, 6)
				b.add("box", Vector3(0, gy.call(0, 0) + 6.0, 0), Vector3(3.2, 0.25, 3.2), wood)
				b.add("prism", Vector3(0, gy.call(0, 0) + 7.2, 0), Vector3(3.6, 1.0, 3.6), Color(0.3, 0.22, 0.16))
	var mi = MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	return root


func _quest_point(pos: Vector3, label: String, idx: int) -> void:
	pos.y = Game.ground_height(pos.x, pos.z)
	var d = {"pos": pos, "radius": 3.0, "kind": "quest", "label": label, "qkey": _key(), "qi": idx}
	Interact.add(d)
	var mk = MeshInstance3D.new()
	var b = MB.new()
	b.add("box", Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9), Color(0.5, 0.38, 0.25))
	b.add("cyl", Vector3(0, 1.6, 0), Vector3(0.12, 1.2, 0.12), Color(1.0, 0.85, 0.3), Vector3.ZERO, 6)
	mk.mesh = b.build(LazyFx.g("Props").toon())
	get_tree().current_scene.add_child(mk)
	mk.global_position = pos
	mk.set_meta("qp", d)
	step_nodes.append(mk)
	FX.aura(mk, Color(1, 0.85, 0.3), 0.3, Vector3(0, 0.8, 0), 0.0)


func _remove_point(d: Dictionary) -> void:
	Interact.items.erase(d)
	for n in step_nodes:
		if is_instance_valid(n) and n.has_meta("qp") and n.get_meta("qp") == d:
			n.queue_free()


## Görüş konisi: yerde kırmızı yarı saydam yelpaze
func _cone_mesh() -> MeshInstance3D:
	var st2 = SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half = deg_to_rad(38.0)
	var segs = 12
	for i in segs:
		var a0 = -half + 2.0 * half * i / segs
		var a1 = -half + 2.0 * half * (i + 1) / segs
		st2.add_vertex(Vector3.ZERO)
		st2.add_vertex(Vector3(-sin(a0), 0, -cos(a0)))
		st2.add_vertex(Vector3(-sin(a1), 0, -cos(a1)))
	var mi = MeshInstance3D.new()
	mi.mesh = st2.commit()
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 0.15, 0.1, 0.22)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("ui_mark", true)
	return mi


func _cleanup_nodes() -> void:
	for x in step_nodes:
		if is_instance_valid(x):
			_retire(x)
	step_nodes.clear()
	var drop = []
	for it in Interact.items:
		if it.get("kind", "") == "quest":
			drop.append(it)
	for it in drop:
		Interact.items.erase(it)


## Görevin dünyada bıraktıkları (kamp, çadır, sandık, cesetler, sağ kalan düşman) görev / adım bitince gözünün önünde yok olmaz:
## yerinde kalır, sen görüş alanından çıkınca (160 m) kalkar. Yalnız arayüz işaretleri (görev noktası ışığı, görüş konisi) hemen gider.
func _retire(x: Node) -> void:
	if not (x is Node3D) or x.has_meta("qp") or x.has_meta("ui_mark") or not x.is_inside_tree():
		x.queue_free()
		return
	if x is Enemy and not x.dead:
		x.blind_t = 0.0   # gizlilik görevinin kör nöbetçisi artık sıradan düşman
	var t := 0.0
	while t < 1200.0 and is_instance_valid(x):
		await get_tree().create_timer(3.0).timeout
		t += 3.0
		if is_instance_valid(x) and Game.player and x.global_position.distance_to(Game.player.global_position) > 160.0:
			break
	if is_instance_valid(x):
		x.queue_free()


func _linger(x: Node3D) -> void:
	if x is QuestNPC:
		x.line = ["Tekrar sağ ol, ninja.", "Eline sağlık. Köy seninle gurur duyuyor.", "Bir dahaki sefere yine seni isteyeceğim."].pick_random()
		x.quest_tag = ""
	var t := 0.0
	while t < 1200.0 and is_instance_valid(x):
		await get_tree().create_timer(2.0).timeout
		t += 2.0
		if is_instance_valid(x) and Game.player and x.global_position.distance_to(Game.player.global_position) > 160.0:
			break
	if is_instance_valid(x):
		x.queue_free()


func _cleanup() -> void:
	_cleanup_nodes()
	for x in pickups:
		if is_instance_valid(x) and x is Node and x.has_meta("lair_door"):
			Interact.items.erase(x.get_meta("lair_door"))   # görev bitti: boş ine giriş kalmasın
	for x in pickups:
		if is_instance_valid(x):
			# görev bitince kişiler ve iş yeri (tarla, bahçe, sepet) gözünün önünde yok olmaz: sen uzaklaşınca kalkar
			if x is Node3D and x.is_inside_tree() and x.visible and Game.player and x.global_position.distance_to(Game.player.global_position) < 160.0:
				_linger(x)
			else:
				x.queue_free()
	pickups.clear()
	npcs.clear()
	st = {}
	has_marker = false
	Hud.objective_progress("")
	var inv: Dictionary = Game.profile.get("inventory", {})
	for k in ["package", "ipucu", "yabani ot"]:
		inv.erase(k)


func complete() -> void:
	var m = active()
	var rw: Array = REWARD[m["rank"]]
	var bonus = 1.0
	if m.get("flags", {}).get("haggle_ok", false):
		bonus += 0.2 + (0.1 if LazyFx.g("Stats").skill(Game.profile, "haggle") > 0.0 else 0.0)   # pazarlık tuttu (Dil Bilen: +%10)
	if m.get("flags", {}).get("detected", false):
		bonus -= 0.3
	if m.get("flags", {}).get("wrong", false):
		bonus -= 0.25
	var ryo = int(rw[0] * bonus)
	if m.get("no_pay", false):
		ryo = 0   # parası iş içinde elden ödendi
	_cleanup()
	Game.profile["active_mission"] = {}
	Game.profile["missions_done"][m["rank"]] = int(Game.profile["missions_done"].get(m["rank"], 0)) + 1
	if m.has("clan_issue"):
		LazyFx.g("ClanIssues").on_mission_done(m["clan_issue"])   # klanın derdi için açılan görev bitti
	Hud.banner("GÖREV TAMAMLANDI", "%s  (+%d Ryō)" % [m["title"], ryo], Color(0.5, 1, 0.6))
	LazyFx.g("Friends").on_mission_done(String(m["rank"]))
	Progress.add_ryo(ryo)
	# görev XP'si: rütbeye göre bir seviyenin belli bir payıyla sınırlı (S görevi tek başına birkaç seviye atlatmasın)
	var plv = int(Game.profile.get("level", 1))
	var cap = Data.xp_for_level(plv) * float({"D": 0.3, "C": 0.45, "B": 0.6, "A": 0.85, "S": 1.2}.get(m["rank"], 0.6))
	Progress.add_xp(int(minf(rw[1] * (1.0 + plv / 20.0), cap)))
	_rep(m.get("village", Progress.home()), int(REP_GAIN[m["rank"]] * (1.5 if m.get("local", false) else 1.0)))
	if randf() < GEAR_CHANCE[m["rank"]]:
		var gid = ""
		if m["rank"] == "S" and randf() < 0.5:
			gid = LazyFx.g("Gear").random_legendary()
		else:
			gid = LazyFx.g("Gear").random_reward(RANK_IDX[m["rank"]] + 1)
		if gid != "" and not LazyFx.g("Gear").item(gid).is_empty():
			LazyFx.g("Gear").grant(Game.profile, gid)
			Hud.msg("Ödül ekipmanı: %s  [Tab > Ekipman]" % LazyFx.g("Gear").item(gid)["name"], Color(0.7, 0.9, 1.0))
	if str(m.get("title", "")) == "Kahraman Suyu":   # muhafızlar bir şişe bırakır (tek kaynak)
		Game.profile["inventory"]["eiyu_mizu"] = int(Game.profile["inventory"].get("eiyu_mizu", 0)) + 1
		Hud.msg("Muhafızlar sana bir şişe Kahraman Suyu verdi. Bedelini bil.", Color(0.7, 0.9, 1.0))
	LazyFx.g("Journal").add("[%s] %s görevini tamamladın." % [m["rank"], m["title"]], "mission")
	_call_hook(String(m.get("hook", "")), m, true)
	Hud.objective_changed()
	Game.save_game()


## Sınav/terfi/Kage görevleri bitince sahibine haber ver: "Autoload.metot"
func _call_hook(hk: String, m: Dictionary, ok: bool) -> void:
	if hk == "" or not hk.contains("."):
		return
	var parts = hk.split(".")
	var n = get_node_or_null("/root/" + parts[0])
	# autoload olmayan işleyiciler: dostlar (sahnedeki düğüm) ve kaçak dostluk (sınıf)
	if n == null and parts[0] == "Friends":
		n = LazyFx.g("Friends").inst()
	if n == null and parts[0] == "RogueBonds":
		n = LazyFx.g("RogueBonds").new()
	if parts[0] == "RogueJobs":
		LazyFx.g("RogueJobs").done(m, ok)
		return
	if n == null and parts[0] == "WorldNews":
		LazyFx.g("WorldNews").new().mission_done(m, ok)   # düğüm değil: ertelenmiş çağrıya kadar yaşamaz
		return
	if n and n.has_method(parts[1]):
		n.call_deferred(parts[1], m, ok)


# ------------------------------------------------------------------ olaylar
func on_kill(e: Node) -> void:
	if e.has_meta("bingo_id"):
		_bingo_killed(e)
	var m = active()
	if m.is_empty():
		return
	if m.get("type", "") != "quest":
		if m["type"] == "kill" and e.get("arch") != null and e.arch.get("kind", "") == m.get("enemy", ""):
			_legacy_advance()
		elif m["type"] == "boss" and e is Boss:
			_legacy_advance()
		return
	var s = _cur()
	if e.get_meta("q", "") != _key() and not (s.get("kind", "") == "boss" and e is Boss):
		return
	st["n"] = int(st.get("n", 0)) + 1
	match s.get("kind", ""):
		"kill":
			Hud.objective_progress("%s: %d/%d" % [s["text"], st["n"], s["n"]])
			if int(st["n"]) >= int(s["n"]):
				_next_step()
		"chase":
			if s.has("drop"):
				# hırsız yere serildi: çaldığı elinden düşer, yerden alınır
				var dp = open_ground(e.global_position + Vector3(0.8, 0, 0.5), 3.0)
				MissionWork.I().make(String(s["drop"]), dp, randf() * TAU, 0, "[F] Parşömeni al", {})
				target_marker = dp
				Hud.msg("Hırsız yere serildi; parşömen elinden düştü!", Color(1, 0.9, 0.6))
			else:
				Hud.msg("Parşömeni geri aldın!", Color(0.6, 1, 0.6))
				_next_step()
		"boss":
			_next_step()
		"stealth":
			if st.get("vip") == e:
				if bool(st.get("alarm", false)):
					Hud.msg("Hedef öldü, ama alarm çaldı: emir yarım kaldı.", Color(1, 0.75, 0.5))
				else:
					Hud.banner("SESSİZ EMİR", "Hedef kimse fark etmeden indirildi.", Color(0.75, 0.8, 0.95))
					LazyFx.g("Mastery").gain(Game.profile, "gizlilik", 3.0)
					active()["flags"]["silent"] = true
				_next_step()
		"tail":
			if st.get("suspect") == e:
				Hud.msg("Şüpheli öldü; bağlantısı kim, öğrenemedin.", Color(1, 0.75, 0.5))
				active()["flags"]["tail_lost"] = true
				_next_step()


func on_dummy_broken() -> void:
	pass


func on_pickup(item: String) -> void:
	var s = _cur()
	if s.get("kind", "") == "collect" and item == s.get("item", ""):
		st["n"] = int(st.get("n", 0)) + 1
		Hud.objective_progress("%s %d/%d" % [s["text"].split("(")[0], st["n"], s["n"]])
		if int(st["n"]) >= int(s["n"]):
			_next_step()
	var m = active()
	if not m.is_empty() and m.get("type", "") == "collect" and item == "herb":
		_legacy_advance()


## Görev veren iş yerinde, işiyle meşgul (bir kez kurulur)
func _work_npc(npc, s: Dictionary) -> void:
	if npc == null or not s.has("busy") or npc.has_meta("was_busy"):
		return
	npc.set_meta("was_busy", true)
	var W = MissionWork.I()
	if s.has("site") and s.has("at"):
		var sd: Dictionary = W.site(String(s["site"]), _w(s["at"]))
		W.place_worker(npc, sd["npc_at"], sd["face"])
	else:
		match String(s["busy"]):
			"hoe":
				if not W.field_d.is_empty() and is_instance_valid(W.field_d.get("root")):
					W.place_worker(npc, W.field_d["farmer_at"], W.field_d["face"])
			"sweep":
				if not W.garden_d.is_empty() and is_instance_valid(W.garden_d.get("root")):
					W.place_worker(npc, W.garden_d["npc_at"], W.garden_d["face"])
	# kişi iş yerine taşındı: adımın yeri de orası (uzaklaştı sanılıp yeniden doğmasın)
	var mp = Game.to_map(npc.global_position)
	s["at"] = [mp.x, mp.y]
	W.busy(npc, String(s["busy"]))


## Bir iş nesnesi tamamlandı (MissionWork.run sonu)
func work_done(it: Dictionary) -> void:
	var s = _cur()
	if it.get("qkey", "") != _key() or not s.get("kind", "") in ["collect", "points", "stealth", "chase"]:
		return
	if s["kind"] == "stealth":
		Hud.msg("%s alındı!" % s.get("goal", "Şifre kitabı"), Color(0.6, 1, 0.6))
		if not bool(st.get("alarm", false)):
			LazyFx.g("Mastery").gain(Game.profile, "gizlilik", 2.0)   # fark edilmeden sızma: gizlilik ustalığı
		_next_step()
		return
	if s["kind"] == "chase":
		Hud.msg("Parşömeni geri aldın!", Color(0.6, 1, 0.6))
		_next_step()
		return
	st["n"] = int(st.get("n", 0)) + 1
	Hud.objective_progress("%s %d/%d" % [s["text"].split("(")[0], st["n"], s["n"]])
	if int(st["n"]) >= int(s["n"]):
		_next_step()


func on_cat_caught() -> void:
	var s = _cur()
	if s.get("kind", "") == "cat":
		_next_step()
	var m = active()
	if not m.is_empty() and m.get("type", "") == "cat":
		_legacy_advance()


func on_interact(it: Dictionary) -> void:
	if it.get("kind", "") == "bounty_board":
		open_bingo_dialog()
		return
	if it.get("kind", "") != "quest" or it.get("qkey", "") != _key():
		return
	var s = _cur()
	if it.has("work"):
		MissionWork.I().run(it)   # oyuncu işi eliyle yapar; bitince work_done
		return
	_remove_point(it)
	if Game.player:
		Game.player.model.play("interact", 0.1, 1.2, true)
	match s.get("kind", ""):
		"stealth":
			Hud.msg("%s alındı!" % s.get("goal", "Şifre kitabı"), Color(0.6, 1, 0.6))
			_next_step()
		"points":
			st["n"] = int(st.get("n", 0)) + 1
			if s.get("fx", "") == "paint":
				FX.burst(it["pos"] + Vector3.UP * 0.8, {"amount": 10, "life": 0.6, "size": 0.25, "vmin": 1, "vmax": 3, "gravity": Vector3(0, -6, 0),
					"colors": [Color(0.9, 0.3, 0.25, 1), Color(0.9, 0.3, 0.25, 0)]})
			else:
				Sfx.play("seal", it["pos"], 1.2)
			Hud.objective_progress("%s %d/%d" % [s["text"].split("(")[0], st["n"], s["n"]])
			if int(st["n"]) >= int(s["n"]):
				_next_step()


## Şu anki adımın konuşulacak görev kişisi p'ye yakınsa onu döndürür ([F] önceliği için)
func talk_target_near(p: Vector3, r: float) -> QuestNPC:
	var s = _cur()
	if s.is_empty() or s.get("kind", "") != "talk":
		return null
	var id = s.get("npc_id", s.get("npc", {}).get("id", ""))
	var n = npcs.get(id)
	if n != null and is_instance_valid(n) and not n.dead and n.global_position.distance_to(p) < r:
		return n
	return null


## QuestNPC [F] ile konuşulunca; true dönerse diyalog görev tarafından açıldı
## Seçeneksiz görev konuşmasında senin cevapların: görev başında ayrıntı sor / pazarlık / güven ver; teslimde farklı karşılıklar
func _talk_replies(npc: QuestNPC, s: Dictionary) -> Array:
	var m = active()
	var first = int(m.get("step", 0)) == 0
	var opts = []
	if first:
		opts.append({"label": "Merak etme, hallederim.", "cb": func(): _after_talk(npc, s)})
		opts.append({"label": "Biraz daha anlat.", "cb": func():
			Hud.dialog(npc.display, String(m.get("brief", "Anlatacağım başka bir şey yok, gerisi sende.")), _talk_replies(npc, s))})
		if not m.get("flags", {}).has("haggle"):
			opts.append({"label": "Ödülü artırırsan hemen giderim.", "cb": func():
				m["flags"]["haggle"] = true
				var rep = int(Game.profile.get("rep", {}).get(String(m.get("village", Progress.home())), 0))
				if randf() < clampf(0.35 + rep / 300.0 + LazyFx.g("Stats").skill(Game.profile, "haggle"), 0.15, 0.97):   # Sosyal: Dil Bilen
					m["flags"]["haggle_ok"] = true
					Hud.dialog(npc.display, "Hıh... Peki, biraz daha veririm. Ama işi iyi yap!", _talk_replies(npc, s))
				else:
					_rep(String(m.get("village", Progress.home())), -1)
					Hud.dialog(npc.display, "Pazarlık mı? Ninjalar artık tüccar mı oldu? Ödül neyse o.", _talk_replies(npc, s))})
		opts.append({"label": "Muhafızlarınız yok mu? Neden ninja çağırdınız?", "cb": func():
			Hud.dialog(npc.display, ["Muhafız mı? Burada iki yaşlı adam ve bir köpek var.", "Denedik. Hepsi hastanede.", "Bu iş için gölgede yürüyebilen biri lazım."].pick_random(), _talk_replies(npc, s))})
	else:
		opts.append({"label": "Rica ederim, görevimdi.", "cb": func(): _after_talk(npc, s)})
		opts.append({"label": "Bu iş beklediğimden zordu.", "cb": func():
			Hud.dialog(npc.display, "Biliyorum, biliyorum... Al, bu da benden olsun.", [{"label": "Teşekkürler", "cb": func():
				Progress.add_ryo(20 + RANK_IDX.get(String(m.get("rank", "D")), 0) * 20)
				_after_talk(npc, s)}])})
		opts.append({"label": "Bir dahaki sefere daha dikkatli olun.", "cb": func():
			Hud.dialog(npc.display, "Haklısın... Bir daha olmayacak, söz.", [{"label": "Devam", "cb": func(): _after_talk(npc, s)}])})
	return opts


func on_quest_talk(npc: QuestNPC) -> bool:
	var s = _cur()
	if s.is_empty():
		return false
	var id = s.get("npc_id", s.get("npc", {}).get("id", ""))
	if s["kind"] == "escort" and npc.quest_tag == s.get("npc_id", ""):
		Hud.dialog(npc.display, s.get("line", "Sen önden bak, ben yetişirim. Uzaklaşma ama!"), [])
		return true
	if s["kind"] == "babysit" and npc.quest_tag == s.get("npc", {}).get("id", ""):
		Hud.dialog(npc.display, ["Ebelemece oynayalım mı?! Yakala beni!", "Annem nerede? Sen ninja mısın? Bir jutsu göster!", "Hihi, beni yakalayamazsın!"].pick_random(), [])
		return true
	if s["kind"] != "talk" or npc.quest_tag != id:
		return false
	if is_instance_valid(MissionWork.inst):
		MissionWork.inst.stop_busy(npc)
	var choices: Array = s.get("choices", [])
	var opts = []
	if choices.is_empty():
		opts = _talk_replies(npc, s)
	else:
		for c in choices:
			opts.append({"label": c["label"], "cb": func():
				var m = active()
				if not c.get("ok", true):
					m["flags"]["wrong"] = true
				if c.has("vote"):  # Kage seçimi / konsey oyu
					m["flags"]["votes"] = int(m["flags"].get("votes", 0)) + int(c["vote"])
				if c.has("flag"):
					m["flags"][String(c["flag"])] = true
				if c.has("search"):
					Hud.close_dialog()
					await MissionWork.I().search_pack(npc, String(c["search"]))   # bohçayı açtır
				# kaçak işleri: rüşvet (kese yetmezse tutmaz), küfe araması, kafa tutma
				var bad: bool = c.get("fight", false)
				if c.has("cost"):
					if int(Game.profile.get("ryo", 0)) >= int(c["cost"]):
						Progress.add_ryo(-int(c["cost"]))
					else:
						bad = true
				if c.get("inspect", false):
					Hud.close_dialog()
					bad = not await MissionWork.I().inspect_load(npc)
				if c.has("pass_flag") and not bad:
					m["flags"][String(c["pass_flag"])] = true
				Hud.dialog(npc.display, String(c.get("reply_bad", c.get("reply", ""))) if bad else String(c.get("reply", "")), [{"label": "Devam", "cb": func():
					if not c.get("ok", true) and c.get("wrong", "") == "ambush":
						_spawn("rogue", npc.global_position + Vector3(6, 0, 6), 3, 6.0)   # tek güçlü suikastçı
						Hud.banner("PUSU!", "Casus olduğunu sandılar!", Color(1, 0.4, 0.3))
					_after_talk(npc, s)}])})
	var line = s.get("say", "...")
	if s.has("say_if") and active().get("flags", {}).get(String(s["say_if"][0]), false):
		line = s["say_if"][1]
	Hud.dialog(npc.display, line, opts)
	return true


func _after_talk(npc: QuestNPC, s: Dictionary) -> void:
	Hud.close_dialog()
	if is_instance_valid(npc) and is_instance_valid(MissionWork.inst) and MissionWork.inst.bound_d.has(npc):
		await MissionWork.inst.untie(npc)   # ipleri kes
	if s.has("reunion") and is_instance_valid(npcs.get(s["reunion"])) and is_instance_valid(npc):
		if npcs[s["reunion"]].has_meta("lair_in"):
			npcs[s["reunion"]].remove_meta("lair_in")
		await MissionWork.I().reunite(npcs[s["reunion"]], npc, s.get("reunion_say", []))
	if s.get("then", "") == "follow":
		npc.mode = "follow"
		npc.team = "player"
	if s.has("give") and is_instance_valid(npc):
		await MissionWork.I().give(npc, String(s["give"]))   # elden teslim
	if is_instance_valid(npc) and is_instance_valid(MissionWork.inst) and MissionWork.inst.rider_kind == "load" and not s.get("keep_load", false):
		await MissionWork.inst.unload(npc)   # küfeyi önüne indir
	if s.has("pay") and is_instance_valid(npc):
		await MissionWork.I().receive(npc, String(s["pay"]))   # teşekkür / ödeme elden
	if String(s.get("on_ok", "")) == "barrier" and not active().get("flags", {}).get("wrong", false):
		MissionWork.I().open_barrier()
	elif s.has("on_ok") and String(s["on_ok"]) != "barrier":
		await MissionWork.I().site_event(String(s["on_ok"]), npc, s)
	if s.get("then", "") == "leave" and (not s.has("leave_if") or active().get("flags", {}).get(String(s["leave_if"]), false)):
		MissionWork.I().walk_off(npc)
	_next_step()


func on_quest_npc_died(npc: QuestNPC) -> void:
	var s = _cur()
	var guarded = not s.is_empty() and (s["kind"] == "escort" or s.get("followers", false) or s["kind"] == "babysit")
	if (npc.get("team") == "player" or guarded) and Game.player and Game.player.combat and Game.player.combat.modes and Game.player.combat.modes.get("eyes"):
		Game.player.combat.modes.eyes.on_ally_died(npc)  # yanında ölen dost (korunan/peşinden gelen): Mangekyō uyanışı
	if guarded:
		fail("%s öldü." % npc.display)


# ------------------------------------------------------------------ adım güncellemesi
## Tab > Görevler'den seçilen takip: "" otomatik, "story" hikâye, "waypoint" seçilen yer, "none" ok gizli
var _track_base = null
var _track_applied = null   # takibin koyduğu işaret (kareler arasında değişmediyse görev işareti geri konur)


func _process(dt: float) -> void:
	# takip başka şeyi gösterdiyse görev adımının kendi işaretini geri koy (adım mantığı onu kullanır)
	if _track_base != null:
		# kareler arasında başka kod (sınav, olay) yeni hedef koyduysa o kalır: eski işaret geri yazılınca Suna sınavında ok
		# 26 km ötedeki Konoha kulesini gösteriyordu
		if _track_applied == [has_marker, target_marker, target_name]:
			has_marker = _track_base[0]; target_marker = _track_base[1]; target_name = _track_base[2]; story_target = _track_base[3]
		_track_base = null
	_process_steps(dt)
	_aim_objective()
	_apply_track()


## Ok her adımda yerde gerçekten duran nesneyi gösterir: o adımın kalan [F] noktalarından oyuncuya en yakını.
## Omuzda yük varken alınacak yeni yük değil, bırakılacak yer gösterilir. Nokta yoksa adımın kendi işareti kalır.
func _aim_objective() -> void:
	var m = active()
	if m.is_empty() or m.get("type", "") != "quest" or Game.player == null or Game.paused:
		return
	if String(_cur().get("work", "")) == "hunt":   # av: canlı hayvan / askı mantığı kendi işaretini verir
		return
	var sp = objective_spot()
	if sp != null:
		target_marker = sp
	elif String(_cur().get("kind", "")) == "kill" and _cur().has("at"):
		# dövüş adımı: ok her kare sana en yakın canlı görev düşmanının üstünde (koşan düşmanın gerisinde kalmaz)
		var c = _w(_cur()["at"])
		var pp = Game.player.global_position
		var bd = 1e18
		for e in step_nodes:
			# kampın çevresindeki ya da (inin içindeysen) yanındaki düşman; in dışındayken ok in ağzında kalır
			if is_instance_valid(e) and e is Enemy and not e.dead and e.get_meta("q", "") == _key() and (e.global_position.distance_to(c) < 300.0 or e.global_position.distance_to(pp) < 200.0):
				var d = e.global_position.distance_squared_to(pp)
				if d < bd:
					bd = d
					target_marker = e.global_position
		if bd > 1e17 and String(st.get("lair", "")) in ["cave", "lab"]:
			target_marker = c


func objective_spot():
	var k = _key()
	var pp = Game.player.global_position
	var carry = is_instance_valid(MissionWork.inst) and is_instance_valid(MissionWork.inst.rider)
	var best = null
	var bd = 1e18
	for pass_i in 2:
		for it in Interact.items:
			if it.get("kind", "") != "quest" or it.get("qkey", "") != k:
				continue
			if pass_i == 0 and carry and String(it.get("work", "")) in ["loot", "carcass", "sack", "chest"]:
				continue
			var p: Vector3 = it["pos"]
			var d = pp.distance_squared_to(p)
			if d < bd:
				bd = d
				best = p
		if best != null:
			break
	return best


## Takip edilebilecek şu an aktif her şey: [anahtar, etiket] — ok/ışık sütunu bunlardan birini gösterir (menüde ◀ ▶, oyunda L tuşu)
func track_options() -> Array:
	var out = []
	var m = active()
	out.append(["", "Görev: %s" % String(m.get("title", "")) if not m.is_empty() else "Otomatik (görev / sıradaki hedef)"])
	var tb = _tracked_bounty()
	if not tb.is_empty():
		out.append(["bounty", "Aranan: «%s»" % tb["alias"]])
	var wp = Game.profile.get("waypoint")
	if wp is Array and wp.size() >= 4:
		out.append(["waypoint", String(wp[3])])
	var st = story_target_for(Progress.story())
	if not st.is_empty():
		out.append(["story", "%s: %s" % ["İlk hedefim" if LazyFx.g("Journal").is_free() else "Hikâye", st["name"]]])
	for gid in LazyFx.g("Journal").goals():
		if not LazyFx.g("Journal").goal_target(String(gid)).is_empty():
			out.append(["goal:" + String(gid), "Hedef: %s" % LazyFx.g("Journal").GOALS[gid]["name"]])
	out.append(["none", "Takip kapalı"])
	return out


func track_index(opts: Array) -> int:
	var tr = String(Game.profile.get("track", ""))
	if tr == "mission":
		tr = ""
	for i in opts.size():
		if String(opts[i][0]) == tr:
			return i
	return 0


func set_track(key: String, label := "") -> void:
	Game.profile["track"] = key
	if label != "":
		Hud.msg("Takip: %s" % label, Color(0.75, 0.95, 1.0))


## L: aktif hedefler arasında sıradakine geç
func cycle_track() -> void:
	if Game.profile.is_empty():
		return
	var opts = track_options()
	var i = posmod(track_index(opts) + 1, opts.size())
	set_track(String(opts[i][0]), "%s   (%d/%d — L: sonraki)" % [opts[i][1], i + 1, opts.size()])
	Sfx.play("click")


func _apply_track() -> void:
	if Game.profile.is_empty():
		return
	var tr = String(Game.profile.get("track", ""))
	if tr == "" or tr == "mission":
		return
	var base = [has_marker, target_marker, target_name, story_target]
	if tr == "none":
		has_marker = false
	elif tr == "story":
		var t = story_target_for(Progress.story())
		has_marker = not t.is_empty()
		if has_marker:
			target_marker = t["pos"]; target_name = t["name"]; story_target = true
	elif tr.begins_with("goal:"):
		var gt = LazyFx.g("Journal").goal_target(tr.substr(5))
		has_marker = not gt.is_empty()
		if has_marker:
			target_marker = gt["pos"]; target_name = gt["name"]; story_target = true
	elif tr == "bounty":
		var tb = _tracked_bounty()
		has_marker = not tb.is_empty()
		if not has_marker:
			Game.profile["track"] = ""
			return
		# 2026-12-14 kullanıcı: "ok kaçağı gösteriyor ama o orada değil" — ok tahmini bölgenin ortasına (gerçek yerden 650 m'ye
		# kadar sapık) gidiyordu, kaçak ise yalnız gerçek saklanma yerinde çıkar: ok gerçek yeri / sahnedeyse kişinin kendisini gösterir
		var tsp = _bb_spawned.get(int(tb["id"]))
		if tsp != null and not (tsp as Array).is_empty() and is_instance_valid(tsp[0]) and not tsp[0].dead:
			target_marker = tsp[0].global_position
		else:
			target_marker = Game.from_map(Vector2(tb["hide"][0], tb["hide"][1]))
		target_name = "Aranan: %s" % tb["alias"]
		story_target = false
	elif tr == "waypoint":
		var wp = Game.profile.get("waypoint")
		if not (wp is Array and wp.size() >= 4):
			Game.profile["track"] = ""
			return
		var wv = Vector3(wp[0], wp[1], wp[2])
		if wp.size() >= 5 and String(wp[4]).begins_with("beast:"):
			# canavar hedefi: ok canavarın şimdiki yerini izler (inden çıktı, taşıyıcıya geçti, kaçak taşıyıcı saklanıyor...)
			var bw: Vector3 = TailedBeasts.where_is(String(wp[4]).substr(6))
			if bw == Vector3.INF:
				Game.profile.erase("waypoint")
				Game.profile["track"] = ""
				if not String(wp[4]).substr(6) in TailedBeasts.jarred():   # kendi kabına aldıysan söylenecek bir şey yok
					Hud.msg("Hedefteki canavar artık orada değil (mühürlendi ya da el değiştirdi).", Color(1, 0.75, 0.5))
				return
			wv = bw
			wp[0] = bw.x; wp[1] = bw.y; wp[2] = bw.z
			has_marker = true; target_marker = wv; target_name = String(wp[3]); story_target = false
			_track_base = base
			_track_applied = [has_marker, target_marker, target_name]
			return
		if Game.player and not (wp.size() >= 5 and String(wp[4]) == "keep") and Vector2(wv.x - Game.player.global_position.x, wv.z - Game.player.global_position.z).length() < 8.0:   # "keep": yol antrenmanı hedefi, varınca silinmez (antrenman kendisi kaldırır)
			Game.profile.erase("waypoint")
			Game.profile["track"] = ""
			Hud.msg("Vardın: %s" % wp[3], Color(0.7, 1, 0.7))
			return
		has_marker = true; target_marker = wv; target_name = String(wp[3]); story_target = false
	_track_base = base
	_track_applied = [has_marker, target_marker, target_name]


func _process_steps(dt: float) -> void:
	if Game.profile.is_empty():
		has_marker = false
		return
	_bingo_tick(dt)
	var m = active()
	if m.is_empty():
		var tb = _tracked_bounty()
		if not tb.is_empty():
			story_target = false
			has_marker = true
			target_marker = Game.from_map(Vector2(tb["area"][0], tb["area"][1]))
			target_name = "Aranan: %s (~%d m)" % [tb["alias"], int(tb["known"])]
			return
		# haritadan seçilen yer (dükkân, hastane...) varsa önce onu göster; varınca silinir
		var wp = Game.profile.get("waypoint")
		if wp is Array and wp.size() >= 4 and Game.player:
			var wv = Vector3(wp[0], wp[1], wp[2])
			if not (wp.size() >= 5 and String(wp[4]) == "keep") and Vector2(wv.x - Game.player.global_position.x, wv.z - Game.player.global_position.z).length() < 8.0:
				Game.profile.erase("waypoint")
				Hud.msg("Vardın: %s" % wp[3], Color(0.7, 1, 0.7))
			else:
				story_target = false
				has_marker = true
				target_marker = wv
				target_name = String(wp[3])
				return
		# görev yoksa hikâye adımının hedefini göster
		var t = story_target_for(Progress.story())
		story_target = not t.is_empty()
		has_marker = story_target
		if story_target:
			target_marker = t["pos"]
			target_name = t["name"]
		return
	story_target = false
	if m.get("type", "") != "quest":
		_process_legacy(m)
		return
	has_marker = true
	if Game.paused or Game.player == null:
		return
	var s = _cur()
	if s.is_empty():
		return
	var pl = Game.player
	st["t"] = float(st.get("t", 0.0)) + dt
	_resettle(s, pl)
	match s["kind"]:
		"goto":
			var tp = _w(s["at"])
			target_marker = tp
			if pl.global_position.distance_to(tp) < float(s.get("r", 8.0)):
				if s.get("followers", false):
					for k in npcs:
						var n = npcs[k]
						if is_instance_valid(n) and n.mode == "follow" and n.global_position.distance_to(pl.global_position) > 16.0:
							Hud.objective_progress("Takip edeni bekle!")
							return
				if s.has("say") and s["say"] is Array and String(s["say"][1]) != "":
					Hud.dialog(s["say"][0], s["say"][1], [])
				if s.has("boom"):
					var b = _w(s["boom"])
					if is_instance_valid(MissionWork.inst) and not MissionWork.inst.tagged.is_empty():
						MissionWork.inst.blow()   # mühürlü yığınlar sırayla patlar
					else:
						FX.explosion(b + Vector3.UP, 3.0)
					Sfx.play("boom", b, 0.7)
					Hud.banner("BOOM!", "İkmal kampı havaya uçtu!", Color(1, 0.6, 0.2))
				_next_step()
		"talk":
			var id = s.get("npc_id", s.get("npc", {}).get("id", ""))
			var nn = npcs.get(id)
			# konuşulacak kişi kaybolduysa (yükleme, bina içine/zemin altına düşme, ölüm) yeniden yerine koy
			if nn != null and is_instance_valid(nn) and not nn.dead and not nn.has_meta("lair_in"):
				var gh = Game.ground_height(nn.global_position.x, nn.global_position.z)
				if nn.global_position.y < gh - 3.0 or open_ground(nn.global_position, 0.0).distance_to(nn.global_position) > 2.0 or (s.has("at") and Game.to_map(nn.global_position).distance_to(Vector2(s["at"][0], s["at"][1])) > 60.0):
					nn.queue_free()
					npcs.erase(id)
					nn = null
			if nn == null or not is_instance_valid(nn) or nn.dead:
				npcs.erase(id)
				nn = _ensure_npc(s)
				if nn:
					_work_npc(nn, s)
					if s.has("at"):
						# kişi açık zemine (sur dışına vb.) kaydıysa adımın yeri de orası: "uzaklaştı" sanılıp her kare yeniden doğmasın
						var nm = Game.to_map(nn.global_position)
						s["at"] = [nm.x, nm.y]
					if s.get("cart", false):
						MissionWork.I().cart_begin(nn)
			if nn:
				target_marker = nn.global_position
				target_name = nn.display
				if nn.has_meta("lair_in") and nn.has_meta("lair_out") and not (Interiors.inst and Interiors.inst.inside != ""):
					target_marker = nn.get_meta("lair_out")   # rehine inde: işaret mağara ağzını gösterir
		"collect":
			var best = 1e9
			for pk in step_nodes:
				if is_instance_valid(pk) and pk is Pickup:
					var d: float = pk.global_position.distance_to(pl.global_position)
					if d < 120.0 and not pk.has_meta("og"):
						# yakında binaların/ağaçların çarpışması yüklü: yerleşimi bir kez daha doğrula
						pk.set_meta("og", true)
						pk.global_position = open_ground(pk.global_position, 12.0)
						d = pk.global_position.distance_to(pl.global_position)
					if d < best:
						best = d; target_marker = pk.global_position
		"escort":
			_tick_escort(s)
		"tail":
			_tick_tail(dt, s)
		"stealth", "points":
			if st.has("guards"):
				_tick_stealth(dt, s)
			if st.get("vip") != null and is_instance_valid(st["vip"]) and not st["vip"].dead:
				target_marker = st["vip"].global_position
			if String(s.get("work", "")) == "hunt" and is_instance_valid(MissionWork.inst):
				target_marker = MissionWork.inst.hunt_marker(_w(s["at"]))
		"chase":
			_tick_chase(s)
		"defend":
			_tick_defend(dt, s)
		"track":
			_tick_track(s)
		"babysit":
			_tick_babysit(dt, s)
		"cat":
			if st.has("cat") and is_instance_valid(st["cat"]):
				target_marker = st["cat"].global_position
		"kill":
			_tick_flee()
			_tick_kill_guard(dt, s)


## Kamp düşmanları oyuncu gelmeden başka düşmanlarla (olay NPC'leri, hayvanlar) dövüşüp ölebiliyor ya da kamptan
## uzaklaşabiliyordu: bölge işaretli ama orada kimse yok. Oyuncu yaklaşınca eksik düşmanlar kampa yeniden konur,
## uzaklaşanlar geri çağrılır.
func _tick_kill_guard(dt: float, s: Dictionary) -> void:
	st["kg"] = float(st.get("kg", 0.0)) - dt
	if float(st["kg"]) > 0.0 or Game.player == null:
		return
	if String(st.get("lair", "")) in ["cave", "lab"]:
		return   # iç mekân inleri: düşman mağarada (Interiors.lair_room)
	st["kg"] = 1.5
	var c = _w(s["at"])
	var alive = []
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy and not e.dead and e.get_meta("q", "") == _key():
			alive.append(e)
	var need = int(s["n"]) - int(st.get("n", 0))
	var pp = Game.player.global_position
	var near = pp.distance_to(c) < 90.0
	var at_camp = pp.distance_to(c) < 30.0
	for e in alive:
		var far_camp = e.global_position.distance_to(c) > 120.0
		var far_pl = e.global_position.distance_to(pp) > 60.0
		# oyuncuyu kovalayıp yolda takılan / izini kaybeden düşman: oyuncu kampa dönünce (ya da kimseyle dövüşmüyorsa) kampa geri
		if (far_camp and e.target != Game.player) or (at_camp and far_pl and e.global_position.distance_to(c) > 40.0):
			e.global_position = open_ground(c + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)), 30.0)
			e.home = e.global_position
			e.wander_to = e.global_position
			e.target = null
	# işaretçi: kampta kimse yoksa en yakın canlı görev düşmanını göster (boş kampı gösterip duruyordu)
	# ok kampın ortasını değil sana en yakın canlı görev düşmanını gösterir (indeki düşman hariç: orada ok in ağzında kalır)
	var seen = alive.filter(func(e): return e.global_position.distance_to(c) < 300.0)
	if not seen.is_empty():
		var best = seen[0]
		for e in seen:
			if e.global_position.distance_to(pp) < best.global_position.distance_to(pp):
				best = e
		target_marker = best.global_position
	else:
		target_marker = c
	if near and alive.size() < need:
		var es = _spawn(s["enemy"], c, need - alive.size(), 14.0, s.get("ename", ""))
		if not es.is_empty():
			Hud.msg("Kamptan %d kişi daha çıktı!" % es.size(), Color(1, 0.6, 0.4))


func _tick_escort(s: Dictionary) -> void:
	var npc: QuestNPC = npcs.get(s["npc_id"])
	if npc == null or not is_instance_valid(npc):
		return
	target_marker = npc.global_position
	var n = npc.path.size()
	var frac = float(npc.path_i) / float(maxi(1, n))
	var amb: Array = s.get("ambush", [])
	var ai = int(st.get("amb", 0))
	if ai < amb.size() and frac >= float(amb[ai][0]):
		st["amb"] = ai + 1
		var ahead = npc.path[mini(npc.path_i + 2, n - 1)]
		_spawn(amb[ai][1], ahead, int(amb[ai][2]), 8.0, amb[ai][3] if amb[ai].size() > 3 else "")
		Hud.banner("PUSU!", "Eskortu koru!", Color(1, 0.4, 0.3))
	# düşman yakındayken tüccar siner
	# Uzun süredir sinmiş bekliyorsa (düşman yapının içinde / ulaşılamaz yerde kalmış, kimse dövüşmüyor) yalnız dibindeki
	# düşman durdurur: yoksa eskort sonsuza dek yerinde kalıyordu.
	var now = Time.get_ticks_msec() / 1000.0
	var long_wait = now - float(st.get("dng_t0", now)) > 12.0
	var danger = false
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy and not e.dead and e.global_position.distance_to(npc.global_position) < (7.0 if long_wait else 22.0):
			danger = true
	if danger:
		npc.wait = 0.4
		if not st.has("dng_t0"):
			st["dng_t0"] = now
	elif not long_wait or now - float(st.get("dng_t0", now)) > 40.0:
		st.erase("dng_t0")
	if is_instance_valid(MissionWork.inst):
		MissionWork.inst.cower(npc, danger)
	Hud.objective_progress("%s — yol %%%d, can %d" % [npc.display, int(frac * 100), int(npc.hp)])
	if npc.path_i >= n:
		npc.mode = "idle"
		_next_step()


func _tick_stealth(dt: float, s: Dictionary) -> void:
	var pl = Game.player
	var gs: Array = st["guards"]
	var cones: Array = st["cones"]
	var night = Game.world and (Game.world.env.time_of_day < 0.24 or Game.world.env.time_of_day > 0.78)
	var rng = (11.0 if night else 15.0) * maxf(0.4, 1.0 - LazyFx.g("Stats").skill(Game.profile, "stealth"))
	var seen = 0.0
	for i in gs.size():
		var e = gs[i]
		var cone: MeshInstance3D = cones[i] if i < cones.size() else null
		if not is_instance_valid(e) or e.dead:
			if cone and is_instance_valid(cone):
				cone.visible = false
			continue
		if cone and is_instance_valid(cone):
			cone.visible = not st["alarm"]
			cone.global_transform = Transform3D(Basis(Vector3.UP, e.facing).scaled(Vector3(rng, 1, rng)), e.global_position + Vector3(0, 0.15, 0))
		if st["alarm"]:
			continue
		var to = pl.global_position - e.global_position
		var d = to.length()
		# 2026-12-10: ortak kademeli algı (Awareness): görüş açısı + duvar ardı, ses, gece, Lay Low, kıyafet, chakra izi, gizlilik ustalığı.
		# Vurulan / sessiz suikastten sağ çıkan nöbetçi alarm verir.
		if not e.hit_times.is_empty() or float(e.get_meta("aw", 0.0)) >= 1.0:
			seen = 10.0
		elif absf(to.y) < 6.0:
			seen = maxf(seen, LazyFx.g("Awareness").rate(e, pl, d, rng * 1.6) * 1.2)
	if st["alarm"]:
		return
	if seen > 0.0:
		st["detect"] = float(st["detect"]) + dt * seen
	else:
		st["detect"] = maxf(0.0, float(st["detect"]) - dt * 0.4)
	var bars = int(clampf(st["detect"], 0.0, 1.0) * 10)
	Hud.objective_progress("Fark edilme: [%s%s]" % ["█".repeat(bars), "·".repeat(10 - bars)] if st["detect"] > 0.01 else "Gizlisin.")
	if float(st["detect"]) >= 1.0:
		st["alarm"] = true
		active()["flags"]["detected"] = true
		Hud.banner("ALARM!", "Fark edildin — savaş ya da kaç!", Color(1, 0.3, 0.25))
		Sfx.play("roar", pl.global_position, 1.5, 0.5)
		for e in gs:
			if is_instance_valid(e) and not e.dead:
				e.blind_t = 0.0
				e.target = pl
				e.state = "chase"
				e.home = pl.global_position


## GÖLGE TAKİBİ (ANBU, 2026-12-10): şüpheli buluşma yerine yürür, ara ara durup arkasına bakar. 70 m'den uzak kalırsan izini
## kaybedersin, fark edilirsen (kademeli algı, Awareness) kaçar ve kovalamaca olur. Varınca bağlantısını görürsün: sonraki adım.
func _setup_tail(s: Dictionary) -> void:
	var a: Vector3 = _w(s["at"])
	var b: Vector3 = _w(s["to"])
	var e: Enemy = _spawn_boss(s["suspect"], String(s.get("enemy", "rogue")), open_ground(a, 10.0))
	e.blind_t = 1e9
	e.state = "tail"   # kendi durum makinesi yok: bu adım yürütür
	e.set_meta("q", _key())
	e.set_meta("no_stealth", true)
	step_nodes.append(e)
	st["suspect"] = e
	st["dest"] = open_ground(b, 12.0)
	st["look_t"] = randf_range(9.0, 14.0)
	st["looking"] = 0.0
	st["far_t"] = 0.0
	st["seen"] = false
	e.set_meta("aw", 0.0)
	target_marker = e.global_position


func _tick_tail(dt: float, s: Dictionary) -> void:
	var e = st.get("suspect")
	var pl = Game.player
	if e == null or not is_instance_valid(e) or e.dead or pl == null:
		return
	target_marker = e.global_position
	target_name = e.display_name
	if bool(st["seen"]):
		return   # fark etti: kaçıyor / dövüşüyor (kill sayacı adımı bitirir)
	var dest: Vector3 = st["dest"]
	var to_d: Vector3 = dest - e.global_position
	to_d.y = 0.0
	var d: float = e.global_position.distance_to(pl.global_position)
	# arkasına bakma: durur, döner, 2 sn bakar (anime: takip edilen sezip arkasını kollar)
	st["look_t"] = float(st["look_t"]) - dt
	if float(st["looking"]) > 0.0:
		st["looking"] = float(st["looking"]) - dt
		var bk: Vector3 = pl.global_position - e.global_position
		e.facing = lerp_angle(e.facing, atan2(-bk.x, -bk.z) if float(st["looking"]) > 0.4 else atan2(-to_d.x, -to_d.z), minf(1.0, dt * 4.0))
		e.model.rotation.y = e.facing
		e.step_move(Vector3.ZERO, dt)
		e.model.play("idle", 0.25)
	elif to_d.length() > 3.0:
		e.facing = lerp_angle(e.facing, atan2(-to_d.x, -to_d.z), minf(1.0, dt * 6.0))
		e.model.rotation.y = e.facing
		e.step_move(to_d.normalized() * 2.7, dt)
		e.model.play("walk", 0.2)
		if float(st["look_t"]) <= 0.0:
			st["look_t"] = randf_range(9.0, 15.0)
			st["looking"] = 2.4
			Combat.popup_text(e.global_position + Vector3.UP * 2.4, "...", Color(0.85, 0.85, 0.75))
	else:
		Hud.msg("Şüpheli buluşma yerine vardı. Bağlantısını gördün.", Color(0.7, 1, 0.7))
		LazyFx.g("Mastery").gain(Game.profile, "gizlilik", 2.5)
		e.state = "idle"
		e.blind_t = 0.0
		_next_step()
		return
	var aw: float = float(e.get_meta("aw", 0.0)) + LazyFx.g("Awareness").rate(e, pl, d, 45.0) * dt
	aw = maxf(0.0, aw - (0.0 if LazyFx.g("Awareness").rate(e, pl, d, 45.0) > 0.0 else dt * 0.1))
	e.set_meta("aw", aw)
	if d > 70.0:
		st["far_t"] = float(st["far_t"]) + dt
	else:
		st["far_t"] = 0.0
	var bars = int(clampf(aw, 0.0, 1.0) * 10)
	Hud.objective_progress(("Fark edilme: [%s%s]  •  " % ["█".repeat(bars), "·".repeat(10 - bars)]) + ("Mesafe %d m" % int(d)) + ("  (izini kaybediyorsun!)" if float(st["far_t"]) > 0.0 else ""))
	if aw >= 1.0 or not e.hit_times.is_empty():
		st["seen"] = true
		active()["flags"]["detected"] = true
		Combat.popup_text(e.global_position + Vector3.UP * 2.4, "!", Color(1, 0.3, 0.2))
		Hud.banner("FARK ETTİ!", "Şüpheli takip edildiğini anladı ve kaçıyor. Yakala!", Color(1, 0.4, 0.3))
		e.blind_t = 0.0
		e.target = pl
		e.state = "flee"
		e.state_t = 0.0
		e.set_meta("flee", true)
	elif float(st["far_t"]) > 12.0:
		fail("Şüpheliyi gözden kaybettin.")


func _tick_chase(s: Dictionary) -> void:
	var e = st.get("thief")
	if e == null or not is_instance_valid(e) or e.dead:
		return
	var pl = Game.player
	target_marker = e.global_position
	target_name = e.display_name
	var d = e.global_position.distance_to(pl.global_position)
	var left = float(s["time"]) - float(st["t"])
	if not st["caught"]:
		e.target = pl
		e.blind_t = 0.0
		e.state = "flee"
		e.state_t = 0.0
		Hud.objective_progress("Hırsız %d m ileride — %d sn" % [int(d), int(left)])
		if d < 2.6 or e.hp < e.max_hp * 0.85:
			st["caught"] = true
			e.home = e.global_position
			e.state = "chase"
			Hud.msg("Kıstırdın! Hırsız savaşıyor!", Color(1, 0.8, 0.4))
		elif left <= 0.0 or d > 140.0:
			fail("Hırsız kaçtı.")


func _tick_defend(dt: float, s: Dictionary) -> void:
	var c = _w(s["at"])
	var waves: Array = s["waves"]
	var alive = (st["alive"] as Array).filter(func(e): return is_instance_valid(e) and not e.dead)
	st["alive"] = alive
	if alive.is_empty():
		st["next_t"] = float(st["next_t"]) - dt
		if int(st["wave"]) + 1 >= waves.size():
			if int(st["wave"]) >= 0:
				MissionWork.I().cheer(st.get("hid", []))
				_next_step()
			return
		if float(st["next_t"]) <= 0.0:
			st["wave"] = int(st["wave"]) + 1
			var w = int(st["wave"])
			var a = randf() * TAU
			var from = c + Vector3(cos(a), 0, sin(a)) * 45.0
			var es = []
			# eski hali (kullanıcı isteği): her dalga dalga sayısı kadar düşman grubu; son dalgada (B+) grubun başında komutan
			es = _spawn(s["enemy"], from, int(waves[w]), 8.0, s.get("ename", ""), false)
			if w == waves.size() - 1 and RANK_IDX.get(active()["rank"], 0) >= 3:
				es.append(_spawn_boss({"name": "Öncü Komutan", "hp": 700.0, "level": 26, "power": 2.4}, s["enemy"], from))
			for e in es:
				e.home = c
				e.wander_to = c
			st["alive"] = es
			st["next_t"] = 3.0
			Hud.banner("DALGA %d/%d" % [w + 1, waves.size()], "Düşmanlar geliyor!", Color(1, 0.5, 0.3))
			target_marker = from
	else:
		target_marker = alive[0].global_position
		# takılan düşman (kaya/duvar içinde kıpırdayamıyor): 12 sn yerinden oynamazsa açık zemine ışınlanır
		for e in alive:
			var lp: Vector3 = e.get_meta("stk_p", e.global_position)
			if e.global_position.distance_to(lp) < 0.5 and e.hp >= e.max_hp * 0.999:
				e.set_meta("stk_t", float(e.get_meta("stk_t", 0.0)) + dt)
				if float(e.get_meta("stk_t")) > 12.0:
					e.set_meta("stk_t", 0.0)
					e.global_position = open_ground(c + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)), 30.0)
					e.velocity = Vector3.ZERO
			else:
				e.set_meta("stk_t", 0.0)
			e.set_meta("stk_p", e.global_position)
		Hud.objective_progress("Dalga %d/%d — kalan düşman: %d" % [int(st["wave"]) + 1, waves.size(), alive.size()])


func _tick_track(s: Dictionary) -> void:
	var prints: Array = st["prints"]
	var idx = int(st["idx"])
	var pl = Game.player
	# sıradaki birkaç izi göster
	while int(st["shown"]) < mini(idx + 10, prints.size()):
		var i = int(st["shown"])
		var fp = MeshInstance3D.new()
		var b = MB.new()
		var off = 0.18 if i % 2 == 0 else -0.18
		# kaçanların çamurlu sandal izi (parlak işaret değil: yolu köpek gösterir)
		b.add("sphere", Vector3(off, 0.012, 0), Vector3(0.15, 0.02, 0.3), Color(0.2, 0.14, 0.09))
		b.add("sphere", Vector3(off, 0.014, -0.12), Vector3(0.1, 0.02, 0.1), Color(0.14, 0.1, 0.07))
		b.add("sphere", Vector3(-off, 0.012, 0.5), Vector3(0.15, 0.02, 0.3), Color(0.2, 0.14, 0.09))
		fp.mesh = b.build(LazyFx.g("Props").toon())
		get_tree().current_scene.add_child(fp)
		var p: Vector3 = prints[i]
		var nxt: Vector3 = prints[mini(i + 1, prints.size() - 1)]
		fp.global_position = p + Vector3(0, 0.02, 0)
		if nxt.distance_to(p) > 0.1:
			fp.look_at(Vector3(nxt.x, p.y + 0.02, nxt.z), Vector3.UP)
		step_nodes.append(fp)
		st["shown"] = i + 1
	if idx < prints.size():
		target_marker = prints[idx]
		# yatay mesafe, birkaç iz ilerisine atlayabilir (kaya/duvar yüzünden tam üstünden geçilemeyen iz takılmasın);
		# izin sonuna yaklaşan oyuncu doğrudan tamamlar
		var pp = Vector2(pl.global_position.x, pl.global_position.z)
		for k in range(mini(idx + 10, prints.size()) - 1, idx - 1, -1):
			var q: Vector3 = prints[k]
			if pp.distance_to(Vector2(q.x, q.z)) < 12.0:
				st["idx"] = k + 1
				break
		var last: Vector3 = prints[prints.size() - 1]
		if pp.distance_to(Vector2(last.x, last.z)) < 25.0:
			st["idx"] = prints.size()
		Hud.objective_progress("İz: %d/%d" % [int(st["idx"]), prints.size()])
	else:
		_next_step()


func _tick_babysit(dt: float, s: Dictionary) -> void:
	var kid: QuestNPC = npcs.get(s["npc"]["id"])
	if kid == null or not is_instance_valid(kid):
		return
	target_marker = kid.global_position
	var d = kid.global_position.distance_to(Game.player.global_position)
	if d < 14.0:
		st["t"] = float(st["t"])
		st["lost"] = 0.0
	else:
		st["t"] = float(st["t"]) - dt  # yakında değilsen süre ilerlemez
		st["lost"] = float(st["lost"]) + dt
		if float(st["lost"]) > 8.0:
			st["t"] = maxf(0.0, float(st["t"]) - 10.0)
			st["lost"] = 0.0
			Hud.msg("Tetsu'yu gözden kaçırdın! (-10 sn)", Color(1, 0.6, 0.4))
	var left = float(s["time"]) - float(st["t"])
	Hud.objective_progress("Bakıcılık: %d sn kaldı%s" % [int(maxf(0, left)), "  — YAKININDA KAL!" if d >= 14.0 else ""])
	if left <= 0.0:
		kid.mode = "idle"
		_next_step()


## Kaçabilen boss: canı %30'un altına inince bir kez duman bombasıyla uzaklaşır
func _tick_flee() -> void:
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy and not e.dead and e.get_meta("flee", false) and not e.get_meta("fled", false) and e.hp < e.max_hp * 0.3:
			_flee(e)


func _flee(e: Enemy) -> void:
	e.set_meta("fled", true)
	FX.smoke_puff(e.global_position + Vector3.UP, 1.4, 20)
	Sfx.play("poof", e.global_position)
	var a = randf() * TAU
	var p = e.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(35, 50)
	p.y = Game.ground_height(p.x, p.z)
	e.global_position = p
	e.home = p
	e.hp = minf(e.max_hp, e.hp + e.max_hp * 0.1)
	Hud.banner("KAÇIYOR!", "%s duman bombasıyla kaçtı — peşine düş!" % e.display_name, Color(1, 0.6, 0.3))
	target_marker = p


# ------------------------------------------------------------------ eski tip görevler (kayıt uyumu)
func _setup_legacy(m: Dictionary) -> void:
	var root = get_tree().current_scene
	has_marker = true
	match m.get("type", ""):
		"cat":
			var c = LazyFx.g("CatNPC").new()
			root.add_child(c)
			c.global_position = _vpos(Progress.home(), randf_range(-150, 150), randf_range(-150, 150))
			pickups.append(c)
			target_marker = c.global_position
		"boss":
			if not m.has("at"):
				m["at"] = _spot(m["near"], 250, 600)
			var c = open_ground(_w(m["at"]), 40.0)
			var b = Boss.new()
			b.setup(Boss.make(m["boss"]))
			root.add_child(b)
			b.global_position = c
			b.home = c
			pickups.append(b)
			target_marker = c
		_:
			# eski görev türü artık yok: görevi temizle
			if m.get("type", "") != "story":
				Game.profile["active_mission"] = {}
				has_marker = false


func _legacy_advance(n := 1) -> void:
	var m = active()
	m["progress"] = int(m.get("progress", 0)) + n
	if int(m["progress"]) >= int(m.get("count", 1)):
		# normal tamamlama: rütbe sayacı (Chūnin/Jōnin şartları), takım/dost, itibar, ödül — eskiden yalnız para veriliyordu, görev sayılmıyordu
		complete()


func _process_legacy(m: Dictionary) -> void:
	has_marker = true
	target_name = m.get("title", "Görev Hedefi")
	if m.get("type", "") == "story" and target_marker == Vector3.ZERO:
		var vid = "forest_death" if String(m.get("title", "")).contains("Orman") else "bandit_camp"
		if not Game.village(vid).is_empty():
			target_marker = _vpos(vid)
	if m.get("type", "") == "cat" and not pickups.is_empty() and is_instance_valid(pickups[0]):
		target_marker = pickups[0].global_position


# ------------------------------------------------------------------ hikâye
## Hikâye adımının dünyadaki hedefi: {pos, name} (yoksa boş). Oyuncunun köyündeki noktalar tercih edilir.
func story_target_for(s: int) -> Dictionary:
	if Game.profile.get("orphan_start", false) and LazyFx.g("OrphanPath").active():
		return LazyFx.g("OrphanPath").target()   # Ame yetimi: akademi yerine yetim yolunun o anki nesnesi
	# serbest oyun: sabit hikâye yok; ok oyuncunun seçtiği ilk hedefi gösterir (seçmediyse hiçbir şeyi)
	if s >= LazyFx.g("Journal").FREE:
		return LazyFx.g("Journal").primary_target() if Game.player else {}
	var home = Progress.home()
	# Akademi geçildiyse adım 3'ün hedefi antrenman alanı (Zil Testi)
	if s == 3 and Game.profile.get("flags", {}).get("academy_passed", false):
		var tp = Exams.find_point(["training"])
		return {"pos": tp, "name": "Antrenman Alanı — Takım Sınavı"}
	var ck = "%s|%d" % [home, s]
	if _story_cache.has(ck):
		return _story_cache[ck]
	var spec = STORY_TARGETS.get(s)
	var res = {}
	if spec != null:
		var hv = Game.village(home)
		var hc = Vector2(float(hv.get("x", 0)), float(hv.get("y", 0)))
		if spec[0] == "village":
			if not Game.village(spec[1]).is_empty():
				res = {"pos": _vpos(spec[1]), "name": spec[2]}
		elif spec[0] == "story_camp":
			res = {"pos": story_camp_pos(), "name": spec[2]}
		else:
			# önce oyuncunun köyündeki nokta; köy-dışı tekil yerler (stadyum, şelale) için en yakını
			var limit = float(hv.get("r", 300)) * 1.6 if spec[0] in ["academy", "training", "lookout", "mission_board", "anbu"] else 1e12
			var best = limit
			for it in Interact.items:
				if it.get("interior", false) or (it["kind"] != spec[0] and it.get("alias", "") != spec[0]):
					continue
				var d = Game.to_map(it["pos"]).distance_to(hc)
				if d < best:
					best = d
					res = {"pos": it["pos"], "name": spec[2]}
			if s in [6, 7, 12] and not res.is_empty():
				res["name"] = "%s Kulesi" % Progress.kage_title(home) if s == 7 else spec[2]
			if res.is_empty() and limit < 1e11:
				# köy henüz akışla yüklenmedi: köy merkezine yönlendir (önbelleğe alma)
				return {"pos": Game.from_map(hc), "name": "%s — %s" % [hv.get("name", home), spec[2]]}
	if not res.is_empty():
		_story_cache[ck] = res
	return res


## Yasak Parşömen hikâyesinin haydut kampı: Konoha'da eski kamp, diğer köylerde köyün dışında sabit bir nokta
func story_camp_pos() -> Vector3:
	var home = Progress.home()
	if home == "konoha" and not Game.village("bandit_camp").is_empty():
		return _vpos("bandit_camp")
	var v = Game.village(home)
	var a = float(hash(home) % 360) * PI / 180.0
	var r = float(v.get("r", 250)) + 260.0
	for i in 12:
		var q = Vector2(float(v["x"]) + cos(a) * r, float(v["y"]) + sin(a) * r)
		if Game.terrain_height(q.x, -q.y) > 0.8:
			return Game.from_map(q)
		a += 0.5
	return _vpos(home, r, 0)


# ------------------------------------------------------------------ BINGO KİTABI (Aranıyor listesi)
const BB_GIVEN := ["Raizen", "Kurogiri", "Tsubame", "Gendo", "Hisame", "Akagane", "Somaru", "Kagenari", "Yatsume", "Onibi", "Garyu",
	"Fuyuki", "Benizuru", "Takuro", "Nokaze", "Hagane", "Isaburo", "Kurotetsu", "Shimon", "Ugetsu", "Zanpa", "Rokuro", "Sazame", "Tobimaru"]
const BB_FAMILY := ["Mizoguchi", "Kaneda", "Arashiyama", "Kurobane", "Hoshigane", "Kirisame", "Shirakawa", "Tsukiyama", "Iwakura", "Raimon", "Sunagawa",
	"Kagemura", "Onizuka", "Yamikawa", "Fujimaki", "Kurokage", "Aikawa", "Akashi", "Akiyama", "Amano", "Aoki", "Arai", "Asakura", "Ayase",
	"Chiba", "Daimon", "Ebina", "Endō", "Fujikawa", "Fujimura", "Fujita", "Fukuda", "Furukawa", "Goda", "Hamada", "Hanazawa", "Harada",
	"Hasegawa", "Hattori", "Hayakawa", "Hirano", "Hiraoka", "Honda", "Hori", "Ichikawa", "Ide", "Iida", "Ikeda", "Imai", "Inoue", "Ishida",
	"Iwasaki", "Kagawa", "Kamiya", "Kanzaki", "Katagiri", "Kawakami", "Kawamura", "Kikuchi", "Kimura", "Kinoshita", "Kitagawa", "Kobayashi",
	"Kodama", "Komatsu", "Kondō", "Kubo", "Kudō", "Kuroda", "Kuwabara", "Maeda", "Makino", "Maruyama", "Masuda", "Matsuda", "Matsumura",
	"Minami", "Miura", "Miyazaki", "Mochizuki", "Morikawa", "Morita", "Murakami", "Nagai", "Nakagawa", "Nakamura", "Nakano", "Narita",
	"Nishida", "Nishimura", "Noguchi", "Nomura", "Ogawa", "Okada", "Okamoto", "Ōno", "Ōta", "Saeki", "Saitō", "Sakai", "Sakamoto", "Sano",
	"Sasaki", "Satō", "Segawa", "Shibata", "Shimizu", "Shinohara", "Sugawara", "Sugimoto", "Suzuki", "Tachikawa", "Takagi", "Takahashi",
	"Takeda", "Tamura", "Tanabe", "Tani", "Terada", "Tokunaga", "Toyama", "Tsuchiya", "Uchida", "Ueda", "Umeda", "Wada", "Watanabe", "Yagi",
	"Yamada", "Yamaguchi", "Yamamoto", "Yamashita", "Yasuda", "Yokoyama", "Yoshida", "Abe", "Adachi", "Agawa", "Aihara", "Aizawa", "Akagi",
	"Akamatsu", "Akasaka", "Akita", "Amada", "Amemiya", "Anzai", "Aoyama", "Arakawa", "Araki", "Arima", "Asada", "Asai", "Asano", "Ashida",
	"Awaji", "Baba", "Bandō", "Chikamatsu", "Chō", "Daidōji", "Daigo", "Doi", "Ebara", "Egawa", "Eguchi", "Enomoto", "Fujii", "Fujimoto",
	"Fujinami", "Fujioka", "Fujisawa", "Fujishima", "Fujiwara", "Fukazawa", "Fukui", "Fukumoto", "Fukunaga", "Fukushima", "Funabashi",
	"Furuta", "Futaba", "Gotō", "Hagiwara", "Hamaguchi", "Hamano", "Hanada", "Hara", "Haruta", "Hashimoto", "Hata", "Hatano", "Hayama",
	"Hayashi", "Higa", "Higuchi", "Hino", "Hirai", "Hirata", "Hirose", "Hōjō", "Hongō", "Horie", "Horikawa", "Horiuchi", "Hosokawa", "Hosoya",
	"Ichihara", "Ichinose", "Iguchi", "Ihara", "Ikegami", "Ikeuchi", "Imamura", "Inaba", "Inagaki", "Ino", "Inoguchi", "Irie", "Isayama",
	"Ishibashi", "Ishiguro", "Ishii", "Ishimaru", "Ishiwata", "Isobe", "Itō", "Iwai", "Iwamoto", "Iwata", "Izumi", "Izumida", "Jinbo", "Jōno",
	"Kaga", "Kajiwara", "Kakimoto", "Kamata", "Kameda", "Kamei", "Kamio", "Kanai", "Kanazawa", "Kaneko", "Kanemoto", "Kano", "Karasawa",
	"Kasai", "Kashiwagi", "Katayama", "Katō", "Kawabata", "Kawada", "Kawaguchi", "Kawahara", "Kawai", "Kawano", "Kawashima", "Kayama",
	"Kazama", "Kido", "Kijima", "Kinugasa", "Kirishima", "Kishi", "Kishimoto", "Kita", "Kitamura", "Kitano", "Kiyohara", "Kobori", "Koga",
	"Koike", "Koizumi", "Kojima", "Komori", "Kōno", "Kosaka", "Koyama", "Kubota", "Kumagai", "Kurata", "Kurihara", "Kurokawa", "Kusakabe",
	"Kusano", "Machida", "Maki", "Mamiya", "Marui", "Masaki", "Mashiba", "Matsubara", "Matsui", "Matsukawa", "Matsunaga", "Matsuoka",
	"Matsushita", "Mikami", "Mimura", "Minamoto", "Mishima", "Mitsui", "Miwa", "Miyagi", "Miyahara", "Miyake", "Miyamoto", "Miyata", "Miyoshi",
	"Mizuno", "Mori", "Morimoto", "Morioka", "Morishita", "Motoyama", "Mukai", "Murai", "Murata", "Muto", "Nagano", "Nagase", "Nagata",
	"Naitō", "Nakai", "Nakajima", "Nakama", "Nakanishi", "Nakata", "Nakazawa", "Namba", "Narumi", "Natsume", "Negishi", "Niimi", "Ninomiya",
	"Nishikawa", "Nishino", "Nishiyama", "Niwa", "Noda", "Nogami", "Nonaka", "Nozaki", "Obara", "Ochiai", "Oda", "Ōhashi", "Ōishi", "Ōkawa",
	"Okazaki", "Ōki", "Okubo", "Ōmori", "Ōnishi", "Onodera", "Ōsawa", "Ōshima", "Ōtani", "Ōtsuka", "Ozaki", "Ozawa", "Sakaguchi", "Sakata",
	"Sakuma", "Sakurai", "Sanada", "Sawada", "Sawamura", "Seki", "Sekiguchi", "Sena", "Serizawa", "Shibuya", "Shiga", "Shimada", "Shimamura",
	"Shimazu", "Shinoda", "Shiota", "Shiraishi", "Sōma", "Sonoda", "Sudō", "Sugano", "Sugiura", "Sugiyama", "Sumida", "Suwa", "Tachibana",
	"Tada", "Tagawa", "Taguchi", "Takada", "Takai", "Takamura", "Takano", "Takasaki", "Takayama", "Takei", "Takemura", "Takeuchi", "Taki",
	"Tamaki", "Tanaka", "Taniguchi", "Tashiro", "Tateishi", "Terashima", "Tōdō", "Togashi", "Tokita", "Tominaga", "Tomita", "Toyoda", "Tsuda",
	"Tsujimura", "Tsukamoto", "Tsutsumi", "Uchiyama", "Uehara", "Ueno", "Umemura", "Uno", "Urakawa", "Usui", "Wakabayashi", "Washio", "Yabuki",
	"Yagami", "Yamagishi", "Yamaji", "Yamane", "Yamanouchi", "Yamazaki", "Yanagi", "Yasui", "Yokota", "Yonezawa", "Yoshii", "Yoshinaga",
	"Yuasa", "Akatani", "Aokawa", "Asagiri", "Fujinomiya", "Fuyutsuki", "Hanamura", "Haruyama", "Hayasaka", "Hikawa", "Ichijō", "Ishizuka",
	"Kamishiro", "Kasumigaoka", "Kazamatsuri", "Kirigaya", "Kitazawa", "Kotobuki", "Kuramochi", "Kusanagi", "Kuze", "Matsukaze", "Mikazuki",
	"Minazuki", "Mizusawa", "Momose", "Morisaki", "Murasame", "Nanase", "Narukami", "Nijō", "Oboro", "Ōkami", "Otonashi", "Rikudō", "Saotome",
	"Sasamori", "Shiina", "Shinonome", "Shiraki", "Sōda", "Suzumiya", "Takatsuki", "Tōjō", "Tsukishima", "Tsukumo", "Ukita", "Yagyū",
	"Yashiro", "Yukimura", "Yumemi", "Akechi", "Asahina", "Furuya", "Hanabusa", "Hisakawa", "Jūmonji", "Mogami", "Murakumo"]
const BB_ALIAS := ["Kızıl Tilki", "Sessiz Çekiç", "Sis Hayaleti", "Kemik Kıran", "Gece Kargası", "Kum Akrebi", "Fırtına Dişi", "Zehirli Gül",
	"Kara Kanca", "Yanık Yüz", "Demir Örümcek", "Kör Kurt", "Çift Bıçak", "Kül Şeytanı", "Gülümseyen Cellat", "Sessiz Yılan", "Kan Yağmuru", "Taş Yürek"]
const BB_CRIMES := ["Köy hazinesini soydu", "Daimyo kervanına pusu kurdu", "Yasak bir parşömen çaldı", "Sınır karakolunu yaktı",
	"Üç Chunin'i öldürdü", "Köyünden kaçıp gizli teknikleri sattı", "Kaçakçılık çetesi yönetiyor", "Tüccarları fidye için kaçırıyor",
	"Kuyu sularını zehirledi", "Bir tapınağı yağmaladı", "Bir Kage muhafızını yaraladı", "Sahte görev ilanlarıyla genin'leri tuzağa düşürüyor"]
const BB_RANKS := {"C": [500, 900, 35, 60, 2, "bandit"], "B": [1500, 2800, 70, 110, 3, "rogue"], "A": [4000, 7000, 120, 160, 3, "rogue"], "S": [12000, 20000, 180, 220, 4, "rogue"]}   # 2026-12-03 Discord: oyun sonunda para çok kolaydı (S av = görevin 10-15 katı) -> görevin 2-3 katı   # 2026-11-08 kullanıcı: "Bingo ezik" — S = Kage seviyesi, A/B/C buna göre   # dünya ölçeği: Güç 60 oyunun başı-ortası   # güç üst sınırı yok: S-rank'ın bir kısmı efsanevi (_bb_new)
const BB_VILLAGES := ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki", "oto"]
var _bb_spawned := {}   # id -> [boss, escorts..., camp]
var _bb_t := 0.0


func _bingo() -> Dictionary:
	var pr = Game.profile
	if not pr.has("bingo") or not pr["bingo"] is Dictionary:
		pr["bingo"] = {"list": [], "next": 1, "refresh": 900.0}
	return pr["bingo"]


func _bb_ranks() -> Array:
	return ["C", "C", "C", "C", "C", "C", "C", "B", "B", "B", "B", "B", "B", "A", "A", "A", "A", "S", "S", "S"]   # dünyanın dağılımı (oyuncu rütbesinden bağımsız)


func _bb_new(force_rank := "") -> Dictionary:
	var bb = _bingo()
	var rank: String = _bb_ranks().pick_random() if force_rank == "" else force_rank
	var rd: Array = BB_RANKS[rank]
	var vid: String = BB_VILLAGES.filter(func(x): return not Game.village(x).is_empty()).pick_random()
	var near: String = Game.world_info["villages"].pick_random()["id"]
	var hide = _spot(near, 250, 1100)
	var area = [hide[0] + randf_range(-300, 300), hide[1] + randf_range(-300, 300)]
	var crimes = BB_CRIMES.duplicate()
	crimes.shuffle()
	var lv = randi_range(int(rd[2]), int(rd[3]))
	if rank == "S" and randf() < 0.15:
		lv = randi_range(200, 350)   # efsanevi kaçak: oyuncu gücünden bağımsız, çok güçlü
	var e = {
		"id": int(bb["next"]), "name": "%s %s" % [BB_FAMILY.pick_random(), BB_GIVEN.pick_random()], "alias": BB_ALIAS.pick_random(),
		"village": vid, "rank": rank, "bounty": int(randi_range(int(rd[0]), int(rd[1])) / 50) * 50, "crimes": crimes.slice(0, 2 if rank in ["C", "B"] else 3),
		"element": ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random(), "hide": hide, "area": area, "known": 450.0, "status": "alive", "tracked": false,   # element: 5 doğa eşit
		"level": lv, "hp": 260.0 + lv * 24.0, "power": LazyFx.g("Stats").npc_power(lv), "escorts": int(rd[4]), "escort_kind": rd[5],
		"look": {"gender": ["m", "m", "f"].pick_random(), "hair_style": ["uzun", "dağınık", "diken", "kısa", "atkuyruğu"].pick_random(),
			"hair": _hex([Color(0.08, 0.08, 0.1), Color(0.6, 0.6, 0.62), Color(0.55, 0.15, 0.12), Color(0.2, 0.25, 0.4)].pick_random()),
			"top": _hex([Color(0.2, 0.2, 0.24), Color(0.35, 0.15, 0.15), Color(0.25, 0.3, 0.25), Color(0.4, 0.35, 0.3)].pick_random()),
			"top2": _hex(Color(0.12, 0.12, 0.14)), "pants": _hex(Color(0.18, 0.18, 0.2)), "top_style": ["yakali", "uzun", "ceket"].pick_random(),
			"village": vid, "band": _hex(Color(0.2, 0.2, 0.25)), "band_style": "slashed", "mask": ["cloth", null, null].pick_random(),
			"face_mark": ["burun yarası", "yanak çizgisi", "yok"].pick_random(), "age": "adult"},
	}
	# kaçak ninja kıyafet seti: yırtık pelerin, eski yelek, çizik bant, yıpranmışlık
	e["look"].merge(LazyFx.g("Outfits").roll_hex("rogue", vid), true)
	e["look"]["band_style"] = "slashed"
	# S-rank: bazen içinde kuyruklu canavar taşıyan kaçak jinchūriki (canavarın kendi teknikleriyle savaşır)
	# (dinamik jinchūriki: canavar gerçekten o kişide — köyünden kaçan taşıyıcı; yenilince canavar serbest kalır)
	if rank == "S" and force_rank == "" and randf() < 0.35:
		var rh = TailedBeasts.take_rogue_host()
		if not rh.is_empty():
			_bb_host(e, String(rh["id"]), rh["host"])
	ClanWorld.decorate_bingo(e)   # bazen bir klanın kaçağı (gözleri alınabilir)
	if rank == "S" and not e.has("clan") and not e.has("beast") and randf() < 0.3:
		ClanWorld.legend_pack(e)   # nadir: efsanevi imza teknikleri (Rinnegan, Jinton, Kuroi Kaminari...)
	_bb_dress(e)
	bb["next"] = int(bb["next"]) + 1
	return e


## Kalıp kaçak da karakterine uyan gerçek bir set giyer (klan / doğa / köy); dünyadan gelen kişilerinki WorldPeople.rogue_dress
func _bb_dress(e: Dictionary) -> void:
	if e.has("set") or e.has("person_id") or e.has("legend") or e.has("beast") or e.has("self"):
		return
	var sid = LazyFx.g("Outfits").rogue_set(String(e.get("clan", "")), String(e["village"]), [String(e.get("element", ""))], e.get("nat", []), String(e["look"].get("gender", "m")) == "f", String(e["name"]))
	e["set"] = sid
	if sid == "":
		return
	var lk = _bb_look(e)
	lk.erase("keep_hair")
	var nl = ClanWorld._hexlook(LazyFx.g("Outfits").wear_set(lk, sid))
	nl["band_style"] = "slashed"
	e["look"] = nl


func _bb_host(e: Dictionary, id: String, h: Dictionary) -> void:
	e["beast"] = id
	e["name"] = String(h["name"])
	e["village"] = String(h["village"])
	e["level"] = maxi(maxi(int(e["level"]), int(h.get("level", 100))), 100)   # kaçak jinchūriki de en az Güç 100
	e["hp"] = 260.0 + int(e["level"]) * 24.0
	e["power"] = LazyFx.g("Stats").npc_power(int(e["level"]))
	e["look"]["gender"] = String(h.get("gender", "m"))
	e["look"]["village"] = e["village"]
	e["crimes"].append("İçinde bir Kuyruklu Canavar taşıyor (%s)" % String(LazyFx.g("BeastModels").INFO[id]["name"]).split(" — ")[0])
	e["crimes"].append("%s köyünden kaçtı" % Game.village(e["village"]).get("name", e["village"]))


## Dünya olayı: köy taşıyıcısı kaçtı → S-rank Bingo girdisi
func add_rogue_jinchuriki(id: String, h: Dictionary) -> void:
	h["rogue"] = true
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("beast", "")) == id:
			return
	var e = _bb_new("S")
	e.erase("clan")
	_bb_host(e, id, h)
	_bingo()["list"].append(e)


func remove_rogue_jinchuriki(id: String) -> void:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("beast", "")) == id:
			x["status"] = "dead"
			x["tracked"] = false


## Sis'in kaçak kılıç ustası → Bingo girdisi (kılıç elinde; yenilince kılıç oyuncuya geçer)
func add_swordsman(id: String, h: Dictionary) -> void:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("mist_sword", "")) == id:
			return
	var lv = int(h.get("level", 45))
	var e = _bb_new("S" if lv >= 46 else "A")
	e.erase("clan")
	e.erase("beast")
	e["mist_sword"] = id
	e["name"] = String(h.get("name", e["name"]))
	e["alias"] = (LazyFx.g("Swordsmen").INFO[id]["alias"] as Array).pick_random()
	e["village"] = "kiri"
	e["element"] = String(LazyFx.g("Swordsmen").INFO[id]["el"])
	e["level"] = lv
	e["hp"] = 300.0 + lv * 28.0
	e["power"] = 1.3 + lv * 0.038
	e["bounty"] = int(lv * 90 / 50) * 50
	_bb_fit_rank(e)   # güç + ödül listeye girerken birlikte (kitap = sahne = yeniden yükleme, #84)
	e["look"]["village"] = "kiri"
	e["crimes"] = ["Sis'in Yedi Kılıç Ustası'ndan; Kirigakure'den kaçtı", "Taşıdığı kılıç: %s" % LazyFx.g("Swordsmen").sword_name(id), String(LazyFx.g("Swordsmen").INFO[id]["tech"])]
	_bingo()["list"].append(e)


## Efsane silah sahibi (WeaponHolders) → Bingo girdisi: silah elinde, silahın kombosuyla dövüşür; yenilince silah düşer
func add_weapon_holder(id: String, h: Dictionary) -> void:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("legend_weapon", "")) == id:
			return
	var lv = int(h.get("level", 45))
	var e = _bb_new("S" if lv >= 48 else "A")
	e.erase("clan")
	e.erase("beast")
	e.erase("mist_sword")
	for k in ["legend", "jutsu", "eye", "style", "nat", "wander"]:   # rastgele imza paketi silah sahibine karışmasın
		e.erase(k)
	e["legend_weapon"] = id
	e["name"] = String(h.get("name", e["name"]))
	e["alias"] = String(h.get("alias", e["alias"]))
	e["village"] = String(h.get("village", e["village"]))
	var el = String(WH.INFO[id]["el"])
	if el != "":
		e["element"] = el
	e["level"] = lv
	e["hp"] = 300.0 + lv * 28.0
	e["power"] = 1.3 + lv * 0.038
	e["bounty"] = int(lv * 90 / 50) * 50
	_bb_fit_rank(e)   # güç + ödül listeye girerken birlikte (kitap = sahne = yeniden yükleme, #84)
	e["look"]["village"] = e["village"]
	e["look"]["gender"] = String(h.get("gender", "m"))
	for k in (WH.INFO[id].get("look", {}) as Dictionary):   # silahın tarzına uygun görünüş (Uchiha yakası, Kiri kimonosu...)
		e["look"][k] = WH.INFO[id]["look"][k]
	if WH.INFO[id].has("clan"):
		e["clan"] = String(WH.INFO[id]["clan"])
	e["crimes"] = ["%s köyünden kaçak" % Game.village(e["village"]).get("name", e["village"]), "Taşıdığı silah: %s" % WH.weapon_name(id), String(WH.INFO[id]["tech"])]
	_bingo()["list"].append(e)


func remove_swordsman(id: String) -> void:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("mist_sword", "")) == id:
			x["status"] = "dead"
			x["tracked"] = false


func swordsman_spawned(id: String) -> bool:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("mist_sword", "")) == id and _bb_spawned.has(int(x["id"])):
			return true
	return false


## Kaçak taşıyıcı şu an oyuncunun yakınında mı (o sırada dünya olayıyla silinmesin)
func bingo_host_spawned(id: String) -> bool:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("beast", "")) == id and _bb_spawned.has(int(x["id"])):
			return true
	return false



func _bingo_tick(dt: float) -> void:
	var bb = _bingo()
	LazyFx.g("Swordsmen").world_tick(dt)
	WH.state()   # efsane silah sahipleri (oyun başına bir kez üretilir)
	var lst: Array = bb["list"]
	_bb_spared_fix(lst)
	_bb_level_fix(bb)
	var alive = lst.filter(func(x): return x["status"] == "alive")
	bb["refresh"] = float(bb.get("refresh", 900.0)) - dt
	if alive.size() < 6 or float(bb["refresh"]) <= 0.0:
		if float(bb["refresh"]) <= 0.0:
			bb["refresh"] = 900.0
		if alive.size() < 8:
			# önce zaten kaçmış gerçek kişiler; liste boşaldı diye köylü ZORLA kaçırılmaz (eskiden her eksikte biri kaçıyordu: kaçış seli)
			var we = WorldPeople.bingo_from_world("", false)
			if we.is_empty():
				lst.append(_bb_new())
	if Game.player == null or Game.paused:
		return
	_bb_t -= dt
	if _bb_t > 0.0:
		return
	_bb_t = 0.5
	_bb_prune()
	var pp = Game.player.global_position
	for e in alive:
		var hp = Game.from_map(Vector2(e["hide"][0], e["hide"][1]))
		var d = Vector2(pp.x, pp.z).distance_to(Vector2(hp.x, hp.z))
		var sp = _bb_spawned.get(int(e["id"]))
		if sp != null and d > 450.0:
			# inceleme #80: eski saklanma noktasından değil canlı düşmanın yerinden ve dövüş durumundan karar ver (oyuncunun yanında
			# dövüşen kaçak, saklandığı yerden uzaklaştı diye silinmesin)
			var bl = sp[0] if (sp as Array).size() > 0 else null
			if is_instance_valid(bl) and not bl.dead:
				var dl = Vector2(pp.x, pp.z).distance_to(Vector2(bl.global_position.x, bl.global_position.z))
				if dl < 450.0 or (bl.target == Game.player and String(bl.state) != "idle" and dl < 900.0):
					d = 0.0
		if sp == null and d < 220.0:
			_bb_spawn(e, hp)
		elif sp != null and d > 450.0:
			for n in sp:
				if is_instance_valid(n):
					n.queue_free()
			_bb_spawned.erase(int(e["id"]))
		elif sp != null:
			var boss = sp[0]
			if is_instance_valid(boss) and not boss.dead:
				if not boss.get_meta("fled", false) and boss.hp < boss.max_hp * 0.3 and e["rank"] in ["B", "A", "S"]:
					_flee(boss)
				if boss.global_position.distance_to(pp) < 45.0:
					if Hud.boss == null or not is_instance_valid(Hud.boss):
						Hud.boss_bar(boss)
				if e.get("tracked", false):
					e["area"] = [Game.to_map(boss.global_position).x, Game.to_map(boss.global_position).y]
					e["known"] = 20.0


## Canlı av kaydı (_bb_spawned) yalnız "alive" girdiler ve geçerli düğümler için tutulur (inceleme #78/#79): hedef öldü / teslim
## edildi / bağışlandı / dışarıdan durumu değişti ya da düğümleri silindiyse (ana menü, sahne değişimi) anahtar düşer — quiet()
## sonsuza dek açık kalmaz, yeni oturumda yeniden doğar. Ceset / eskort düğümlerine dokunulmaz (ceset etkileşimi kalır).
func _bb_prune() -> void:
	if _bb_spawned.is_empty():
		return
	var live := {}
	for x in _bingo()["list"]:
		if String(x.get("status", "")) == "alive":
			live[int(x["id"])] = true
	for k in _bb_spawned.keys():
		var arr = _bb_spawned[k]
		var any_ok := false
		if arr is Array:
			for n in arr:
				if is_instance_valid(n) and not n.is_queued_for_deletion():
					any_ok = true
					break
		if not live.has(int(k)) or not any_ok:
			_bb_spawned.erase(k)
		elif not is_instance_valid(arr[0]) or arr[0].is_queued_for_deletion():
			for n in arr:   # hedefin kendisi silinmiş, eskortlar kalmış: yaşayan hedef yeniden doğunca çift kopya olmasın
				if is_instance_valid(n) and not n.is_queued_for_deletion():
					n.queue_free()
			_bb_spawned.erase(k)


## Oturum bitti (ana menü / kayıt yükleme): sahnedeki av düğümleri gidiyor, tablo boşalır
func bb_session_end() -> void:
	for k in _bb_spawned:
		var arr = _bb_spawned[k]
		if arr is Array:
			for n in arr:
				if is_instance_valid(n) and not n.is_queued_for_deletion():
					n.queue_free()
	_bb_spawned.clear()


## Kaydı rütbesinin güç aralığına çeker; güç, can ve ödül birlikte belirlenir (inceleme #84: kitapta Güç 50 / 4500 Ryō görünen S-rank
## silah sahibi doğarken Güç 200 oluyordu). Zaten aralıktaysa dokunmaz.
func _bb_fit_rank(e: Dictionary) -> void:
	var rr: Array = BB_RANKS.get(String(e.get("rank", "")), [])
	if rr.is_empty() or int(e["level"]) >= int(rr[2]):
		return
	var lv := randi_range(int(rr[2]), int(rr[3]))
	e["level"] = lv
	e["hp"] = 300.0 + lv * 28.0
	e["power"] = LazyFx.g("Stats").npc_power(lv)
	e["bounty"] = maxi(int(e.get("bounty", 0)), int(randi_range(int(rr[0]), int(rr[1])) / 50) * 50)


## Eski kayıt: rütbe aralığının altında kalan canlı kaçaklar BİR KEZ (sürüm bayrağıyla) rütbesine çekilir; sonradan eklenen girdiler
## (intikam katili vb. kendi gerçek gücüyle) dönüştürülmez
const BB_LV_V := 2
func _bb_level_fix(bb: Dictionary) -> void:
	if int(bb.get("lv_v", 0)) >= BB_LV_V:
		return
	bb["lv_v"] = BB_LV_V
	for x in bb["list"]:
		if String(x.get("status", "")) == "alive" and not x.get("org", false) and not x.get("self", false):
			_bb_fit_rank(x)


## Bağışlanıp dost olan kaçak (kampı olan dost kaydı) Bingo'da "alive" kalmışsa (eski kayıt): "spared" yap,
## sahadaki düşman kopyasını sil — aynı kişinin dost + düşman iki kopyası olmasın
func _bb_spared_fix(lst: Array) -> void:
	for x in lst:
		var fid = String(x.get("friend_id", ""))
		if x["status"] != "alive" or fid == "" or not LazyFx.g("Friends").all().get(fid, {}).has("lair"):
			continue
		x["status"] = "spared"
		x["tracked"] = false
		for n in _bb_spawned.get(int(x["id"]), []):
			if is_instance_valid(n):
				n.queue_free()
		_bb_spawned.erase(int(x["id"]))


func _bb_look(e: Dictionary) -> Dictionary:
	var lk = CharacterModel.default_look()
	for k in e["look"]:
		var v = e["look"][k]
		lk[k] = Color.html(v) if v is String and v.length() == 6 and v.is_valid_hex_number() else v
	lk["keep_hair"] = true   # Bingo portresiyle sahadaki kişi aynı saçta
	return lk


func _bb_spawn(e: Dictionary, at: Vector3) -> void:
	var nodes = []
	var root = get_tree().current_scene
	nodes.append(null)
	# Bingo kaçağı YALNIZ dolaşır: kamp kurmaz, eskortu yoktur
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	a["name"] = "«%s» %s" % [e["alias"], e["name"]]
	var bb_rank = String(e.get("rank", "B"))
	# eski kayıt dönüşümü artık doğuşta değil, bir kez kitapta yapılır (_bb_level_fix): güç kitapta / sahnede / yüklemede aynı (#84)
	LazyFx.g("Stats").npc_ninja(a, int(e["level"]), {"C": 1.3, "B": 1.6, "A": 2.0, "S": 2.6}.get(bb_rank, 1.6))   # Bingo kaçağı = elit: rütbe çarpanı (S = Kage canı)
	if bb_rank in ["S", "A"]:
		a["power"] = LazyFx.g("Stats").npc_power(int(e["level"]))   # Kage gibi: rol yalnız cana, vuruş aynı Güç'teki ninjanınki (yoksa A, S'den sert vuruyordu)
	a["guard"] = 0.55
	a["sub"] = 0.4
	a["xp"] = int(e["level"]) * 30
	a["ryo"] = 0
	a["element"] = e["element"]
	a["jutsu"] = {"suiton": ["suiton_suikoudan", "suiton_suiryuudan"], "doton": ["doton_doryuusou", "doton_doryuheki"], "raiton": ["raiton_nagashi", "raiton_chidori"],
		"katon": ["katon_goukakyuu", "katon_housenka"], "fuuton": ["fuuton_shinkuu", "fuuton_daitoppa"]}.get(e["element"], [])
	# seviyesine uygun tam jutsu listesi (yol ninjaları gibi; eskiden yalnız iki temel jutsu biliyordu)
	for jid in Enemy.auto_jutsu("rogue", String(e["element"]), int(e["level"])):
		if not jid in a["jutsu"]:
			a["jutsu"].append(jid)
	a["skill"] = clampf(0.18 + int(e["level"]) * 0.0045, 0.3, 0.85)   # elit: aynı seviyedeki yol ninjasından biraz usta (A ~0.6, S ~0.8)
	a["look"] = _bb_look(e)
	if e.has("beast"):
		a["beast"] = e["beast"]
		a["name"] = "«%s» %s — Jinchūriki" % [e["alias"], e["name"]]
		a["hp"] = (180.0 + int(e["level"]) * 18.0) * 1.8
	if e.has("mist_sword"):
		# Sis'in kılıç ustası: kılıcı elinde, kılıca özgü tekniklerle (Swordsmen.tick)
		LazyFx.g("BossStyles").dress(a, String(e.get("rank", "A")), int(e["id"]) * 7919, "kenjutsu")
		a["name"] = "«%s» %s — Sis'in Kılıç Ustası" % [e["alias"], e["name"]]
		LazyFx.g("Swordsmen").dress(a, String(e["mist_sword"]))
	elif e.has("legend_weapon"):
		# efsane silah sahibi: silah elinde, silahın kombosuyla (KeyedCombos: AI aynı kombo)
		var wid = String(e["legend_weapon"])
		LazyFx.g("BossStyles").dress(a, String(e.get("rank", "A")), int(e["id"]) * 7919, "kenjutsu")
		a["name"] = "«%s» %s — %s" % [e["alias"], e["name"], WH.weapon_name(wid)]
		var hlook = _bb_look({"look": WH.INFO[wid].get("look", {})})
		for k in (WH.INFO[wid].get("look", {}) as Dictionary):   # kıyafet stili silahın tarzını ezmesin
			a["look"][k] = hlook[k]
		if WH.INFO[wid].has("clan"):
			a["clan"] = String(WH.INFO[wid]["clan"])
		else:
			a["no_clan"] = true   # rastgele klan (Hoshigaki vb.) eklenmesin
		a["look"]["weapon_r"] = wid
		var wset: Array = WH.INFO[wid].get("set", [])
		if not wset.is_empty():   # hazine takımı: teknikleri sahip olduğu araçlarla (oyuncuyla aynı "own:" şartı)
			a["owns"] = wset.duplicate()
			var js: Array = a.get("jutsu", [])
			for x in ["kokinjo_shibari", "benihisago_kiroku", "kohaku_yobikake"]:
				if not x in js:
					js.append(x)
			a["jutsu"] = js
		if not wid in CharacterModel.ARM_WEAR:   # kolluk: eller boş, yumruk dövüşü (kılıç duruşu yok)
			a["kind_anim"] = "sword"
		a["guard"] = 0.45
	else:
		ClanWorld.bingo_arch(e, a)   # klan / efsane jutsuları
		if e.has("person_id"):
			a["skill"] = maxf(float(a.get("skill", 0.0)), float(LazyFx.g("BossStyles").RANK_SKILL.get(String(e.get("rank", "B")), 0.55)))   # dünyadan gerçek biri: kendi öğrendikleriyle dövüşür
		elif not e.has("beast") and String(a.get("clan", "")) == "":
			LazyFx.g("BossStyles").dress(a, String(e.get("rank", "B")), int(e["id"]) * 7919, String(e.get("style", "")))
		else:
			a["skill"] = maxf(float(a.get("skill", 0.0)), float(LazyFx.g("BossStyles").RANK_SKILL.get(String(e.get("rank", "B")), 0.55)))
	if String(a.get("clan", "")) == "":
		a["no_clan"] = true   # bingo kaydı kalıcı kimlik: doğarken rastgele klan (saç/isim) zarlanmasın — kitaptaki adam neyse o
	var b = Enemy.new()
	b.setup(a)
	b.set_meta("bingo_id", int(e["id"]))
	if String(e.get("rank", "")) in ["S", "A"]:
		b.set_meta("elite_boss", String(e.get("rank", "")))   # KageArts: klan modu + yarı canda kararlılık; S jutsu yağmurunda kilitlenmez
		if not e.has("beast") and not e.has("mist_sword") and not e.has("legend_weapon"):
			var vj = LazyFx.g("KageArts").village_jutsu(String(e.get("village", "konoha")), 4 if String(e["rank"]) == "S" else 2)
			for j in vj:
				if not j in b.arch["jutsu"]:
					(b.arch["jutsu"] as Array).push_front(j)
	root.add_child(b)
	var p = open_ground(at, 30.0)
	b.global_position = p
	b.home = p
	nodes[0] = b
	ClanWorld.after_bingo_spawn(e, b)
	_bb_spawned[int(e["id"])] = nodes
	Hud.msg("Bingo Kitabı: «%s» buralarda bir yerde..." % e["alias"], Color(1, 0.75, 0.5))


func _bingo_killed(boss: Node) -> void:
	var id = int(boss.get_meta("bingo_id"))
	for e in _bingo()["list"]:
		if int(e["id"]) == id and e["status"] == "alive":
			e["status"] = "dead"
			e["tracked"] = false
			_bb_spawned.erase(id)   # canlı av bitti (ceset sahnede kalır); quiet() ve dünya olayları yeniden işler (#78)
			# pay (#85): oyuncu / çağırdığı / takım arkadaşı ödülü alır; bağımsız biri öldürdüyse ödül, ganimet, "oyuncu öldürdü" kaydı
			# ve ailenin öç zinciri yok (teslim / infaz yolları kill_credit koymaz: oyuncunundur)
			var credit := String(boss.get_meta("kill_credit", "player"))
			if credit == "npc":
				_bingo_died_elsewhere(e, boss)
				return
			Hud.banner("ARANAN ETKİSİZ", "«%s» %s — %d Ryō ödül" % [e["alias"], e["name"], int(e["bounty"])], Color(1, 0.8, 0.3))
			WorldPeople.on_bingo_killed(e)
			LazyFx.g("KinDrama").on_bingo_killed(e)   # yakınının katiliyse: intikam
			if e.has("mist_sword"):   # kılıç ustası yenildi: kılıç oyuncuya geçer
				LazyFx.g("Swordsmen").claim(String(e["mist_sword"]))
			if e.has("legend_weapon"):   # efsane silah sahibi yenildi: silah düşer
				WH.claim(String(e["legend_weapon"]))
			if e.has("beast"):   # taşıyıcı yenildi: canavar bedeninden fışkırır
				var bid = String(e["beast"])
				var at = boss.global_position
				TailedBeasts.release_from_host_later(bid, at)   # kayıt ödülle birlikte şimdi, yalnız fışkırma 2.5 sn sonra (#66)
			if WorldAkatsuki.player_in():
				# kanon (Kakuzu'nun kasası): Akatsuki üyesinin ödül avı örgütü besler; yarısı kasaya, yarısı sana
				var cut := int(e["bounty"]) / 2
				var ad: Dictionary = WorldAkatsuki.D()
				ad["funds"] = int(ad.get("funds", 0)) + int(e["bounty"]) - cut
				Progress.add_ryo(cut)
				Hud.msg("Akatsuki kasasına %d Ryō (kasa: %d Ryō), sana %d Ryō." % [int(e["bounty"]) - cut, int(ad["funds"]), cut], Color(0.9, 0.4, 0.4))
			else:
				Progress.add_ryo(int(e["bounty"]))
			var gid = LazyFx.g("Gear").random_legendary() if e["rank"] == "S" or (e["rank"] == "A" and randf() < 0.4) else LazyFx.g("Gear").random_reward(RANK_IDX.get(e["rank"], 1) + 1)
			if gid != "" and not LazyFx.g("Gear").item(gid).is_empty():
				LazyFx.g("Gear").grant(Game.profile, gid)
				Hud.msg("Ganimet: %s  [Tab > Ekipman]" % LazyFx.g("Gear").item(gid)["name"], Color(0.7, 0.9, 1.0))
			_rep(Progress.home(), REP_GAIN.get(e["rank"], 5) * 2)
			Game.save_game()


## Bingo hedefini oyuncu tarafı dışında biri öldürdü: kayıt kapanır, taşıdığı canavar / silah dünyada kalır (oyuncuya geçmez)
func _bingo_died_elsewhere(e: Dictionary, boss: Node) -> void:
	Hud.msg("«%s» %s başkasının elinde öldü; ödül sana yazılmadı." % [e["alias"], e["name"]], Color(0.85, 0.8, 0.7), 5.0)
	var pid := String(e.get("person_id", ""))
	if pid != "" and WorldPeople.all().has(pid) and WorldPeople.alive(WorldPeople.all()[pid]):
		WorldPeople._die(WorldPeople.all()[pid], "Başka bir ninjanın elinde öldü")   # slain_by_player yok: ailesi oyuncudan öç peşine düşmez
	LazyFx.g("KinDrama").on_bingo_killed(e, false)   # yakınının katili öldü (senin elinle değil)
	if e.has("mist_sword"):   # kılıç Kirigakure'ye döner, yeni sahibiyle (avcı ninjaların yakaladığı kaçak gibi)
		var ss: Dictionary = LazyFx.g("Swordsmen").state()
		var sid := String(e["mist_sword"])
		if ss.has(sid):
			ss[sid] = {"state": "kiri", "name": LazyFx.g("Swordsmen")._name(), "level": randi_range(34, 58)}
	if e.has("legend_weapon"):   # efsane silah kaybolmaz: onu alan yeni bir sahip Bingo'ya girer
		var ws: Dictionary = WH.state()
		var wid := String(e["legend_weapon"])
		if ws.has(wid) and String(ws[wid].get("state", "")) == "holder":
			ws[wid] = WH._new_holder(wid)
			add_weapon_holder(wid, ws[wid])
	if e.has("beast"):
		TailedBeasts.release_from_host_later(String(e["beast"]), boss.global_position)
	Game.save_game()


func _tracked_bounty() -> Dictionary:
	for e in _bingo()["list"]:
		if e.get("tracked", false) and e["status"] == "alive":
			return e
	return {}


## Bingo Kitabı girdileri (menü/diyalog için): look Color'a çevrilmiş kopyalar
func bingo_entries() -> Array:
	var own = Orgs.own_bingo_entry() if has_node("/root/Orgs") else {}
	var aka = Orgs.ro_bingo_entries() if has_node("/root/Orgs") else []
	if not own.is_empty():
		return [own] + _bingo_entries_raw() + aka
	return _bingo_entries_raw() + aka


func _bingo_entries_raw() -> Array:
	var out = []
	for e in _bingo()["list"]:
		_bb_dress(e)   # eski kayıttaki kaçak: seti yoksa şimdi giyer
		var x = e.duplicate(true)
		x["look"] = _bb_look(e)
		x["village_name"] = Game.village(e["village"]).get("name", e["village"])
		x["region"] = Game.region_name(Game.from_map(Vector2(e["area"][0], e["area"][1])))
		out.append(x)
	out.sort_custom(func(a, b): return (a["status"] == "alive") and not (b["status"] == "alive") or (a["status"] == b["status"] and int(a["bounty"]) > int(b["bounty"])))
	return out


## Kitaptaki bu kayıt izlenebilir mi: gerçek Bingo listesinde, canlı, örgüt / oyuncunun kendi kaydı değil (inceleme #81: kitapta
## oyuncunun kendi ödülü ve Akatsuki üyeleri eksi kimlikle görünüyor; track_bounty(-1) mevcut takibi siliyordu)
func bounty_trackable(id: int) -> bool:
	if id < 0:
		return false
	for e in _bingo()["list"]:
		if int(e["id"]) == id:
			return String(e.get("status", "")) == "alive" and not e.get("org", false) and not e.get("self", false)
	return false


## Takibi tek yerden değiştir (#88): tam olarak bir hedef işaretlenir, ok ona döner. Geçersiz hedefte mevcut takip bozulmaz.
func set_tracked(id: int) -> bool:
	if not bounty_trackable(id):
		return false
	for e in _bingo()["list"]:
		e["tracked"] = int(e["id"]) == id
	Game.profile["track"] = "bounty"   # aktif görev varken de ok kaçağı göstersin (L ile değiştirilir)
	return true


## Bir arananı haritada takip et (yalnız biri takip edilir)
func track_bounty(id: int) -> void:
	if not set_tracked(id):
		Hud.msg("Bu kayıt izlenemez (ölü, teslim edilmiş ya da yalnız bilgi sayfası).", Color(1, 0.6, 0.45))
		return
	var t = _tracked_bounty()
	if not t.is_empty():
		Hud.msg("Takipte: «%s» — tahmini bölge haritada. L: görev / diğer hedefler." % t["alias"], Color(1, 0.8, 0.5))


## Muhbirin bu kayıt için verebileceği (inceleme #82/#83): ok zaten gerçek saklanma yerini / kişiyi gösterir; muhbir yalnız haritadaki
## arama alanını daraltır. Kaçak sahnedeyse (yeri canlı biliniyor) ya da alan daha fazla daralmıyorsa ücret alınmaz.
## {"ok", "cost", "why" (olmuyorsa neden), "to" (yeni alan m)}
func informant_info(id: int) -> Dictionary:
	for e in _bingo()["list"]:
		if int(e["id"]) != id:
			continue
		var cost = maxi(50, int(int(e["bounty"]) * 0.05))
		if not bounty_trackable(id):
			return {"ok": false, "cost": cost, "why": "Bu kayıt için muhbir bir şey bilmez."}
		if _bb_spawned.has(id):
			return {"ok": false, "cost": cost, "why": "Kaçak şu an buralarda: yeri zaten belli."}
		var nk := maxf(40.0, float(e["known"]) * 0.5)
		var na := Vector2(lerpf(e["area"][0], e["hide"][0], 0.55), lerpf(e["area"][1], e["hide"][1], 0.55))
		if float(e["known"]) - nk < 1.0 and Vector2(float(e["area"][0]), float(e["area"][1])).distance_to(na) < 5.0:
			return {"ok": false, "cost": cost, "why": "Muhbir bundan fazlasını bilmiyor (alan ~%d m)." % int(e["known"])}
		return {"ok": true, "cost": cost, "why": "", "to": int(nk), "from": int(e["known"])}
	return {"ok": false, "cost": 0, "why": "Kayıt bulunamadı."}


## Muhbire sor: haritadaki arama alanı daralır ve gerçek saklanma yerine yaklaşır (ok değişmez)
func ask_informant(id: int) -> void:
	var inf := informant_info(id)   # ödeme anında yeniden: hedef ölmüş / kapanmış / yeri belli olabilir
	if not bool(inf["ok"]):
		Hud.msg(String(inf["why"]), Color(1, 0.7, 0.45))
		return
	for e in _bingo()["list"]:
		if int(e["id"]) != id:
			continue
		var cost := int(inf["cost"])
		if int(Game.profile["ryo"]) < cost:
			Hud.msg("Muhbir için %d Ryō lazım." % cost, Color(1, 0.5, 0.4))
			return
		Progress.add_ryo(-cost)
		e["known"] = maxf(40.0, float(e["known"]) * 0.5)
		e["area"] = [lerpf(e["area"][0], e["hide"][0], 0.55), lerpf(e["area"][1], e["hide"][1], 0.55)]
		Hud.dialog("Muhbir", "«%s» en son %s civarında görülmüş. Arayacağın bölge artık ~%d m." % [e["alias"], Game.region_name(Game.from_map(Vector2(e["area"][0], e["area"][1]))), int(e["known"])], [])
		return


## Muhbir düğmesinin yazısı: ne vereceği satın almadan önce açık (#83)
func informant_label(id: int) -> String:
	var inf := informant_info(id)
	if not bool(inf["ok"]):
		return "Muhbir: %s" % String(inf["why"])
	return "Muhbir (%d Ryō): harita alanı ~%d → ~%d m" % [int(inf["cost"]), int(inf["from"]), int(inf["to"])]


## Aranıyor panosu / ninja menüsü için bağımsız Bingo Kitabı diyaloğu
func open_bingo_dialog() -> void:
	var ms = load("res://scripts/ui/menus.gd")
	if _script_has(ms, "bingo_book"):
		ms.call("bingo_book", get_tree().current_scene)
		return
	var opts = []
	for e in bingo_entries():
		if e["status"] != "alive":
			continue
		opts.append({"label": "[%s] «%s» %s — %d Ryō%s" % [e["rank"], e["alias"], e["name"], int(e["bounty"]), "  ◎takipte" if e["tracked"] else ""],
			"cb": _bingo_detail.bind(int(e["id"])), "tip": ", ".join(WorldPeople.rank_crimes(e["crimes"]))})
	var dead = bingo_entries().filter(func(x): return x["status"] != "alive").size()
	Hud.dialog("BINGO KİTABI — Aranıyor", "Ödüllü kaçak ninjalar ve suçlular. Yakalanan: %d" % dead, opts)


func _bingo_detail(id: int) -> void:
	for e in bingo_entries():
		if int(e["id"]) != id:
			continue
		var txt = "Takma ad: «%s»\nKöy: %s (kaçak)\nTehlike: %s-rank  •  Güç ~%d\nElement: %s\nSuçları: %s\nSon görüldüğü yer: %s (~%d m alan)\nÖdül: %d Ryō%s" % [
			e["alias"], e["village_name"], e["rank"], int(e["level"]), e["element"], ", ".join(WorldPeople.rank_crimes(e["crimes"])), e["region"], int(e["known"]), int(e["bounty"]),
			"\nDİKKAT: Yenilmek üzereyken kaçmaya çalışır." if e["rank"] in ["B", "A", "S"] else ""]
		if e.get("org", false) or e.get("self", false) or not bounty_trackable(id):
			# Akatsuki / kendi kaydın: izlenemez
			Hud.dialog("%s" % e["name"], txt + "

İzlenemez: kızıl bulutlar ikili gezer, yollarda kendileri karşına çıkar.", [{"label": "Listeye dön", "cb": open_bingo_dialog}])
			return
		Hud.dialog("%s" % e["name"], txt, [
			{"label": "Takip et (haritada işaretle)", "cb": func(): track_bounty(id)},
			{"label": informant_label(id), "cb": func(): ask_informant(id)},
			{"label": "Listeye dön", "cb": open_bingo_dialog}])

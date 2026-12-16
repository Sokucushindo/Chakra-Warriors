class_name WorldDay
extends RefCounted
## Dünya ninjalarının GÜNÜ: arka planda yaşanan hayat köyde görünür olur (WorldPeople / WorldKin üstünde, kalıp yok).
## · Herkesin günün her diliminde bir işi var; iş kişinin kendi verisinden çıkar (rütbe, rütbesine göre Güç açığı,
##   yas, aile, bağlılık, yaş): antrenman, nöbet, devriye, çatı, yemek, pazar, bank, gezi, mezar, meyhane, ev.
## · Köy hayatı (village_life) bir rol doğururken o an O İŞİ yapan gerçek kişiyi sahneye koyar: antrenman sahasında
##   dövüşen, kapıda nöbet tutan, ramen yiyen kişi kayıttaki ninjanın kendisidir (adı, yüzü, saçı, sözleri kendi hayatı).
## · Görevler yaşanır: köyler takım çıkarır (yakın bağlar birlikte), takım kapıdan çıkarken ve dönerken görünür, yolda
##   rastlanır; dönüşte biri yaralı olabilir (hastanede yatar), biri dönmeyebilir (kayıp ilanı / ölüm — eski zar yerine).
## Kayıt: Game.profile["world_day"] = {"seq", "runs": [takım], "next": {köy: saat}}; kişide "run" (takım kimliği), "hurt_t".

const ROLE_ACT := {"spar": "antrenman", "guard": "nobet", "patrol": "devriye", "roof": "cati", "customer": "yemek",
	"shopper": "pazar", "sitter": "bank", "drunk": "meyhane", "walker": "gezi", "chat": "gezi"}
const RANKS := ["D", "C", "B", "A", "S"]
const DAY := 1200.0

static var vl: Node            # köy hayatı yöneticisi (sahneye koyma)
static var auto := true        # test: kendi kendine takım çıkarma kapatılır
static var _stage := {}        # kişi -> WeakRef(sahnedeki düğüm)
static var _groups: Array = [] # sahnedeki takımlar: {"nodes", "line", "said"}
static var _t := 4.0
static var _road_t := 200.0
static var _bond_t := 30.0
static var _seen := {}         # kişi -> gün (aynı gün bir kez kayda yazılır)
## Seçilip modeli henüz kurulan (sahneye girmemiş) kişiler: kişi -> [istek anahtarı, ms]. Discord 2026-12-14 "aynı jōnin iki kopya yan
## yana geziyor": seçim ile sahneye giriş arasında (model / saç arka planda hazırlanırken) aynı kişi ikinci bir isteğe de veriliyordu.
static var _held := {}
const HOLD_MS := 20000


static func _held_by_other(id: String, key: String) -> bool:
	var h = _held.get(id)
	if not h is Array:
		return false
	if Time.get_ticks_msec() - int(h[1]) > HOLD_MS:
		_held.erase(id)
		return false
	return String(h[0]) != key


static func D() -> Dictionary:
	var pr: Dictionary = Game.profile
	if not pr.has("world_day") or not pr["world_day"] is Dictionary:
		pr["world_day"] = {"seq": 0, "runs": [], "next": {}}
	return pr["world_day"]


static func phase() -> String:
	var tod = float(Game.world.env.time_of_day) if Game.world and Game.world.get("env") else 0.5
	if tod < 0.24 or tod > 0.8:
		return "gece"
	if tod < 0.42:
		return "sabah"
	if tod < 0.62:
		return "oglen"
	return "aksam"


static func _h(id: String, salt: String) -> float:
	return float(absi(hash(id + "|" + salt)) % 10007) / 10007.0


static func hurt(p: Dictionary) -> bool:
	return float(p.get("hurt_t", 0.0)) > Aging.clock()


static func away(p: Dictionary) -> bool:
	return p.has("run")


static func _free(p: Dictionary) -> bool:
	return WorldPeople.alive(p) and not WorldPeople.is_rogue(p) and not p.get("missing", false) and String(p.get("kage", "")) == ""


static func staged(id: String) -> Node:
	var w = _stage.get(id)
	if w is WeakRef:
		var n = w.get_ref()
		if n != null and is_instance_valid(n) and not n.is_queued_for_deletion():
			return n
	_stage.erase(id)
	return null


# ====================================================================== günün işi
## Kişinin şu dilimdeki işi (gün + dilim boyunca sabit; iki yerde birden olmaz)
static func act_of(p: Dictionary, ph := "") -> String:
	if away(p):
		return "gorev"
	if hurt(p):
		return "hasta"
	if ph == "":
		ph = phase()
	var rank = int(p["rank"])
	var lr: Array = WorldPeople.RANK_LV[rank]
	# rütbesinin altlarında olan daha çok çalışır (hırs = Güç açığı)
	var hungry = 1.0 - clampf((float(p["level"]) - float(lr[0])) / maxf(1.0, float(lr[1]) - float(lr[0])), 0.0, 1.0)
	if p.get("behind", false):
		hungry = minf(1.6, hungry + 0.8)   # rakibi onu geçti
	var grief = 1.0 if p.get("grief", false) else 0.0
	var fam = 1.0 if (not LazyFx.g("WorldKin").spouse_of(p).is_empty() or not LazyFx.g("WorldKin").kids_of(p).is_empty()) else 0.0
	var loyal = float(p.get("loyalty", 60)) / 100.0
	var old = clampf((Aging.person_years(p) - 50.0) / 20.0, 0.0, 1.0)
	var duty = 1.0 if rank >= 1 else 0.15
	var dr = dream(p)
	if dr in ["kage", "usta", "klan", "guc", "intikam"]:
		hungry = minf(1.6, hungry + 0.45)   # hedefi güç isteyen sahadan çıkmaz
	elif dr == "aile":
		fam = 1.8
		hungry *= 0.6
	if dr == "guc":
		duty *= 0.4   # nöbet, devriye onun için angarya
	var w := {}
	match ph:
		"sabah":
			w = {"antrenman": 1.6 + 2.0 * hungry + (1.0 if rank == 0 else 0.0), "nobet": 2.0 * duty, "devriye": (1.0 + loyal) * duty, "cati": 1.0 * duty,
				"mezar": 3.0 * grief, "gezi": 0.8 + fam, "bank": 2.0 * old, "ev": 0.5}
		"oglen":
			w = {"yemek": 3.0, "antrenman": 1.0 + 1.8 * hungry, "nobet": 1.6 * duty, "devriye": (0.8 + loyal) * duty, "cati": 0.8 * duty,
				"gezi": 1.2 + 1.5 * fam, "pazar": 1.0 + fam, "bank": 2.5 * old}
		"aksam":
			w = {"yemek": 2.5, "gezi": 1.2 + 2.0 * fam, "antrenman": 0.5 + 1.6 * hungry, "nobet": 1.4 * duty, "devriye": 1.0 * duty,
				"meyhane": 2.5 * grief + (1.0 - loyal) * 1.6, "mezar": 2.0 * grief, "ev": 1.0 + 1.5 * fam, "bank": 1.5 * old}
		_:
			w = {"ev": 5.0 + 3.0 * fam, "nobet": 2.2 * duty, "devriye": 1.6 * duty, "meyhane": 2.0 * grief + (1.0 - loyal) * 1.4,
				"antrenman": 1.4 * hungry, "cati": (1.0 if rank >= 2 else 0.0)}
	var tot = 0.0
	for k in w:
		tot += float(w[k])
	var r = _h(String(p["id"]), "%s%d" % [ph, int(Aging.clock() / DAY)]) * tot
	for k in w:
		r -= float(w[k])
		if r <= 0.0:
			return String(k)
	return "ev"


static func village_of(pos: Vector3) -> String:
	var m = Game.to_map(pos)
	for v in Game.world_info.get("villages", []):
		if m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) * 1.05:
			return String(v["id"])
	return ""


## Köyde şu an bu işi yapan, sahnede olmayan gerçek kişi (yoksa boş: sıradan biri doğar)
static func cast(vid: String, act: String, near = null, key := "") -> Dictionary:
	if vid == "" or Game.profile.is_empty() or not WorldPeople.data().get("init", false):
		return {}
	var ph = phase()
	# aynı istek geri döndüyse (model hazırlanıyor) aynı kişi
	for id in _held:
		var h: Array = _held[id]
		if String(h[0]) == key and key != "" and staged(String(id)) == null:
			var hp = WorldPeople.get_p(String(id))
			if not hp.is_empty() and _free(hp):
				h[1] = Time.get_ticks_msec()
				return hp
	var r := _cast_pick(vid, act, near, ph, key)
	if not r.is_empty():
		_held[String(r["id"])] = [key, Time.get_ticks_msec()]
	return r


static func _cast_pick(vid: String, act: String, near, ph: String, key: String) -> Dictionary:
	# antrenman eşi: yanında çalışan kişinin yakını (takım arkadaşı / eşi / kardeşi) önce
	if act in ["antrenman", "yemek", "gezi"] and near is Vector3:
		for id in _stage.keys():
			var n = staged(String(id))
			if n == null or not n is Node3D or (n as Node3D).global_position.distance_to(near) > 4.5:
				continue
			var a = WorldPeople.get_p(String(id))
			for q in _bonds(a):
				if _free(q) and not away(q) and not hurt(q) and staged(String(q["id"])) == null and not _held_by_other(String(q["id"]), key) and String(q["village"]) == vid and act_of(q, ph) in ["antrenman", "gezi", "ev", "yemek", "pazar"]:
					return q
	var c = []
	for p in WorldPeople.all().values():
		if String(p["village"]) != vid or not _free(p) or staged(String(p["id"])) != null or _held_by_other(String(p["id"]), key):
			continue
		if act_of(p, ph) == act:
			c.append(p)
	return c.pick_random() if not c.is_empty() else {}


## Hastanedeki k. yatak: köyün yaralı dönen ninjalarından biri (yoksa boş)
static func patient(vid: String, k: int) -> Dictionary:
	if Game.profile.is_empty() or not WorldPeople.data().get("init", false):
		return {}
	var c = WorldPeople.all().values().filter(func(p): return String(p["village"]) == vid and _free(p) and hurt(p))
	c.sort_custom(func(a, b): return String(a["id"]) < String(b["id"]))
	return c[k] if k < c.size() else {}


## Yakın bağları: dünya kaydındaki yakını + ailesi
static func _bonds(p: Dictionary) -> Array:
	var o = []
	if p.is_empty():
		return o
	var c = WorldPeople.get_p(String(p.get("close", "")))
	if not c.is_empty():
		o.append(c)
	for r in LazyFx.g("WorldKin").relatives(p):
		if not r[0] in o:
			o.append(r[0])
	for b in ties(p):
		if not b[0] in o:
			o.append(b[0])
	return o


# ====================================================================== ninjaların birbirleriyle bağları (yaşananlardan doğar)
## · Hoca–öğrenci: mezun olan genine köyünün bir jōnini hoca olur ("sensei" / "students")
## · Rakip: aynı köy, aynı rütbe, yakın Güç ve yaş — biri terfi edince ya da zamanla ("rival", karşılıklı)
## · Takım arkadaşı: birlikte dönülen her görev sayılır ("mates": kişi -> kaç görev); 2+ görev = takım arkadaşı
## Bağlar görev takımlarını, antrenman / yemek / sohbet eşlerini, sözleri ve ölüme tepkiyi belirler.
static func ties(p: Dictionary) -> Array:
	var o = []
	if p.is_empty():
		return o
	var s = WorldPeople.get_p(String(p.get("sensei", "")))
	if not s.is_empty():
		o.append([s, "hocası"])
	for id in p.get("students", []):
		var q = WorldPeople.get_p(String(id))
		if not q.is_empty():
			o.append([q, "öğrencisi"])
	var rv = WorldPeople.get_p(String(p.get("rival", "")))
	if not rv.is_empty():
		o.append([rv, "rakibi"])
	var ms: Dictionary = p.get("mates", {})
	var ids = ms.keys().filter(func(k): return int(ms[k]) >= 2)
	ids.sort_custom(func(a, b): return int(ms[a]) > int(ms[b]))
	for id in ids.slice(0, 3):
		var q = WorldPeople.get_p(String(id))
		if not q.is_empty() and not o.any(func(x): return x[0] == q):
			o.append([q, "takım arkadaşı"])
	return o


static func tie_of(p: Dictionary, q: Dictionary) -> String:
	for b in ties(p):
		if b[0] == q:
			return String(b[1])
	for r in LazyFx.g("WorldKin").relatives(p):
		if r[0] == q:
			return String(r[1])
	return "yakını" if String(p.get("close", "")) == String(q.get("id", "?")) else ""


## Yavaş tur (dakikada bir): hocasız geninlere hoca, rakipsizlere rakip; ölen / kaçan bağlar temizlenir
static func bond_pass() -> void:
	var all = WorldPeople.all().values().filter(func(p): return _free(p))
	for p in all:
		var s = WorldPeople.get_p(String(p.get("sensei", "")))
		if not s.is_empty() and (not _free(s) or int(p["rank"]) >= 2):
			# hocası öldü / kaçtı ya da öğrenci jōnin oldu: bağ kayıtta kalır ("eski hocası"), ders biter
			(s.get("students", []) as Array).erase(String(p["id"]))
			p["sensei_old"] = String(p["sensei"])
			p.erase("sensei")
		if int(p["rank"]) == 0 and not p.has("sensei") and not p.has("sensei_old"):
			var js = all.filter(func(q): return String(q["village"]) == String(p["village"]) and int(q["rank"]) >= 2 and (q.get("students", []) as Array).size() < 3)
			if not js.is_empty():
				# akrabası değil, en az öğrencisi olan
				js.sort_custom(func(a, b): return (a.get("students", []) as Array).size() < (b.get("students", []) as Array).size())
				var j: Dictionary = js[0]
				if not j.has("students"):
					j["students"] = []
				(j["students"] as Array).append(String(p["id"]))
				p["sensei"] = String(j["id"])
				WorldPeople.log_event(p, "%s hocası oldu" % String(j["name"]))
				WorldPeople.log_event(j, "%s adlı genini öğrenci aldı" % String(p["name"]))
		_dream_pass(p)
		var rv = WorldPeople.get_p(String(p.get("rival", "")))
		if not rv.is_empty() and not _free(rv):
			p.erase("rival")
			rv = {}
		if rv.is_empty() and randf() < 0.25:
			_find_rival(p, all)


static func _find_rival(p: Dictionary, all: Array) -> bool:
	var kin = LazyFx.g("WorldKin").relatives(p).map(func(r): return r[0])
	var c = all.filter(func(q): return q != p and String(q["village"]) == String(p["village"]) and int(q["rank"]) == int(p["rank"]) and String(q.get("rival", "")) == "" and absi(int(q["level"]) - int(p["level"])) <= 8 and absf(Aging.person_years(q) - Aging.person_years(p)) <= 5.0 and not q in kin and String(p.get("sensei", "-")) != String(q["id"]) and String(q.get("sensei", "-")) != String(p["id"]))
	if c.is_empty():
		return false
	var q: Dictionary = c.pick_random()
	p["rival"] = String(q["id"])
	q["rival"] = String(p["id"])
	WorldPeople.log_event(p, "%s ile rekabeti başladı" % String(q["name"]))
	WorldPeople.log_event(q, "%s ile rekabeti başladı" % String(p["name"]))
	return true


## Terfi: rakibi geride kalır (hırslanır), hocası / öğrencileri gurur duyar
static func on_promote(p: Dictionary) -> void:
	var rk = WorldPeople.RANK_NAMES[clampi(int(p["rank"]), 0, 3)].to_lower()
	var rv = WorldPeople.get_p(String(p.get("rival", "")))
	if not rv.is_empty() and _free(rv) and int(rv["rank"]) < int(p["rank"]):
		rv["behind"] = true   # geride kalan: antrenmana gömülür (act_of)
		WorldPeople.log_event(rv, "Rakibi %s ondan önce %s oldu; antrenmanı ikiye katladı" % [String(p["name"]), rk])
		WorldPeople.log_event(p, "Rakibi %s geçti" % LazyFx.g("WorldNews").sfx(String(rv["name"]), "i"))
	if p.get("behind", false) and not rv.is_empty() and int(rv["rank"]) <= int(p["rank"]):
		p.erase("behind")
		WorldPeople.log_event(p, "Rakibi %s yakaladı" % LazyFx.g("WorldNews").sfx(String(rv["name"]), "i"))
	var s = WorldPeople.get_p(String(p.get("sensei", "")))
	if not s.is_empty() and _free(s):
		WorldPeople.log_event(s, "Öğrencisi %s %s oldu" % [String(p["name"]), rk])


## Ölüm bağlara dokunur: hoca, öğrenci, rakip, takım arkadaşı (aile + yakın WorldKin / WorldPeople'da)
static func _bond_death(p: Dictionary) -> void:
	for b in ties(p):
		var q: Dictionary = b[0]
		if not WorldPeople.alive(q):
			continue
		match String(b[1]):
			"hocası":
				WorldPeople.log_event(q, "Öğrencisi %s öldü" % String(p["name"]))
				q["grief"] = true
			"öğrencisi":
				WorldPeople.log_event(q, "Hocası %s öldü" % String(p["name"]))
				q["grief"] = true
			"rakibi":
				WorldPeople.log_event(q, "Rakibi %s öldü; geçecek kimsesi kalmadı" % String(p["name"]))
				q.erase("behind")
			_:
				WorldPeople.log_event(q, "Takım arkadaşı %s öldü" % String(p["name"]))
		if p.get("slain_by_player", false):
			q["foe_of_player"] = String(p["name"])   # sana bakışı (regard)


static func tag_text(p: Dictionary) -> String:
	if WorldPeople.is_rogue(p) or str((p.get("look", {}) as Dictionary).get("band_style", "")) == "slashed":
		return "%s
Nukenin (%s-rank)" % [String(p["name"]), WorldPeople.rank_letter(int(p["level"]))]   # kaçağın köy rütbesi yoktur
	return "%s\n%s" % [String(p["name"]), WorldPeople.RANK_NAMES[clampi(int(p["rank"]), 0, 3)]]


## Sahneye koyma bilgisi (Villager alanları)
static func dress(p: Dictionary, act: String) -> Dictionary:
	var lk = WorldPeople.look_of(p)
	lk["age"] = "adult"
	lk["whole"] = true
	return {"look_extra": lk, "display_override": String(p["name"]), "lines_override": lines(p, act)}


static func on_stage(p: Dictionary, n: Node, act: String) -> void:
	_stage[String(p["id"])] = weakref(n)
	_held.erase(String(p["id"]))
	n.set_meta("world_person", String(p["id"]))
	n.set_meta("world_act", act)
	var fid = friend_of(String(p["id"]))
	if fid != "":
		n.set_meta("friend_id", fid)
		LazyFx.g("Friends").tag(n)
	elif n.has_method("set_name_tag"):
		n.set_name_tag(tag_text(p), Color(0.93, 0.93, 0.88))
	# görülen iş hayatına yazılır (günde bir kez): antrenman gerçekten güçlendirir
	var day = int(Aging.clock() / DAY)
	if act == "antrenman" and int(_seen.get(String(p["id"]), -1)) != day:
		_seen[String(p["id"])] = day
		var cap = int(WorldPeople.RANK_LV[int(p["rank"])][1]) + 25
		p["level"] = mini(cap, int(p["level"]) + 1)


## Antrenman eşleşince: ikisinin kaydına da yazılır
static func paired(a: Node, b: Node, act := "antrenman") -> void:
	var pa = WorldPeople.get_p(String(a.get_meta("world_person", "")))
	var pb = WorldPeople.get_p(String(b.get_meta("world_person", "")))
	if pa.is_empty() or pb.is_empty():
		return
	if act != "antrenman":
		# sohbet: yan yana duran iki tanıdık birbirinden söz eder
		var t1 = tie_of(pa, pb)
		if t1 != "":
			a.lines_override = ["%s ile iki laf ediyoruz. %s." % [_first(String(pb["name"])), {"rakibi": "Rakibim ama severim", "hocası": "Hocamdır", "öğrencisi": "Öğrencimdir", "takım arkadaşı": "Takım arkadaşım"}.get(t1, "Yakınımdır")]] + lines(pa, act)
			b.lines_override = ["%s ile iki laf ediyoruz." % _first(String(pa["name"]))] + lines(pb, act)
		return
	a.lines_override = lines(pa, "antrenman", pb)
	b.lines_override = lines(pb, "antrenman", pa)
	var key = "s" + String(pa["id"])
	var day = int(Aging.clock() / DAY)
	if int(_seen.get(key, -1)) == day:
		return
	_seen[key] = day
	var tie = tie_of(pa, pb)
	var how = "Rakibi %s ile kapıştı" if tie == "rakibi" else "Antrenman sahasında %s ile çalıştı"
	WorldPeople.log_event(pa, how % String(pb["name"]))
	WorldPeople.log_event(pb, how % String(pa["name"]))


## Hâlâ o işi mi yapıyor (dilim değişince sahneden çekilir)
static func still(n: Node) -> bool:
	var p = WorldPeople.get_p(String(n.get_meta("world_person", "")))
	if p.is_empty() or not _free(p):
		return false
	var act = String(n.get_meta("world_act", ""))
	return act == "takim" or act_of(p) == act


static func _first(nm: String) -> String:
	return nm.split(" ")[-1]


## Kendi ağzından: şu an ne yaptığı + ailesi + son yaşadığı
static func lines(p: Dictionary, act: String, mate := {}) -> Array:
	var o = []
	var rk = int(p["rank"])
	match act:
		"antrenman":
			if not mate.is_empty():
				var tie = tie_of(p, mate)
				var mn = _first(String(mate["name"]))
				if tie == "rakibi":
					o.append(LazyFx.g("Lang").t("%s rakibim. Onu geçmeden bu sahadan çıkmam.") % mn)
				elif tie == "hocası":
					o.append(LazyFx.g("Lang").t("%s-sensei bugün beni yine yere serdi. Bir gün ben sereceğim.") % mn)
				elif tie == "öğrencisi":
					o.append(LazyFx.g("Lang").t("%s öğrencim. Hızlı öğreniyor; ona belli etmiyorum.") % mn)
				else:
					o.append(LazyFx.g("Lang").t("%s ile çalışıyoruz. O bırakmadan ben bırakmam.") % mn)
			if rk < 3:
				o.append(LazyFx.g("Lang").t("%s olmadan durmak yok. Daha çok yolum var.") % WorldPeople.RANK_NAMES[rk + 1])
			else:
				o.append("Rütbe insanı korumaz. Her gün baştan çalışırım.")
		"nobet":
			o.append("Bugün nöbet bende. Kapıdan geçen herkesi görürüm.")
		"devriye":
			o.append("Devriyedeyim. Köyün sokaklarını ezbere bilirim artık.")
		"cati":
			o.append("Haber taşıyorum; çatılar en kısa yol.")
		"yemek":
			o.append("Görev aralarında sıcak bir kase... başka ne ister insan.")
		"pazar":
			o.append("Eve bir şeyler alıyorum. Görevden dönünce dolap hep boş oluyor.")
		"bank":
			o.append("Bu yaşta biraz oturmak da görev sayılır.")
		"meyhane":
			o.append("Bu gece içmem lazım. Sorma." if p.get("grief", false) else "Nöbet bitti. Bir kadeh hakkım var.")
		"gezi":
			o.append("Bugün boşum. Köyde dolaşmak iyi geliyor.")
		"hasta":
			o.append("Son görevden yaralı döndüm. Birkaç güne ayağa kalkarım.")
	var run = run_of(p)
	if not run.is_empty():
		o.clear()
		o.append(LazyFx.g("Lang").t("%s-rütbe görevdeyiz: %s.") % [String(run["rank"]), String(run["what"])])
	for l in LazyFx.g("WorldKin").lines_of(p):
		if not String(l).begins_with("Köy bugün sakin"):
			o.append(l)
	o.append(dream_line(p))
	for b in ties(p):
		var q: Dictionary = b[0]
		var qn = _first(String(q["name"]))
		var dead = not WorldPeople.alive(q)
		match String(b[1]):
			"hocası":
				o.append((LazyFx.g("Lang").t("%s-sensei artık yok. Öğrettikleri bende yaşıyor.") if dead else LazyFx.g("Lang").t("Hocam %s-sensei. Ne biliyorsam ondan.")) % qn)
			"öğrencisi":
				o.append((LazyFx.g("Lang").t("%s öğrencimdi. Onu koruyamadım.") if dead else LazyFx.g("Lang").t("%s öğrencim; %s. Göz kulak oluyorum.")) % ([qn] if dead else [qn, WorldPeople.RANK_NAMES[clampi(int(q["rank"]), 0, 3)].to_lower()]))
			"rakibi":
				if not dead:
					o.append((LazyFx.g("Lang").t("%s benden önce terfi etti. Uzun sürmeyecek.") if p.get("behind", false) else LazyFx.g("Lang").t("%s ile aramızda bitmeyen bir yarış var.")) % qn)
			_:
				if not dead:
					o.append(LazyFx.g("Lang").t("%s ile kaç göreve çıktık saymadım. Sırtımı ona emanet ederim.") % qn)
	var lg: Array = p.get("log", [])
	if not lg.is_empty():
		# hayat kaydındaki olay Türkçe yazılır: çevirisi yoksa İngilizce oyunda gösterilmez (yarım Türkçe cümle olmasın)
		var ev := String(lg[-1]).trim_suffix(".")
		var evt: String = LazyFx.g("Lang").t(ev)
		if not (LazyFx.g("Lang").is_en() and evt == ev):
			o.append(LazyFx.g("Lang").t("Geçenlerde: %s.") % evt)
	return o.map(func(x): return LazyFx.g("Lang").t(String(x)))   # düz cümleler de çevrilir (İngilizce oyunda Türkçe kalıyordu)


# ====================================================================== kişilik + hedef
## Mizaç doğuştan (kimlikten, sabit): x = atılgan (+) / temkinli (−), y = sıcak (+) / soğuk (−).
static func temper(p: Dictionary) -> Vector2:
	var id = String(p.get("id", "?"))
	return Vector2(_h(id, "atak") * 2.0 - 1.0, _h(id, "sicak") * 2.0 - 1.0)


## Hedef HAYATINDAN çıkar ve hayatıyla değişir (sabit atanmaz):
## intikam (yakınını biri öldürdü) > güç (bağlılığı düşük + hırslı) > rakip (geride kaldı) > aile (eşi / küçük çocuğu var)
## > kage (köyünün en güçlülerinden, bağlı, jōnin) > hoca (öğrencisi var) > klan (klanlı, atılgan) > usta (hırslı) > köy
static func dream(p: Dictionary) -> String:
	if p.is_empty():
		return "koy"
	var rank = int(p["rank"])
	var loyal = int(p.get("loyalty", 60))
	var tm = temper(p)
	if String(p.get("vendetta", "")) != "" or String(p.get("foe_of_player", "")) != "":
		return "intikam"
	if p.get("grief", false) and tm.x > 0.2:
		return "intikam"
	if loyal < 35 and tm.y < 0.2:
		return "guc"
	if p.get("behind", false):
		return "rakip"
	if not LazyFx.g("WorldKin").kids_of(p).is_empty() or (not LazyFx.g("WorldKin").spouse_of(p).is_empty() and tm.x < 0.0):
		return "aile"
	if rank >= 2 and loyal >= 60 and top_of_village(p) and tm.x > -0.3:
		return "kage"
	if not (p.get("students", []) as Array).is_empty():
		return "hoca"
	if String(p.get("clan", "")) != "" and tm.x > 0.1:
		return "klan"
	var lr: Array = WorldPeople.RANK_LV[rank]
	if rank < 3 and float(p["level"]) < (float(lr[0]) + float(lr[1])) * 0.5:
		return "usta"
	return "koy"


## Köyünün en güçlü üç ninjasından biri mi
static func top_of_village(p: Dictionary) -> bool:
	var lv = int(p["level"])
	var above = 0
	for q in WorldPeople.all().values():
		if String(q["village"]) == String(p["village"]) and _free(q) and int(q["level"]) > lv:
			above += 1
			if above >= 3:
				return false
	return true


## Hedefi kendi ağzından
static func dream_line(p: Dictionary) -> String:
	var tm = temper(p)
	var warm = tm.y > 0.0
	match dream(p):
		"intikam":
			var who = String(p.get("vendetta", p.get("foe_of_player", "")))
			if who != "":
				return "%s hesabı kapanmadan rahat uyumam." % LazyFx.g("WorldNews").sfx(who, "in")
			return "Kaybettiğimin hesabını soracağım. Kimden olursa."
		"guc":
			return "Köyün kuralları güçsüzler için. Ben daha fazlasını istiyorum."
		"rakip":
			var rv = WorldPeople.get_p(String(p.get("rival", "")))
			return "%s geçeceğim. Başka hiçbir şey umurumda değil." % (LazyFx.g("WorldNews").sfx(_first(String(rv["name"])), "i") if not rv.is_empty() else "Onu")
		"aile":
			return "Eve sağ dönmek... benim tek hedefim bu." if warm else "Ailem var. Gereksiz risk almam."
		"kage":
			return "Bir gün %s şapkasını ben takacağım. Köy bunu görecek." % Progress.kage_title(String(p["village"]))
		"hoca":
			return "Öğrencilerim beni geçsin; başka bir şey istemem." if warm else "Öğrencilerim hayatta kalmayı öğrenecek. Gerisi onların işi."
		"klan":
			return "%s adını bu köyün en tepesine yazdıracağım." % ClanWorld.clan_name(String(p["clan"]))
		"usta":
			return "%s olacağım. Sonra bir üstü." % WorldPeople.RANK_NAMES[clampi(int(p["rank"]) + 1, 0, 3)]
	return "Köy ayakta kalsın, benim için yeter." if warm else "Görev neyse onu yaparım. Fazlasını sorma."


## Hedef değiştiyse hayatına yazılır (dakikalık turda)
static func _dream_pass(p: Dictionary) -> void:
	var d = dream(p)
	var old = String(p.get("dream", ""))
	if d == old:
		return
	p["dream"] = d
	if old == "":
		return
	var txt = {"intikam": "İçine intikam düştü", "guc": "Köyün kurallarını sorgulamaya başladı", "rakip": "Tek derdi rakibini geçmek oldu", "aile": "Artık ailesi için yaşıyor",
		"kage": "Gözünü Kage koltuğuna dikti", "hoca": "Kendini öğrencilerine adadı", "klan": "Klanının adını yüceltmeye ant içti", "usta": "Bir üst rütbeye kilitlendi", "koy": "Sakinleşti; köyüne hizmet ediyor"}
	WorldPeople.log_event(p, String(txt.get(d, "Yolunu değiştirdi")))


# ====================================================================== seni tanırlar
## Bu kişinin SANA bakışı (yaşananlardan): {"k", "line", "act"} — act: "bow" eğilir, "turn" sırtını döner, "" yalnız söz.
## Sıra: kan davası > seni kurtaran / yakınını kurtardığın / bandını getirdiğin > Kage'si olduğun > rütbe farkı > yabancı köy
static func regard(p: Dictionary) -> Dictionary:
	if p.is_empty() or Game.profile.is_empty():
		return {}
	var me = String(Game.profile.get("name", ""))
	var mine = {"eşi": "eşimi", "oğlu": "oğlumu", "kızı": "kızımı", "babası": "babamı", "annesi": "annemi", "kardeşi": "kardeşimi"}
	if String(p.get("vendetta", "")) != "":
		return {"k": "nefret", "act": "turn", "line": "%s... %s kanı elinde. Benimle konuşma." % [me, LazyFx.g("WorldNews").sfx(String(p["vendetta"]), "in")]}
	var cl = WorldPeople.get_p(String(p.get("close", "")))
	if not cl.is_empty() and cl.get("slain_by_player", false):
		return {"k": "nefret", "act": "turn", "line": "%s senin elinden öldü. Yüzüne bakmam." % String(cl["name"])}
	if String(p.get("foe_of_player", "")) != "":
		return {"k": "nefret", "act": "turn", "line": "%s senin elinden öldü. Bunu unutmayacağım." % String(p["foe_of_player"])}
	if Orgs.is_rogue():
		return {}   # kaçaksın: köy ninjasının tepkisi zaten ayrı (korku / saldırı)
	if p.get("saved_by_player", false):
		return {"k": "minnet", "act": "bow", "line": "%s! Kayıpken beni sen getirdin. Hayatımı sana borçluyum." % me}
	for r in LazyFx.g("WorldKin").relatives(p):
		var q: Dictionary = r[0]
		if q.get("saved_by_player", false) and WorldPeople.alive(q):
			return {"k": "minnet", "act": "bow", "line": "%s sağ getiren sensin. Ailemiz bunu unutmaz." % String(mine.get(String(r[1]), "yakınımı")).capitalize()}
	if p.get("band_by_player", false):
		return {"k": "minnet", "act": "bow", "line": "O alın bandını bana sen getirdin. Onunla vedalaşabildim. Sağ ol."}
	var vid = String(p["village"])
	var home = vid == Progress.home()
	if home and Kage.is_kage():
		return {"k": "kage", "act": "bow", "line": "%s-sama." % Progress.kage_title(vid)}
	if not home:
		return {"k": "yabanci", "act": "", "line": "%s ninjası değilsin. Burada misafirsin; ona göre davran." % WorldPeople.vname(vid).replace("gakure", "")}
	var mine_rank = int(Game.profile.get("rank", 0))
	var his = int(p["rank"]) + 1
	if mine_rank > his:
		return {"k": "ust", "act": "bow", "line": "%s-san. Kolay gelsin." % me}
	if mine_rank < his:
		return {"k": "ast", "act": "", "line": _by_temper(p, "%s, antrenmanı aksatma. İyi gidiyorsun.", "%s. Ayağıma dolanma.", "%s! Hazır olunca söyle, bir tur atarız.", "%s. Görevde başını belaya sokma.") % me}
	if dream(p) == "kage" or dream(p) == "rakip":
		return {"k": "denk", "act": "", "line": "%s. Sen de yükseliyorsun... gözüm üstünde." % me}
	return {"k": "denk", "act": "", "line": _by_temper(p, "Selam %s. Bugün nasılsın?", "%s.", "%s! Bir gün seninle bir tur atalım.", "%s, bugün nöbet kimde biliyor musun?") % me}


## Mizaca göre söz: sıcak, soğuk, atılgan, temkinli (baskın olan yön)
static func _by_temper(p: Dictionary, warm: String, cold: String, bold: String, careful: String) -> String:
	var tm = temper(p)
	if absf(tm.y) >= absf(tm.x):
		return warm if tm.y > 0.0 else cold
	return bold if tm.x > 0.0 else careful


static func regard_node(n: Node) -> Dictionary:
	return regard(WorldPeople.get_p(String(n.get_meta("world_person", ""))))


# ====================================================================== tanışma (Friends ile köprü)
static func friend_of(wid: String) -> String:
	if wid == "":
		return ""
	var fs = LazyFx.g("Friends").all()
	for id in fs:
		if String(fs[id].get("wid", "")) == wid:
			return String(id)
	return ""


## "Kendini tanıt": dünya ninjası gerçek kimliğiyle tanıdığın olur (adı, klanı, gözü, rütbesi, ailesi kayıttan)
static func meet(v: Node, silent := false) -> void:
	var p = WorldPeople.get_p(String(v.get_meta("world_person", "")))
	if p.is_empty():
		return
	var keep_site = v.has_meta("site_key")
	if keep_site:
		v.remove_meta("site_key")   # sabit yere bağlanmaz: günü neredeyse orada olur
	LazyFx.g("Friends")._meet(v, String(p["name"]), silent)
	var fid = String(v.get_meta("friend_id", ""))
	var fs = LazyFx.g("Friends").all()
	if fid == "" or not fs.has(fid):
		return
	var f: Dictionary = fs[fid]
	f["wid"] = String(p["id"])
	f["clan"] = String(p["clan"])
	f["eye"] = (p.get("eye", [0, 0]) as Array).duplicate()
	f["rank"] = clampi(int(p["rank"]), 0, 3)   # Elit Jōnin (3) korunur (oyuncu bildirimi: tanışınca jōnin'e iniyordu)
	f["element"] = String((p["els"] as Array)[0])
	f["village"] = String(p["village"])
	f["born_t"] = Aging.aclock() - Aging.person_years(p) * Aging.YEAR
	f["title"] = ("%s klanı" % ClanWorld.clan_name(String(p["clan"]))) if String(p["clan"]) != "" else "%s ninjası" % WorldPeople.vname(String(p["village"]))
	var fam = []
	for r in LazyFx.g("WorldKin").relatives(p):
		var q: Dictionary = r[0]
		fam.append({"rel": String(r[1]).capitalize(), "name": String(q["name"]), "alive": WorldPeople.alive(q)})
	f["family"] = fam
	LazyFx.g("Friends").tag(v)


## Dünyadaki kişi öldü / kaçtı: tanıdığınsa haberi sana da gelir
static func on_death(p: Dictionary, why: String) -> void:
	_bond_death(p)
	var kv = String(p.get("kage", ""))
	if kv != "":
		p.erase("kage")
		Kage.succeed(kv, "öldü")   # Kage olan gerçek kişi öldü: köy halef seçer
	var fid = friend_of(String(p["id"]))
	if fid == "":
		return
	var f: Dictionary = LazyFx.g("Friends").all()[fid]
	if String(f.get("status", "")) != "":
		return
	f["status"] = "öldü"
	f["party"] = false
	f["news"] = why
	Hud.msg("Acı haber: tanıdığın %s öldü. (%s)" % [String(p["name"]), why], Color(1, 0.6, 0.55), 8.0)


# ====================================================================== büyük olaylar: gerçek ninjalar
## Chūnin Sınavı'na girecek gerçek genin takımları: önce aynı hocanın öğrencileri, sonra aynı köyün kalan geninleri (üçer)
static func exam_teams() -> Array:
	if not WorldPeople.data().get("init", false):
		return []
	var by_s := {}
	var rest := {}
	for p in WorldPeople.all().values():
		if not _free(p) or int(p["rank"]) != 0 or away(p) or hurt(p):
			continue
		var s = WorldPeople.get_p(String(p.get("sensei", "")))
		if not s.is_empty() and _free(s):
			if not by_s.has(s["id"]):
				by_s[s["id"]] = []
			by_s[s["id"]].append(p)
		else:
			var v = String(p["village"])
			if not rest.has(v):
				rest[v] = []
			rest[v].append(p)
	var teams = []
	for sid in by_s:
		var a: Array = by_s[sid]
		while a.size() >= 3:
			teams.append([a.pop_back(), a.pop_back(), a.pop_back()])
		for q in a:
			var v = String(q["village"])
			if not rest.has(v):
				rest[v] = []
			rest[v].append(q)
	for v in rest:
		var a: Array = rest[v]
		while a.size() >= 3:
			teams.append([a.pop_back(), a.pop_back(), a.pop_back()])
	teams.shuffle()
	return teams


## Sınav sonucu kişinin hayatına yazılır; terfi eden gerçekten chūnin olur
static func exam_result(id: String, promoted: bool, finalist: bool, host: String) -> void:
	var p = WorldPeople.get_p(id)
	if p.is_empty() or not _free(p):
		return
	var vn = String(Game.village(host).get("name", host))
	var beaten = p.get("exam_out", false)
	p.erase("exam_out")
	if promoted and int(p["rank"]) == 0:
		p["rank"] = 1
		p["level"] = maxi(int(p["level"]), int(WorldPeople.RANK_LV[1][0]))
		WorldPeople.log_event(p, "%s'deki Chūnin Sınavı'nda jüriyi etkiledi; Chūnin oldu" % vn)
		p["look"] = WorldPeople._make_look_keep(p)
		WorldPeople._learn(p)
		on_promote(p)
	elif finalist:
		WorldPeople.log_event(p, "%s'deki Chūnin Sınavı'nda finale kaldı ama terfi edemedi" % vn)
	elif not beaten:
		WorldPeople.log_event(p, "%s'deki Chūnin Sınavı'nda elendi" % vn)


## Sınavda oyuncuya yenildi
static func exam_beaten(id: String) -> void:
	var p = WorldPeople.get_p(id)
	if p.is_empty() or not _free(p):
		return
	p["exam_out"] = true
	WorldPeople.log_event(p, "Chūnin Sınavı'nda %s yenildi" % LazyFx.g("WorldNews").sfx(String(Game.profile.get("name", "bir genin")), "e"))


## Baskına / savunmaya çıkacak gerçek ninjalar (chūnin ve üstü; köyün en çok yarısı gider). En güçlüsü başta: komutan.
static func war_party(vid: String, n: int, street := true) -> Array:
	if not WorldPeople.data().get("init", false):
		return []
	var pool = WorldPeople.all().values().filter(func(p): return String(p["village"]) == vid and _free(p) and int(p["rank"]) >= 1 and not away(p) and not hurt(p) and (street or staged(String(p["id"])) == null))
	pool = pool.filter(func(p): var on = WorldPeople._active.get(String(p["id"])); return not (on is WeakRef and on.get_ref() != null))
	pool.shuffle()
	pool = pool.slice(0, mini(n, int(ceil(pool.size() * 0.5))))
	pool.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	return pool


## Köyün yeni Kage'si kim olur: jōnin ve üstü; Güç + hedefi Kage olmak + köyün güçlü klanından olmak + bağlılık
static func kage_candidate(vid: String) -> Dictionary:
	if not WorldPeople.data().get("init", false):
		return {}
	var strong: Array = LazyFx.g("KageArts").STRONG.get(vid, [])
	var best := {}
	var bs = -1.0
	for p in WorldPeople.all().values():
		if String(p["village"]) != vid or not _free(p) or int(p["rank"]) < 2 or away(p):
			continue
		var sc = float(p["level"]) + (30.0 if dream(p) == "kage" else 0.0) + (25.0 if String(p["clan"]) in strong else 0.0) + float(int(p.get("loyalty", 60)) - 60) * 0.4
		if sc > bs:
			bs = sc
			best = p
	return best


## Eski Kage (gerçek kişiyse) şapkayı bırakır ya da ölür
static func kage_leave(vid: String, why: String) -> void:
	for p in WorldPeople.all().values():
		if String(p.get("kage", "")) != vid:
			continue
		p.erase("kage")
		if not WorldPeople.alive(p):
			continue
		var title = Progress.kage_title(vid)
		if "şehit" in why or "suikast" in why or "hastalığa" in why or "öldürüldü" in why:
			WorldPeople._die(p, "%s iken %s" % [title, "savaşta öldürüldü" if "öldürüldü" in why else ("şehit düştü" if "şehit" in why else ("suikaste kurban gitti" if "suikast" in why else "hastalığa yenik düştü"))])
		else:
			WorldPeople.log_event(p, "%s şapkasını bıraktı" % title)


## Seçilen gerçek kişi Kage olur
static func kage_take(p: Dictionary, vid: String) -> void:
	p["kage"] = vid
	p.erase("run")
	WorldPeople.log_event(p, "%s oldu" % Progress.kage_title(vid))
	for q in WorldPeople.all().values():
		if String(q["village"]) == vid and _free(q) and dream(q) == "kage" and q != p:
			WorldPeople.log_event(q, "Şapka %s gitti; hayali bir kez daha ertelendi" % LazyFx.g("WorldNews").sfx(String(p["name"]), "e"))
	for b in ties(p):
		if _free(b[0]):
			WorldPeople.log_event(b[0], "%s %s %s oldu" % [String(b[1]).capitalize(), String(p["name"]), Progress.kage_title(vid)])


# ====================================================================== görevler (takımlar)
static func run_of(p: Dictionary) -> Dictionary:
	var id = String(p.get("run", ""))
	if id == "":
		return {}
	for r in D()["runs"]:
		if String(r["id"]) == id:
			return r
	return {}


## Görevin ne olduğu: köyün çevresindeki GERÇEK yerlerden (kamp, harabe, tapınak, komşu köy)
static var _what_at := Vector2.INF   # _what'ın seçtiği görev yeri (harita): takım yalnız köyü ile burası arasındaki hatta görülür
static func _what(vid: String, ri: int) -> String:
	var v = Game.village(vid)
	var c = Vector2(float(v.get("x", 0.0)), float(v.get("y", 0.0)))
	_what_at = c + Vector2.from_angle(randf() * TAU) * (float(v.get("r", 200.0)) + 500.0)   # sınır devriyesi
	var reach = 2500.0 + ri * 1800.0
	var near = Game.pois.filter(func(q): return String(q.get("name", "")) != "" and Vector2(float(q["x"]), float(q["y"])).distance_to(c) < reach)
	var others = (Game.world_info.get("villages", []) as Array).filter(func(o): return String(o["id"]) != vid)
	others.sort_custom(func(a, b): return Vector2(a["x"], a["y"]).distance_to(c) < Vector2(b["x"], b["y"]).distance_to(c))
	var r = randf()
	if not near.is_empty() and r < 0.6:
		var q: Dictionary = near.pick_random()
		var nm = String(q["name"])
		_what_at = Vector2(float(q["x"]), float(q["y"]))
		match String(q.get("t", "")):
			"camp", "bandit":
				return "%s baskını" % nm
			"ruin":
				return "%s keşfi" % nm
			"shrine", "monument":
				return "%s nöbeti" % nm
			"onsen":
				return "%s yolunda yolcu koruma" % nm
		return "%s çevresinde keşif" % nm
	if not others.is_empty():
		var o: Dictionary = others[randi() % mini(3, others.size())]
		var on = String(o.get("name", o["id"]))
		_what_at = Vector2(float(o["x"]), float(o["y"]))
		return ["%s yolunda kervan eskortu", "%s köyüne mühürlü mektup", "%s sınırında devriye", "%s yönünde kaçak takibi"][clampi(ri + randi() % 2 - 1, 0, 3)] % on
	return "sınır devriyesi"


## Köy bir takım çıkarır: lider + yakın bağı + boşta olanlar (genin yalnız gitmez). Dönen: takım kaydı ya da boş
static func dispatch(vid: String, force := false) -> Dictionary:
	var pool = WorldPeople.all().values().filter(func(p): return String(p["village"]) == vid and _free(p) and not away(p) and not hurt(p) and (force or staged(String(p["id"])) == null))
	var leads = pool.filter(func(p): return int(p["rank"]) >= 1)
	if leads.is_empty():
		return {}
	var lead: Dictionary = leads.pick_random()
	var team = [lead]
	for q in _bonds(lead):
		if q in pool and not q in team and team.size() < 3 and randf() < 0.7:
			team.append(q)
	var rest = pool.filter(func(p): return not p in team and int(p["rank"]) <= int(lead["rank"]))
	rest.shuffle()
	var want = 3 if int(lead["rank"]) < 3 else randi_range(1, 3)   # elit jōnin tek başına da gider
	for q in rest:
		if team.size() >= want:
			break
		team.append(q)
	if team.size() < 2 and int(lead["rank"]) < 2:
		return {}
	var avg = 0.0
	for q in team:
		avg += float(q["level"]) / team.size()
	var ri = 0 if avg < 35.0 else (1 if avg < 70.0 else (2 if avg < 110.0 else (3 if avg < 150.0 else 4)))
	# liderin mizacı / hedefi: atılgan ve hırslı zoru seçer, ailesi olan ve temkinli kolayı
	var bold = temper(lead).x + (0.5 if dream(lead) in ["kage", "usta", "klan", "rakip", "guc"] else 0.0) - (0.7 if dream(lead) == "aile" else 0.0)
	if ri > 0 and randf() < clampf(0.3 - bold * 0.3, 0.0, 0.7):
		ri -= 1
	elif ri < 4 and bold > 0.6 and randf() < 0.3:
		ri += 1
	var d = D()
	d["seq"] = int(d["seq"]) + 1
	var run = {"id": "r%d" % int(d["seq"]), "vid": vid, "team": team.map(func(q): return String(q["id"])), "rank": RANKS[ri], "ri": ri,
		"what": _what(vid, ri), "dest": [_what_at.x, _what_at.y], "t0": Aging.clock(), "t1": Aging.clock() + 240.0 + ri * 80.0 + randf_range(0.0, 150.0), "need": avg}
	(d["runs"] as Array).append(run)
	for q in team:
		q["run"] = String(run["id"])
	_show(run, true)
	return run


## Takım döndü: sonuç hayatlarına yazılır (başarı, yara, dönmeyen)
static func resolve(run: Dictionary) -> void:
	(D()["runs"] as Array).erase(run)
	var ri = int(run["ri"])
	var team = []
	for id in run["team"]:
		var q = WorldPeople.get_p(String(id))
		if q.is_empty():
			continue
		q.erase("run")
		if _free(q):
			team.append(q)
	if team.is_empty():
		return
	var names = team.map(func(q): return String(q["name"]))
	var back = []
	var lost = []
	for q in team:
		var risk = [0.004, 0.009, 0.016, 0.028, 0.05][ri] * clampf(float(run["need"]) / maxf(8.0, float(q["level"])), 0.5, 2.0)
		var r = randf()
		if r < risk:
			lost.append(q)
			continue
		back.append(q)
		var mates = names.filter(func(n): return n != String(q["name"]))
		var with = (" (%s ile)" % ", ".join(mates)) if not mates.is_empty() else ""
		if r < risk * 4.0 + 0.05:
			q["hurt_t"] = Aging.clock() + randf_range(300.0, 700.0)
			WorldPeople.log_event(q, "%s-rütbe görevden yaralı döndü: %s%s" % [String(run["rank"]), String(run["what"]), with])
		else:
			WorldPeople.log_event(q, "%s-rütbe görevi tamamladı: %s%s" % [String(run["rank"]), String(run["what"]), with])
			var cap = int(WorldPeople.RANK_LV[int(q["rank"])][1]) + 25
			q["level"] = mini(cap, int(q["level"]) + randi_range(1, 2 + ri))
	for q in lost:
		if not LazyFx.g("WorldNews").went_missing(q):
			WorldPeople._die(q, "Bir görevden dönmedi (%s)" % String(run["what"]))
			if String(run["vid"]) == Progress.home() and not back.is_empty():
				LazyFx.g("WorldNews").headline("%s: %s takımı görevden döndü; %s aralarında yok." % [WorldPeople.vname(String(run["vid"])), LazyFx.g("WorldNews").sfx(String(team[0]["name"]), "in"), String(q["name"])], Color(1, 0.6, 0.55))
	for q in back:
		if not q.has("mates"):
			q["mates"] = {}
		for o2 in back:
			if o2 != q:
				q["mates"][String(o2["id"])] = int(q["mates"].get(String(o2["id"]), 0)) + 1
	run["back"] = back.map(func(q): return String(q["id"]))
	if not back.is_empty():
		_show(run, false)


# ====================================================================== her kare (WorldPeople._process çağırır)
static func tick(dt: float) -> void:
	if Game.player == null or Game.profile.is_empty():
		return
	_bubbles()
	_t -= dt
	if _t > 0.0:
		return
	_t = 4.0
	var now = Aging.clock()
	for run in (D()["runs"] as Array).duplicate():
		if now >= float(run["t1"]):
			resolve(run)
	_bond_t -= 4.0
	if _bond_t <= 0.0 and auto:
		_bond_t = 60.0
		bond_pass()
	if auto:
		var nx: Dictionary = D()["next"]
		for v in Game.world_info.get("villages", []):
			var vid = String(v["id"])
			var major = vid in WorldPeople.MAJOR
			if not major and not vid in WorldPeople.MINOR:
				continue
			if not nx.has(vid):
				nx[vid] = now + randf_range(20.0, 240.0)
			if now < float(nx[vid]):
				continue
			nx[vid] = now + (randf_range(150.0, 320.0) if major else randf_range(420.0, 800.0))
			dispatch(vid)
		_road(4.0)
	# uzaklaşan takım sahneden çekilir (yolculuk kayıtta sürer)
	for g in _groups:
		if (g["nodes"] as Array).is_empty():
			continue
		var ln = (g["nodes"] as Array)[0]
		if not is_instance_valid(ln) or ln.global_position.distance_to(Game.player.global_position) > 115.0:
			for n in g["nodes"]:
				if is_instance_valid(n):
					n.queue_free()
	_groups = _groups.filter(func(g): return g.get("pending", false) or (g["nodes"] as Array).any(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion()))


static func _outdoors() -> bool:
	return Interiors.inst != null and Interiors.inst.inside == "" and not Missions.quiet() and not int(ChuninExam.stage) in [2, 3, 4, 5]


## Köyün kapıları (dünya konumu, surun hemen dışı) — builder ile aynı açı düzeni
static func gates(vid: String) -> Array:
	var v = Game.village(vid)
	var o = []
	if v.is_empty():
		return o
	var c = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var r = (float(v["r"]) - 40.0) if vid == "konoha" else float(v["r"]) * 0.95   # sur çizgisi (bitki örtüsünün sur şeridiyle aynı sayılar)
	for a in v.get("gates", []):
		var ar = deg_to_rad(float(a))
		var q = c + Vector3(sin(ar), 0, -cos(ar)) * (r - 16.0)   # kapının hemen içi (kapı dikmeleri / kanatları yürüyüş hattını kesmesin)
		q.y = Game.ground_height(q.x, q.z)
		o.append(q)
	return o


## Görev masası / Kage binası önü: merkeze yakın nöbetçi noktası (yoksa köy merkezi)
static func hall(vid: String) -> Vector3:
	var v = Game.village(vid)
	var c = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	if vl != null and is_instance_valid(vl):
		var best = Vector3.INF
		for s in vl.sites.get(vid, []):
			if String(s["type"]) == "guard" and (s["pos"] as Vector3).distance_to(c) < float(v["r"]) * 0.5:
				if best == Vector3.INF or (s["pos"] as Vector3).distance_to(c) < best.distance_to(c):
					best = s["pos"]
		if best != Vector3.INF:
			return best
	return Missions.open_ground(c, 30.0)


## Takımın çıkışı / dönüşü: oyuncu o köydeyse sokaktan geçerler (kapıya ya da görev masasına yürürler)
static func _show(run: Dictionary, leaving: bool) -> Array:
	if vl == null or not is_instance_valid(vl) or Game.player == null or not _outdoors():
		return []
	var vid = String(run["vid"])
	var pp = Game.player.global_position
	if village_of(pp) != vid:
		return []
	var gs = gates(vid)
	if gs.is_empty():
		return []
	# takımın gerçek yolu: görev masası <-> kapı (kapı görevin kimliğine göre; oyuncuya en yakın kapı değil). Eskiden yol
	# oyuncunun yanından geçecek şekilde oyuncunun 30-56 m çevresinden başlatılıyordu: her takım oyuncunun sokağına yığılıyordu.
	var gate: Vector3 = gs[absi(String(run["id"]).hash()) % gs.size()]
	var hv: Vector3 = hall(vid)
	var to: Vector3 = gate if leaving else hv
	var start: Vector3 = hv if leaving else gate
	# yolun oyuncuya en yakın noktası; 120 m'den uzaksa takım başka yerden geçer (sahnelenmez, kayıtta sürer)
	var seg = to - start
	var sl = seg.length()
	var u = clampf((pp - start).dot(seg) / maxf(1.0, sl * sl), 0.0, 1.0)
	var close = start + seg * u
	if Vector2(close.x - pp.x, close.z - pp.z).length() > 120.0:
		return []
	# yürüyüş yönünde biraz geriden başlarlar (yol üstünde, başlangıçtan önce değil); kameranın önünde birden belirmesinler
	var cam = Game.player.get_viewport().get_camera_3d()
	var from = start + seg * maxf(0.0, u - 30.0 / maxf(1.0, sl))
	for k in 4:
		if cam == null or not cam.is_position_in_frustum(from + Vector3.UP) or from.distance_to(pp) > 60.0:
			break
		u = maxf(0.0, u - 25.0 / maxf(1.0, sl))
		from = start + seg * u
	from = Missions.open_ground(from, 8.0)
	from.y = Game.ground_height(from.x, from.z)
	var ids: Array = run["team"] if leaving else run.get("back", [])
	var people = []
	for id in ids:
		var q = WorldPeople.get_p(String(id))
		if not q.is_empty() and WorldPeople.alive(q) and staged(String(id)) == null:
			people.append(q)
	if people.is_empty():
		return []
	var line = ""
	if leaving:
		line = "%s-rütbe görev: %s. Gidiyoruz." % [String(run["rank"]), String(run["what"])]
	elif people.any(func(q): return hurt(q)):
		line = "Döndük... Önce hastaneye."
	elif (run["team"] as Array).size() > people.size():
		line = "Döndük. Hepimiz değil."
	else:
		line = "Görev tamam. Rapor verip dinleneceğiz."
	return stage_team(people, from, to, line, people.any(func(q): return hurt(q)) and not leaving)


## Takımı sahneye koy: lider hedefe yürür, diğerleri arkasında; varınca kaybolurlar
static func stage_team(people: Array, from: Vector3, to: Vector3, line: String, slow := false) -> Array:
	var nodes = []
	var grp = {"nodes": nodes, "line": line, "said": false, "pending": true}
	_groups.append(grp)
	_stage_async(people, from, to, slow, grp)
	return nodes


## Üyeler ayrı karelerde, yüzü / saçı arka planda hazırlandıktan sonra sahneye girer (eskiden takımın tümü tek karede
## kuruluyordu: 250-460 ms donma).
static func _stage_async(people: Array, from: Vector3, to: Vector3, slow: bool, grp: Dictionary) -> void:
	var nodes: Array = grp["nodes"]
	var lead: Node3D = null
	for i in people.size():
		var q: Dictionary = people[i]
		var ex = dress(q, "takim")
		ex["speed"] = 2.1 if slow else 3.3
		if is_instance_valid(vl):
			await CharacterModel.ready_turn(vl, ex.get("look_extra", {}))
		if not is_instance_valid(vl):
			break
		var at = from + Vector3(0.9 * (i % 2 * 2 - 1) * (1 if i > 0 else 0), 0, 1.2 * i)
		if is_instance_valid(lead):
			at = lead.global_position + Vector3(0.9 * (i % 2 * 2 - 1), 0, 1.2 * i)   # lider yürümeye başladı: arkasında doğar
			at.y = Game.ground_height(at.x, at.z)
		var n = vl._villager("team", at, vl.street_cache.get(village_of(from), []), ex)
		if n == null:
			continue
		vl.npcs.erase(n)
		on_stage(q, n, "takim")
		if not is_instance_valid(lead):
			lead = n
			n.dest = to
		else:
			n.follow = lead
			n.follow_off = Vector3(0.85 * (i % 2 * 2 - 1), 0, 0.9 + 0.5 * i)
		nodes.append(n)
	grp["pending"] = false


## Kaçak oyuncu: yoldaki köy takımı çizik alın bandını görünce sözü bırakıp saldırır (gerçek kişiler, kendi güçleriyle).
## Dostların saldırmaz; görev / sınav sırasında araya girilmez.
static func clear_near(pos: Vector3, r: float) -> void:
	for g in _groups:
		var near = false
		for n in g["nodes"]:
			if is_instance_valid(n) and n.global_position.distance_to(pos) < r:
				near = true
		if near:
			g["alarm"] = true   # sen baygınken geçip gittiler
			for n in g["nodes"]:
				if is_instance_valid(n):
					n.queue_free()
	_road_t = maxf(_road_t, 240.0)


static func _rogue_alarm(g: Dictionary) -> void:
	if g.get("alarm", false) or not Orgs.is_rogue() or Missions.quiet() or Game.player.hp <= 0.0:
		return
	var seen = false
	# gerçekten görmeli: arada duvar / kaya yoksa; sinerek (Lay Low) geçen ancak çok yakından fark edilir (2026-12-10 kullanıcı:
	# "elleriyle koymuş gibi bulurlarsa ben nasıl stealth yapacam")
	var AW = LazyFx.g("Awareness")
	var rr := 22.0 * (0.4 if bool(Game.player.get("lay_low")) else 1.0)
	for n in g["nodes"]:
		if is_instance_valid(n) and n.global_position.distance_to(Game.player.global_position) < rr and AW._sees(n, Game.player):
			seen = true
			break
	if not seen:
		return
	AW.mark_pursuit()
	g["alarm"] = true
	g["said"] = true
	var first = true
	for n in g["nodes"]:
		if not is_instance_valid(n) or n.has_meta("friend_id"):
			continue
		var q = WorldPeople.get_p(String(n.get_meta("world_person", "")))
		if q.is_empty() or not WorldPeople.alive(q):
			continue
		if first:
			first = false
			n.say(["Çizik alın bandı... Bu bir kaçak! Saldırın!", "Bingo Kitabı'ndaki yüz! Kaçırmayın!", "Kaçak ninja! Köy adına, dur orada!"].pick_random(), 3.0)
		var a = WorldPeople.arch_of(q)
		a["respawn"] = false
		var at: Vector3 = n.global_position
		var e = Enemy.new()
		e.setup(a)
		e.adopt_model(n)
		Game.player.get_tree().current_scene.add_child(e)
		at.y = Game.ground_height(at.x, at.z)
		e.global_position = at
		e.home = at
		e.team = "enemy"
		e.set_meta("faction", String(q["village"]))
		e.target = Game.player
		_stage.erase(String(q["id"]))
		n.queue_free()


static func _bubbles() -> void:
	if Game.player == null:
		return
	for g in _groups:
		_rogue_alarm(g)
		if g["said"]:
			continue
		if (g["nodes"] as Array).is_empty():
			continue
		var n = (g["nodes"] as Array)[0]
		if is_instance_valid(n) and n.global_position.distance_to(Game.player.global_position) < 16.0:
			g["said"] = true
			n.say(String(g["line"]), 4.0)


## Yolda: görevdeki bir takımla karşılaşma (en yakın köyün sahadaki takımı; köyüne doğru ya da köyünden uzağa yürür)
static func _road(dt: float) -> void:
	_road_t -= dt
	if _road_t > 0.0 or vl == null or not is_instance_valid(vl) or not _outdoors():
		return
	var pp = Game.player.global_position
	if village_of(pp) != "" or Game.player.hp <= 0.0 or Game.player.get("scene_hold"):
		return
	_road_t = 30.0
	if Orgs.is_rogue() and LazyFx.g("Awareness").pursuit_busy():
		return   # kaçakken: peşindeki ekip sahnedeyken yol takımı (seni görünce saldıracak) üst üste gelmez
	var pm = Game.to_map(pp)
	var best = {}
	var bd = ROAD_NEAR
	for run in D()["runs"]:
		var d = _run_dist(run, pm)
		if d < bd:
			bd = d
			best = run
	if best.is_empty() or randf() > 0.35:
		return
	if not road_meet(best).is_empty():
		_road_t = randf_range(360.0, 600.0)


## Takım gerçekte köyü ile görev yeri arasındaki hatta (Discord 2026-12-06 sunakoyu.png: oyuncuya en yakın köyün takımı oyuncunun
## önünde doğuyordu; Konoha takımı Suna çölünün ortasında). Görev yeri kaydı olmayan eski takım: köyünün 900 m çevresinde.
const ROAD_NEAR := 260.0
static func _run_line(run: Dictionary) -> Array:
	var v = Game.village(String(run["vid"]))
	if v.is_empty():
		return []
	var a := Vector2(float(v["x"]), float(v["y"]))
	if not run.has("dest"):
		return [a, a, float(v.get("r", 200.0)) + 900.0]
	return [a, Vector2(float(run["dest"][0]), float(run["dest"][1])), 0.0]


static func _run_dist(run: Dictionary, pm: Vector2) -> float:
	var ln := _run_line(run)
	if ln.is_empty():
		return INF
	var q := Geometry2D.get_closest_point_to_segment(pm, ln[0], ln[1])
	return maxf(0.0, pm.distance_to(q) - float(ln[2]))


static func road_meet(run: Dictionary) -> Array:
	var pl = Game.player
	var pp = pl.global_position
	var people = []
	for id in run["team"]:
		var q = WorldPeople.get_p(String(id))
		if not q.is_empty() and _free(q) and staged(String(id)) == null:
			people.append(q)
	if people.is_empty():
		return []
	var v = Game.village(String(run["vid"]))
	var home = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var out = float(run["t1"]) - Aging.clock() > (float(run["t1"]) - float(run["t0"])) * 0.5   # ilk yarı: gidiyorlar
	var fwd: Vector3 = pl.face_dir() if pl.has_method("face_dir") else Vector3.FORWARD
	var from = Missions.open_ground(pp + fwd.rotated(Vector3.UP, randf_range(-0.5, 0.5)) * randf_range(44.0, 58.0), 16.0)
	var ln := _run_line(run)
	var dir = (home - from)
	if not ln.is_empty() and float(ln[2]) == 0.0 and (ln[0] as Vector2).distance_to(ln[1]) > 1.0:
		# hattın üstünde, oyuncuya en yakın noktanın biraz ilerisinde (gidişte görev yerine, dönüşte köye doğru)
		var a2: Vector2 = ln[0]
		var b2: Vector2 = ln[1]
		var q2 := Geometry2D.get_closest_point_to_segment(Game.to_map(pp), a2, b2)
		var u := (b2 - a2).normalized() * (1.0 if out else -1.0)
		q2 -= u * 60.0   # takım oyuncuya doğru gelir
		from = Missions.open_ground(Game.from_map(q2), 16.0)
		dir = Game.from_map(q2 + u * 10.0) - Game.from_map(q2)
		dir.y = 0
		dir = dir.normalized()
		var to2 = from + dir * 260.0
		var line2 = ("%s-rütbe görev: %s. Yolumuz uzun." if out else "%s-rütbe görev bitti (%s). Köye dönüyoruz.") % [String(run["rank"]), String(run["what"])]
		return stage_team(people, from, to2, line2)
	dir.y = 0
	dir = dir.normalized() * (-1.0 if out else 1.0)
	var to = from + dir * 260.0
	var line = ("%s-rütbe görev: %s. Yolumuz uzun." if out else "%s-rütbe görev bitti (%s). Köye dönüyoruz.") % [String(run["rank"]), String(run["what"])]
	return stage_team(people, from, to, line)

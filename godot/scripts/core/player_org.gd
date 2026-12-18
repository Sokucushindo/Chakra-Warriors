extends RefCounted
## Kendi örgütün (2026-11-30; kullanıcı istek.png "making your own organization": "amacını biz belirleyelim, alım da amaca göre").
## Evindeki ya da kaçak sığınağındaki masada [F] Örgüt masası. Kurarken amacı seçersin; aday havuzu, gelir ve örgütün dünyada
## yaptığı iş amaca göre değişir. Üyeler dünyanın gerçek ninjalarıdır (WorldPeople, porg bayrağı): ölürler, ihanet edebilirler,
## Akatsuki onları alamaz. Örgüt yokken güçlü bir kaçak isen Akatsuki'yi de buradan kurabilirsin.
const GOALS := {
	"yohei": {"name": "Yōheidan", "desc": "Paralı askerler: güçlü kaçakları toplar, sözleşmeli işlerden para kazanır.", "min": 60},
	"kariudo": {"name": "Bijū Kariudo", "desc": "Kuyruklu canavar avcıları: takımlar canavar avlar; yakalanan canavar senin mühür kabına gelir.", "min": 90},
	"kakurega": {"name": "Kakurega", "desc": "Sığınak: kovalanan kaçakları korur; üye bulmak kolay ama güçleri düşük. Başındaki ödül yavaşça söner.", "min": 0},
	"kekkei": {"name": "Kekkei no Mori", "desc": "Kan soyu koruyucuları: kekkei genkai ve dōjutsu taşıyanları toplar, avlanan kan soylarını kurtarır.", "min": 30},
	"joho": {"name": "Kage no Me", "desc": "Bilgi ağı: algılayıcı ve casus klanlarını toplar; köylerin sırları, Akatsuki'nin hareketleri sana gelir, bilgi satar.", "min": 30},
	"kakumei": {"name": "Kakumei", "desc": "İhtilal: seçtiğin bir köyün Kage'sini devirmek için güç toplar.", "min": 70},
}
const SENSE := ["yamanaka", "aburame", "hyuga", "inuzuka", "nara", "kurama", "uchiha"]
const MAX := 10
const TICK := 300.0   # gerçek sn: örgütün bir "günü"

static var _t := 60.0


static func D() -> Dictionary:
	return Game.profile.get("porg", {})


static func exists() -> bool:
	return not Game.profile.is_empty() and not D().is_empty()


static func L():
	return LazyFx.g("Lang")


static func members() -> Array:
	var out := []
	for id in D().get("members", []):
		var p: Dictionary = WorldPeople.get_p(String(id))
		if not p.is_empty() and WorldPeople.alive(p):
			out.append(p)
	return out


# ------------------------------------------------------------------ forma
## Örgüt forması (2026-11-30 kullanıcı: "örgütü kurunca herkesin aynı giyeceği kıyafeti seçebilelim"). Kanonda örgütün tek
## kıyafeti vardır (Akatsuki pelerini, Kara Ajan Ne'nin zırhı, Otogakure'nin mor kuşağı). Pano "Forma" sekmesinde set + üst / alt
## rengi seçilir; üyeler (WorldPeople.look_of, porg) giyer, oyuncu "Ben de giyeyim" ile set yuvasına alır.
## Boya oyunun set boyası (set_dye: SetEl üst / alt rengi çevirir): ayrı giydirme yolu yok.
const UNI_COLORS := [["Setin kendi rengi", null], ["Gece siyahı", Color(0.07, 0.07, 0.09)], ["Lacivert", Color(0.1, 0.12, 0.26)],
	["Kan kırmızısı", Color(0.55, 0.06, 0.08)], ["Kül grisi", Color(0.38, 0.38, 0.4)], ["Kemik beyazı", Color(0.88, 0.86, 0.8)],
	["Orman yeşili", Color(0.13, 0.3, 0.16)], ["Gece moru", Color(0.28, 0.14, 0.38)], ["Toprak kahvesi", Color(0.32, 0.21, 0.12)],
	["Çöl kumu", Color(0.72, 0.6, 0.4)], ["Deniz mavisi", Color(0.12, 0.35, 0.55)], ["Kızıl turuncu", Color(0.85, 0.35, 0.1)], ["Altın", Color(0.78, 0.6, 0.2)]]
static var _sets: Array = []


## Seçilebilen setler: YALNIZ sahip olduğun setler (2026-12-09 kullanıcı: "sahip olunmayan kıyafeti organizasyon kısmından
## giyebiliyoruz, oyunun kıyafet mantığını bozuyor"). Elle yapılmış, klana / cinsiyete bağlı olmayan setler; şu anki forma listede kalır.
static func uniform_sets() -> Array:
	var G = LazyFx.g("Gear")
	var out: Array = []
	var cur := String(uniform().get("set", ""))
	var ids: Array = G.owned_ids(Game.profile)
	if cur != "":
		ids.append(cur)
	for id in ids:
		if id in out or String(G.item(id).get("slot", "")) != "set":
			continue
		if id == cur or (CharacterModel.SetEl.has(id) and G.clan_req(id) == "" and String(G.item(id).get("sex", "")) == "" and not G.REMOVED_SETS.has(id)):
			out.append(id)
	out.sort()
	return out


static func uniform() -> Dictionary:
	return D().get("uni", {})


static func _hex(c) -> String:
	return "" if c == null else (c as Color).to_html(false)


## Bir görünüşe örgüt formasını giydirir (saç / yüz / yaş kalır)
static func dress(lk: Dictionary, u := {}) -> Dictionary:
	if u.is_empty():
		u = uniform()
	var sid := String(u.get("set", ""))
	if sid == "" or LazyFx.g("Gear").item(sid).is_empty():
		return lk
	var out: Dictionary = LazyFx.g("Outfits").wear_set(lk, sid)
	out["set_dye"] = [String(u.get("c1", "")), String(u.get("c2", ""))]
	out["keep_hair"] = true
	return out


static func set_uniform(sid: String, c1, c2) -> void:
	D()["uni"] = {"set": sid, "c1": _hex(c1), "c2": _hex(c2)}
	_redress_spawned()
	Hud.msg(L().t("Örgütün forması belirlendi: %s. Üyeler bundan sonra bunu giyer.") % L().t(String(LazyFx.g("Gear").item(sid).get("name", sid))), Color(0.95, 0.8, 0.5), 6.0)


## Forma değişince o an dünyada duran üyeler (kapı nöbetçileri dahil) yeni formayı giyer (2026-12-09 kullanıcı: "dışarıdaki
## korumaların kıyafeti değişmiyor"): görünüş yalnız doğarken kuruluyordu
static func _redress_spawned() -> void:
	if not Game.player:
		return
	for e in Game.player.get_tree().get_nodes_in_group("fighters"):
		if not is_instance_valid(e) or e == Game.player or not (e.get("model") is CharacterModel):
			continue
		var pid := String(e.get_meta("porg_guard", e.get_meta("world_person", "")))
		if pid == "":
			continue
		var wp = WorldPeople.get_p(pid)
		if not (wp is Dictionary) or not wp.get("porg", false):
			continue
		var lk: Dictionary = WorldPeople.look_of(wp)
		var old: CharacterModel = e.model
		var m := CharacterModel.new()
		e.add_child(m)
		m.setup(lk)
		m.scale = old.scale
		m.rotation = old.rotation
		m.position = old.position
		e.model = m
		e.look = lk
		old.queue_free()


## Oyuncu formayı giyer: setin boyalı kopyası set yuvasına (eskiden verilen örgüt forması yenisiyle değişir)
static func wear_uniform() -> void:
	var u := uniform()
	if u.is_empty():
		return
	var G = LazyFx.g("Gear")
	var p: Dictionary = Game.profile
	p["gear"] = (p.get("gear", []) as Array).filter(func(g): return not g.get("porg_uni", false))
	var c1 = Color.html(String(u["c1"])) if String(u.get("c1", "")) != "" else null
	var c2 = Color.html(String(u["c2"])) if String(u.get("c2", "")) != "" else null
	G.grant(p, String(u["set"]), "set", c1, c2, {"dyed_c1": c1 != null, "dyed_c2": c2 != null, "porg_uni": true})
	G.apply_look(p)
	if Game.player:
		Game.player.rebuild_model()
	Hud.msg(L().t("Örgütün formasını giydin."), Color(0.95, 0.8, 0.5), 5.0)


static func power() -> int:
	var s := int(Game.profile.get("level", 1))
	for p in members():
		s += int(p["level"])
	return s


# ------------------------------------------------------------------ masa
static func table() -> void:
	if not exists():
		_found_dialog()
		return
	var d := D()
	var g: Dictionary = GOALS[String(d["goal"])]
	var opts := []
	if members().size() < MAX:
		opts.append({"label": L().t("Yeni üye ara (amaca göre adaylar)"), "cb": _recruit_pick})
	if not members().is_empty():
		opts.append({"label": L().t("Üyeleri gör / çıkar"), "cb": _members_dialog})
	if int(d.get("funds", 0)) > 0:
		opts.append({"label": L().t("Kasadan al (%d Ryō)") % int(d["funds"]), "cb": func():
			Progress.add_ryo(int(d["funds"]))
			d["funds"] = 0
			table()})
	match String(d["goal"]):
		"kariudo":
			opts.append({"label": L().t("Av emri ver"), "cb": _hunt_pick})
		"kakumei":
			var tgt := String(d.get("target", ""))
			if tgt == "":   # hedef düştü: yeni hedef seçilir (kuklası olan köy seçilmez)
				opts.append({"label": L().t("Yeni hedef köy seç"), "cb": func():
					var vo := []
					var pv: Array = puppets().map(func(x): return x[0])
					for v in LazyFx.g("WorldRelations").GREAT:
						if (v == Progress.home() and not Orgs.is_rogue()) or v in pv:
							continue
						var vv: String = v
						vo.append({"label": WorldPeople.vname(vv), "cb": func(): D()["target"] = vv; table()})
					Hud.dialog(String(d["name"]), L().t("Hangi köyün Kage'sini devireceksin?"), vo)})
			else:
				opts.append({"label": L().t("%s'ye saldırı emri ver (güç %d / gereken %d)") % [WorldPeople.vname(tgt), power(), _need(tgt)], "cb": _assault})
	opts.append({"label": L().t("Örgütü dağıt"), "cb": func():
		Hud.dialog(String(d["name"]), L().t("Örgütü dağıtırsan üyeler kendi yoluna gider. Emin misin?"), [
			{"label": L().t("Dağıt"), "cb": dissolve}, {"label": L().t("Vazgeç"), "cb": func(): pass}])})
	var txt: String = L().t("%s — amaç: %s\n%s\nÜye: %d / %d    Toplam güç: %d    Kasa: %d Ryō") % [String(d["name"]), L().t(String(g["name"])), L().t(String(g["desc"])), members().size(), MAX, power(), int(d.get("funds", 0))]
	if String(d["goal"]) == "kakumei" and String(d.get("target", "")) != "":
		txt += "\n" + L().t("Hedef: %s") % WorldPeople.vname(String(d.get("target", "")))
	for pp in puppets():
		txt += "\n" + L().t("Kukla Kage: %s (%s) — günlük haraç %d Ryō") % [String(pp[1]["name"]), WorldPeople.vname(String(pp[0])), TRIBUTE]
	Hud.dialog(String(d["name"]), txt, opts)


static func _found_dialog() -> void:
	var opts := []
	if Orgs.is_rogue() and not WorldAkatsuki.exists() and int(Game.profile.get("level", 1)) >= int(WorldAkatsuki.FOUND_LV * 0.7):
		opts.append({"label": L().t("Akatsuki'yi kur (kızıl bulutlar)"), "tip": L().t("Kanon örgüt: kaçakları yüzüklerle toplar, önce para, sonra kuyruklu canavarlar."), "cb": func(): LazyFx.g("OrgPanel")._aka_hint()})
	for gk in GOALS:
		var g: Dictionary = GOALS[gk]
		var k2: String = gk
		opts.append({"label": L().t(String(g["name"])), "tip": L().t(String(g["desc"])), "cb": func(): _found(k2)})
	Hud.dialog(L().t("Örgüt kur"), L().t("Kendi örgütünü kuracaksın. Amacı ne olacak? Kimleri arayacağın, örgütün dünyada ne yapacağı buna bağlı."), opts)


static func _found(goal: String) -> void:
	if goal == "kakumei":
		var opts := []
		for v in LazyFx.g("WorldRelations").GREAT:
			if v == Progress.home() and not Orgs.is_rogue():
				continue
			var vv: String = v
			opts.append({"label": WorldPeople.vname(vv), "cb": func(): _create(goal, vv)})
		Hud.dialog(L().t("Örgüt kur"), L().t("Hangi köyün Kage'sini devireceksin?"), opts)
		return
	_create(goal, "")


static func _create(goal: String, target: String) -> void:
	Game.profile["porg"] = {"name": String(GOALS[goal]["name"]), "goal": goal, "target": target, "members": [], "funds": 0, "founded": Aging.clock()}
	Journal.add(L().t("%s örgütünü kurdum.") % String(GOALS[goal]["name"]), "milestone")
	Hud.banner(L().t("ÖRGÜT KURULDU"), L().t("%s. Masadan üye aramaya başla.") % String(GOALS[goal]["name"]), Color(0.9, 0.75, 0.4))
	# örgütün sığınağı (Orgs.hideout_pos: köyün dışında harabe / kamp yeri): üyeler orada, masası orada; haritada işaretli
	var hp: Vector3 = Orgs.hideout_pos()
	Game.profile["waypoint"] = [hp.x, hp.y, hp.z, L().t("Örgütün sığınağı")]
	Game.profile["track"] = "waypoint"
	Hud.msg(L().t("Örgütünün sığınağı köyün dışında, haritada işaretlendi. Üyelerin orada toplanır."), Color(0.9, 0.75, 0.4), 7.0)
	table()


# ------------------------------------------------------------------ alım
## Amaca göre aday havuzu: dünyanın gerçek ninjaları
static func candidates() -> Array:
	var d := D()
	var goal := String(d["goal"])
	var minlv: int = int(GOALS[goal]["min"])
	var out := []
	for p in WorldPeople.all().values():
		if not WorldPeople.alive(p) or p.get("missing", false) or p.get("porg", false) or WorldAkatsuki.is_member(p) or String(p.get("kage", "")) != "":
			continue
		if refused(p):
			continue
		if int(p["level"]) < minlv or int(p["level"]) > reach_lv():
			continue   # örgütün ününün yetmediği güçlüler davete kulak asmaz (örgüt büyüdükçe daha güçlüleri gelir)
		var rogue: bool = WorldPeople.is_rogue(p)
		var c := String(p.get("clan", ""))
		var ok := false
		var loyal := int(p.get("loyalty", 50))
		match goal:
			"yohei", "kariudo":
				ok = rogue or loyal < 50   # köyüne bağı zayıf olan da ikna olup kaçabilir (Akatsuki gibi)
			"kakurega":
				ok = rogue or loyal < 35 or p.get("grief", false)
			"kekkei":
				ok = int(ClanWorld.EYE_KIND.get(c, 0)) > 0 or not (p.get("nat", []) as Array).is_empty()
			"joho":
				ok = c in SENSE
			"kakumei":
				ok = rogue or (String(p["village"]) == String(d.get("target", "")) and int(p.get("loyalty", 50)) < 45)
		if ok:
			out.append(p)
	out.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))   # ulaşılabilenlerin en güçlüsü önce
	if goal == "kakurega":
		out.reverse()   # sığınak en çaresizleri arar
	return out.slice(0, 6)


## Örgütün ulaşabildiği en güçlü aday: kurucunun gücü + üye başına büyüme (oyuncu bildirimi: Güç 30'da kurulan örgüte
## hep 190+ adaylar çıkıyordu). Dünya ölçeklenmez, yalnız kimin davete uyacağı örgütün gücüne bağlı.
static func reach_lv() -> int:
	var top := int(Game.profile.get("level", 1))
	for p in members():
		top = maxi(top, int(p["level"]))
	return top + 25 + 12 * members().size()


static func _recruit_pick() -> void:
	var opts := []
	for p in candidates():
		var pid := String(p["id"])
		opts.append({"label": "%s (Güç %d, %s%s)" % [String(p["name"]), int(p["level"]), WorldPeople.vname(String(p["village"])), L().t(", kaçak") if WorldPeople.is_rogue(p) else ""], "cb": func(): _invite(pid)})
	if opts.is_empty():
		Hud.dialog(String(D()["name"]), L().t("Şu an bu amaca uyan ve örgütünün gücüne kulak verecek aday yok (en çok Güç %d). Örgüt büyüdükçe daha güçlüleri gelir; dünya değiştikçe yenileri çıkar.") % reach_lv(), [])
		return
	Hud.dialog(String(D()["name"]), L().t("Kime ulak gönderilsin?"), opts)


## Daveti reddeden aday bir yıl (oyun yılı) yeniden çağrılamaz: "ulak gönder"e art arda basınca zar yeniden atılıyor, reddeden
## eninde sonunda katılıyordu (Discord 2026-12-18)
const REFUSE_T := 450.0
static func refused(p: Dictionary) -> bool:
	return Aging.clock() < float(p.get("porg_no", -1.0))


## Davet: kabul şansı güç farkı, ün ve amaca göre; köyünde olan aday kabul ederse köyünden kaçar
static func _invite(pid: String) -> void:
	var p: Dictionary = WorldPeople.get_p(pid)
	if p.is_empty() or p.get("porg", false):
		return
	if refused(p):   # açık kalan / art arda tıklanan pencere yeniden zar attırmaz
		Hud.dialog(String(p["name"]), L().t("Cevabımı verdim. Ulağını bir daha yollama."), [])
		return
	var me := float(Game.profile.get("level", 1))
	var ch := 0.4 + (me - float(p["level"])) / 250.0 + float(Orgs.flags().get("infamy", 0)) / 3000.0
	if String(D()["goal"]) == "kakurega" and WorldPeople.is_rogue(p):
		ch += 0.3   # kovalananlar sığınağa koşar
	if not WorldPeople.is_rogue(p):
		ch -= 0.25
	if randf() > clampf(ch, 0.05, 0.92):
		p["porg_no"] = Aging.clock() + REFUSE_T
		Hud.dialog(String(p["name"]), L().t("Senin örgütün mü? ...Hayır. Kendi yolumda yürürüm."), [])
		return
	if not WorldPeople.is_rogue(p):
		WorldPeople.defect(p, "%s örgütüne katılmak için köyünü bıraktı" % String(D()["name"]))
	p["porg"] = true
	(D()["members"] as Array).append(pid)
	WorldPeople.log_event(p, "%s örgütüne katıldı" % String(D()["name"]))
	Hud.dialog(String(p["name"]), L().t("Peki. Senin bayrağın altındayım."), [])
	LazyFx.g("WorldNews").headline(L().t("%s, %s adlı örgüte katıldı.") % [String(p["name"]), String(D()["name"])], Color(0.9, 0.75, 0.5))


static func _members_dialog() -> void:
	var opts := []
	for p in members():
		var pid := String(p["id"])
		opts.append({"label": L().t("Çıkar: %s (Güç %d)") % [String(p["name"]), int(p["level"])], "cb": func():
			(D()["members"] as Array).erase(pid)
			WorldPeople.get_p(pid).erase("porg")
			table()})
	Hud.dialog(String(D()["name"]), L().t("Üyeler:"), opts)


# ------------------------------------------------------------------ amaçlara göre iş
static func _hunt_pick() -> void:
	var opts := []
	for id in WorldAkatsuki._free_beasts():
		var bid := String(id)
		opts.append({"label": TailedBeasts._bname(bid), "cb": func():
			D()["hunt"] = bid
			Hud.dialog(String(D()["name"]), L().t("Avcılar %s'nin peşine düştü.") % TailedBeasts._bname(bid), [])})
	Hud.dialog(String(D()["name"]), L().t("Hangi canavar avlansın?"), opts)


const TRIBUTE := 1500
static func _need(vid: String) -> int:
	var kw: Dictionary = LazyFx.g("ClanPolitics")._kage_person(vid)
	return int(kw.get("level", 220)) * 3


## İhtilal: güç yeterse hedef köyün Kage'si devrilir; örgütün en güçlüsü (ya da sen) Kage'nin yerine geçer
static func _assault() -> void:
	var tgt := String(D().get("target", ""))
	if tgt == "":
		return
	var ok: bool = float(power()) * randf_range(0.8, 1.2) > float(_need(tgt))
	var ms := members()
	ms.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	if not ok:
		for p in ms.slice(0, maxi(1, ms.size() / 3)):
			WorldPeople._die(p, "%s'ye saldırıda öldü" % WorldPeople.vname(tgt))
		Hud.banner(L().t("SALDIRI PÜSKÜRTÜLDÜ"), L().t("%s savunması örgütünü dağıttı; üyelerinin bir kısmı öldü.") % WorldPeople.vname(tgt), Color(0.9, 0.3, 0.25))
		return
	if ms.is_empty():
		return
	var nk: Dictionary = ms[0]
	LazyFx.g("ClanPolitics")._crown(tgt, nk, "%s örgütünün saldırısıyla devrildi" % String(D()["name"]))
	(D()["members"] as Array).erase(String(nk["id"]))
	nk.erase("porg")
	# kukla Kage (Discord 2026-12-17: "ihtilal başarılı ama hiçbir şey olmadı; yeni Kage benim kuklam olmalı"): tahta oturan
	# senin adamın. Köy hazinesinden ganimet, her gün haraç, köy sana dost, kan davası kalkar; kukla ölür ya da devrilirse bağ biter
	var r: Dictionary = Kage.reign(tgt)
	r["puppet"] = String(nk["id"])
	var loot: int = _need(tgt) * 40
	Game.profile["ryo"] = int(Game.profile.get("ryo", 0)) + loot / 2
	D()["funds"] = int(D().get("funds", 0)) + loot / 2
	var fd = Game.profile.get("kage_feud", {})
	if fd is Dictionary:
		fd.erase(tgt)
	Orgs.village_pardon(tgt)   # süren alarm söner, dalgalar çekilir
	if tgt != Progress.home():
		Kage.change_relation(tgt, 60)
	var rp: Dictionary = Game.profile.get_or_add("rep", {})
	rp[tgt] = maxi(int(rp.get(tgt, 0)), 0)
	D()["target"] = ""
	Hud.banner(L().t("İHTİLAL"), L().t("%s düştü! Yeni Kage örgütünden %s — artık senin kuklan. Köy hazinesinden %d Ryō (yarısı örgüt kasasına), her gün haraç; köy sana kapılarını açtı.") % [WorldPeople.vname(tgt), String(nk["name"]), loot], Color(0.95, 0.4, 0.3))
	Journal.add(L().t("%s örgütü %s'nin Kage'sini devirdi.") % [String(D()["name"]), WorldPeople.vname(tgt)], "milestone")


## Bu köyün Kage'si senin kuklan mı (kaçak olsan da köy seni avlamaz)
static func is_puppet(vid: String) -> bool:
	var r = Game.profile.get("reigns", {}).get(vid)
	if not r is Dictionary or not r.has("puppet"):
		return false
	var wp = WorldPeople.get_p(String(r["puppet"]))
	return not wp.is_empty() and String(wp.get("status", "")) != "öldü" and String(wp.get("kage", "")) == vid


## Kuklan olan Kage'ler: [köy, kişi]; kukla ölmüş ya da tahttan inmişse bağ düşer
static func puppets() -> Array:
	var out := []
	for vid in Game.profile.get("reigns", {}):
		var r: Dictionary = Game.profile["reigns"][vid]
		if not r.has("puppet"):
			continue
		var wp = WorldPeople.get_p(String(r["puppet"]))
		if wp.is_empty() or String(wp.get("status", "")) == "öldü" or String(wp.get("kage", "")) != String(vid):
			r.erase("puppet")
			continue
		out.append([String(vid), wp])
	return out


static func dissolve() -> void:
	for p in members():
		p.erase("porg")
	Game.profile.erase("porg")
	Hud.msg(L().t("Örgüt dağıldı."), Color(0.8, 0.8, 0.85))


## Örgütün dünyadaki işi (Kage._process üzerinden)
# ------------------------------------------------------------------ sığınak kurma (2026-12-03 Discord önerisi: "örgütün için her yere sığınak")
## Örgüt panosunda "Yeni sığınak kur": dünyada istediğin yere gidersin (köylerin ve iç mekânların dışında), [F] ile kurarsın.
## Bedel önce örgüt kasasından, yetmezse cebinden. Üyelerin kayayı oyar; eski sığınak boşalır, mağara ağzı, ateş, çadırlar,
## antrenman kuklaları yeni yere taşınır (Orgs._ensure_hideout aynı sistemi kurar). Sığınağın lideri sensin.
const BUILD_COST := 8000
static var _build_item := {}
static func build_start() -> void:
	D()["build"] = true
	Hud.msg(L().t("Sığınak için bir yer seç: köylerin dışında istediğin yere git, [F] ile kur (%d Ryō).") % BUILD_COST, Color(0.95, 0.8, 0.5), 8.0)


static func build_cancel() -> void:
	D().erase("build")
	_build_item_off()


static func _build_item_off() -> void:
	if not _build_item.is_empty():
		Interact.items.erase(_build_item)
		_build_item = {}


static func build_ok(pos: Vector3) -> String:
	if LazyFx.g("VillageFall").vid_at(pos, 1.15) != "":
		return L().t("Köyün bu kadar yakınında gizli sığınak olmaz.")
	if Interiors.inst != null and Interiors.inst.inside != "":
		return L().t("Önce dışarı çık.")
	# yalnız sınav / büyük dövüş sırasında kurulmaz: süren uzun görev (kaçağın Kefaret görevi vb.) engellemez
	# (oyuncu bildirimi 2026-12-05: kaçak ninja görevini bitiremeyince sığınak hiç kurulamıyordu)
	if int(ChuninExam.stage) != 0 or Exams.cur != "" or Game.has_meta("arena") or (Hud.boss != null and is_instance_valid(Hud.boss)):
		return L().t("Sınav ya da büyük dövüş sürerken sığınak kurulmaz.")
	if Orgs.hideout_pos().distance_to(pos) < 60.0:
		return L().t("Sığınağın zaten burada.")
	if int(D().get("funds", 0)) + int(Game.profile.get("ryo", 0)) < BUILD_COST:
		return L().t("Yeterli para yok (%d Ryō gerekli; kasa + cebin).") % BUILD_COST
	return ""


static func _build_tick() -> void:
	var pl = Game.player
	if not D().get("build", false) or pl == null or not is_instance_valid(pl):
		_build_item_off()
		return
	if _build_item.is_empty():
		# "back": oyuncunun ayağının dibinde yürüdüğü için en yakın hep oydu, kurma modunda F hiçbir binaya / kişiye gitmiyordu
		# (oyuncu bildirimi 2026-12-05); artık yakında başka etkileşim yoksa seçilir
		_build_item = {"pos": pl.global_position, "radius": 2.5, "kind": "porg_build", "back": true, "label": L().t("[F] Örgüt sığınağını buraya kur")}
		Interact.add(_build_item)
	_build_item["pos"] = pl.global_position


static func build_here() -> void:
	var pl = Game.player
	if pl == null:
		return
	var why := build_ok(pl.global_position)
	if why != "":
		# kurulamıyorsa kurma modu kapanır: [F] yazısı oyuncunun peşinde takılı kalmaz, F başka işe yarar
		build_cancel()
		Hud.msg(why + " " + L().t("Sığınak kurma iptal edildi; örgüt panosundan yeniden başlatabilirsin."), Color(1, 0.6, 0.5), 6.0)
		return
	var d := D()
	var from_funds: int = mini(int(d.get("funds", 0)), BUILD_COST)
	d["funds"] = int(d.get("funds", 0)) - from_funds
	if BUILD_COST - from_funds > 0:
		Progress.add_ryo(-(BUILD_COST - from_funds))
	build_cancel()
	await _build_scene(pl)
	var m := Game.to_map(pl.global_position + pl.face_dir() * 10.0)   # mağara ağzı önüne (hideout_pos 10 m geri çekilir)
	Orgs.flags()["hideout"] = [m.x, m.y]
	D()["hq"] = [m.x, m.y]   # örgütün kendi kaydı (Orgs.hideout_pos): kaçak sığınağı kaydı silinse de yer değişmez
	if is_instance_valid(Orgs._hideout_node):
		Orgs._hideout_node.queue_free()
	Orgs._hideout_node = null
	await pl.get_tree().process_frame
	Orgs._ensure_hideout()
	var wp = Game.profile.get("waypoint", [])
	if wp is Array and wp.size() >= 4 and String(wp[3]) == L().t("Örgütün sığınağı"):
		var hp: Vector3 = Orgs.hideout_pos()
		Game.profile["waypoint"] = [hp.x, hp.y, hp.z, wp[3]]   # yön oku eski sığınağı göstermesin
	d["hideouts_built"] = int(d.get("hideouts_built", 0)) + 1
	Hud.banner(L().t("YENİ SIĞINAK"), L().t("%s artık burada saklanıyor. Lideri sensin.") % String(d["name"]), Color(0.95, 0.75, 0.45))
	Journal.add(L().t("%s için yeni bir sığınak kurdum.") % String(d["name"]), "milestone")
	Game.save_game()


## Kurulum: üyelerin (yoksa sen) kayayı oyar; kısa sahne, kazma sesleri, toz
static func _build_scene(pl: Node3D) -> void:
	var tree := pl.get_tree()
	var ms := members()
	Hud.msg(L().t("Üyelerin kayayı oyup sığınağı kuruyor...") if not ms.is_empty() else L().t("Kayayı tek başına oyuyorsun..."), Color(0.95, 0.8, 0.5), 4.0)
	pl.model.play("jab", 0.1, 1.0, true)
	var at: Vector3 = pl.global_position + pl.face_dir() * 6.0
	for k in 6:
		Sfx.play("punch", at, randf_range(0.6, 0.8), 0.6)
		VFX.debris(at + Vector3(randf_range(-2, 2), 0.6, randf_range(-2, 2)), Color(0.46, 0.43, 0.39), 6, 4.0, 0.25)
		await tree.create_timer(0.45, false).timeout
	if Interiors.inst != null:
		await Interiors.inst._fade(1.0, 0.5)
		await tree.create_timer(0.6, false).timeout
		Interiors.inst._fade(0.0, 0.8)


static func tick(dt: float) -> void:
	if not exists():
		return
	_build_tick()
	_t -= dt
	if _t > 0.0:
		return
	_t = TICK
	var d := D()
	var ms := members()
	d["members"] = ms.map(func(p): return String(p["id"]))
	var lv := 0
	for p in ms:
		lv += int(p["level"])
	match String(d["goal"]):
		"yohei":
			d["funds"] = int(d.get("funds", 0)) + lv * 25
			if not ms.is_empty() and randf() < 0.08:
				var p: Dictionary = ms.pick_random()
				WorldPeople._die(p, "%s adına sözleşmeli bir işte öldü" % String(d["name"]))
		"kakurega":
			d["funds"] = int(d.get("funds", 0)) + lv * 5
			var st = Orgs.state()
			st["bounty"] = maxi(0, int(st.get("bounty", 0)) - 500)   # sığınak: izin soğur, başındaki ödül söner
		"kekkei":
			d["funds"] = int(d.get("funds", 0)) + lv * 8
			if randf() < 0.15 and ms.size() < MAX:   # avlanan bir kan soyu taşıyıcısı sığınmaya gelir
				for p in WorldPeople.all().values():
					if WorldPeople.alive(p) and not p.get("porg", false) and not WorldAkatsuki.is_member(p) and int(ClanWorld.EYE_KIND.get(String(p.get("clan", "")), 0)) > 0 and int(p.get("loyalty", 50)) < 40:
						WorldPeople.defect(p, "kan soyu avından kaçıp %s örgütüne sığındı" % String(d["name"]))
						p["porg"] = true
						(d["members"] as Array).append(String(p["id"]))
						LazyFx.g("WorldNews").headline(L().t("%s, kan soyu avından kaçıp %s örgütüne sığındı.") % [String(p["name"]), String(d["name"])], Color(0.8, 0.9, 1.0))
						break
		"joho":
			d["funds"] = int(d.get("funds", 0)) + lv * 15
			if WorldAkatsuki.exists() and randf() < 0.3:
				var asg: Dictionary = WorldAkatsuki.D().get("assign", {})
				if not asg.is_empty():
					var k: String = asg.keys().pick_random()
					Hud.msg(L().t("Bilgi ağı: Akatsuki'nin bir takımı %s'nin peşinde.") % TailedBeasts._bname(String(asg[k])), Color(0.85, 0.7, 1.0), 5.0)
		"kariudo":
			d["funds"] = int(d.get("funds", 0)) + lv * 6
			var tgt := String(d.get("hunt", ""))
			if tgt != "" and ms.size() >= 2 and tgt in WorldAkatsuki._free_beasts() and randf() < clampf((lv - 180.0) / 600.0, 0.03, 0.5):
				var b: Dictionary = TailedBeasts.beasts()[tgt]
				if String(b.get("state", "")) == "host":
					var h: Dictionary = b["host"]
					var hw = WorldPeople.get_p(String(h.get("wp", "")))
					if not hw.is_empty():
						WorldPeople._die(hw, "İçindeki %s, %s avcıları tarafından söküldü" % [TailedBeasts._bname(tgt), String(d["name"])])
					LazyFx.g("BeastTransfer").on_extracted(h, TailedBeasts._bname(tgt))
					b.erase("host")
				b["state"] = "sealed_jar"
				d["hunt"] = ""
				Hud.banner(L().t("AV TAMAM"), L().t("Avcıların %s'yi yakalayıp mühür kabına koydu. Artık senin elinde.") % TailedBeasts._bname(tgt), Color(1, 0.75, 0.35))
		"kakumei":
			d["funds"] = int(d.get("funds", 0)) + lv * 10
	for pp in puppets():   # kukla Kage'lerin haracı (amaçtan bağımsız: tahttaki adamın köy hazinesinden örgüte akar)
		d["funds"] = int(d.get("funds", 0)) + TRIBUTE

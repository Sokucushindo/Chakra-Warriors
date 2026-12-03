extends RefCounted
## KÜÇÜK KÖY YÜKSELİŞİ (2026-12-02 kullanıcı: "küçük köy oynanışı farklı olacak: yönetici olup belli bir nüfusa ulaştıktan sonra —
## dışarıdan klanları falan misafir ettikçe — Kage olup gerçek bir köye dönüştürebileceğiz"; "şehir olunca duvar gelsin").
## Küçük köyün lideri Kage değil, "<Köy> no Osa"dır. Köy nüfusunu büyütür:
##  · göçmen aileler: savaştaki büyük köylerden ve düşmüş köylerden kaçan aileler en yakın küçük köyün kapısına gelir (dünya
##    olayından doğar, oyuncunun yanında değil); lider kabul ederse hazineden ev parası çıkar, aile köyün nüfus kaydına girer
##  · klan sığınması: Kage emirlerindeki "başka köyden klan kat" (KageOrders.absorb) küçük köyde de çalışır
## Nüfus RISE_POP'a ulaşınca, en az iki büyük köy tanıyorsa (ilişki >= 0) ve hazinede sur parası varsa lider köyü GİZLİ KÖY ilan eder:
## unvan "<Köy>kage" olur, köy surlu olarak yeniden kurulur (BuildSites.walled). YALNIZ OYUNCU (kullanıcı 2026-12-02: "köyü büyütme
## olayı sadece oyuncu için, NPC yapamayacak; o yüzden zirvede 6. koltuk yeter").
## Kayıt: Game.profile["rise"] = {"refugees": {vid: [{"name", "n", "from"}]}, "t"}; şehir olan köyler profile["village_city"][vid].

const RISE_POP := 600
const WALL_COST := 150000
const HOUSE_COST := 4000      # bir göçmen ailenin evi (Kage hazinesi)
const DAY := 140.0            # gerçek sn: göç olaylarının turu
const MAX_WAIT := 3           # bir köyün kapısında bekleyen en çok göçmen grubu
const CITY_TITLE := {"kusa": "Kusakage", "ame": "Amekage", "taki": "Takikage", "oto": "Otokage", "yu": "Yukage",
	"shimo": "Shimokage", "tani": "Tanikage"}

static var _t := 30.0


static func L():
	return LazyFx.g("Lang")


static func WR():
	return LazyFx.g("WorldRelations")


static func D() -> Dictionary:
	if not Game.profile.has("rise"):
		Game.profile["rise"] = {"refugees": {}}
	return Game.profile["rise"]


static func minors() -> Array:
	var out := []
	for v in Progress.HOME_VILLAGES:
		if not v in Progress.GREAT_FIVE and not Game.village(v).is_empty():
			out.append(v)
	return out


static func is_city(vid: String) -> bool:
	return not Game.profile.is_empty() and (Game.profile.get("village_city", {}) as Dictionary).has(vid)


static func pop(vid: String) -> int:
	return int(LazyFx.g("ClanFolk").village_pop(vid)["total"])


static func player_leads(vid: String) -> bool:
	return Kage.is_kage() and Progress.home() == vid


static func waiting(vid: String) -> Array:
	return (D()["refugees"] as Dictionary).get(vid, [])


## Tanıyan büyük köyler (ilişki >= 0, savaşta değil)
static func recognizers(vid: String) -> Array:
	return WR().GREAT.filter(func(g): return not LazyFx.g("VillageFall").down(g) and WR().rel(vid, g) >= 0 and not WR().at_war(vid, g))


static func can_rise(vid: String) -> bool:
	return not is_city(vid) and pop(vid) >= RISE_POP and recognizers(vid).size() >= 2


# ------------------------------------------------------------------ dünya turu
static func tick(dt: float) -> void:
	if Game.profile.is_empty():
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = DAY
	_day()


static func _day() -> void:
	var VF = LazyFx.g("VillageFall")
	var ms := minors().filter(func(m): return not VF.down(m) and not is_city(m))
	if ms.is_empty():
		return
	# kaçış kaynakları: savaştaki büyük köyler + düşmüş köyler (gerçek dünya durumu)
	var sources := []
	for g in WR().GREAT:
		if VF.down(g):
			sources.append([g, 0.5])
		elif not WR().wars_of(g).is_empty():
			sources.append([g, 0.3])
	for src in sources:
		if randf() > float(src[1]):
			continue
		var g := String(src[0])
		var c0: Vector2 = Vector2(float(Game.village(g)["x"]), float(Game.village(g)["y"]))
		var best := ""
		var bd := 1e18
		for m in ms.filter(func(x): return player_leads(x)):   # yalnız oyuncunun yönettiği küçük köy (kullanıcı 2026-12-02: NPC köy büyütmez)
			if waiting(m).size() >= MAX_WAIT:
				continue
			var d := c0.distance_to(Vector2(float(Game.village(m)["x"]), float(Game.village(m)["y"])))
			if d < bd:
				bd = d
				best = m
		if best == "":
			continue
		var grp := {"name": _new_name(), "n": randi_range(8, 24), "from": g}
		if not (D()["refugees"] as Dictionary).has(best):
			D()["refugees"][best] = []
		D()["refugees"][best].append(grp)
		if player_leads(best):
			Kage.add_log(L().t("%s ailesi (%d kişi) %s'den kaçıp köyümüzün kapısına geldi; Kıdemli Danışman kararınızı bekliyor.") % [String(grp["name"]), int(grp["n"]), WR().vn(g)])


static func _new_name() -> String:
	var VF = LazyFx.g("VillageFall")
	var taken := {}
	for k in Game.profile.get("folk_fam_n", {}):
		taken[String(Game.profile["folk_fam_n"][k]).to_lower()] = true
	for i in 40:
		var nm: String = String(VF.PRE[randi() % VF.PRE.size()]) + String(VF.SUF[randi() % VF.SUF.size()])
		if not taken.has(nm.to_lower()) and not nm.ends_with("kage") and not nm.ends_with("hime"):
			return nm
	return "Nagare"


## Göçmen aileyi köye al: aile köyün nüfus kaydına girer (ClanFolk aile birimi: ev, sokakta sakin, yaşlanma, doğum)
static func accept(vid: String, grp: Dictionary, by_player := true) -> void:
	if by_player:
		var k: Dictionary = Kage.st()
		if int(k["funds"]) < HOUSE_COST:
			Hud.dialog(L().t("Kıdemli Danışman"), L().t("Hazinede ev yapacak para yok (%d Ryō gerekiyor).") % HOUSE_COST, [])
			return
		k["funds"] = int(k["funds"]) - HOUSE_COST
	(D()["refugees"].get(vid, []) as Array).erase(grp)
	var CF = LazyFx.g("ClanFolk")
	CF.fam_map(vid)
	var key := "fam_" + String(grp["name"]).to_lower()
	Game.profile["folk_fam"][vid][key] = int(grp["n"])
	Game.profile["folk_fam_n"][key] = String(grp["name"])
	CF._doors.erase(vid)
	var fr := String(grp.get("from", ""))
	if fr != "":
		WR().change(vid, fr, -2)   # kaçanı kabul etmek geldiği köyün hoşuna gitmez
	var msg: String = L().t("%s ailesi (%d kişi) %s'ye yerleşti. Köyün nüfusu: %d.") % [String(grp["name"]), int(grp["n"]), WR().vn(vid), pop(vid)]
	if by_player:
		Kage.add_log(msg)
		Hud.banner(L().t("YENİ AİLE"), msg, Color(0.9, 0.85, 0.6))
	else:
		WR()._hist(msg)


static func reject(vid: String, grp: Dictionary, by_player := true) -> void:
	(D()["refugees"].get(vid, []) as Array).erase(grp)
	if by_player:
		Kage.add_log(L().t("%s ailesi geri çevrildi; başka bir köyde şanslarını arayacaklar.") % String(grp["name"]))


# ------------------------------------------------------------------ Kıdemli Danışman (küçük köy lideri)
static func status_line(vid: String) -> String:
	if is_city(vid):
		return L().t("Köyümüz artık bir gizli köy: %d kişi.") % pop(vid)
	return L().t("Köyün nüfusu %d / %d. Gizli köy olmak için nüfus, en az iki büyük köyün tanıması (şu an %d) ve %d Ryō'lük sur gerekir.") % [pop(vid), RISE_POP, recognizers(vid).size(), WALL_COST]


static func options(vid: String) -> Array:
	if not vid in minors() or not player_leads(vid):
		return []
	var opts := []
	var w := waiting(vid)
	if not w.is_empty():
		opts.append({"label": L().t("Kapıdaki göçmen aileler (%d grup)") % w.size(), "cb": func(): _refugee_menu(vid)})
	if not is_city(vid):
		opts.append({"label": L().t("Gizli köy ilan et (Kage ol)"), "cb": func(): _rise_menu(vid)})
	return opts


static func _refugee_menu(vid: String) -> void:
	var opts := []
	for grp in waiting(vid):
		var g: Dictionary = grp
		opts.append({"label": L().t("%s ailesi, %d kişi (%s'den) — kabul et (%d Ryō)") % [String(g["name"]), int(g["n"]), WR().vn(String(g["from"])), HOUSE_COST], "cb": func(): accept(vid, g)})
		opts.append({"label": L().t("%s ailesini geri çevir") % String(g["name"]), "cb": func(): reject(vid, g)})
	opts.append({"label": L().t("Vazgeç"), "cb": func(): pass})
	Hud.dialog(L().t("Kıdemli Danışman"), L().t("Savaştan kaçan aileler kapıda bekliyor. Her ailenin bir eve ihtiyacı var; aldığımız her aile köyü büyütür ama geldikleri köy bunu hoş karşılamaz."), opts)


static func _rise_menu(vid: String) -> void:
	var lines := [status_line(vid)]
	var rec := recognizers(vid)
	if not rec.is_empty():
		lines.append(L().t("Bizi tanıyan büyük köyler: %s.") % ", ".join(PackedStringArray(rec.map(func(g): return WR().vn(g)))))
	var k: Dictionary = Kage.st()
	var opts := []
	if can_rise(vid) and int(k["funds"]) >= WALL_COST:
		opts.append({"label": L().t("Evet: köyü gizli köy ilan et, sur inşa et (%d Ryō)") % WALL_COST, "cb": func(): rise(vid, true)})
	else:
		if pop(vid) < RISE_POP:
			lines.append(L().t("Nüfus yetmiyor: göçmen aileleri alın, başka köylerde Kage'sine küsmüş klanlara sığınak verin."))
		if rec.size() < 2:
			lines.append(L().t("Yeterince büyük köy bizi tanımıyor: elçi gönderin, ilişkileri düzeltin."))
		if int(k["funds"]) < WALL_COST:
			lines.append(L().t("Hazinede sur için %d Ryō yok.") % WALL_COST)
	opts.append({"label": L().t("Vazgeç"), "cb": func(): pass})
	Hud.dialog(L().t("Kıdemli Danışman"), "\n".join(PackedStringArray(lines)), opts)


## Köy gizli köy olur: unvan Kage, sur gelir (köy yerinde yeniden kurulur), dünya haberi
static func rise(vid: String, by_player: bool) -> void:
	if is_city(vid):
		return
	if by_player:
		var k: Dictionary = Kage.st()
		if int(k["funds"]) < WALL_COST or not can_rise(vid):
			return
		k["funds"] = int(k["funds"]) - WALL_COST
	if not Game.profile.has("village_city"):
		Game.profile["village_city"] = {}
	Game.profile["village_city"][vid] = {"t": Aging.clock(), "by": "player" if by_player else "ai"}
	var title: String = CITY_TITLE.get(vid, "Kage")
	var vn: String = WR().vn(vid)
	WR()._news(L().t("%s gizli köy ilan edildi! Lideri artık %s unvanını taşıyor; köyün çevresine sur örülüyor.") % [vn, title], Color(1.0, 0.85, 0.45))
	if by_player:
		Kage.add_log(L().t("%s gizli köy oldu. Unvanın: %s.") % [vn, title])
		Hud.banner(L().t("GİZLİ KÖY"), L().t("%s artık bir gizli köy. Sen %s'sin; sur inşa ediliyor.") % [vn, title], Color(1.0, 0.85, 0.45))
		LazyFx.g("Journal").add(L().t("%s'yi gizli köy ilan ettim. Artık %s'yim.") % [vn, title], "milestone")
	_rebuild(vid)
	Game.save_game()


## Köyü yerinde yeniden kur (sur gelsin); şehir köyün önbelleği ayrı tutulur (VillageBake)
static func _rebuild(vid: String) -> void:
	var st = Game.world.get_node_or_null("VillageStream") if Game.world != null else null
	if st == null and Game.world != null:
		for n in Game.world.find_children("VillageStream", "", true, false):
			st = n
	if st != null and st.has_method("reload"):
		st.reload(vid)

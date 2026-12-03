class_name KageDesk
extends RefCounted
## Kage masası: takımlara görev dağıt, köye yatırım yap, diğer köylerle diplomasi, köy olaylarına karar ver, kayıt defteri.

static var tab := "gorev"
static var picked_squad := -1


static func open(t := "") -> void:
	if t != "":
		tab = t
	ExamUI._pause()
	var k = Kage.st()
	var bg = Menus._full(0.55)
	var root = HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 30; root.offset_right = -30; root.offset_top = 24; root.offset_bottom = -24
	root.add_theme_constant_override("separation", 18)
	bg.add_child(root)
	# sol: sekme rayı
	var rail = UI.vbox(10)
	rail.custom_minimum_size = Vector2(96, 0)
	root.add_child(rail)
	# Kage defteri (2026-11-30): düğme yok, yalnız bilgi; işler makamdaki insanlarla yürür (KageOffice)
	for tt in [["gorev", "mission", "Takımlar"], ["koy", "village", "Köy"], ["klan", "heart", "Klanlar"], ["diplomasi", "scroll", "Diplomasi"], ["olay", "info", "Olaylar"], ["kayit", "book", "Kayıt"]]:
		var b = UI.icon_button(tt[1], tt[2], func():
			tab = tt[0]
			open(), 88, tab == tt[0])
		rail.add_child(b)
	# ana panel
	var panel = UI.panel()
	panel.add_theme_stylebox_override("panel", UI.glass(18, 24))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(panel)
	var v = UI.vbox(12)
	panel.add_child(v)
	var head = UI.hbox(18)
	var kt = Progress.home_info()["kage"]
	head.add_child(UI.label(Lang.t("影   %s DEFTERİ").replace("影", "長" if Progress.minor_leader(Progress.home()) else "影") % Lang.t(kt).to_upper(), 26, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, true))
	head.add_child(UI.spacer())
	head.add_child(UI.icon_label("coin", Lang.t("%s Ryō") % _num(int(k["funds"])), 18, UI.CREAM))
	head.add_child(UI.icon_label("hourglass", Lang.t("Gün %d") % int(k["day"]), 18, UI.CREAM))
	head.add_child(UI.icon_label("star", Lang.t("İtibar %d") % Missions.rep(Progress.home()), 18, UI.CREAM))
	head.add_child(UI.icon_label("chakra", Lang.t("Gelir %s/gün") % _num(Kage.daily_income()), 16, UI.MUTED))
	head.add_child(UI.spacer(70, 0, false))
	v.add_child(head)
	match tab:
		"gorev":
			_tab_jobs(v)
		"koy":
			_tab_village(v)
		"diplomasi":
			# küçük köylerle birlikte kartlar ekrana sığmaz: kaydırılır
			var sc = ScrollContainer.new()
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
			v.add_child(sc)
			var dv = UI.vbox(12)
			dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sc.add_child(dv)
			_tab_diplo(dv)
		"olay":
			_tab_events(v)
		"klan":
			_tab_clans(v)
		"kayit":
			_tab_log(v)
	_wrap_long(v, head)
	Menus._close_button(bg, func(): ExamUI._resume())


## Uzun yazılar satır kaydırır: tek satırlık uzun açıklama paneli ekrandan geniş olmaya zorluyor, sağdaki Ryō / gün /
## itibar ekran dışında kalıyordu (2026-11-30 kullanıcı: "ryo kısmı görünmüyor")
static func _wrap_long(n: Node, head: Node) -> void:
	for c in n.get_children():
		if c == head:
			continue
		if c is Label and (c as Label).text.length() > 60 and (c as Label).autowrap_mode == TextServer.AUTOWRAP_OFF:
			(c as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			(c as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if (c as Label).custom_minimum_size.x < 200.0:
				(c as Label).custom_minimum_size.x = 200.0
		_wrap_long(c, head)


static func _num(n: int) -> String:
	var s = str(absi(n))
	var out = ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func _rank_col(r: String) -> Color:
	return {"D": Color(0.55, 0.62, 0.5), "C": Color(0.3, 0.55, 0.85), "B": Color(0.62, 0.38, 0.85), "A": Color(0.9, 0.45, 0.15), "S": Color(0.85, 0.12, 0.12)}.get(r, UI.TEXT)


static func _tab_jobs(v: VBoxContainer) -> void:
	var k = Kage.st()
	var cols = UI.hbox(18)
	v.add_child(cols)
	var left = Menus._scroll(cols, 560, 620)
	left.add_child(UI.header("NİNJA TAKIMLARI", 18))
	var sqs: Array = k["squads"]
	for i in sqs.size():
		var sq: Dictionary = sqs[i]
		var on = picked_squad == i
		var card = UI.card(UI.GOLD if on else (UI.GOOD if sq["status"] == "hazır" else UI.LINE))
		var cv = UI.vbox(4)
		card.add_child(cv)
		var h = UI.hbox(8)
		h.add_child(UI.label(String(sq["name"]), 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		h.add_child(UI.spacer())
		var stc = {"hazır": UI.GOOD, "görevde": UI.ACCENT, "yaralı": UI.BAD}.get(sq["status"], UI.MUTED)
		var stt = String(sq["status"]).capitalize()
		if sq["status"] != "hazır":
			stt += " (%d sn)" % int(float(sq["busy"]))
		h.add_child(UI.label(stt, 15, stc, HORIZONTAL_ALIGNMENT_RIGHT, true))
		cv.add_child(h)
		var mem = []
		for m in sq["members"]:
			mem.append("%s (%s)" % [m["name"], m["rank"]])
		var ml = UI.label(", ".join(mem), 13, UI.MUTED)
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.custom_minimum_size = Vector2(500, 0)
		cv.add_child(ml)
		var sh = UI.hbox(14)
		sh.add_child(UI.icon_label("sword", "Güç %d" % int(sq["power"]), 14, UI.TEXT))
		sh.add_child(UI.icon_label("heart", "Moral %d" % int(sq["morale"]), 14, UI.TEXT))
		sh.add_child(UI.icon_label("check", "%d görev" % int(sq["missions"]), 14, UI.TEXT))
		if not (sq["job"] as Dictionary).is_empty():
			sh.add_child(UI.label("→ %s" % sq["job"].get("title", ""), 14, UI.ACCENT))
		cv.add_child(sh)
		if sq["status"] == "hazır":
			cv.add_child(UI.label(Lang.t("Lider makamda emrini bekliyor."), 13, UI.GOOD))
		left.add_child(card)
	var right = Menus._scroll(cols, 560, 620)
	right.add_child(UI.header("GÖREV TALEPLERİ", 18))
	right.add_child(UI.label("Görevi, makamın sol duvarında bekleyen takım liderine kendin verirsin. Başarı şansı takım gücüne, moraline ve istihbarat yatırımına bağlıdır.", 13, UI.MUTED))
	for rq in k["requests"]:
		var card = UI.card(_rank_col(rq["rank"]))
		var cv = UI.vbox(4)
		card.add_child(cv)
		var h = UI.hbox(10)
		h.add_child(Menus._rank_stamp(String(rq["rank"]), 44))
		var tv = UI.vbox(2)
		tv.add_child(UI.label(String(rq["title"]), 17, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		tv.add_child(UI.label("%s  •  %d gün  •  Zorluk %d" % [rq["client"], int(rq["days"]), int(rq["diff"])], 13, UI.MUTED))
		h.add_child(tv)
		h.add_child(UI.spacer())
		h.add_child(UI.icon_label("coin", _num(int(rq["pay"])), 16, UI.GOLD))
		cv.add_child(h)
		right.add_child(card)


static func _tab_village(v: VBoxContainer) -> void:
	var k = Kage.st()
	v.add_child(UI.header("KÖY YATIRIMLARI", 18))
	v.add_child(UI.label("Her yatırım köyde görünür bir değişiklik yapar (gözcü kuleleri, sancaklar, hastane kanadı, pazar tezgâhları, gözlem direği).", 14, UI.MUTED))
	var kinc := int(k.get("clan_inc", 0))
	v.add_child(UI.label(Lang.t("Günlük gelir: %s Ryō (temel 9.000, pazar, ticaret antlaşmaları, takım giderleri, klan kararları %+d, yatırımlar +%s).") % [_num(Kage.daily_income()), kinc, _num(LazyFx.g("KageInvest").income(Progress.home()))], 14, UI.CREAM))
	var WH = LazyFx.g("WarHome")
	var hv := Progress.home()
	if WH.weary(hv) > 0.5 or WH.orphans(hv) > 0:   # savaşın köydeki bedeli (WarHome)
		v.add_child(UI.label(Lang.t("Savaş yorgunluğu %d/100 (45: protesto, 65: güven oyu, 70: göç) · yetim %d (günlük bakım −%d Ryō) · göç eden %d") % [int(WH.weary(hv)), WH.orphans(hv), WH.orphans(hv) * WH.ORPHAN_COST, int(WH.rec(hv)["mig"])], 14, UI.BAD if WH.weary(hv) >= 45.0 else UI.MUTED))
	v.add_child(UI.button(Lang.t("Yeni yatırım (İmar Sorumlusu)"), func():
		Menus.clear()
		ExamUI._resume()
		LazyFx.g("KageInvest").talk(), 320))
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	for id in Kage.UPGRADES:
		var u: Array = Kage.UPGRADES[id]
		var lv = int(k["upg"].get(id, 0))
		var card = UI.card(UI.GOLD if lv > 0 else UI.LINE)
		card.custom_minimum_size = Vector2(560, 120)
		var cv = UI.vbox(6)
		card.add_child(cv)
		var h = UI.hbox(8)
		h.add_child(UI.icon_label(u[2], String(u[0]), 19, UI.CREAM))
		h.add_child(UI.spacer())
		h.add_child(UI.label("●".repeat(lv) + "○".repeat(3 - lv), 18, UI.GOLD))
		cv.add_child(h)
		cv.add_child(UI.label(String(u[1]), 14, UI.MUTED))
		if lv < 3:
			cv.add_child(UI.label(Lang.t("Sonraki seviye: %s Ryō — sorumlusu makamın sağ duvarında, onunla konuş.") % _num(Kage.upgrade_cost(id)), 14, UI.ACCENT))
		else:
			cv.add_child(UI.label("En üst seviye", 14, UI.GOOD, HORIZONTAL_ALIGNMENT_LEFT, true))
		grid.add_child(card)


static func _tab_diplo(v: VBoxContainer) -> void:
	var k = Kage.st()
	v.add_child(UI.header("DİPLOMASİ", 18))
	v.add_child(UI.label("Diplomasi masadan yürümez: ağır işler (ateşkes, saldırmazlık, ittifak) öbür Kage'nin kulesinde yüz yüze ya da dönen Kage Zirvesi'nde konuşulur; sıradan işler makamındaki elçiyle gider. Savaş ilanı ANBU komutanından. İlişki −40'ın altında sınır muhafızları düşmanlaşır.", 14, UI.MUTED))
	for vid in Array((k["rel"] as Dictionary).keys()) + WorldRelations.MINOR:
		if Game.village(vid).is_empty():
			continue
		var rel = Kage.relation(vid)
		var vn = String(Game.village(vid).get("name", vid))
		var card = UI.card(UI.GOOD if rel >= 30 else (UI.BAD if rel <= -40 else UI.LINE))
		var cv = UI.vbox(6)
		card.add_child(cv)
		var h = UI.hbox(10)
		h.add_child(UI.label("%s  —  %s" % [vn, Progress.kage_title(vid)] if vid in WorldRelations.GREAT else vn, 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		h.add_child(UI.spacer())
		var tags = []
		if k["trade"].get(vid, false):
			tags.append("Ticaret")
		if k["alliance"].get(vid, false):
			tags.append("İttifak")
		if WorldRelations.at_war(Progress.home(), vid):
			var w: Dictionary = WorldRelations.D()["war"][WorldRelations.key(Progress.home(), vid)]
			tags.append(Lang.t("SAVAŞ (cephe: %s, kayıp %d / %d)") % [WorldRelations.vn(String(w.get("front", ""))), int(w["dead"].get(Progress.home(), 0)), int(w["dead"].get(vid, 0))])
		elif rel <= -40:
			tags.append("GERGİN")
		if vid in WorldRelations.MINOR:
			var sw = WorldRelations.sway_of(vid)
			tags.append(Lang.t("Küçük köy") if sw == "" else (Lang.t("Himayemizde") if sw == Progress.home() else Lang.t("%s hakimiyetinde") % WorldRelations.vn(sw)))
		var la = WorldRelations.leader(vid)
		tags.append(Lang.t("Atılgan" if la.x > 0.2 else ("Temkinli" if la.x < -0.2 else "Ölçülü")) + ", " + Lang.t("sıcak" if la.y > 0.2 else ("soğuk" if la.y < -0.2 else "mesafeli")))
		h.add_child(UI.label(" • ".join(tags), 14, UI.ACCENT))
		cv.add_child(h)
		var bar = UI.bar(UI.GOOD if rel >= 0 else UI.BAD, 700, 12)
		bar.min_value = -100
		bar.max_value = 100
		bar.value = rel
		var bh = UI.hbox(10)
		bh.add_child(bar)
		bh.add_child(UI.label("%+d" % rel, 16, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(bh)
		var tr_t: String = WorldRelations.treaty(Progress.home(), vid)
		if tr_t != "":
			cv.add_child(UI.label(Lang.t("Antlaşma: %s") % Lang.t("Ateşkes" if tr_t == "ateskes" else "Saldırmazlık"), 14, UI.GOOD))
		v.add_child(card)
	# dünyada olanlar: öbür köylerin kendi arası
	var wc = UI.card(UI.LINE)
	var wv = UI.vbox(4)
	wc.add_child(wv)
	wv.add_child(UI.label("DÜNYADA", 16, UI.GOLD))
	var G: Array = WorldRelations.GREAT
	for i in G.size():
		for j in range(i + 1, G.size()):
			var a2 = String(G[i])
			var b2 = String(G[j])
			if Progress.home() in [a2, b2]:
				continue
			var stt = WorldRelations.state(a2, b2)
			wv.add_child(UI.label("%s – %s: %s (%+d)" % [WorldRelations.vn(a2), WorldRelations.vn(b2), Lang.t(stt), WorldRelations.rel(a2, b2)], 14, UI.BAD if stt in ["SAVAŞ", "Düşmanca"] else (UI.GOOD if stt in ["İttifak", "Dostane"] else UI.TEXT)))
	var sw_l = []
	for m in WorldRelations.D()["sway"]:
		sw_l.append(Lang.t("%s → %s") % [WorldRelations.vn(String(m)), WorldRelations.vn(WorldRelations.sway_of(String(m)))])
	if not sw_l.is_empty():
		wv.add_child(UI.label(Lang.t("Hakimiyet: ") + ", ".join(sw_l), 14, UI.ACCENT))
	for hx in WorldRelations.recent().slice(0, 6):
		var hl = UI.label("• " + Lang.t(String(hx)), 13, UI.MUTED)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wv.add_child(hl)
	v.add_child(wc)


static func _tab_events(v: VBoxContainer) -> void:
	var k = Kage.st()
	v.add_child(UI.header("KÖY OLAYLARI", 18))
	if Kage.summit_ready():
		var c = UI.card(UI.GOLD)
		var cv = UI.vbox(6)
		c.add_child(cv)
		cv.add_child(UI.icon_label("village", "Demir Ülkesi'nden davet: BEŞ KAGE ZİRVESİ", 19, UI.CREAM))
		cv.add_child(UI.label("Akatsuki'ye karşı birleşik bir ordu kurulup kurulmayacağı konuşulacak. Bizzat katılmalısın.", 14, UI.MUTED))
		cv.add_child(UI.primary("Zirveye git", func():
			ExamUI._resume()
			Kage.start_summit(), 220))
		v.add_child(c)
	if (k["events"] as Array).is_empty() and not Kage.summit_ready():
		v.add_child(UI.label("Şu an karar bekleyen bir olay yok. Günler geçtikçe mektuplar, afetler ve baskınlar gelecek.", 15, UI.MUTED))
	for ev in k["events"]:
		var card = UI.card(UI.ACCENT)
		var cv = UI.vbox(6)
		card.add_child(cv)
		cv.add_child(UI.label(String(ev["title"]), 19, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(UI.label(String(ev["text"]), 15, UI.MUTED))
		var rp: Dictionary = LazyFx.g("KageOffice").reporter(ev)
		cv.add_child(UI.label(Lang.t("%s makamında, masanın önünde seni bekliyor.") % String(rp["who"]), 14, UI.ACCENT))
		v.add_child(card)


## İç işleri: köyün klanları, Kage'ye bağlılıkları, konsey koltuğu, ANBU gözetimi, ödenek
static func _tab_clans(v: VBoxContainer) -> void:
	var CP = LazyFx.g("ClanPolitics")
	var vid := Progress.home()
	v.add_child(UI.header("KLANLAR VE İÇ İŞLERİ", 18))
	v.add_child(UI.label("Klanların sana bağlılığı. Bağlılığı çok düşen klan gizlice darbe hazırlar; yalnız ANBU gözetimindeki klanın planını önceden öğrenirsin. Konseyde en çok altı klan oturur.", 14, UI.MUTED))
	var sc = Menus._scroll(v, 1100, 560)
	var cs: Array = CP.clans_of(vid)
	var vp: Dictionary = LazyFx.g("ClanFolk").village_pop(vid)   # köy nüfusu: klanlar + sıradan aileler
	sc.add_child(UI.label(Lang.t("Köy nüfusu %d  •  klanlar %d  •  %d aile %d kişi") % [int(vp["total"]), int(vp["clan_pop"]), int(vp["families"]), int(vp["family_pop"])], 16, UI.GOLD))
	if cs.is_empty():
		sc.add_child(UI.label("Köyünde klan yok.", 15, UI.MUTED))
	for c in cs:
		var r: Dictionary = CP.rec(vid, c)
		var rel := int(r["rel"])
		var col: Color = Color(0.45, 0.85, 0.45) if rel >= 30 else (Color(0.95, 0.8, 0.35) if rel >= -20 else Color(0.95, 0.35, 0.3))
		var card = UI.card(col)
		var cv = UI.vbox(6)
		card.add_child(cv)
		var tags := []
		if c == Kage.kage_clan(vid):
			tags.append("senin klanın")
		if r.get("seat", false):
			tags.append("konseyde")
		if r.get("watch", false):
			tags.append("ANBU gözetiminde")
		if r.get("watch", false) and int(r.get("plot", 0)) == 1:
			tags.append("DARBE HAZIRLIĞINDA")
		var CF = LazyFx.g("ClanFolk")
		var hd: Dictionary = CF.head(vid, c)
		cv.add_child(UI.label(Lang.t("%s klanı  •  Bağlılık %d  •  Nüfus %d (%d ninja)  •  Güç %d%s") % [CP.cn(c), rel, CP.pop(vid, c), CF.ninjas(vid, c).size() + CP.members(vid, c).size(), int(CP.power(vid, c)), ("  •  " + ", ".join(PackedStringArray(tags.map(func(x): return Lang.t(String(x)))))) if not tags.is_empty() else ""], 17, col, HORIZONTAL_ALIGNMENT_LEFT, true))
		if not hd.is_empty():
			cv.add_child(UI.label(Lang.t("Klan başı: %s (%d yaşında)") % [CF.pname(hd, c), int(CF.years(hd))], 14, UI.MUTED))
		var row = UI.hbox(8)
		cv.add_child(UI.label(Lang.t("Ödenek ve konsey daveti klan başıyla mahallesinde; gözetim ANBU komutanıyla."), 13, UI.MUTED))
		cv.add_child(row)
		sc.add_child(card)


static func _tab_log(v: VBoxContainer) -> void:
	v.add_child(UI.header("KAYIT DEFTERİ", 18))
	var sc = Menus._scroll(v, 1100, 600)
	for line in Kage.st()["log"]:
		sc.add_child(UI.label(String(line), 15, UI.TEXT))

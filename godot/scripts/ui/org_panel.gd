extends RefCounted
## Kendi örgütünün panosu (2026-11-30 kullanıcı: "Akatsuki panosu gibi bir arayüzü kendi kurduğumuz örgüte de ekle"). Örgüt masasında F.
## Akatsuki panosuyla aynı düzen: solda sekme rayı, büyük başlık + kırmızı fırça, portreli kartlar. İş mantığı PlayerOrg / Kidnap'te.
static var tab := "genel"
static var _kv := 0


static func L():
	return LazyFx.g("Lang")


static func PO():
	return LazyFx.g("PlayerOrg")


static func AP():
	return LazyFx.g("AkatsukiPanel")


static func open(t := "") -> void:
	if t != "":
		tab = t
	ExamUI._pause()
	var UI = LazyFx.g("UI")
	var bg = Menus._full(0.65)
	var root = HBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 30; root.offset_right = -30; root.offset_top = 24; root.offset_bottom = -24
	root.add_theme_constant_override("separation", 22)
	bg.add_child(root)
	var rail = UI.vbox(10)
	rail.custom_minimum_size = Vector2(100, 0)
	root.add_child(rail)
	var tabs: Array = []
	if PO().exists():
		tabs = [["genel", "info", "Genel Bakış"], ["uye", "person", "Üyeler"], ["ara", "scroll", "Üye Ara"], ["gorev", "flame", "Görev"], ["forma", "cloak", "Forma"]]
	else:
		tabs = [["kur", "star", "Örgüt Kur"]]
		tab = "kur" if tab != "rehine" else tab
	if not (LazyFx.g("Kidnap").D()["held"] as Array).is_empty():
		tabs.append(["rehine", "lock", "Rehineler"])
	var names: Array = tabs.map(func(x): return x[0])
	if not tab in names:
		tab = String(names[0])
	for tt in tabs:
		rail.add_child(UI.icon_button(tt[1], L().t(tt[2]), func():
			tab = tt[0]
			Menus.clear()
			open(), 90, tab == tt[0]))
	var v = UI.vbox(14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(v)
	match tab:
		"kur": _tab_kur(v)
		"uye": _tab_uye(v)
		"ara": _tab_ara(v)
		"gorev": _tab_gorev(v)
		"rehine": _tab_rehine(v)
		"forma": _tab_forma(v)
		_: _tab_genel(v)
	Menus._close_button(bg, func(): ExamUI._resume())


## İşlev sonucu diyalogla söyleniyordu; panoda kısa mesaj olarak (pano yenilenir)
static func _after(fn: Callable, back: String) -> void:
	Hud.last_dialog = ""
	fn.call()
	var res: String = Hud.last_dialog
	Hud.close_dialog()
	Menus.clear()
	open(back)
	if res != "":
		Hud.msg(res.replace("\n", " "), Color(0.95, 0.8, 0.5), 6.0)


static func _grid(v: Control, cols: int) -> GridContainer:
	var sc = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var g = GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	sc.add_child(g)
	return g


static func _person_look(p: Dictionary) -> Dictionary:
	var lk: Dictionary = WorldPeople.arch_of(p).get("look", {})
	return PO().dress(lk) if p.get("porg", false) else lk


# ------------------------------------------------------------------ forma
static var _fs := -1
static var _fc := [0, 0]

static func _tab_forma(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	var G = LazyFx.g("Gear")
	var sets: Array = PO().uniform_sets()
	var cols: Array = PO().UNI_COLORS
	var u: Dictionary = PO().uniform()
	if _fs < 0:   # ilk açılış: kayıtlı forma (yoksa ilk set)
		_fs = maxi(0, sets.find(String(u.get("set", ""))))
		for i in 2:
			var hx := String(u.get("c%d" % (i + 1), ""))
			_fc[i] = 0
			for k in cols.size():
				if cols[k][1] != null and hx != "" and (cols[k][1] as Color).to_html(false) == hx:
					_fc[i] = k
	AP()._title(v, "FORMA", "Örgütün tek kıyafeti: bütün üyeler bunu giyer, sen de giyebilirsin.")
	if sets.is_empty():   # yalnız sahip olduğun setler forma olabilir
		v.add_child(UI.label(L().t("Forma yapabileceğin bir kıyafetin yok. Önce bir kıyafet seti edin: forma olarak yalnız sahip olduğun setler seçilebilir."), 18, UI.MUTED))
		return
	_fs = clampi(_fs, 0, sets.size() - 1)
	var sid := String(sets[_fs])
	var pick := {"set": sid, "c1": PO()._hex(cols[_fc[0]][1]), "c2": PO()._hex(cols[_fc[1]][1])}
	var h = UI.hbox(30)
	v.add_child(h)
	var me: Dictionary = Game.player._look_with_age() if Game.player else (Game.profile.get("look", {}) as Dictionary).duplicate(true)
	me["own_hair"] = true
	h.add_child(AP()._portrait(PO().dress(me, pick), Vector2(380, 520)))
	var ms: Array = PO().members()
	if not ms.is_empty():
		h.add_child(AP()._portrait(PO().dress(WorldPeople.arch_of(ms[0]).get("look", {}), pick), Vector2(380, 520)))
	var cv = UI.vbox(16)
	h.add_child(cv)
	var rows := [["Kıyafet", L().t(String(G.item(sid).get("name", sid))), func(dd): _fs = (_fs + dd + sets.size()) % sets.size()],
		["Üst rengi", L().t(String(cols[_fc[0]][0])), func(dd): _fc[0] = (_fc[0] + dd + cols.size()) % cols.size()],
		["Alt rengi", L().t(String(cols[_fc[1]][0])), func(dd): _fc[1] = (_fc[1] + dd + cols.size()) % cols.size()]]
	for r in rows:
		cv.add_child(UI.label(L().t(String(r[0])), 16, UI.MUTED))
		var row = UI.hbox(8)
		cv.add_child(row)
		var step: Callable = r[2]
		row.add_child(UI.button("◀", func():
			step.call(-1)
			Menus.clear()
			open("forma"), 48))
		var lb = UI.label(String(r[1]), 20, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, true)
		lb.custom_minimum_size = Vector2(320, 0)
		row.add_child(lb)
		row.add_child(UI.button("▶", func():
			step.call(1)
			Menus.clear()
			open("forma"), 48))
	cv.add_child(UI.label(L().t("%d / %d") % [_fs + 1, sets.size()], 14, UI.MUTED))
	var same: bool = String(u.get("set", "")) == sid and String(u.get("c1", "")) == String(pick["c1"]) and String(u.get("c2", "")) == String(pick["c2"])
	if not same:
		cv.add_child(UI.primary(L().t("Örgütün forması bu olsun"), func():
			PO().set_uniform(sid, cols[_fc[0]][1], cols[_fc[1]][1])
			Menus.clear()
			open("forma"), 320, "cloak"))
	else:
		cv.add_child(UI.label(L().t("Örgütün şu anki forması."), 16, Color(0.6, 0.85, 0.55)))
		cv.add_child(UI.primary(L().t("Ben de giyeyim"), func():
			PO().wear_uniform()
			Menus.clear()
			open("forma"), 320, "cloak"))


## Akatsuki örgüt masasından kurulmaz: boş mağarada Gedō Mazō çağrılır (Rinnegan + 2.000 chakra); yeri işaretlenir
static func _aka_hint() -> void:
	var c: Vector3 = AkatsukiCave.gate_pos()
	Game.profile["waypoint"] = [c.x, c.y, c.z, L().t("Gedō Mazō'nun mağarası")]
	Game.profile["track"] = "waypoint"
	Hud.dialog(L().t("Akatsuki"), L().t("Kızıl bulutlar bir masada kurulmaz. Nehir Ülkesi'ndeki boş mağaranın derinliğinde Gedō Mazō uyuyor: onu Rinnegan'la ve en az %d chakrayla çağıran Akatsuki'nin lideri olur. Mağaranın yeri haritada işaretlendi.") % int(WorldAkatsuki.SUMMON_CHAKRA), [])


# ------------------------------------------------------------------ kur
static func _tab_kur(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	AP()._title(v, "ÖRGÜT KUR", "Amacı ne olacak? Kimleri arayacağın, örgütün dünyada ne yapacağı buna bağlı.")
	var g := _grid(v, 2)
	if Orgs.is_rogue() and not WorldAkatsuki.exists() and int(Game.profile.get("level", 1)) >= int(WorldAkatsuki.FOUND_LV * 0.7):
		var c = UI.card(Color(0.6, 0.12, 0.12))
		c.custom_minimum_size = Vector2(560, 0)
		var cv = UI.vbox(6)
		c.add_child(cv)
		cv.add_child(UI.label("Akatsuki", 24, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(UI.label(L().t("Kanon örgüt: kaçakları yüzüklerle toplar, önce para, sonra kuyruklu canavarlar."), 14, UI.MUTED))
		cv.add_child(UI.primary(L().t("Akatsuki'yi kur (kızıl bulutlar)"), func():
			Menus.clear()
			ExamUI._resume()
			_aka_hint(), 320, "flame"))
		g.add_child(c)
	for gk in PO().GOALS:
		var gd: Dictionary = PO().GOALS[gk]
		var k2: String = gk
		var c = UI.card(UI.LINE)
		c.custom_minimum_size = Vector2(560, 0)
		var cv = UI.vbox(6)
		c.add_child(cv)
		cv.add_child(UI.label(String(gd["name"]), 24, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(UI.label(L().t(String(gd["desc"])), 14, UI.MUTED))
		if int(gd["min"]) > 0:
			cv.add_child(UI.label(L().t("Adaylar: Güç %d+") % int(gd["min"]), 13, Color(0.95, 0.85, 0.65)))
		if k2 == "kakumei":
			var vs: Array = LazyFx.g("WorldRelations").GREAT.filter(func(x): return Orgs.is_rogue() or x != Progress.home())
			var row = UI.hbox(8)
			cv.add_child(row)
			var lbl = UI.label(WorldPeople.vname(String(vs[_kv % vs.size()])), 16, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, true)
			lbl.custom_minimum_size = Vector2(200, 0)
			row.add_child(UI.label(L().t("Hedef köy:"), 15, UI.TEXT))
			row.add_child(UI.button("◀", func():
				_kv = (_kv - 1 + vs.size()) % vs.size()
				lbl.text = WorldPeople.vname(String(vs[_kv])), 48))
			row.add_child(lbl)
			row.add_child(UI.button("▶", func():
				_kv = (_kv + 1) % vs.size()
				lbl.text = WorldPeople.vname(String(vs[_kv])), 48))
			cv.add_child(UI.primary(L().t("Kur"), func():
				PO()._create("kakumei", String(vs[_kv % vs.size()]))
				Hud.close_dialog()
				Menus.clear()
				open("genel"), 200, "star"))
		else:
			cv.add_child(UI.primary(L().t("Kur"), func():
				PO()._create(k2, "")
				Hud.close_dialog()
				Menus.clear()
				open("genel"), 200, "star"))
		g.add_child(c)


# ------------------------------------------------------------------ genel
static func _tab_genel(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	var d: Dictionary = PO().D()
	var gd: Dictionary = PO().GOALS[String(d["goal"])]
	AP()._title(v, String(d["name"]).to_upper(), L().t(String(gd["desc"])))
	var b = AP()._box(v)
	b.add_child(UI.label(L().t("Amaç: %s") % String(gd["name"]), 20, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	if String(d["goal"]) == "kakumei":
		b.add_child(UI.label(L().t("Hedef: %s") % WorldPeople.vname(String(d.get("target", ""))), 16, UI.ACCENT))
	b.add_child(UI.label(L().t("Üye: %d / %d    Toplam güç: %d") % [PO().members().size(), PO().MAX, PO().power()], 16, UI.TEXT))
	var k = AP()._box(v)
	var funds := int(d.get("funds", 0))
	k.add_child(UI.icon_label("coin", L().t("KASA"), 17, Color(0.95, 0.85, 0.65)))
	k.add_child(UI.label("%s Ryō" % AP()._num(funds), 40, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	k.add_child(UI.label(L().t("Örgüt her 5 dakikada bir \"gün\" işler; amaca göre gelir kasada birikir."), 14, UI.MUTED))
	if funds > 0:
		k.add_child(UI.primary(L().t("Kasadan al (%s Ryō)") % AP()._num(funds), func():
			Progress.add_ryo(funds)
			d["funds"] = 0
			Menus.clear()
			open("genel"), 320, "coin"))
	var hb = AP()._box(v)
	hb.add_child(UI.label(L().t("SIĞINAK"), 17, Color(0.95, 0.85, 0.65)))
	if d.get("build", false):
		hb.add_child(UI.label(L().t("Yer seçiliyor: köylerin dışında istediğin yere git, [F] ile kur."), 14, UI.MUTED))
		hb.add_child(UI.button(L().t("Kurmaktan vazgeç"), func():
			PO().build_cancel()
			Menus.clear()
			open("genel"), 260))
	else:
		hb.add_child(UI.label(L().t("Örgütün sığınağını dünyada istediğin yere taşı. Bedel: %d Ryō (önce kasadan).") % PO().BUILD_COST, 14, UI.MUTED))
		hb.add_child(UI.button(L().t("Yeni sığınak kur"), func():
			PO().build_start()
			Menus.clear(), 260))
	v.add_child(UI.button(L().t("Örgütü dağıt"), func():
		Hud.dialog(String(d["name"]), L().t("Örgütü dağıtırsan üyeler kendi yoluna gider. Emin misin?"), [
			{"label": L().t("Dağıt"), "cb": func():
				PO().dissolve()
				Menus.clear()
				open("kur")}, {"label": L().t("Vazgeç"), "cb": func(): pass}]), 220))


# ------------------------------------------------------------------ üyeler
static func _tab_uye(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	AP()._title(v, "ÜYELER")
	var ms: Array = PO().members()
	if ms.is_empty():
		v.add_child(UI.label(L().t("Henüz üye yok. \"Üye Ara\" sekmesinden ulak gönder."), 16, UI.MUTED))
		return
	var g := _grid(v, 2)
	for p in ms:
		var pid := String(p["id"])
		var c = UI.card(UI.LINE)
		c.custom_minimum_size = Vector2(560, 0)
		var h = UI.hbox(16)
		c.add_child(h)
		h.add_child(AP()._portrait(_person_look(p), Vector2(150, 185)))
		var cv = UI.vbox(8)
		h.add_child(cv)
		cv.add_child(UI.label(String(p["name"]), 22, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(UI.label(L().t("Güç %d") % int(p["level"]), 17, Color(0.95, 0.35, 0.3), HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(UI.label(L().t("Kökeni: %s") % WorldPeople.vname(String(p["village"])), 15, Color(0.95, 0.85, 0.65)))
		var wn := String(p.get("weapon", "")) if p.has("given_wpn") else ""
		if wn != "":
			cv.add_child(UI.label(L().t("Verdiğin silah: %s") % L().t(String(Gear.item(wn).get("name", wn))), 15, Color(0.7, 0.95, 0.8)))
		for gs in (p.get("given_acc", {}) as Dictionary):
			var an := String(Gear.item(String(p["given_acc"][gs].get("id", ""))).get("name", ""))
			cv.add_child(UI.label(L().t("Verdiğin eşya: %s") % L().t(an), 15, Color(0.7, 0.95, 0.8)))
		var pp: Dictionary = p
		cv.add_child(UI.button(L().t("Silah ver..."), func():
			Menus.clear()
			Friends.weapon_dialog(String(pp["name"]), pp, func(): pass), 200))
		cv.add_child(UI.button(L().t("Aksesuar ver..."), func():
			Menus.clear()
			Friends.accessory_dialog(String(pp["name"]), pp, func(): pass), 200))
		cv.add_child(UI.button(L().t("Örgütten çıkar"), func():
			(PO().D()["members"] as Array).erase(pid)
			WorldPeople.get_p(pid).erase("porg")
			Menus.clear()
			open("uye"), 200))
		g.add_child(c)


# ------------------------------------------------------------------ aday ara
static func _tab_ara(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	AP()._title(v, "ÜYE ARA", "Amacına uyan adaylar; ulak gönderirsin, kabul edip etmemek onların elinde")
	if PO().members().size() >= PO().MAX:
		v.add_child(UI.label(L().t("Örgüt dolu (%d üye).") % PO().MAX, 16, UI.MUTED))
		return
	var cs: Array = PO().candidates()
	if cs.is_empty():
		v.add_child(UI.label(L().t("Şu an bu amaca uyan aday yok. Dünya değiştikçe yenileri çıkar."), 16, UI.MUTED))
		return
	var g := _grid(v, 3)
	for p in cs:
		var pid := String(p["id"])
		var c = UI.card(UI.LINE)
		c.custom_minimum_size = Vector2(380, 0)
		var h = UI.hbox(14)
		c.add_child(h)
		h.add_child(AP()._portrait(_person_look(p), Vector2(120, 150)))
		var cv = UI.vbox(4)
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(cv)
		cv.add_child(UI.label(String(p["name"]), 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(UI.label(L().t("Güç %d") % int(p["level"]), 15, Color(0.95, 0.35, 0.3), HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(UI.label(L().t("Kaçak") if WorldPeople.is_rogue(p) else L().t("%s ninjası (köyüne bağı zayıf)") % WorldPeople.vname(String(p["village"])), 13, UI.MUTED))
		cv.add_child(UI.button(L().t("Ulak gönder"), func(): _after(func(): PO()._invite(pid), "ara"), 180))
		g.add_child(c)


# ------------------------------------------------------------------ görev (amaca göre)
static func _tab_gorev(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	var d: Dictionary = PO().D()
	var goal := String(d["goal"])
	AP()._title(v, "GÖREV")
	var b = AP()._box(v)
	match goal:
		"kariudo":
			b.add_child(UI.label(L().t("Avcıların hedefi"), 20, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
			b.add_child(UI.label(L().t("En az 2 üye gerekir; şans üyelerin toplam gücüne bağlı. Yakalanan canavar senin mühür kabına gelir."), 14, UI.MUTED))
			var free: Array = [""] + WorldAkatsuki._free_beasts()
			var row = UI.hbox(8)
			b.add_child(row)
			var cur := String(d.get("hunt", ""))
			var lbl = UI.label(TailedBeasts._bname(cur) if cur != "" else L().t("hedef yok"), 18, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, true)
			lbl.custom_minimum_size = Vector2(300, 0)
			var step = func(dd: int):
				var i0: int = maxi(0, free.find(String(d.get("hunt", ""))))
				var nx: String = String(free[(i0 + dd + free.size()) % free.size()])
				d["hunt"] = nx
				lbl.text = TailedBeasts._bname(nx) if nx != "" else L().t("hedef yok")
			row.add_child(UI.button("◀", func(): step.call(-1), 48))
			row.add_child(lbl)
			row.add_child(UI.button("▶", func(): step.call(1), 48))
		"kakumei":
			var tgt := String(d.get("target", ""))
			var need: int = PO()._need(tgt)
			b.add_child(UI.label(L().t("%s'ye saldırı") % WorldPeople.vname(tgt), 20, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
			b.add_child(UI.label(L().t("Güç %d / gereken %d") % [PO().power(), need], 16, UI.ACCENT))
			var bar = UI.bar(Color(0.85, 0.2, 0.22), 560, 14)
			bar.max_value = need
			bar.value = mini(PO().power(), need)
			b.add_child(bar)
			b.add_child(UI.label(L().t("Başarırsan Kage devrilir, en güçlü üyen Kage olur. Başaramazsan üyelerinin bir kısmı ölür."), 14, UI.MUTED))
			b.add_child(UI.primary(L().t("Saldırı emri ver"), func(): _after(func(): PO()._assault(), "gorev"), 260, "flame"))
		_:
			b.add_child(UI.label(L().t(String(PO().GOALS[goal]["desc"])), 17, UI.CREAM))
			b.add_child(UI.label(L().t("Örgüt bu işi kendi yürütür; gelir kasada birikir."), 14, UI.MUTED))


# ------------------------------------------------------------------ rehineler (Kidnap)
static func _tab_rehine(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	var K = LazyFx.g("Kidnap")
	AP()._title(v, "REHİNELER")
	var held: Array = K.D()["held"]
	if held.is_empty():
		v.add_child(UI.label(L().t("Sığınağında rehine yok."), 16, UI.MUTED))
		return
	var g := _grid(v, 2)
	for r in held:
		var rr: Dictionary = r
		var c = UI.card(UI.LINE)
		c.custom_minimum_size = Vector2(560, 0)
		var h = UI.hbox(16)
		c.add_child(h)
		var lk: Dictionary = (rr.get("look", {}) as Dictionary).duplicate()
		h.add_child(AP()._portrait(lk, Vector2(140, 175)))
		var cv = UI.vbox(6)
		h.add_child(cv)
		cv.add_child(UI.label(String(rr["name"]), 22, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		cv.add_child(UI.label(L().t("%s köyünden%s") % [K._vn(String(rr["vid"])), L().t(", ninja") if bool(rr["ninja"]) else ""], 15, Color(0.95, 0.85, 0.65)))
		cv.add_child(UI.label(L().t("Fidye mektubu yolda; köyünün cevabı bekleniyor.") if rr.has("ransom") else L().t("İplerle bağlı, sana öfkeyle bakıyor."), 13, UI.MUTED))
		if not rr.has("ransom"):
			cv.add_child(UI.button(L().t("Fidye iste (%s Ryō)") % AP()._num(K._price(rr)), func(): _after(func(): K._ransom(rr), "rehine"), 240))
		if not rr.get("asked", false):
			cv.add_child(UI.button(L().t("Sorgula"), func(): _after(func(): K._interrogate(rr), "rehine"), 240))
		if bool(rr["ninja"]):
			cv.add_child(UI.button(L().t("Yanına geçmeye ikna et"), func(): _after(func(): K._persuade(rr), "rehine"), 240))
		cv.add_child(UI.button(L().t("Serbest bırak"), func(): _after(func(): K._release(rr, true), "rehine"), 240))
		g.add_child(c)

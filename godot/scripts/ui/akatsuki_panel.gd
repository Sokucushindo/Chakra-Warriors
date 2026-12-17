extends RefCounted
## Akatsuki bilgi panosu (2026-11-30 Discord önerisi "Akatsuki Information Panel"): yalnız mağarada, üyeye, F ile açılır.
##  · Bingo Kitabı: örgütün ödül için izlediği kaçaklar (portre, lakap, ödül, takip et)
##  · Üyeler: yüzük, ortak, rütbe (portreli)
##  · Kasa: mevcut para, hedef (1.000.000 Ryō: dolunca örgüt casus / kiralık ağı kurar, canavar avları hızlanır), cepten koy
##  · Ortağın: güven (birlikte geçen zaman, avlar), "takıma al": ortağın dışarıda yanında yürür, dövüşür
const TARGET := 1000000
## Kasa kademeleri (2026-11-30 Discord önerisi: "1 milyondan sonra konan para işe yaramıyor, en az 3 milyon olmalı"):
## 1 milyon av ağı (canavar avı x1.5), 2 milyon kiralık ninjalar (ödül avı geliri +%50, av x1.75), 3 milyon kara pazar ağı
## (av x2, örgüte daha güçlü kaçaklar katılır). 3 milyondan sonra kasaya para konmaz.
const TIERS := [[1000000, "Av ağı", "Casus ve izci ağı: kuyruklu canavar avları hızlanır."],
	[2000000, "Kiralık ninjalar", "Kiralık ninjalar ödül avına katılır: ödül avı geliri artar, avlar daha da hızlanır."],
	[3000000, "Kara pazar ağı", "Kara pazar ve muhbir ağı: canavarlar en hızlı bulunur, boş yüzükler daha çabuk dolar."]]
const CAP := 3000000
const AMOUNTS := [10000, 50000, 100000, 250000, -1]

static var _amt := 0
static var mate: Node = null
static var _t := 0.0


static func L():
	return LazyFx.g("Lang")


static func me() -> Dictionary:
	return WorldAkatsuki.D()["me"]


static var tab := "genel"


## Taslağa göre (kullanıcının gönderdiği 1-3.jpg): solda sekme rayı (Genel Bakış, Kasa, Bingo Kitabı, Üyeler, Hedefler),
## sağda büyük başlık + kırmızı fırça çizgisi + portreli kartlar
static func open(t := "") -> void:
	if not WorldAkatsuki.player_in():
		return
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
	var tabs := [["genel", "info", "Genel Bakış"], ["kasa", "coin", "Kasa"], ["bingo", "book", "Bingo Kitabı"], ["uye", "person", "Üyeler"], ["hedef", "flame", "Hedefler"]]
	if WorldAkatsuki.player_leads():
		tabs.push_front(["lider", "star", "Liderlik"])   # lider: örgüt yönetimi (eski diyalog seçenekleri)
	elif tab == "lider":
		tab = "genel"
	for tt in tabs:
		rail.add_child(UI.icon_button(tt[1], L().t(tt[2]), func():
			tab = tt[0]
			Menus.clear()
			open(), 90, tab == tt[0]))
	var v = UI.vbox(14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(v)
	match tab:
		"kasa": _tab_kasa(v)
		"bingo": _tab_bingo(v)
		"uye": _tab_uye(v)
		"hedef": _tab_hedef(v)
		"lider": _tab_lider(v)
		_: _tab_genel(v)
	Menus._close_button(bg, func(): ExamUI._resume())


static func _title(v: Control, t: String, sub := "") -> void:
	var UI = LazyFx.g("UI")
	v.add_child(UI.label(L().t(t), 40, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	v.add_child(UI.brush_line(190, Color(0.75, 0.12, 0.1)))
	if sub != "":
		v.add_child(UI.label(L().t(sub), 18, Color(0.95, 0.85, 0.65)))


static func _box(v: Control) -> VBoxContainer:
	var UI = LazyFx.g("UI")
	var c = UI.card(UI.LINE)
	v.add_child(c)
	var cv = UI.vbox(8)
	c.add_child(cv)
	return cv


static func _tab_genel(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	var d: Dictionary = WorldAkatsuki.D()
	_title(v, "GENEL BAKIŞ")
	var g = _box(v)
	var ld: Dictionary = WorldAkatsuki.leader()
	g.add_child(UI.label(L().t("Lider: %s") % (L().t("sen") if WorldAkatsuki.player_leads() else String(ld.get("name", "?"))), 18, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	g.add_child(UI.label(L().t("Dönem: %s") % (L().t("canavar avı") if String(d["phase"]) == "biju" else L().t("para (ödül avı)")), 16, UI.TEXT))
	g.add_child(UI.label(L().t("Heykeldeki canavar: %d / 9    Üye: %d    Kasa: %s Ryō") % [WorldAkatsuki.sealed_n(), WorldAkatsuki.members().size() + 1, _num(int(d["funds"]))], 16, UI.TEXT))
	g.add_child(UI.label(L().t("Senin yüzüğün: %s") % WorldAkatsuki.ring(WorldAkatsuki.slot_of("player")), 16, UI.ACCENT))
	if not WorldAkatsuki.player_leads():   # liderin gölgesiyle konuşma: canavar teslimi, mühür töreni, meydan okuma
		v.add_child(UI.primary(L().t("Liderle konuş (teslim, tören, meydan okuma)"), func():
			Menus.clear()
			ExamUI._resume()
			WorldAkatsuki.leader_dialog(), 420, "person"))
	v.add_child(UI.header(L().t("ORTAĞIN"), 20))
	var pv = _box(v)
	var pid: String = WorldAkatsuki.partner_of("player")
	var p: Dictionary = WorldPeople.get_p(pid) if pid != "" else {}
	if p.is_empty():
		pv.add_child(UI.label(L().t("Yüzüğünün eşi henüz boş; örgüt sana bir ortak arıyor."), 16, UI.MUTED))
		return
	var h = UI.hbox(16)
	pv.add_child(h)
	h.add_child(_portrait(_look(p), Vector2(170, 210)))
	var iv = UI.vbox(8)
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(iv)
	iv.add_child(UI.label(String(p["name"]), 26, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	iv.add_child(UI.label(L().t("%s yüzüğü  •  Güç %d") % [WorldAkatsuki.ring(WorldAkatsuki.slot_of(pid)), int(p["level"])], 16, Color(0.95, 0.85, 0.65)))
	var tr := int(me().get("trust", 10))
	iv.add_child(UI.label(L().t("Güven: %s (%d/100)") % [L().t(_trust_name(tr)), tr], 17, UI.ACCENT))
	var tb = UI.bar(Color(0.85, 0.2, 0.22), 420, 12)
	tb.value = tr
	iv.add_child(tb)
	iv.add_child(UI.label(L().t("Birlikte geçen zaman ve kasaya katkın güveni artırır."), 14, UI.MUTED))
	var on := bool(me().get("follow", false))
	iv.add_child(UI.button(L().t("Konuş"), func():
		Menus.clear()
		ExamUI._resume()
		talk_member(pid), 240, "person"))
	iv.add_child(UI.primary(L().t("Takımdan çıkar") if on else L().t("Takıma al"), func():
		me()["follow"] = not on
		if on:
			despawn()
		Menus.clear()
		open(), 240, "person"))


static func _tab_kasa(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	var d: Dictionary = WorldAkatsuki.D()
	var funds := int(d["funds"])
	_title(v, "KASA")
	var a = _box(v)
	a.add_child(UI.icon_label("coin", L().t("MEVCUT RYŌ"), 17, Color(0.95, 0.85, 0.65)))
	a.add_child(UI.label("%s Ryō" % _num(funds), 44, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	var b = _box(v)
	b.add_child(UI.icon_label("star", L().t("HEDEFLER"), 17, Color(0.95, 0.85, 0.65)))
	for tt in TIERS:
		var got: bool = funds >= int(tt[0])
		var tr0 = UI.hbox(12)
		b.add_child(tr0)
		var nl0 = UI.label(("✔ " if got else "") + "%s Ryō — %s" % [_num(int(tt[0])), L().t(String(tt[1]))], 20, UI.CREAM if got else UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
		nl0.custom_minimum_size = Vector2(460, 0)
		tr0.add_child(nl0)
		tr0.add_child(UI.label(L().t(String(tt[2])), 14, UI.MUTED if not got else Color(0.6, 0.85, 0.55)))
	var nxt := 0
	for tt in TIERS:
		if funds < int(tt[0]):
			nxt = int(tt[0])
			break
	var bar = UI.bar(UI.GOLD, 560, 14)
	bar.max_value = CAP
	bar.value = mini(funds, CAP)
	b.add_child(bar)
	b.add_child(UI.label(L().t("Sonraki hedefe kalan: %s Ryō") % _num(nxt - funds) if nxt > 0 else L().t("Bütün hedeflere ulaşıldı: kasa dolu."), 16, Color(0.95, 0.85, 0.65)))
	if nxt == 0:   # son kademe: kasaya para konmaz (eskiden konan para hiçbir işe yaramıyordu)
		if WorldAkatsuki.player_leads() and funds > 0:
			v.add_child(UI.button(L().t("Lider olarak kasadan al (%s Ryō)") % _num(funds), func():
				Progress.add_ryo(funds)
				WorldAkatsuki.D()["funds"] = 0
				Menus.clear()
				open("kasa"), 340, "coin"))
		return
	var row = UI.hbox(8)
	v.add_child(row)
	var amt_lbl = UI.label("", 18, UI.CREAM, HORIZONTAL_ALIGNMENT_CENTER, true)
	amt_lbl.custom_minimum_size = Vector2(220, 0)
	var show_amt = func():
		var x: int = AMOUNTS[_amt]
		amt_lbl.text = L().t("Cebin hepsi (%s)") % _num(int(Game.profile.get("ryo", 0))) if x < 0 else "%s Ryō" % _num(x)
	row.add_child(UI.button("◀", func():
		_amt = (_amt - 1 + AMOUNTS.size()) % AMOUNTS.size()
		show_amt.call(), 48))
	row.add_child(amt_lbl)
	row.add_child(UI.button("▶", func():
		_amt = (_amt + 1) % AMOUNTS.size()
		show_amt.call(), 48))
	row.add_child(UI.primary(L().t("Cebinden kasaya koy"), func(): _donate(), 280, "coin"))
	show_amt.call()
	if WorldAkatsuki.player_leads() and funds > 0:
		v.add_child(UI.button(L().t("Lider olarak kasadan al (%s Ryō)") % _num(funds), func():
			Progress.add_ryo(funds)
			WorldAkatsuki.D()["funds"] = 0
			Menus.clear()
			open("kasa"), 340, "coin"))


static func _tab_bingo(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	_title(v, "BİNGO KİTABI", "Akatsuki'nin ödül için izlediği kaçaklar")
	v.add_child(UI.label(L().t("KAÇAK HEDEFLER"), 18, Color(0.95, 0.75, 0.45), HORIZONTAL_ALIGNMENT_LEFT, true))
	var sc = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	sc.add_child(grid)
	var bl: Array = (Missions._bingo()["list"] as Array).filter(func(e): return String(e.get("status", "alive")) == "alive")
	bl.sort_custom(func(a, b): return int(a.get("bounty", 0)) > int(b.get("bounty", 0)))
	for e in bl.slice(0, 9):
		grid.add_child(_target_card(e))
	if bl.is_empty():
		v.add_child(UI.label(L().t("Şu an izlenen kaçak yok."), 16, UI.MUTED))


static func _tab_uye(v: VBoxContainer) -> void:
	_title(v, "ÜYELER")
	var sc = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var mg = GridContainer.new()
	mg.columns = 2
	mg.add_theme_constant_override("h_separation", 18)
	mg.add_theme_constant_override("v_separation", 18)
	sc.add_child(mg)
	var sl: Array = WorldAkatsuki.D()["slots"]
	for i in sl.size():
		if String(sl[i]) != "":
			mg.add_child(_member_card(i, String(sl[i])))


static func _tab_hedef(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	var d: Dictionary = WorldAkatsuki.D()
	_title(v, "HEDEFLER")
	var g = _box(v)
	if String(d["phase"]) == "biju":
		g.add_child(UI.label(L().t("Dönemin amacı: dokuz kuyruklu canavarı heykele mühürlemek."), 17, UI.CREAM))
		if String(d.get("biju_why", "")) == "time":
			g.add_child(UI.label(L().t("Kasa 1.000.000 Ryō'ya dolmadan bir yıl geçtiği için lider avı başlattı."), 14, UI.MUTED))
		if WorldAkatsuki.sealed_n() > 0:
			g.add_child(UI.label(L().t("Örgüt sen katılmadan önce de çalışıyordu: heykeldeki canavarları önceki üyeler yakaladı."), 14, UI.MUTED))
	else:
		g.add_child(UI.label(L().t("Dönemin amacı: ödül avıyla kasayı doldurmak. Kasa 1.000.000 Ryō'ya dolunca (en geç bir yıl içinde) Rinnegan sahibi lider kuyruklu canavar avını başlatır."), 17, UI.CREAM))
	g.add_child(UI.label(L().t("Heykeldeki canavar: %d / 9") % WorldAkatsuki.sealed_n(), 16, UI.ACCENT))
	v.add_child(UI.header(L().t("TAKIMLARIN AVI"), 20))
	var t = _box(v)
	var sl: Array = d["slots"]
	var asg: Dictionary = d["assign"]
	for pair in range(1, 5):
		var ids = [String(sl[pair * 2]) if pair * 2 < sl.size() else "", String(sl[pair * 2 + 1]) if pair * 2 + 1 < sl.size() else ""]
		var names = ids.filter(func(x): return x != "").map(func(x): return L().t("sen") if x == "player" else String(WorldPeople.get_p(x).get("name", "?")))
		if names.is_empty():
			continue
		var tg := String(asg.get(str(pair), ""))
		t.add_child(UI.label("%s  —  %s" % [" & ".join(PackedStringArray(names)), (L().t("hedef: %s") % TailedBeasts._bname(tg)) if tg != "" else L().t("hedef yok")], 16, UI.TEXT))


## Liderlik (oyuncu Akatsuki'nin lideri): dönem, takımların avı (◀ ▶ hedef), yüzük adayları (portreli), mühür
static func _tab_lider(v: VBoxContainer) -> void:
	var UI = LazyFx.g("UI")
	var d: Dictionary = WorldAkatsuki.D()
	_title(v, "LİDERLİK", "Örgüt senin emrinde")
	var sc = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var col = UI.vbox(14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(col)
	# dönem
	var e = _box(col)
	var biju := String(d["phase"]) == "biju"
	e.add_child(UI.label(L().t("Dönem: %s") % (L().t("canavar avı") if biju else L().t("para (ödül avı)")), 20, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	e.add_child(UI.label(L().t("Para döneminde takımlar ödül avıyla kasayı doldurur; canavar avında her takım bir kuyruklu canavarın peşine düşer (bütün yüzükler, %d üye, dolu olmalı).") % WorldAkatsuki.HUNT_MIN, 14, UI.MUTED))
	e.add_child(UI.primary(L().t("Para dönemine dön (ödül avı)") if biju else L().t("Canavar avını başlat"), func():
		if not biju and not WorldAkatsuki.full():
			Hud.msg(L().t("Yüzükler eksik: bütün %d yüzük sahibini bulmadan canavar avı başlamaz.") % WorldAkatsuki.HUNT_MIN, Color(0.9, 0.4, 0.4))
			return
		d["phase"] = "kane" if biju else "biju"
		if not biju:
			WorldAkatsuki._news("Akatsuki artık kuyruklu canavarların peşinde.", true)
		Menus.clear()
		open("lider"), 320, "flame"))
	# takımların avı
	if biju:
		col.add_child(UI.header(L().t("TAKIMLARIN AVI"), 20))
		var t = _box(col)
		var sl: Array = d["slots"]
		var free: Array = [""] + WorldAkatsuki._free_beasts()
		for pair in range(1, 5):
			var ids = [String(sl[pair * 2]) if pair * 2 < sl.size() else "", String(sl[pair * 2 + 1]) if pair * 2 + 1 < sl.size() else ""]
			var team = ids.filter(func(x): return x != "" and (x == "player" or WorldAkatsuki._ok(x)))
			if team.is_empty():
				continue
			var names = team.map(func(x): return L().t("sen") if x == "player" else String(WorldPeople.get_p(x)["name"]))
			var row = UI.hbox(10)
			t.add_child(row)
			var nl = UI.label(" & ".join(PackedStringArray(names)), 16, UI.CREAM)
			nl.custom_minimum_size = Vector2(380, 0)
			row.add_child(nl)
			var key := str(pair)
			var cur := String((d["assign"] as Dictionary).get(key, ""))
			var lbl = UI.label(TailedBeasts._bname(cur) if cur != "" else L().t("hedef yok"), 16, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER, true)
			lbl.custom_minimum_size = Vector2(260, 0)
			var step = func(dd: int):
				var c0 := String((d["assign"] as Dictionary).get(key, ""))
				var i0: int = maxi(0, free.find(c0))
				var nx: String = String(free[(i0 + dd + free.size()) % free.size()])
				if nx == "":
					(d["assign"] as Dictionary).erase(key)
				else:
					d["assign"][key] = nx
				lbl.text = TailedBeasts._bname(nx) if nx != "" else L().t("hedef yok")
			row.add_child(UI.button("◀", func(): step.call(-1), 48))
			row.add_child(lbl)
			row.add_child(UI.button("▶", func(): step.call(1), 48))
	# takımlar ve ortaklar: her yüzüğün kişisini değiştir (kendi ortağın dahil)
	col.add_child(UI.header(L().t("TAKIMLAR VE ORTAKLAR"), 20))
	var tm = _box(col)
	tm.add_child(UI.label(L().t("Yüzük yerinde kalır; kişiler yer değiştirir. Sana gönlü kırık üye eşleşmeyi reddedebilir."), 14, UI.MUTED))
	var slt: Array = d["slots"]
	for pair in 5:
		var rowt = UI.hbox(10)
		tm.add_child(rowt)
		rowt.add_child(UI.label(L().t("Senin takımın") if pair == 0 else L().t("Takım %d") % pair, 16, Color(0.95, 0.85, 0.65), HORIZONTAL_ALIGNMENT_LEFT, true))
		for k in 2:
			var si: int = pair * 2 + k
			if si >= slt.size():
				continue
			var sid := String(slt[si])
			var nmt: String = L().t("sen") if sid == "player" else (String(WorldPeople.get_p(sid).get("name", "")) if WorldAkatsuki._ok(sid) else L().t("(boş yüzük)"))
			var nlt = UI.label("%s: %s" % [WorldAkatsuki.ring(si), nmt], 15, UI.CREAM)
			nlt.custom_minimum_size = Vector2(300, 0)
			rowt.add_child(nlt)
			if sid != "player":
				var sidx: int = si
				rowt.add_child(UI.button(L().t("Değiştir"), func(): _swap_pick(sidx), 120))
	# mühür
	var jar: Array = TailedBeasts.jarred()
	if not jar.is_empty() or not WorldAkatsuki.sealing().is_empty():
		col.add_child(UI.header(L().t("MÜHÜR"), 20))
		var m = _box(col)
		if not WorldAkatsuki.sealing().is_empty():
			m.add_child(UI.primary(L().t("Mühür törenini yönet"), func():
				Menus.clear()
				ExamUI._resume()
				WorldAkatsuki.ritual(), 300, "flame"))
		for bid in jar:
			var b2 := String(bid)
			m.add_child(UI.button(L().t("Heykele mühürle: %s") % TailedBeasts._bname(b2), func():
				WorldAkatsuki.capture(b2, String(Game.profile.get("name", "")), ["player"])
				Menus.clear()
				open("lider"), 340, "flame"))
	# yeni üye: Gedō Mazō'nun bulduğu aday (otomatik alım yok; 2026-11-30 Discord önerisi, kullanıcı: "adamın dediği gibi yap")
	col.add_child(UI.header(L().t("GEDŌ MAZŌ'NUN BULDUĞU ADAY"), 20))
	var sl2: Array = d["slots"]
	if sl2.find("", 1) < 0:
		col.add_child(UI.label(L().t("Sahipsiz yüzük kalmadı. Yer açmak için Üyeler sekmesinden bir yüzük al."), 15, UI.MUTED))
		return
	var AR = LazyFx.g("AkaRecruit")
	var cp: Dictionary = AR.cand()
	if cp.is_empty():
		col.add_child(UI.label(L().t("Heykel henüz bir aday bulmadı. Boş yüzük varken Gedō Mazō dünyayı tarar; bulunca haber gelir."), 15, UI.MUTED))
		return
	var cc = UI.card(UI.LINE)
	col.add_child(cc)
	var ch = UI.hbox(16)
	cc.add_child(ch)
	ch.add_child(_portrait(WorldPeople.arch_of(cp).get("look", {}), Vector2(150, 185)))
	var cv = UI.vbox(8)
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(cv)
	cv.add_child(UI.label(String(cp["name"]), 24, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	cv.add_child(UI.label(L().t("Güç %d") % int(cp["level"]), 17, Color(0.95, 0.35, 0.3), HORIZONTAL_ALIGNMENT_LEFT, true))
	cv.add_child(UI.label(L().t("Kaçak") if WorldPeople.is_rogue(cp) else L().t("%s ninjası (köyüne bağı zayıf)") % WorldPeople.vname(String(cp["village"])), 14, UI.MUTED))
	var sc0: Dictionary = AR.D()
	var mode := String(sc0.get("mode", ""))
	if mode == "team" and float(sc0.get("team_until", 0.0)) > 0.0:
		cv.add_child(UI.label(L().t("Takım %d onu getirmeye gitti; dönünce haber verecekler.") % int(sc0.get("team", 1)), 16, UI.ACCENT))
		return
	if mode == "self":
		cv.add_child(UI.label(L().t("Yeri haritada işaretli: git, konuş, gücünü göster."), 16, UI.ACCENT))
	cv.add_child(UI.primary(L().t("Kendim gideceğim (izci yerini gösterir)"), func():
		AR.go_self()
		Menus.clear()
		ExamUI._resume(), 420, "map"))
	for pair in range(1, 5):
		var tp: float = AR.team_power(pair)
		if tp <= 0.0:
			continue
		var pr2: int = pair
		cv.add_child(UI.button(L().t("Takım %d'yi gönder (güç %d, başarı ~%%%d)") % [pair, int(tp), int(AR.team_chance(pair) * 100.0)], func():
			var res: String = AR.send_team(pr2)
			Menus.clear()
			open("lider")
			Hud.msg(res, Color(0.9, 0.4, 0.4), 6.0), 420))


static func _num(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func _trust_name(t: int) -> String:
	if t >= 80:
		return "Kardeş gibi"
	if t >= 55:
		return "Yoldaş"
	if t >= 30:
		return "Ortak"
	return "Yabancı"


static func _look(p: Dictionary) -> Dictionary:
	var a: Dictionary = WorldPeople.arch_of(p)
	WorldAkatsuki.dress(a, p)
	return a.get("look", {})


## Portre: kişinin gerçek modelinden bir kez çizilir, sonra sabit kalır (panoda çok kişi var: hepsi her kare çizilmesin)
static func _portrait(look: Dictionary, size: Vector2) -> Control:
	var frame = Panel.new()
	frame.custom_minimum_size = size
	frame.add_theme_stylebox_override("panel", LazyFx.g("UI")._box(Color(0.08, 0.06, 0.06), Color(0.55, 0.12, 0.12), 2, 6, 0))
	frame.clip_contents = true
	if look.is_empty():
		return frame
	var pv = Menus._model_preview(look, Vector3(0, 1.5, -1.6), Vector3(0, 1.42, 0), 30.0, false, size - Vector2(6, 6))
	pv.position = Vector2(3, 3)
	frame.add_child(pv)
	var sv: SubViewport = pv.get_child(0)
	frame.ready.connect(func():
		frame.get_tree().create_timer(1.5, true).timeout.connect(func():
			if is_instance_valid(sv):
				sv.render_target_update_mode = SubViewport.UPDATE_DISABLED))
	return frame


static func _target_card(e: Dictionary) -> Control:
	var UI = LazyFx.g("UI")
	var c = UI.card(UI.LINE)
	c.custom_minimum_size = Vector2(380, 0)
	var h = UI.hbox(14)
	c.add_child(h)
	var lk: Dictionary = (e.get("look", {}) as Dictionary).duplicate() if e.get("look") is Dictionary else {}
	h.add_child(_portrait(lk, Vector2(120, 150)))
	var v = UI.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UI.label(String(e.get("name", "?")), 17, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	if String(e.get("alias", "")) != "":
		v.add_child(UI.label("«%s»" % L().t(String(e["alias"])), 13, UI.MUTED))
	v.add_child(UI.label("%s Ryō" % _num(int(e.get("bounty", 0))), 16, Color(0.95, 0.35, 0.3), HORIZONTAL_ALIGNMENT_LEFT, true))
	var vid := String(e.get("village", ""))
	if vid != "":
		v.add_child(UI.label(L().t("%s kaçağı") % LazyFx.g("WorldRelations").vn(vid), 13, UI.MUTED))
	var id = e.get("id")
	var tracked := bool(e.get("tracked", false))
	v.add_child(UI.button(L().t("Takipte") if tracked else L().t("Takip et"), func():
		Missions.track_bounty(id)
		Menus.clear()
		open(), 150))
	return c


static func _member_card(i: int, id: String) -> Control:
	var UI = LazyFx.g("UI")
	var c = UI.card(Color(0.55, 0.1, 0.12) if id == "player" else UI.LINE)
	c.custom_minimum_size = Vector2(560, 0)
	var outer = UI.vbox(8)
	c.add_child(outer)
	var rank0: String = L().t("LİDER") if String(WorldAkatsuki.D()["leader"]) == id else L().t("ÜYE")
	outer.add_child(UI.label(rank0, 18, Color(0.95, 0.75, 0.45), HORIZONTAL_ALIGNMENT_LEFT, true))
	var h = UI.hbox(16)
	outer.add_child(h)
	var name := ""
	var lv := 0
	var lk := {}
	if id == "player":
		name = String(Game.profile.get("name", ""))
		lv = int(Game.profile.get("level", 1))
		# oyunun gerçek bedeni (yaşıyla): kayıttaki görünüşte yaş yok, portre çocuk çiziliyordu (2026-11-30)
		lk = Game.player._look_with_age() if Game.player else (Game.profile.get("look", {}) as Dictionary).duplicate()
		lk["own_hair"] = true
	else:
		var p: Dictionary = WorldPeople.get_p(id)
		if p.is_empty():
			return c
		name = String(p["name"])
		lv = int(p["level"])
		lk = _look(p)
	h.add_child(_portrait(lk, Vector2(170, 210)))
	var v = UI.vbox(10)
	h.add_child(v)
	v.add_child(UI.label(name, 24, UI.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
	var pid: String = WorldAkatsuki.partner_of(id)
	var pn: String = L().t("sen") if pid == "player" else (String(WorldPeople.get_p(pid).get("name", "—")) if pid != "" else "—")
	v.add_child(UI.label(L().t("Ortak: %s") % pn, 18, Color(0.95, 0.85, 0.65)))
	var rank: String = L().t("Lider") if String(WorldAkatsuki.D()["leader"]) == id else L().t("Üye")
	v.add_child(UI.label(L().t("Akatsuki rütbesi: %s") % rank, 18, Color(0.95, 0.85, 0.65)))
	v.add_child(UI.label(L().t("%s yüzüğü  •  Güç %d") % [WorldAkatsuki.ring(i), lv], 15, UI.MUTED))
	if id != "player":
		var bd := bond(id)
		v.add_child(UI.label(L().t("Sana gönlü: %s (%d/100)") % [L().t(_trust_name(bd)), bd], 15, UI.ACCENT))
		v.add_child(UI.button(L().t("Konuş"), func():
			Menus.clear()
			ExamUI._resume()
			talk_member(id), 160))
	if WorldAkatsuki.player_leads() and id != "player" and i > 0:
		v.add_child(UI.button(L().t("Yüzüğünü al (kov)"), func():
			WorldAkatsuki.expel(id)
			Menus.clear()
			open("uye"), 220))
	return c


# ------------------------------------------------------------------ gönül + konuşma (2026-11-30 kullanıcı: "üyelerle aramı iyileştirecek seçenek yok, konuşamıyorum")
## Ortağın gönlü "güven"dir (ortak kutusu); öteki üyelerinki ayrı tutulur. Gönül kırık (<15) üye liderin eşleştirmesini reddeder,
## sen liderken zamanla örgütten ayrılabilir (WorldAkatsuki.bond_tick).
static func bond(id: String) -> int:
	if id != "" and id == WorldAkatsuki.partner_of("player"):
		return int(me().get("trust", 10))
	return int((me().get("bond", {}) as Dictionary).get(id, 10))


static func add_bond(id: String, n: int) -> void:
	if id != "" and id == WorldAkatsuki.partner_of("player"):
		me()["trust"] = clampi(int(me().get("trust", 10)) + n, 0, 100)
		return
	if not me().has("bond"):
		me()["bond"] = {}
	me()["bond"][id] = clampi(bond(id) + n, 0, 100)


const CHAT := {
	"cold": ["Konuşacak bir şeyimiz yok.", "Yüzük bizi birleştiriyor, o kadar.", "Bana güvenmeni beklemiyorum. Ben de sana güvenmiyorum."],
	"warm": ["Son avda arkamı kolladın. Unutmam.", "Köyümü bıraktığım geceyi hâlâ düşünüyorum...", "Bu örgütte çoğu kişi kendi peşinde. Sen farklısın."],
	"close": ["Lider ne derse desin, senin yanında dururum.", "Bir gün bu pelerini çıkarırsak... ne yaparsın?", "Sırtımı yalnız sana dönerim."],
}


static func talk_member(id: String) -> void:
	var p: Dictionary = WorldPeople.get_p(id)
	if p.is_empty() or not WorldAkatsuki._ok(id):
		return
	var nm := String(p["name"])
	var who := "%s — Akatsuki" % nm
	var bd := bond(id)
	var tier := "cold" if bd < 35 else ("warm" if bd < 70 else "close")
	var now := Time.get_unix_time_from_system()
	if not me().has("talk_t"):
		me()["talk_t"] = {}
	var last := float((me()["talk_t"] as Dictionary).get(id, 0.0))
	var opts := []
	opts.append({"label": L().t("Sohbet et"), "cb": func():
		if now - last < 120.0:
			Hud.dialog(who, L().t("Az önce konuştuk. Sonra."), [])
			return
		me()["talk_t"][id] = now
		add_bond(id, 3)
		Hud.dialog(who, L().t(String((CHAT[tier] as Array).pick_random())) + "\n\n" + L().t("(Gönlü +3: %d/100)") % bond(id), [])})
	opts.append({"label": L().t("Hediye ver (−5.000 Ryō)"), "cb": func():
		if int(Game.profile.get("ryo", 0)) < 5000:
			Hud.dialog(who, L().t("Cebinde 5.000 Ryō yok."), [])
			return
		Progress.add_ryo(-5000)
		add_bond(id, 6)
		Hud.dialog(who, L().t("Parayı alıp pelerininin içine sokuyor. \"...İşime yarar.\"") + "\n\n" + L().t("(Gönlü +6: %d/100)") % bond(id), [])})
	var asked: Array = me().get("asked", [])
	if bd >= 30 and not id in asked:
		opts.append({"label": L().t("Geçmişini sor"), "cb": func():
			if not me().has("asked"):
				me()["asked"] = []
			(me()["asked"] as Array).append(id)
			add_bond(id, 4)
			var cr: Array = p.get("crimes", [])
			var why: String = L().t(String(cr[0])) if not cr.is_empty() else L().t("köyünden kaçtı")
			Hud.dialog(who, L().t("Uzun bir sessizlik. \"%s. Kimseye anlatmadım bunu.\"") % why + "\n\n" + L().t("(Gönlü +4: %d/100)") % bond(id), [])})
	if WorldAkatsuki.player_leads() and id != WorldAkatsuki.partner_of("player"):
		opts.append({"label": L().t("Ortağım ol"), "cb": func(): _swap(WorldAkatsuki.slot_of(id), 1)})
	var line: String = L().t({"cold": "Soğuk bir bakış atıyor. \"Ne istiyorsun?\"", "warm": "Başını kaldırıyor. \"Söyle.\"", "close": "Hafifçe gülümsüyor. \"Seni bekliyordum.\""}[tier])
	Hud.dialog(who, line + "\n" + L().t("Sana gönlü: %s (%d/100)") % [L().t(_trust_name(bd)), bd], opts)


## Lider: bir yüzüğe kimi koyacağını seç
static func _swap_pick(si: int) -> void:
	var sl: Array = WorldAkatsuki.D()["slots"]
	var opts := []
	for j in range(1, sl.size()):
		if j == si:
			continue
		var id := String(sl[j])
		if id == "player":
			continue
		var jj: int = j
		var lab: String = (String(WorldPeople.get_p(id)["name"]) if WorldAkatsuki._ok(id) else L().t("(boş yüzük)")) + "  —  " + WorldAkatsuki.ring(j)
		opts.append({"label": lab, "cb": func(): _swap(si, jj)})
	opts.append({"label": L().t("Vazgeç"), "cb": func(): open("lider")})
	Menus.clear()
	ExamUI._resume()
	Hud.dialog(L().t("Takımlar"), L().t("%s yüzüğüne kim geçsin?") % WorldAkatsuki.ring(si), opts)


## İki yüzüğün kişisini değiştirir; ortağın değişirse güven yeni ortağın gönlüne geçer
static func _swap(a: int, b: int) -> void:
	var d: Dictionary = WorldAkatsuki.D()
	var sl: Array = d["slots"]
	if a < 0 or b < 0 or a >= sl.size() or b >= sl.size() or a == b:
		return
	for id in [String(sl[a]), String(sl[b])]:
		if WorldAkatsuki._ok(id) and bond(id) < 15:
			Hud.dialog("%s — Akatsuki" % String(WorldPeople.get_p(id)["name"]), L().t("\"Senin emrinle yer değiştirmem. Önce bana güvenini göster.\" (gönlü kırık: konuş, hediye ver)"), [])
			return
	var old_p: String = WorldAkatsuki.partner_of("player")
	var old_tr := int(me().get("trust", 10))
	var t := String(sl[a])
	sl[a] = sl[b]
	sl[b] = t
	var new_p: String = WorldAkatsuki.partner_of("player")
	if new_p != old_p:
		if not me().has("bond"):
			me()["bond"] = {}
		if old_p != "":
			me()["bond"][old_p] = old_tr
		me()["trust"] = int((me()["bond"] as Dictionary).get(new_p, 10))
		despawn()
	Hud.msg(L().t("Yüzükler yer değiştirdi: %s ↔ %s") % [WorldAkatsuki.ring(a), WorldAkatsuki.ring(b)], Color(0.9, 0.4, 0.4), 5.0)
	open("lider")


static func _donate() -> void:
	var a: int = AMOUNTS[_amt]
	var have := int(Game.profile.get("ryo", 0))
	var give: int = have if a < 0 else mini(a, have)
	give = mini(give, maxi(0, CAP - int(WorldAkatsuki.D()["funds"])))   # son hedefin üstü konmaz
	if give <= 0:
		Hud.msg(L().t("Cebinde koyacak para yok."), Color(1, 0.6, 0.5))
		return
	Progress.add_ryo(-give)
	var d: Dictionary = WorldAkatsuki.D()
	var before := int(d["funds"])
	d["funds"] = before + give
	me()["trust"] = mini(100, int(me().get("trust", 10)) + maxi(1, give / 50000))
	for tt in TIERS:
		if before < int(tt[0]) and int(d["funds"]) >= int(tt[0]):
			Hud.banner(L().t("AKATSUKI"), L().t("Kasa hedefi: %s. %s") % [L().t(String(tt[1])), L().t(String(tt[2]))], Color(0.85, 0.15, 0.18))
	Menus.clear()
	open("kasa")


## Kasa kademesi 0..3
static func tier() -> int:
	if not WorldAkatsuki.exists():
		return 0
	var f := int(WorldAkatsuki.D()["funds"])
	var n := 0
	for tt in TIERS:
		if f >= int(tt[0]):
			n += 1
	return n


# ------------------------------------------------------------------ ortak yanında (takıma alınca)
static func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.5
	if Game.profile.is_empty() or not WorldAkatsuki.player_in() or not bool(me().get("follow", false)):
		despawn()
		return
	var pl = Game.player
	var ok: bool = pl != null and (Interiors.inst == null or Interiors.inst.inside == "" or Interiors.inst.inside == "akatsuki_cave")
	if not ok:
		despawn()
		return
	var pid: String = WorldAkatsuki.partner_of("player")
	var p: Dictionary = WorldPeople.get_p(pid) if pid != "" else {}
	if p.is_empty() or not WorldPeople.alive(p):
		despawn()
		return
	# sahnedeki ortak başka kişiyse (ortak değişti): iki ref de temizlenir, kimlikle eşleşen yeniden doğar
	if mate != null and is_instance_valid(mate) and not mate.is_dead() and String(mate.get_meta("aka_pid", "")) != pid:
		if WorldAkatsuki.mate == mate:
			WorldAkatsuki.mate = null
		mate.queue_free()
		mate = null
	if (mate == null or not is_instance_valid(mate)) and is_instance_valid(WorldAkatsuki.mate) and not WorldAkatsuki.mate.is_dead() \
			and String(WorldAkatsuki.mate.get_meta("aka_pid", "")) == pid:
		mate = WorldAkatsuki.mate   # av buluşmasında doğmuş ortak: aynı kişi (2026-11-30: ortağın iki kopyası geziyordu)
	if mate == null or not is_instance_valid(mate) or mate.is_dead():
		if mate != null and is_instance_valid(mate) and mate.is_dead():
			me()["follow"] = false
			mate = null
			return
		mate = Kage._real_ninja(p, "player")
		mate.set_meta("aka_pid", pid)
		mate.set_meta("on_talk", func(_n): talk_member(pid))
		mate.set_meta("talk_face", true)
		mate.set_meta("teammate", true)
		mate.set_meta("respawn", false)
		WorldAkatsuki.dress(mate.arch, p)
		Game.get_tree().current_scene.add_child(mate)
		var q: Vector3 = pl.global_position - pl.face_dir() * 3.0
		q.y = Game.jutsu_floor_at(q).y
		mate.global_position = q
		mate.home = q
		if mate.nameplate:
			mate.nameplate.modulate = Color(1.0, 0.45, 0.45)
		return
	var back: Vector3 = -pl.face_dir()
	var off: Vector3 = back * 2.4 + back.cross(Vector3.UP) * 1.6
	mate.home = pl.global_position + off
	if mate.global_position.distance_to(pl.global_position) > 60.0:
		var q2: Vector3 = pl.global_position + off
		q2.y = Game.jutsu_floor_at(q2).y
		mate.global_position = q2
		mate.target = null
	elif mate.target == null:
		mate.wander_to = pl.global_position + off
	# birlikte geçen zaman güveni artırır (dakikada ~1)
	me()["trust_f"] = float(me().get("trust_f", 0.0)) + 0.5 / 60.0
	if float(me()["trust_f"]) >= 1.0:
		me()["trust_f"] = 0.0
		me()["trust"] = mini(100, int(me().get("trust", 10)) + 1)


static func despawn() -> void:
	if mate != null and is_instance_valid(mate) and not mate.is_dead():
		mate.queue_free()
	mate = null

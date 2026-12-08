extends RefCounted
## Tab > Modlar: yalnız sahip olunan modlar (geçici kilitliler nedeniyle). ◀ ▶ ile mod seçilir; seçili mod oyunda [B] ile açılır (dokun: aç / kademe),
## B basılı: kapat. Her modun ne verdiği, bedeli ve nasıl açılacağı burada.

static func _U():
	return LazyFx.g("UI")


static func _M():
	return LazyFx.g("Modes")


static func _state(id: String) -> String:
	if _M().is_on(id):
		return "AÇIK"
	return "Kilitli" if _M().lock_reason(id) != "" else "Hazır"


static func build(main: Node, body: Control) -> void:
	var U = _U()
	var M = _M()
	var ids: Array = M.owned_ids()   # yalnız sahip olunan modlar (kullanıcı: "sahip olunmayan mod görünmesin")
	if ids.is_empty():
		var el = U.label("Henüz bir modun yok. Modlar canavar, Sennin sözleşmesi, Sekiz Kapı Yolu ya da öğrenilen mod teknikleriyle gelir.", 17, U.MUTED)
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.set_anchors_preset(Control.PRESET_FULL_RECT)
		body.add_child(el)
		return
	var sel: String = M.selected()
	var idx := maxi(0, ids.find(sel))
	var labels: Array = ids.map(func(i): return "%s  —  %s" % [M.name_of(i), LazyFx.g("Lang").t(_state(i))])
	var v = U.vbox(14)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(v)
	v.add_child(U.label("Seçtiğin mod oyunda [B] ile açılır: dokun = aç (kademeli modlarda bir kademe yükselt), basılı tut = kapat. Modlar jutsu yuvasına takılmaz.", 15, U.MUTED))
	var card = U.card(U.ACCENT)
	card.custom_minimum_size = Vector2(760, 0)
	var cv = U.vbox(10)
	var fill = func(i: int) -> void:
		for ch in cv.get_children():
			ch.queue_free()
		var id: String = ids[i]
		var why: String = M.lock_reason(id)
		var on: bool = M.is_on(id)
		cv.add_child(U.label(M.name_of(id), 26, U.CREAM, HORIZONTAL_ALIGNMENT_LEFT, true))
		var st := "Durum: AÇIK" if on else ("Durum: KİLİTLİ" if why != "" else "Durum: hazır — [B] ile aç")
		cv.add_child(U.label(st, 16, Color(1, 0.8, 0.35) if on else (Color(1, 0.5, 0.45) if why != "" else Color(0.6, 1, 0.6)), HORIZONTAL_ALIGNMENT_LEFT, true))
		var d: String = String(M.DESC.get(id, "")) if M.DESC.has(id) else String(Data.jutsu.get(id, {}).get("desc", ""))
		var dl = U.label(d, 17, U.TEXT)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(720, 0)
		cv.add_child(dl)
		var cost: String = String(M.COST.get(id, ""))
		if Data.jutsu.has(id):
			var j: Dictionary = Data.jutsu[id]
			cost = LazyFx.g("Lang").t("%d chakra, %d sn bekleme") % [int(j.get("cost", 0)), int(float(j.get("cd", 0)))]
			if id == "barion_modo":
				cost += "  •  " + LazyFx.g("Lang").t("bitince canavarın bitkin düşer, bir süre chakrasını veremez")
		if cost != "":
			cv.add_child(U.icon_label("chakra", LazyFx.g("Lang").t("Bedel: %s") % cost, 16, Color(0.6, 0.8, 1)))
		if why != "":
			var wl = U.label(LazyFx.g("Lang").t("Nasıl açılır: %s") % LazyFx.g("Lang").t(why), 16, Color(1, 0.7, 0.45))
			wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			wl.custom_minimum_size = Vector2(720, 0)
			cv.add_child(wl)
	var row = Menus._arrow_row("Mod", labels, idx, func(i):
		M.select(String(ids[i]))
		fill.call(i))
	v.add_child(row)
	card.add_child(cv)
	v.add_child(card)
	fill.call(idx)

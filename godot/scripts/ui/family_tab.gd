class_name FamilyTab
extends RefCounted
## Tab > Aile: soy ağacı (ebeveynler → sen, kardeşlerin, eşin → çocukların → torunların; yeğenler yanda).
## Her kişi portreli kart (kendi 3B modelinden yüz çekimi, önbellekli), adı, yakınlığı, yaşı, durumu, klanı / doğası / rütbesi.
## Karta tıklayınca sağda ayrıntı + haritada göster / ilişkiler / ev-akademi işaretleme. (Discord önerisi 2026-12-03)

const CARD_W := 196.0
const PINK := Color(1, 0.65, 0.78)

static var _sel := ""           # seçili kişi anahtarı
static var _cache := {}         # görünüş özeti -> yüz dokusu
static var _queue: Array = []   # [TextureRect, look]
static var _busy := false


static func _F():
	return LazyFx.g("Friends")


static func _U():
	return LazyFx.g("UI")


## Ağacın tüm üyeleri: {key, kind (me/friend/kid), id, kid, rel, gen}
static func members() -> Array:
	var o: Array = []
	var pr = Game.profile
	var fs: Dictionary = _F().all()
	o.append({"key": "me", "kind": "me", "rel": "Sen", "gen": 1})
	var seen := {}
	for id in fs:
		var f: Dictionary = fs[id]
		var kin = String(f.get("kin", ""))
		if kin in ["baba", "anne"]:
			o.append({"key": id, "kind": "friend", "id": id, "rel": "Baban" if kin == "baba" else "Annen", "gen": 0, "ord": 0 if kin == "baba" else 1})
			seen[id] = true
		elif kin == "kardeş":
			o.append({"key": id, "kind": "friend", "id": id, "rel": "Kardeşin", "gen": 1, "ord": -1})
			seen[id] = true
	var sid = String(_F().spouse_id())
	if sid != "" and fs.has(sid):
		o.append({"key": sid, "kind": "friend", "id": sid, "rel": "Eşin", "gen": 1, "ord": 1})
		seen[sid] = true
	for id in fs:
		if seen.has(id):
			continue
		var f: Dictionary = fs[id]
		var g = LazyFx.g("Lineage").gen_of(f)
		var tt = String(f.get("title", ""))
		if f.get("adopted", false):
			o.append({"key": id, "kind": "friend", "id": id, "rel": "Evlatlığın", "gen": 2})
		elif g >= 1:
			o.append({"key": id, "kind": "friend", "id": id, "rel": LazyFx.g("Lineage").title(g, LazyFx.g("Lineage").fem(f)).replace("Senin ", "").capitalize() if g <= 1 else LazyFx.g("Lineage").title(g, LazyFx.g("Lineage").fem(f)), "gen": g + 1})
		elif tt == "Yeğenin":
			o.append({"key": id, "kind": "friend", "id": id, "rel": "Yeğenin", "gen": -1})
	var ki := 0
	for k in pr.get("children", []):
		ki += 1
		if k.get("grad", false) and _grad_fid(k) != "":
			continue
		o.append({"key": "kid%d" % ki, "kind": "kid", "kid": k, "rel": ("Evlatlığın" if k.get("adopted", false) else ("Kızın" if String(k.get("gender", "m")) == "f" else "Oğlun")), "gen": 2})
	return o


static func _grad_fid(k: Dictionary) -> String:
	var fs: Dictionary = _F().all()
	for id in fs:
		if String(fs[id].get("name", "")) == String(k.get("name", "")) and (fs[id].get("child", false) or fs[id].get("adopted", false)):
			return String(id)
	return ""


static func _look(m: Dictionary) -> Dictionary:
	match String(m["kind"]):
		"me":
			return Game.player._look_with_age() if Game.player and Game.player.has_method("_look_with_age") else (Game.profile.get("look", {}) as Dictionary).duplicate()
		"friend":
			return _F().look_of(_F().all()[m["id"]])
		_:
			var k: Dictionary = m["kid"]
			return LazyFx.g("KidLife").look(k, "child" if LazyFx.g("KidLife").stage(k) in ["bebek", "çocuk"] else "teen")


static func _name(m: Dictionary) -> String:
	match String(m["kind"]):
		"me": return String(Game.profile.get("name", ""))
		"friend": return String(_F().all()[m["id"]].get("name", ""))
		_: return String(m["kid"].get("name", ""))


static func _dead(m: Dictionary) -> bool:
	return m["kind"] == "friend" and String(_F().all()[m["id"]].get("status", "")) in ["öldü", "ölü"]


## Kısa durum (kartta) + renk
static func _status(m: Dictionary) -> Array:
	match String(m["kind"]):
		"me":
			return [Lang.t("Yolun sahibi"), _U().GOLD]
		"friend":
			var f: Dictionary = _F().all()[m["id"]]
			var w = String(_F().where_text(m["id"])).split("  (")[0]
			var st = String(f.get("status", ""))
			var col = _U().BAD if st in ["öldü", "ölü", "kaçak", "hapiste"] or f.get("abducted", false) else (Color(1, 0.72, 0.4) if _F().in_hospital(f) else _U().GOOD)
			return [w, col]
		_:
			var s = LazyFx.g("KidLife").stage(m["kid"])
			var t = {"bebek": "Bebek (beşikte)", "çocuk": "Evde", "akademi": "Akademi öğrencisi", "mezun": "Mezun"}.get(s, s)
			return [Lang.t(t), _U().GOOD]


static func _years(m: Dictionary) -> int:
	match String(m["kind"]):
		"me": return int(Aging.player_years())
		"friend": return int(Aging.person_years(_F().all()[m["id"]]))
		_: return -1


## Klan • doğa • rütbe satırı
static func _details(m: Dictionary) -> String:
	var parts: Array = []
	var clan := ""
	var el := ""
	match String(m["kind"]):
		"me":
			clan = String(Game.profile.get("clan", ""))
			var els: Array = Game.profile.get("elements", [])
			el = ", ".join(els.map(func(e): return Lang.t(String(Elements.NAMES.get(String(e), "")))))
			parts.append(Lang.t(Data.RANKS[int(Game.profile.get("rank", 0))]))
		"friend":
			var f: Dictionary = _F().all()[m["id"]]
			clan = String(f.get("clan", ""))
			el = Lang.t(String(Elements.NAMES.get(String(f.get("element", "")), "")))
			parts.append(Lang.t(_F().rank_label(f)))
			if LazyFx.g("BeastTransfer").holds(f, String(m["id"])):
				parts.append(Lang.t("Jinchūriki: %s") % TailedBeasts._bname(String(f["beast"])))
		_:
			var k: Dictionary = m["kid"]
			var cl: Array = k.get("clans", [])
			clan = String(cl[0]) if not cl.is_empty() else ""
			el = Lang.t(String(Elements.NAMES.get(String(k.get("element", "")), "")))
	if clan != "" and clan != "none":
		parts.push_front(Lang.t("%s klanı") % ClanWorld.clan_name(clan))
	if el != "":
		parts.append(Lang.t("doğası %s") % el)
	return "  •  ".join(parts)


# ------------------------------------------------------------------ sekme
static func build(main: Node, body: Control) -> void:
	LazyFx.g("Lineage").repair_ages()   # torun ebeveyninden yaşlı / ebeveyniyle yaşıt görünmesin
	var all_m = members()
	if _sel == "" or all_m.filter(func(x): return x["key"] == _sel).is_empty():
		_sel = "me"
	var h = _U().hbox(22)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(h)
	var sc = ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(sc)
	var tree = _U().vbox(4)
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(tree)
	var gens := {}
	for m in all_m:
		var g = int(m["gen"])
		if not gens.has(g):
			gens[g] = []
		gens[g].append(m)
	# kuşak başlıkları
	var titles = {0: "EBEVEYNLERİN", 1: "SEN, EŞİN VE KARDEŞLERİN", 2: "ÇOCUKLARIN", 3: "TORUNLARIN", -1: "YEĞENLERİN"}
	var order: Array = gens.keys().filter(func(g): return g >= 0)
	order.sort()
	var prev_n := 0
	var prev_row: Array = []
	for g in order:
		var row: Array = gens[g]
		var links: Array = []
		if g >= 3:
			# 2026-12-14 kullanıcı (kocalar.png): torunlar tüm çocukların ortasından tek çizgiyle iniyordu, iki kız kardeşin ortak
			# çocukları gibi görünüyordu: her torun gerçek ebeveyninin altına dizilir, çizgi o kartın kendisinden iner
			var pidx := {}
			for i in prev_row.size():
				pidx[String(prev_row[i]["key"])] = i
			for m in row:
				var pf = String((_F().all().get(String(m.get("id", "")), {}) as Dictionary).get("parent_fid", "")) if m["kind"] == "friend" else ""
				m["pi"] = int(pidx.get(pf, -1))
			row.sort_custom(func(a, b): return int(a["pi"]) < int(b["pi"]) if int(a["pi"]) != int(b["pi"]) else String(a["key"]) < String(b["key"]))
			for i in row.size():
				links.append([int(row[i]["pi"]), i])
		else:
			row.sort_custom(func(a, b): return int(a.get("ord", 0)) < int(b.get("ord", 0)))
		if prev_n > 0:
			tree.add_child(_connector(prev_n, row.size()) if links.is_empty() else _connector_links(prev_n, row.size(), links))
		tree.add_child(_U().label(titles.get(g, "%d. KUŞAK" % (g - 1)) if g <= 3 else Lang.t("%d. KUŞAK TORUNLARIN") % (g - 2), 13, PINK, HORIZONTAL_ALIGNMENT_CENTER, true))
		var hr = _U().hbox(12)
		hr.alignment = BoxContainer.ALIGNMENT_CENTER
		tree.add_child(hr)
		for i in row.size():
			var m: Dictionary = row[i]
			if g == 1 and m["kind"] == "friend" and m["rel"] == "Eşin":
				var heart = _U().label("♥", 30, PINK, HORIZONTAL_ALIGNMENT_CENTER)
				heart.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				hr.add_child(heart)
			hr.add_child(_card(main, m))
		prev_n = row.size()
		prev_row = row
	if gens.has(-1):
		tree.add_child(_U().spacer(0, 14, false))
		tree.add_child(_U().label(titles[-1], 13, PINK, HORIZONTAL_ALIGNMENT_CENTER, true))
		var hr2 = _U().hbox(12)
		hr2.alignment = BoxContainer.ALIGNMENT_CENTER
		tree.add_child(hr2)
		for m in gens[-1]:
			hr2.add_child(_card(main, m))
	if float(Game.profile.get("baby_due", 0.0)) > 0.0:
		tree.add_child(_U().label("Bir bebek yolda ♥", 14, PINK, HORIZONTAL_ALIGNMENT_CENTER))
	if not gens.has(2):
		var hint = _U().label("Henüz çocuğun yok. Evlenince çocuğun olabilir; köydeki yetimlerle bağ kurup evlat da edinebilirsin.", 13, _U().MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tree.add_child(hint)
	# sağ: seçilenin ayrıntısı
	var sel: Dictionary = all_m.filter(func(x): return x["key"] == _sel)[0]
	h.add_child(_detail(main, sel))


## İki kuşak arası çizgi: üst kuşağın ortasından aşağı, alt kuşağın kartlarına yayılan yatay kol
static func _connector(n_up: int, n_down: int) -> Control:
	var c = Control.new()
	c.custom_minimum_size = Vector2(0, 26)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var cx = c.size.x * 0.5
		var col = Color(PINK, 0.55)
		var span = maxf(0.0, (n_down - 1) * (CARD_W + 12.0) * 0.5)
		c.draw_line(Vector2(cx, 0), Vector2(cx, 13), col, 2.0)
		c.draw_line(Vector2(cx - span, 13), Vector2(cx + span, 13), col, 2.0)
		for i in n_down:
			var x = cx - span + i * (CARD_W + 12.0) if n_down > 1 else cx
			c.draw_line(Vector2(x, 13), Vector2(x, 26), col, 2.0))
	return c


## Ebeveyn → çocuk çizgileri: her ebeveyn kartının altından kendi çocuklarının kartlarına (ebeveyni bilinmeyen: ortadan)
static func _connector_links(n_up: int, n_down: int, links: Array) -> Control:
	var c = Control.new()
	c.custom_minimum_size = Vector2(0, 30)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var cx = c.size.x * 0.5
		var col = Color(PINK, 0.55)
		var step = CARD_W + 12.0
		var up0 = cx - (n_up - 1) * step * 0.5
		var dn0 = cx - (n_down - 1) * step * 0.5
		var groups := {}
		for l in links:
			var pi = int(l[0])
			if not groups.has(pi):
				groups[pi] = []
			groups[pi].append(up0 + pi * step if pi >= 0 else cx)
			groups[pi].append(dn0 + int(l[1]) * step)
		var lane := 0
		for pi in groups:
			var xs: Array = groups[pi]
			var px: float = xs[0]
			var kids: Array = []
			for q in range(1, xs.size(), 2):
				kids.append(xs[q])
			var y = 10.0 + (lane % 3) * 4.0   # yan yana ailelerin yatay kolları üst üste binmesin
			lane += 1
			var lo = minf(px, kids.min())
			var hi = maxf(px, kids.max())
			c.draw_line(Vector2(px, 0), Vector2(px, y), col, 2.0)
			c.draw_line(Vector2(lo, y), Vector2(hi, y), col, 2.0)
			for kx in kids:
				c.draw_line(Vector2(kx, y), Vector2(kx, 30), col, 2.0))
	return c


## Kartta soy satırı: eşi (çocukların) / iki ebeveyni (torunların) — kimin çocuğu, kimle evli belli olsun
static func _kin_line(m: Dictionary) -> String:
	if m["kind"] != "friend":
		return ""
	var f: Dictionary = _F().all()[m["id"]]
	var L = LazyFx.g("Lineage")
	var out: Array = []
	var pf = String(f.get("parent_fid", ""))
	if pf != "" and _F().all().has(pf):
		var p: Dictionary = _F().all()[pf]
		var ps: Dictionary = L.spouse_entry(p)
		var pn = String(p.get("name", "")).split(" ")[-1]
		out.append(Lang.t("Ebeveynleri: %s") % (pn + (" & " + String(ps["name"]).split(" ")[-1] if not ps.is_empty() else "")))
	if L.gen_of(f) >= 1 and String(m["id"]) != String(_F().spouse_id()):
		var sp: Dictionary = L.spouse_entry(f)
		if not sp.is_empty():
			out.append("♥ " + String(sp.get("name", "")))
	return "\n".join(out)


static func _card(main: Node, m: Dictionary) -> Control:
	var on = m["key"] == _sel
	var dead = _dead(m)
	var card = _U().card(PINK if on else (Color(0.5, 0.5, 0.5) if dead else Color(1, 0.6, 0.75, 0.45)))
	card.custom_minimum_size = Vector2(CARD_W, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var key = String(m["key"])
	card.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			Sfx.play("click")
			_sel = key
			Menus.ninja_menu(main, "family"))
	var v = _U().vbox(3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var pf = _portrait(_look(m), 116, dead)
	pf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pf)
	v.add_child(_U().label(Lang.t(String(m["rel"])).to_upper(), 12, PINK if not dead else _U().MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
	var nl = _U().label(_name(m), 15, _U().TEXT if not dead else _U().MUTED, HORIZONTAL_ALIGNMENT_CENTER, true)
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.custom_minimum_size = Vector2(CARD_W - 28, 0)
	v.add_child(nl)
	var y = _years(m)
	var st = _status(m)
	var sl = _U().label(("%s  •  " % (Lang.t("%d yaş") % y) if y >= 0 else "") + String(st[0]), 12, st[1], HORIZONTAL_ALIGNMENT_CENTER)
	sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sl.custom_minimum_size = Vector2(CARD_W - 28, 0)
	v.add_child(sl)
	var dl = _U().label(_details(m), 11, _U().MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.custom_minimum_size = Vector2(CARD_W - 28, 0)
	v.add_child(dl)
	var kl = _kin_line(m)
	if kl != "":
		var kll = _U().label(kl, 11, PINK.lerp(_U().MUTED, 0.35), HORIZONTAL_ALIGNMENT_CENTER)
		kll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		kll.custom_minimum_size = Vector2(CARD_W - 28, 0)
		v.add_child(kll)
	return card


## Sağ panel: büyük portre, bütün bilgiler, eylemler
static func _detail(main: Node, m: Dictionary) -> Control:
	var dc = _U().card(PINK)
	dc.custom_minimum_size = Vector2(420, 0)
	var v = _U().vbox(8)
	dc.add_child(v)
	var dead = _dead(m)
	var pf = _portrait(_look(m), 220, dead)
	pf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pf)
	v.add_child(_U().label(_name(m), 22, _U().TEXT, HORIZONTAL_ALIGNMENT_CENTER, true))
	v.add_child(_U().label(Lang.t(String(m["rel"])), 15, PINK, HORIZONTAL_ALIGNMENT_CENTER))
	var y = _years(m)
	var st = _status(m)
	if y >= 0:
		v.add_child(_U().label(Lang.t("%d yaşında") % y, 14, _U().TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var sl = _U().label(String(st[0]), 14, st[1], HORIZONTAL_ALIGNMENT_CENTER)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sl)
	var dl = _U().label(_details(m), 13, _U().MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dl)
	match String(m["kind"]):
		"friend":
			var id = String(m["id"])
			var f: Dictionary = _F().all()[id]
			var b = int(f.get("bond", 0))
			v.add_child(_U().label(Lang.t("Bağınız: %s (%d)") % [Lang.t(_F().bond_label(f)), b], 14, _F().level_color(b), HORIZONTAL_ALIGNMENT_CENTER))
			var bar = _U().bar(_F().level_color(b), 360, 8)
			bar.value = clampf(float(b), 0.0, 100.0)
			bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(bar)
			var sp: Dictionary = LazyFx.g("Lineage").spouse_entry(f)
			if not sp.is_empty() and id != String(_F().spouse_id()):
				v.add_child(_U().label(Lang.t("Eşi: %s") % String(sp.get("name", "")), 13, _U().MUTED, HORIZONTAL_ALIGNMENT_CENTER))
			if not dead:
				v.add_child(_U().button("Haritada göster", func():
					_F().show_on_map(id)
					main.resume(), 300, "map"))
			v.add_child(_U().button("İlişkiler sekmesinde aç", func():
				Menus._friend_i = _F().listed().keys().find(id)
				Menus.ninja_menu(main, "relations"), 300, "heart"))
		"kid":
			var k: Dictionary = m["kid"]
			var tx = _U().label(LazyFx.g("KidLife").stage_text(k), 13, _U().TEXT, HORIZONTAL_ALIGNMENT_CENTER)
			tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(tx)
			if LazyFx.g("KidLife").at_school(k) and LazyFx.g("SchoolVisit").yard() != Vector3.INF:
				v.add_child(_U().button("Akademiyi işaretle", func():
					var yp = LazyFx.g("SchoolVisit").yard()
					Game.profile["waypoint"] = [yp.x, yp.y, yp.z, "Akademi (%s)" % String(k["name"]).split(" ")[-1]]
					Game.profile["track"] = "waypoint"
					main.resume(), 300, "map"))
			else:
				v.add_child(_U().button("Evini işaretle", func():
					Menus._mark_home()
					main.resume(), 300, "map"))
		"me":
			var n = members().size() - 1
			v.add_child(_U().label(Lang.t("Ailende %d kişi var.") % n, 14, _U().MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return dc


# ------------------------------------------------------------------ portre
## Yuvarlak çerçeve + yüz dokusu (kendi 3B modelinden çekilir, görünüş değişmedikçe önbellekten)
static func _portrait(look: Dictionary, sz: int, dead := false) -> Control:
	var frame = Panel.new()
	frame.custom_minimum_size = Vector2(sz, sz)
	frame.add_theme_stylebox_override("panel", _U()._box(Color(0.03, 0.027, 0.025, 0.9), Color(PINK, 0.8), 2, sz / 2, 0))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr = TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_left = 3; tr.offset_top = 3; tr.offset_right = -3; tr.offset_bottom = -3
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dead:
		tr.modulate = Color(0.55, 0.55, 0.55)
	frame.add_child(tr)
	var key = _key(look)
	if _cache.has(key):
		tr.texture = _cache[key]
	else:
		_queue.append([tr, look, key])
		_pump()
	return frame


static func _key(look: Dictionary) -> String:
	var kl: Dictionary = look.duplicate()
	for kk in ["years", "fat", "mus"]:
		if kl.has(kk):
			kl[kk] = snappedf(float(kl[kk]), 0.5 if kk == "years" else 0.1)
	return str(kl).md5_text()


## Sırayla tek tek çeker (aynı anda tek ekran dışı 3B sahne)
static func _pump() -> void:
	if _busy:
		return
	_busy = true
	while not _queue.is_empty():
		var q: Array = _queue.pop_front()
		var key = String(q[2])
		if not _cache.has(key):
			var tex = await _shoot(q[1])
			if tex:
				_cache[key] = tex
		if is_instance_valid(q[0]) and _cache.has(key):
			q[0].texture = _cache[key]
	_busy = false


static func _shoot(look: Dictionary) -> Texture2D:
	var pv: Control = Menus._model_preview(look, Vector3(0, 1.58, -0.95), Vector3(0, 1.52, 0), 26.0, false, Vector2(256, 256))
	pv.position = Vector2(-4000, -4000)
	Hud.add_child(pv)
	var mdl = pv.get_meta("model")
	for k in 2:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(pv):
		return null
	if mdl and mdl.get("skel"):
		var sk: Skeleton3D = mdl.skel
		var bi = sk.find_bone("Head")
		if bi >= 0:
			var hp = (sk.global_transform * sk.get_bone_global_pose(bi)).origin + Vector3(0, 0.03, 0)
			for ch in pv.get_child(0).get_children():
				if ch is Camera3D:
					var cp = hp + Vector3(0, 0.04, -0.85)
					ch.global_transform = Transform3D(Basis.looking_at(hp - cp), cp)
	for k in 3:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(pv):
		return null
	var sv: SubViewport = pv.get_child(0)
	var img: Image = sv.get_texture().get_image()
	pv.queue_free()
	if img == null:
		return null
	img.convert(Image.FORMAT_RGBA8)
	var n = img.get_width()
	var r = n * 0.5
	for y in n:
		for x in n:
			var d = Vector2(x + 0.5 - r, y + 0.5 - r).length()
			if d > r - 1.0:
				var c = img.get_pixel(x, y)
				c.a *= clampf(r - d, 0.0, 1.0)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

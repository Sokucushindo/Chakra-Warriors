extends RefCounted
## Konsey (2026-11-30, aşama 3; kullanıcı: "menüde olmasın, gerçekten konsey düzeyinde toplantılar, oda, animasyonlar").
## Kage kulesinin konsey salonu: uzun masa; konseyde koltuğu olan klanların başları (kayıttaki gerçek kişiler) + iki köy büyüğü.
## Konsey her mevsim (çeyrek yıl) toplanır; konsey klanlarının dertleri birikir ya da darbe hazırlığı bilinirse olağanüstü
## toplanır. Danışman haber verir ve makamı işaretler. Salonda Kage koltuğuna oturunca toplantı başlar: gündemin her maddesinde
## ilgili klan başı (otururken) konuşur, öbürleri maddenin kendilerine etkisine göre başını sallar ya da kollarını kavuşturup
## itiraz eder; kararından sonra oylama: çoğunluk karşıysa ısrar (karşı çıkanlar kırılır) ya da konseye uy (dert açık kalır).
const SEASON := 112.5   # dünya saati (450 = 1 yıl)
const SEATS := 6        # kanon Konoha klan konseyi: Shikaku, Inoichi, Chōza, Hiashi, Tsume, Shibi

static var live := {}   # süren toplantı: {vid, nodes: {clan: düğüm}, elders: [düğüm]}


static func CP():
	return LazyFx.g("ClanPolitics")


static func CI():
	return LazyFx.g("ClanIssues")


static func CF():
	return LazyFx.g("ClanFolk")


static func D(vid: String) -> Dictionary:
	if not Game.profile.has("council"):
		Game.profile["council"] = {}
	if not Game.profile["council"].has(vid):
		Game.profile["council"][vid] = {"next": Aging.clock() + SEASON, "called": false}
	return Game.profile["council"][vid]


static func seated(vid: String) -> Array:
	var out: Array = CP().clans_of(vid).filter(func(c): return bool(CP().rec(vid, c).get("seat", false)))
	if out.is_empty() and not bool(D(vid).get("seeded", false)):
		out = _seed(vid)
	return out


## Başlangıç konseyi (2026-11-30 kullanıcı: "ANBU konsey salonunda klan başı bekliyor diyor ama kimse yok"): koltuklar eskiden
## Kage masasındaki düğmeyle veriliyordu, masa defter olunca kimse koltuk alamıyordu. Konsey ilk gerektiğinde köyün en güçlü
## dört klanı koltukla başlar (kanon: konsey büyük klanlardan kurulur); sonra klan başını mahallesinde ziyaret edip değiştirirsin.
static func _seed(vid: String) -> Array:
	var d := D(vid)
	d["seeded"] = true
	var cs: Array = CP().clans_of(vid)
	cs.sort_custom(func(a, b): return CP().power(vid, a) > CP().power(vid, b))
	var out: Array = cs.slice(0, mini(4, SEATS))
	for c in out:
		CP().rec(vid, c)["seat"] = true
	return out


## Gündem: konsey klanlarının açık dertleri + konseyde oturmayan klanlardan en ağırı + bilinen darbe hazırlığı
static func agenda(vid: String) -> Array:
	var out := []
	var st := seated(vid)   # bir kez (her klan için yeniden hesaplanıyordu: konsey turu 130 ms)
	for c in st:
		for e in CI().issues(vid, c):
			if not e.get("mission", false):
				out.append({"clan": c, "e": e})
				break
	for c in CP().clans_of(vid):
		if c in st:
			continue
		var iss: Array = CI().issues(vid, c).filter(func(e): return not e.get("mission", false))
		if not iss.is_empty() and out.size() < 4:
			out.append({"clan": c, "e": iss[0]})
	return out


## Dönemlik çağrı (ClanPolitics.tick); oyuncu Kage ise danışman haber verir
static func tick(vid: String) -> void:
	var d := D(vid)
	if d.get("called", false):
		return
	var due: bool = Aging.clock() >= float(d["next"])
	var urgent := false
	if not due:   # olağanüstü toplantı denetimi yalnız gerekince (ucuz yol önce)
		urgent = seated(vid).any(func(c): return int(CP().rec(vid, c).get("plot", 0)) == 1 and CP().rec(vid, c).get("watch", false)) or agenda(vid).size() >= 3
	if not (due or urgent):
		return
	if CP().player_kage_of(vid):
		d["called"] = true
		var L = LazyFx.g("Lang")
		var who_wait: String = L.t("Klan başları") if not seated(vid).is_empty() else L.t("Köy büyükleri")
		CI().messenger(vid, "", (L.t("Kage-sama, konsey toplandı. %s salonda sizi bekliyor.") if not urgent else L.t("Kage-sama, konsey olağanüstü toplandı! %s salonda sizi bekliyor.")) % who_wait, true)
		Kage.add_log(L.t("Konsey toplandı."))
	else:
		_npc_meeting(vid)


## NPC Kage'nin konseyi: gündem maddeleri ClanIssues'ın NPC kararıyla görülür, sonra yeni dönem
static func _npc_meeting(vid: String) -> void:
	for a in agenda(vid):
		CI()._npc_decide(vid, String(a["clan"]), a["e"])
	var d := D(vid)
	d["next"] = Aging.clock() + SEASON
	d["called"] = false


# ------------------------------------------------------------------ salon (Interiors._council kurar)
## Makamdan konsey salonuna geçiş: ofisin kapısının kopyası "konsey" odasıyla açılır (çıkışta aynı kapıdan dışarı)
static func enter_room(vid: String) -> void:
	var v: Dictionary = Game.village(vid)
	var door := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and (String(it.get("room", "")).begins_with("kage") or String(it.get("room", "")) == "hokage"):
			if not v.is_empty() and Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
				door = it
	if door.is_empty() or Interiors.inst == null:
		return
	Interiors.inst.switch_room("konsey", vid)   # bina içinden: dışarı çıkmadan

## Masada oturanlar: konsey klanlarının başları (kayıttaki kişi) + iki köy büyüğü
static func members(vid: String) -> Array:
	var out := []
	for c in seated(vid):
		var hd: Dictionary = CF().head(vid, c)
		var who: String = CF().pname(hd, c) if not hd.is_empty() else CP().cn(c)
		var lk: Dictionary = ClanWorld.clan_look(c, "jonin", vid, bool(hd.get("f", false)), Aging.stage(CF().years(hd)) if not hd.is_empty() else "adult")
		out.append({"clan": c, "who": who, "look": lk})
	return out


## Kage koltuğuna oturunca toplantı
static func open_meeting(vid: String, room: Node) -> void:
	var L = LazyFx.g("Lang")
	var d := D(vid)
	var pl = Game.player
	if not d.get("called", false):
		Hud.dialog(L.t("Köy Büyüğü"), L.t("Konsey bu mevsim toplanmadı. Toplanınca danışman haber verir."), [])
		return
	var nodes := {}
	var elders := []
	for n in room.get_tree().get_nodes_in_group("talkers"):
		if n.has_meta("council_clan"):
			nodes[String(n.get_meta("council_clan"))] = n
		elif n.has_meta("council_elder"):
			elders.append(n)
	live = {"vid": vid, "nodes": nodes, "elders": elders}
	Interact.items = Interact.items.filter(func(x): return String(x.get("kind", "")) != "council_seat")
	pl.input_locked = maxf(pl.input_locked, 1.0)
	_anim_all("sit")
	var items: Array = agenda(vid)
	if not elders.is_empty():
		_say(elders[0], L.t("Konsey açıldı. Gündemde %d madde var.") % items.size() if not items.is_empty() else L.t("Konsey açıldı. Bu mevsim klanların önemli bir derdi yok; köy huzurlu."))
		await room.get_tree().create_timer(2.5).timeout
	for a in items:
		await _item(vid, String(a["clan"]), a["e"], room)
	var w := seated(vid).filter(func(c): return int(CP().rec(vid, c).get("plot", 0)) == 1 and CP().rec(vid, c).get("watch", false))
	for c in w:
		if not elders.is_empty():
			_say(elders[0], L.t("ANBU raporu: %s klanı gizlice toplanıyor. Konseyin önünde açıkça soruluyor.") % CP().cn(c))
		var n = nodes.get(c)
		if n != null and is_instance_valid(n):
			_anim(n, "no")
			_say(n, L.t("Bu bir iftira! Klanımız köye sadıktır."))
		await room.get_tree().create_timer(3.0).timeout
	_anim_all("yes")
	if not elders.is_empty():
		_say(elders[0], L.t("Konsey dağıldı. Bir sonraki toplantı gelecek mevsim."))
	await room.get_tree().create_timer(2.0).timeout
	_anim_all("sit")
	d["next"] = Aging.clock() + SEASON
	d["called"] = false
	live = {}


## Bir gündem maddesi: sözcü anlatır, öbürleri tepki verir, Kage karar verir, konsey oylar
static func _item(vid: String, c: String, e: Dictionary, room: Node) -> void:
	var L = LazyFx.g("Lang")
	var nodes: Dictionary = live["nodes"]
	var sp = nodes.get(c)
	if sp != null and is_instance_valid(sp):
		_anim(sp, "a/Sitting_Talking")
	var who: String = String(sp.display) if sp != null and is_instance_valid(sp) else CP().cn(c)
	# öbür klan başlarının ilk tepkisi: derdin çözümünden etkilenecekler kollarını kavuşturur, öbürleri başını sallar
	for oc in nodes:
		if oc == c:
			continue
		var on = nodes[oc]
		if not is_instance_valid(on):
			continue
		var against := false
		for o in CI().options(vid, c, e):
			if CI().stance(vid, c, e, String(o[0]), oc) < 0:
				against = true
		_anim(on, "fold" if against else "yes")
	# karar
	var done := [false, ""]
	var opts := []
	for o in CI().options(vid, c, e):
		var key: String = o[0]
		opts.append({"label": L.t(String(o[1])), "cb": func(): done[1] = key; done[0] = true})
	Hud.dialog(who, CI().text(vid, c, e), opts)
	while not done[0]:
		await room.get_tree().create_timer(0.2).timeout
		if not Hud.dialog_open() and not done[0]:
			Hud.dialog(who, CI().text(vid, c, e), opts)
	var key: String = done[1]
	# oylama: her konsey klanı kararın kendine etkisine göre (etkilenmiyorsa Kage'ye gönlüne göre)
	var yes := []
	var no := []
	for oc in seated(vid):
		var st: int = CI().stance(vid, c, e, key, oc)
		if st > 0 or (st == 0 and int(CP().rec(vid, oc)["rel"]) >= 0):
			yes.append(oc)
		else:
			no.append(oc)
	for oc in yes:
		if nodes.has(oc) and is_instance_valid(nodes[oc]):
			_anim(nodes[oc], "yes")
	for oc in no:
		if nodes.has(oc) and is_instance_valid(nodes[oc]):
			_anim(nodes[oc], "no")
			_say(nodes[oc], L.t("Karşıyım!"))
	await room.get_tree().create_timer(1.6).timeout
	var apply := true
	if no.size() > yes.size():
		var dd := [false, true]
		Hud.dialog(L.t("Konsey"), L.t("Konsey karara karşı çıktı: %d karşı, %d evet (%s karşı).") % [no.size(), yes.size(), ", ".join(PackedStringArray(no.map(func(x): return CP().cn(x))))], [
			{"label": L.t("Kararımda ısrar ediyorum"), "cb": func(): dd[1] = true; dd[0] = true},
			{"label": L.t("Konseyin kararına uyuyorum"), "cb": func(): dd[1] = false; dd[0] = true}])
		while not dd[0]:
			await room.get_tree().create_timer(0.2).timeout
		apply = dd[1]
		if apply:
			for oc in no:
				CP().change(vid, oc, -6)
	if apply:
		var r: String = CI().resolve(vid, c, int(e["id"]), key)
		for oc in yes:
			CP().change(vid, oc, 2)
		Hud.dialog(L.t("Konsey"), (r if r != "" else "...") + ("\n" + L.t("(%d evet, %d karşı)") % [yes.size(), no.size()]), [])
	else:
		Hud.dialog(L.t("Konsey"), L.t("Karar ertelendi. %s klanının derdi açık kalıyor.") % CP().cn(c), [])
	await room.get_tree().create_timer(2.2).timeout
	Hud.close_dialog()
	_anim_all("sit")


static func _anim(n: Node, a: String) -> void:
	if n != null and is_instance_valid(n):
		n.set_meta("council_anim", a)


static func _anim_all(a: String) -> void:
	for n in (live.get("nodes", {}) as Dictionary).values() + (live.get("elders", []) as Array):
		_anim(n, a)


static func _say(n: Node, t: String) -> void:
	if n != null and is_instance_valid(n):
		Combat.popup_text(n.global_position + Vector3.UP * 1.9, t, Color(1.0, 0.92, 0.75))

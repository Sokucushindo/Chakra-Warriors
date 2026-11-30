extends RefCounted
## Dönen Kage Zirvesi (2026-11-30, aşama 4; kullanıcı: "zirveler hep Demir'de, sonra savaş çıkıyor; köylerin hepsini gezmeli,
## diplomasi önem kazanmalı, hediye gönder kurtul değil"). Beş büyük köyün Kage'leri yarım yılda bir, sırayla bir köyün Kage
## kulesindeki zirve salonunda toplanır. Büyük köylerden ikisi savaştaysa zirve tarafsız Demir Ülkesi'nde yapılır (kanon).
## Gündem dünyanın gerçek durumundan çıkar: savaşa ateşkes, gergin ikiliye saldırmazlık, dostlara ticaret / ittifak,
## Akatsuki avı sürüyorsa ortak cephe, ev sahibinin ortak Chūnin Sınavı. İki taraflı maddeler iki tarafın da onayını ister;
## öbür Kage'lerin oyu baskıdır (çoğunluk istediği halde reddeden, destekleyenlerle kırılır). İmzalanan antlaşma
## WorldRelations'ta süreli kalır ve bozulursa bozan taraf herkesin güvenini yitirir. Oyuncu Kage ise ulak şahin haber getirir,
## ev sahibi köye gider, salonda koltuğuna oturur; gelmezse zirve onsuz yapılır ve ev sahibi kırılır.
const GAP := 225.0       # yarım yıl (Aging saati, 450 = 1 yıl)
const WAIT := 140.0      # oyuncunun yola çıkıp varması için süre (~12 dk)
const SEAT_ORDER := ["konoha", "kiri", "kumo", "iwa", "suna"]   # Demir salonundaki sancak sırası (火 水 雷 土 風)

static var live := {}    # süren toplantı: {nodes: {vid: düğüm}}


static func WR():
	return LazyFx.g("WorldRelations")


static func L():
	return LazyFx.g("Lang")


static func D() -> Dictionary:
	if not Game.profile.has("summits"):
		Game.profile["summits"] = {"next": Aging.clock() + GAP * 0.5, "rot": 0, "cur": {}, "past": []}
	return Game.profile["summits"]


static func _hn(host: String) -> String:
	return L().t("Demir Ülkesi") if host == "tetsu" else WR().vn(host)


static func cur() -> Dictionary:
	return D()["cur"]


## Zirveye katılabilen büyük köyler (yıkılmamış)
static func members() -> Array:
	return WR().GREAT.filter(func(v): return not LazyFx.g("VillageFall").down(v))


static func _player_kage() -> bool:
	return Kage.is_kage() and Progress.home() in members()


# ------------------------------------------------------------------ zamanlama
static func tick(_dt: float) -> void:
	if Game.profile.is_empty() or not WorldPeople.data().get("init", false):
		return
	if Kage.is_kage() and not (_dk()["envoys"] as Array).is_empty():
		_envoy_tick()
	var d := D()
	var c: Dictionary = d["cur"]
	if not c.is_empty():
		if Aging.clock() > float(c["until"]) and live.is_empty():
			_resolve_without_player()
		return
	if Aging.clock() < float(d["next"]):
		return
	_call()


## Zirveyi çağır: ev sahibi sırayla (savaş varsa Demir), gündem dünyadan
static func _call() -> void:
	var d := D()
	var ms := members()
	if ms.size() < 3:
		d["next"] = Aging.clock() + GAP
		return
	var host := ""
	if not (WR().D()["war"] as Dictionary).keys().filter(func(k): return String(k).split("|")[0] in WR().GREAT and String(k).split("|")[1] in WR().GREAT).is_empty():
		host = "tetsu"   # büyük köyler savaştayken hiçbiri öbürünün kulesine girmez: tarafsız toprak
	else:
		for i in ms.size():
			var cand: String = ms[(int(d["rot"]) + i) % ms.size()]
			host = cand
			break
		d["rot"] = int(d["rot"]) + 1
	var items := agenda(host)
	d["cur"] = {"host": host, "items": items, "until": Aging.clock() + WAIT, "at": Aging.clock()}
	var hn: String = _hn(host)
	WR()._news(L().t("Kage Zirvesi bu kez %s'de toplanıyor. Gündemde %d madde var.") % [hn, items.size()], Color(1, 0.85, 0.5))
	if _player_kage():
		_invite(host)
	else:
		_resolve(host, items, {})
		_close()


## Gündem: dünyanın gerçek durumu
static func agenda(host: String) -> Array:
	var out := []
	var G: Array = members()
	for i in G.size():
		for j in range(i + 1, G.size()):
			var a: String = G[i]
			var b: String = G[j]
			if WR().at_war(a, b):
				out.append({"t": "ateskes", "a": a, "b": b})
			elif WR().treaty(a, b) == "" and WR().rel(a, b) <= WR().TENSE_AT:
				out.append({"t": "saldirmazlik", "a": a, "b": b})
	if Orgs.is_hunting():
		out.append({"t": "akatsuki", "a": host if host != "tetsu" else G[0], "b": ""})
	for i in G.size():
		for j in range(i + 1, G.size()):
			var a: String = G[i]
			var b: String = G[j]
			if WR().at_war(a, b):
				continue
			if WR().rel(a, b) >= WR().ALLY_AT and WR().pact(a, b) != "ittifak":
				out.append({"t": "ittifak", "a": a, "b": b})
			elif WR().rel(a, b) >= WR().TRADE_AT and WR().pact(a, b) == "":
				out.append({"t": "ticaret", "a": a, "b": b})
	if host != "tetsu":
		out.append({"t": "sinav", "a": host, "b": ""})
	# önce savaş ve gerilim, sonra öbürleri; en çok 4 madde
	var pri := {"ateskes": 0, "saldirmazlik": 1, "akatsuki": 2, "ittifak": 3, "ticaret": 4, "sinav": 5}
	out.sort_custom(func(x, y): return int(pri[x["t"]]) < int(pri[y["t"]]))
	return out.slice(0, 4)


static func title(it: Dictionary) -> String:
	var a: String = WR().vn(String(it["a"]))
	var b: String = WR().vn(String(it.get("b", ""))) if String(it.get("b", "")) != "" else ""
	match String(it["t"]):
		"ateskes": return L().t("%s ile %s arasında ateşkes") % [a, b]
		"saldirmazlik": return L().t("%s ile %s arasında saldırmazlık antlaşması") % [a, b]
		"ticaret": return L().t("%s ile %s arasında ticaret antlaşması") % [a, b]
		"ittifak": return L().t("%s ile %s arasında ittifak") % [a, b]
		"akatsuki": return L().t("Akatsuki'ye karşı ortak cephe")
		"sinav": return L().t("%s'de ortak Chūnin Sınavı") % a
	return ""


## Maddeyi getiren Kage'nin sözü
static func pitch(it: Dictionary, by := "") -> String:
	var a: String = WR().vn(String(it["a"]))
	var b: String = WR().vn(String(it.get("b", ""))) if String(it.get("b", "")) != "" else ""
	if by != "" and by == String(it.get("b", "")):
		b = a   # sözü taraflardan öbürü alıyorsa karşı taraf a
	match String(it["t"]):
		"ateskes": return L().t("%s ile aramızdaki savaş iki köyün de en iyi ninjalarını yiyip bitiriyor. Bu masada bir yıllık ateşkes öneriyorum.") % b
		"saldirmazlik": return L().t("%s ile sınırımızda kan durmuyor. Bir yıl boyunca birbirimizin toprağına adım atmayalım: saldırmazlık antlaşması.") % b
		"ticaret": return L().t("%s ile ilişkimiz iyi. Kervanlarımız serbestçe gidip gelsin; ticaret antlaşması öneriyorum.") % b
		"ittifak": return L().t("%s ile yıllardır yan yanayız. Bunu resmîleştirelim: biri saldırıya uğrarsa öbürü yanında durur.") % b
		"akatsuki": return L().t("Akatsuki kuyruklu canavarları tek tek topluyor. Köyler tek başına durursa hepimiz düşeriz. İstihbaratımızı paylaşalım.")
		"sinav": return L().t("Bu yıl Chūnin Sınavı'na %s ev sahipliği yapmak istiyor. Gençlerimiz aynı arenada yarışsın, köylerimiz birbirini tanısın.") % a
	return ""


## Maddeyi getiren: iki taraflıda barışa yatkın olan / ev sahibi
static func proposer(it: Dictionary) -> String:
	var a := String(it["a"])
	var b := String(it.get("b", ""))
	if b == "":
		if _player_kage() and a == Progress.home():   # ev sahibi oyuncu: ortak maddeyi en sıcak Kage dile getirir
			var ms: Array = members().filter(func(v): return v != a)
			ms.sort_custom(func(x, y): return WR().leader(x).y > WR().leader(y).y)
			return ms[0] if not ms.is_empty() else a
		return a
	if _player_kage() and Progress.home() in [a, b]:
		return b if a == Progress.home() else a   # oyuncuya teklif öbür Kage'den gelir
	return a if WR().leader(a).y >= WR().leader(b).y else b


## Bir Kage'nin oyu (NPC): mizaç (x atak, y sıcak) + ilişki + savaş yükü
static func npc_vote(v: String, it: Dictionary) -> bool:
	var lt: Vector2 = WR().leader(v)
	var a := String(it["a"])
	var b := String(it.get("b", ""))
	var party := v == a or v == b
	var foe := (b if v == a else a) if party else ""
	match String(it["t"]):
		"ateskes":
			if party:
				var w: Dictionary = WR().D()["war"].get(WR().key(a, b), {})
				var dd: Dictionary = w.get("dead", {})
				var hurt := int(dd.get(v, 0)) >= int(dd.get(foe, 0))
				return hurt or lt.y > 0.0 or lt.x < 0.15
			return lt.y > -0.35
		"saldirmazlik":
			return lt.x < 0.35 if party else lt.y > -0.3
		"ticaret":
			return WR().rel(v, foe) >= WR().TRADE_AT if party else true
		"ittifak":
			if party:
				return lt.y > -0.2 and WR().rel(v, foe) >= WR().ALLY_AT
			return WR().rel(v, a) >= 0 and WR().rel(v, b) >= 0   # iki tarafa da düşman değilse itiraz etmez
		"akatsuki":
			return lt.y > -0.5 or lt.x > 0.0
		"sinav":
			return WR().rel(v, a) >= -10
	return false


## Sonuç: votes {vid: bool} (oyuncunun oyu dahil). İki taraflı madde iki tarafın onayını ister.
static func _apply(host: String, it: Dictionary, votes: Dictionary) -> String:
	var a := String(it["a"])
	var b := String(it.get("b", ""))
	var yes: Array = votes.keys().filter(func(v): return votes[v])
	var no: Array = votes.keys().filter(func(v): return not votes[v])
	var t := String(it["t"])
	if b != "":
		var ok: bool = votes.get(a, false) and votes.get(b, false)
		if not ok:
			# çoğunluğun istediğini reddeden taraf masadakileri kırar
			if yes.size() >= 3:
				for r in [a, b]:
					if not votes.get(r, false):
						for y in yes:
							if y != r:
								WR().change(r, y, -6)
			return L().t("Reddedildi: %s. (%d evet, %d hayır)") % [title(it), yes.size(), no.size()]
		match t:
			"ateskes":
				WR()._end_war(WR().key(a, b), L().t("Kage Zirvesi'nde ateşkes imzalandı.") if not cur().is_empty() and live.size() >= 0 and String(cur().get("host", "")) == host else L().t("İki Kage arasında ateşkes imzalandı."))
				WR().set_treaty(a, b, "ateskes")
			"saldirmazlik":
				WR().set_treaty(a, b, "saldirmazlik")
				WR().change(a, b, 8)
			"ticaret":
				WR().set_pact(a, b, "ticaret")
				WR().change(a, b, 5)
				_player_pact(a, b, "trade")
			"ittifak":
				WR().set_pact(a, b, "ittifak")
				WR().change(a, b, 10)
				_player_pact(a, b, "alliance")
		for y in yes:   # masada destek verenler iki tarafla da yakınlaşır
			if y != a and y != b:
				WR().change(y, a, 2)
				WR().change(y, b, 2)
		return L().t("Kabul edildi: %s. (%d evet, %d hayır)") % [title(it), yes.size(), no.size()]
	# çok taraflı: destekleyenler katılır
	if yes.size() < 2:
		return L().t("Destek bulamadı: %s. (%d evet, %d hayır)") % [title(it), yes.size(), no.size()]
	for i in yes.size():
		for j in range(i + 1, yes.size()):
			WR().change(String(yes[i]), String(yes[j]), 4 if t == "akatsuki" else 2)
	if t == "sinav":
		for y in yes:
			WR().change(y, a, 3)
	return L().t("Kabul edildi: %s. Katılanlar: %s.") % [title(it), ", ".join(PackedStringArray(yes.map(func(x): return WR().vn(String(x)))))]


static func _player_pact(a: String, b: String, what: String) -> void:
	if Kage.is_kage() and Progress.home() in [a, b]:
		Kage.st()[what][b if a == Progress.home() else a] = true


## Oyuncusuz zirve (oyuncu Kage değil ya da gelmedi): herkes mizacıyla oy verir
static func _resolve(host: String, items: Array, fixed: Dictionary) -> Array:
	var out := []
	for it in items:
		var votes := {}
		for v in members():
			votes[v] = bool(fixed[v]) if fixed.has(v) else npc_vote(v, it)
		out.append(_apply(host, it, votes))
	if not out.is_empty():
		WR()._news(L().t("Kage Zirvesi (%s) sona erdi: %s") % [_hn(host), " ".join(PackedStringArray(out))], Color(0.8, 0.95, 1.0))
	return out


static func _resolve_without_player() -> void:
	var c := cur()
	var host := String(c["host"])
	var home := Progress.home()
	var fixed := {}
	if _player_kage():
		fixed[home] = false   # gelmeyen Kage'nin köyü hiçbir şeye imza atamaz
		if host != home and host in WR().GREAT:
			WR().change(home, host, -6)
		for v in members():
			if v != home:
				WR().change(home, v, -2)
		Kage.add_log(L().t("Kage Zirvesi'ne (%s) gitmedin. Kage'ler senin yokluğunda karar verdi.") % _hn(host))
	_resolve(host, c["items"], fixed)
	_close()


static func _close() -> void:
	var d := D()
	d["cur"] = {}
	d["next"] = Aging.clock() + GAP


# ------------------------------------------------------------------ davet
static func host_door(host: String) -> Dictionary:
	for it in Interact.items:
		if String(it.get("kind", "")) != "enter":
			continue
		var room := String(it.get("room", ""))
		if host == "tetsu":
			if room == "summit":
				return it
			continue
		if room.begins_with("kage") or room == "hokage":
			var v: Dictionary = Game.village(host)
			if not v.is_empty() and Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
				return it
	return {}


static func _invite(host: String) -> void:
	var msg: String = L().t("Kage-sama, Kage Zirvesi bu kez %s'de toplanıyor. Diğer Kage'ler yola çıktı; gecikirseniz zirve sizsiz yapılır.") % _hn(host)
	if host == Progress.home():
		msg = L().t("Kage-sama, Kage Zirvesi'ne bu kez biz ev sahipliği yapıyoruz. Kage'ler kulemizdeki zirve salonunda toplanıyor.")
	var dr := host_door(host)
	if not dr.is_empty():
		var p: Vector3 = dr["pos"]
		Game.profile["waypoint"] = [p.x, p.y, p.z, L().t("Kage Zirvesi — %s") % _hn(host)]
		Game.profile["track"] = "waypoint"
	var pl = Game.player
	if pl != null and LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) == Progress.home() and (Interiors.inst == null or Interiors.inst.inside == ""):
		LazyFx.g("ClanIssues").messenger(Progress.home(), "", msg, true, host)
	else:
		Hud.banner(L().t("ULAK ŞAHİN"), msg, Color(1, 0.85, 0.5))
	Kage.add_log(L().t("Kage Zirvesi'ne davet: %s.") % _hn(host))


# ------------------------------------------------------------------ salon
## Ev sahibinin kulesinden zirve salonuna (oda türü "zirve"); Demir'de kalenin kendi salonu kullanılır
static func enter_room(host: String) -> void:
	var dr := host_door(host)
	if dr.is_empty() or Interiors.inst == null:
		return
	var d2: Dictionary = dr.duplicate()
	d2["room"] = "zirve"
	d2["vid"] = host
	Interiors.inst.exit()
	await Game.get_tree().create_timer(1.6).timeout
	Interiors.inst.enter(d2)


## Salonda oturacak Kage'ler (oyuncu kendi koltuğuna oturur)
static func seated() -> Array:
	var out := []
	for v in SEAT_ORDER:
		if not v in members():
			continue
		if _player_kage() and v == Progress.home():
			out.append({"vid": v, "player": true})
			continue
		out.append({"vid": v, "who": Kage.kage_name(v), "look": LazyFx.g("KageAttire").look(v)})
	return out


static func here(host: String) -> bool:
	return not cur().is_empty() and String(cur()["host"]) == host and _player_kage()


## Koltuğa oturunca zirve
static func open_meeting(room: Node) -> void:
	var c := cur()
	if c.is_empty() or not live.is_empty():
		return
	var host := String(c["host"])
	var home := Progress.home()
	var nodes := {}
	for n in room.get_tree().get_nodes_in_group("talkers"):
		if n.has_meta("summit_kage"):
			nodes[String(n.get_meta("summit_kage"))] = n
	live = {"nodes": nodes}
	Interact.items = Interact.items.filter(func(x): return String(x.get("kind", "")) != "summit_seat")   # oturuldu: [F] yazısı kalkar
	Game.player.input_locked = maxf(Game.player.input_locked, 1.0)
	var hn = nodes.get(host)
	var chair = hn if hn != null else (nodes.values()[0] if not nodes.is_empty() else null)
	_say(chair, L().t("Kage Zirvesi açıldı. Gündemde %d madde var.") % (c["items"] as Array).size() if host != home else "")
	await room.get_tree().create_timer(2.2).timeout
	var results := []
	for it in c["items"]:
		results.append(await _item(it, room))
	_anim_all("yes")
	_say(chair, L().t("Zirve sona erdi. Bir sonraki zirve yarım yıl sonra."))
	WR()._news(L().t("Kage Zirvesi (%s) sona erdi: %s") % [_hn(host), " ".join(PackedStringArray(results))], Color(0.8, 0.95, 1.0))
	if host != home and host in WR().GREAT:
		WR().change(home, host, 3)   # ayağına giden konuk: ev sahibi memnun
	await room.get_tree().create_timer(2.0).timeout
	_anim_all("sit")
	live = {}
	_close()


static func _item(it: Dictionary, room: Node) -> String:
	var nodes: Dictionary = live["nodes"]
	var home := Progress.home()
	var by := proposer(it)
	var sp = nodes.get(by)
	_anim(sp, "a/Sitting_Talking")
	var who: String = Kage.kage_name(by)
	var a := String(it["a"])
	var b := String(it.get("b", ""))
	var party := home == a or home == b
	var opts := []
	var done := [false, true]
	if party:
		opts = [{"label": L().t("Kabul ediyorum"), "cb": func(): done[1] = true; done[0] = true},
			{"label": L().t("Reddediyorum"), "cb": func(): done[1] = false; done[0] = true}]
	else:
		opts = [{"label": L().t("Destekliyorum"), "cb": func(): done[1] = true; done[0] = true},
			{"label": L().t("Karşıyım"), "cb": func(): done[1] = false; done[0] = true}]
	var txt: String = "[%s]\n%s" % [title(it), pitch(it, by)]
	Hud.dialog(who, txt, opts)
	while not done[0]:
		await room.get_tree().create_timer(0.2).timeout
		if not Hud.dialog_open() and not done[0]:
			Hud.dialog(who, txt, opts)
	var votes := {home: bool(done[1])}
	for v in members():
		if v != home:
			votes[v] = npc_vote(v, it)
	for v in votes:
		if v == home:
			continue
		_anim(nodes.get(v), "yes" if votes[v] else "no")
		if not votes[v]:
			_say(nodes.get(v), L().t("Kabul etmiyorum."))
	await room.get_tree().create_timer(1.6).timeout
	# oyuncunun tavrı taraflarca hatırlanır
	if not party and b != "":
		var d := 2 if done[1] else -3
		for x in [a, b]:
			WR().change(home, x, d if it["t"] in ["ateskes", "saldirmazlik", "ittifak", "ticaret"] else 0)
	var r := _apply(String(cur()["host"]), it, votes)
	Hud.dialog(L().t("Kage Zirvesi"), r, [])
	await room.get_tree().create_timer(2.4).timeout
	Hud.close_dialog()
	_anim_all("sit")
	return r


static func _anim(n, a: String) -> void:
	if n != null and is_instance_valid(n):
		n.set_meta("council_anim", a)


static func _anim_all(a: String) -> void:
	for n in (live.get("nodes", {}) as Dictionary).values():
		_anim(n, a)


static func _say(n, t: String) -> void:
	if t != "" and n != null and is_instance_valid(n):
		Combat.popup_text(n.global_position + Vector3.UP * 1.9, t, Color(1.0, 0.92, 0.75))


# ================================================================== yüz yüze diplomasi + elçiler
## Önemli işler (ateşkes, saldırmazlık, ittifak) yüz yüze: öbür köyün Kage kulesine gidip Kage'yle masasında görüşürsün.
## Sıradan işler (dostluk mektubu, ticaret teklifi, ortak sınav daveti) elçiyle: köyünden gerçek bir ninja yola çıkar,
## yol süresince gider, gergin / savaştaki köye giden elçi yolda öldürülebilir; cevap dönüşte gelir.
const VISIT_CD := 112.5   # aynı Kage'ye mevsimde bir teklif

static func _dk() -> Dictionary:
	if not Game.profile.has("diplo"):
		Game.profile["diplo"] = {"visit": {}, "envoys": []}
	return Game.profile["diplo"]


## Öbür köyün Kage masasında [F]: yüz yüze görüşme
static func audience(vid: String) -> void:
	var home := Progress.home()
	var who: String = Kage.kage_name(vid)
	if not Kage.is_kage() or vid == home:
		return
	var last := float(_dk()["visit"].get(vid, -1e9))
	var fresh := Aging.clock() - last > VISIT_CD
	var r: int = WR().rel(home, vid)
	var txt: String = L().t("%s-sama. Kendi ayağınla geldin; bunu unutmam. Ne konuşmak istersin?") % Progress.kage_title(home)
	if r <= WR().TENSE_AT:
		txt = L().t("Cesaretin var, %s-sama; köyüme kendin gelmişsin. Dinliyorum... ama çabuk ol.") % Progress.kage_title(home)
	if not fresh:
		Hud.dialog(who, L().t("Bu mevsim zaten konuştuk. Sözümüzün arkasındayım; yeni bir teklif için biraz zaman geçsin."), [])
		return
	var opts := []
	var items := []
	if WR().at_war(home, vid):
		items.append({"t": "ateskes", "a": home, "b": vid})
	else:
		if WR().treaty(home, vid) == "" and r < WR().TRADE_AT:
			items.append({"t": "saldirmazlik", "a": home, "b": vid})
		if r >= WR().TRADE_AT and WR().pact(home, vid) == "":
			items.append({"t": "ticaret", "a": home, "b": vid})
		if r >= WR().ALLY_AT and WR().pact(home, vid) != "ittifak":
			items.append({"t": "ittifak", "a": home, "b": vid})
	for it in items:
		var itc: Dictionary = it
		opts.append({"label": _offer_label(String(itc["t"])), "cb": func(): _propose(vid, itc)})
	opts.append({"label": L().t("Sadece görüşmeye geldim (sohbet)"), "cb": func():
		_dk()["visit"][vid] = Aging.clock()
		WR().change(home, vid, 4)
		Hud.dialog(who, L().t("Kage'ler birbirini masada tanır, savaş alanında değil. İyi ki geldin.") if r > WR().TENSE_AT else L().t("...Hm. Konuşmak savaşmaktan iyidir. Bunu hatırlayacağım."), [])})
	Hud.dialog(who, txt, opts)


static func _offer_label(t: String) -> String:
	match t:
		"ateskes": return L().t("Ateşkes öner")
		"saldirmazlik": return L().t("Saldırmazlık antlaşması öner")
		"ticaret": return L().t("Ticaret antlaşması öner")
		"ittifak": return L().t("İttifak öner")
	return t


## Yüz yüze teklif: Kage mizacıyla oy verir; yüz yüze olmak ikna şansı verir
static func _propose(vid: String, it: Dictionary) -> void:
	var home := Progress.home()
	var who: String = Kage.kage_name(vid)
	_dk()["visit"][vid] = Aging.clock()
	var lt: Vector2 = WR().leader(vid)
	var yes: bool = npc_vote(vid, it) or randf() < clampf(0.3 + lt.y * 0.3, 0.05, 0.6)
	if not yes:
		WR().change(home, vid, -2)
		Hud.dialog(who, L().t("Hayır. Köyümün çıkarı bunu kaldırmaz. Belki bir gün."), [])
		return
	var votes := {home: true, vid: true}
	var r := _apply(home, it, votes)
	WR().change(home, vid, 3)
	Hud.dialog(who, L().t("Anlaştık. Mühürlerimizi basalım.") + "\n" + r, [])
	Kage.add_log(r)


## Kendi makamında danışmanın yanındaki elçi: [F] Elçi gönder
static func envoy_menu() -> void:
	var home := Progress.home()
	var opts := []
	for v in members():
		if v == home:
			continue
		var vv: String = v
		opts.append({"label": WR().vn(vv) + "  (%+d)" % WR().rel(home, vv), "cb": func(): _envoy_what(vv)})
	Hud.dialog(L().t("Diplomasi Elçisi"), L().t("Hangi köye elçi gönderelim, Kage-sama? Sıradan işleri ben götürürüm; ateşkes, saldırmazlık ve ittifak gibi ağır işleri Kage'ler yüz yüze konuşur."), opts)


static func _envoy_what(vid: String) -> void:
	var home := Progress.home()
	var opts := []
	var kinds := [["dostluk", L().t("Dostluk mektubu")], ["sinav", L().t("Ortak Chūnin Sınavı daveti")]]
	if WR().at_war(home, vid):
		kinds = [["baris", L().t("Barış mesajı (savaşı bitirme isteği)")]]
	elif WR().rel(home, vid) >= WR().TRADE_AT and WR().pact(home, vid) == "":
		kinds.append(["ticaret", L().t("Ticaret teklifi")])
	for k in kinds:
		var kk: String = k[0]
		opts.append({"label": String(k[1]), "cb": func(): send_envoy(vid, kk)})
	Hud.dialog(L().t("Diplomasi Elçisi"), L().t("%s'ye ne götüreyim?") % WR().vn(vid), opts)


## Elçi: köyün gerçek bir ninjası; yol süresi köyler arası mesafeden
static func send_envoy(vid: String, kind: String) -> void:
	var home := Progress.home()
	var ps: Array = WR()._people(home, 2)
	if ps.is_empty():
		Hud.dialog(L().t("Diplomasi Elçisi"), L().t("Elçi olarak gönderebileceğimiz bir chūnin ya da jōnin kalmadı."), [])
		return
	var p: Dictionary = ps.pick_random()
	var a: Dictionary = Game.village(home)
	var b: Dictionary = Game.village(vid)
	var dist: float = Vector2(float(a.get("x", 0)), float(a.get("y", 0))).distance_to(Vector2(float(b.get("x", 0)), float(b.get("y", 0))))
	var trip: float = clampf(dist / 80.0, 12.0, 60.0)
	(_dk()["envoys"] as Array).append({"wid": String(p["id"]), "to": vid, "kind": kind, "arrive": Aging.clock() + trip, "back": Aging.clock() + trip * 2.0, "res": ""})
	p["away_t"] = Aging.clock() + trip * 2.0
	WorldPeople.log_event(p, L().t("%s'ye elçi olarak yola çıktı") % WR().vn(vid))
	Hud.dialog(L().t("Diplomasi Elçisi"), L().t("%s yola çıkıyor. Yol uzun; cevabı dönüşte getirir.") % String(p["name"]), [])
	Kage.add_log(L().t("%s, elçi olarak %s'ye gönderildi.") % [String(p["name"]), WR().vn(vid)])


## Elçilerin yolculuğu (tick)
static func _envoy_tick() -> void:
	var es: Array = _dk()["envoys"]
	var home := Progress.home()
	for e in es.duplicate():
		var p: Dictionary = WorldPeople.get_p(String(e["wid"]))
		var vid := String(e["to"])
		if String(e["res"]) == "" and Aging.clock() >= float(e["arrive"]):
			var r: int = WR().rel(home, vid)
			var danger: float = 0.45 if WR().at_war(home, vid) else (0.25 if r <= -40 else (0.1 if r <= WR().TENSE_AT else 0.02))
			if p.is_empty() or not WorldPeople.alive(p):
				e["res"] = "dead"
			elif randf() < danger:
				WorldPeople._die(p, L().t("%s yolunda elçiyken pusuya düşürüldü") % WR().vn(vid))
				WR().change(home, vid, -6)
				e["res"] = "dead"
				WR()._news(L().t("%s elçisi %s, %s yolunda öldürüldü.") % [WR().vn(home), String(p["name"]), WR().vn(vid)], Color(1, 0.55, 0.45))
				Hud.banner(L().t("ELÇİ ÖLDÜRÜLDÜ"), L().t("%s'ye giden elçin %s yolda pusuya düşürüldü.") % [WR().vn(vid), String(p["name"])], Color(1, 0.55, 0.45))
				es.erase(e)
				continue
			else:
				e["res"] = _envoy_result(vid, String(e["kind"]))
		if String(e["res"]) != "" and Aging.clock() >= float(e["back"]):
			es.erase(e)
			var nm: String = String(p.get("name", "?"))
			Hud.banner(L().t("ELÇİ DÖNDÜ"), L().t("%s, %s'den döndü: %s") % [nm, WR().vn(vid), String(e["res"])], Color(0.8, 0.95, 1.0))
			Kage.add_log(L().t("Elçi %s döndü (%s): %s") % [nm, WR().vn(vid), String(e["res"])])


static func _envoy_result(vid: String, kind: String) -> String:
	var home := Progress.home()
	var lt: Vector2 = WR().leader(vid)
	match kind:
		"dostluk":
			var n := 3 + int(maxf(0.0, lt.y) * 4.0)
			WR().change(home, vid, n)
			return L().t("%s mektubu okudu ve selamını yolladı.") % Kage.kage_name(vid)
		"sinav":
			if WR().rel(home, vid) >= -10:
				WR().change(home, vid, 4)
				return L().t("%s davet ettiğimiz Chūnin Sınavı'na geninlerini gönderecek.") % WR().vn(vid)
			return L().t("%s davetimizi geri çevirdi.") % WR().vn(vid)
		"ticaret":
			var it := {"t": "ticaret", "a": home, "b": vid}
			if npc_vote(vid, it):
				return _apply(home, it, {home: true, vid: true})
			return L().t("%s ticaret teklifimizi reddetti.") % Kage.kage_name(vid)
		"baris":
			var it2 := {"t": "ateskes", "a": home, "b": vid}
			if npc_vote(vid, it2) and randf() < 0.6:   # elçiyle barış yüz yüzeden zor
				return _apply(home, it2, {home: true, vid: true})
			return L().t("%s barış mesajımızı yanıtsız bıraktı. Yüz yüze konuşmak gerekebilir.") % Kage.kage_name(vid)
	return ""


## ANBU komutanından: gergin köye savaş ilanı / sınır tatbikatı
static func war_options(vid: String) -> Array:
	var home := Progress.home()
	var opts := []
	for v in members():
		if v == home or WR().at_war(home, v):
			continue
		var vv: String = v
		if WR().rel(home, vv) <= -40:
			var warn: String = L().t(" (antlaşmayı bozar!)") if WR().treaty(home, vv) != "" else ""
			opts.append({"label": L().t("%s'ye savaş ilan et") % WR().vn(vv) + warn, "cb": func(): Hud.dialog(L().t("ANBU Komutanı"), L().t(Kage.diplomacy(vv, "savas")), [])})
	return opts

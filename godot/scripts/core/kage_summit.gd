extends RefCounted
## Dönen Kage Zirvesi (2026-11-30, aşama 4; kullanıcı: "zirveler hep Demir'de, sonra savaş çıkıyor; köylerin hepsini gezmeli,
## diplomasi önem kazanmalı, hediye gönder kurtul değil"). Beş büyük köyün Kage'leri yarım yılda bir, sırayla bir köyün Kage
## kulesindeki zirve salonunda toplanır. Büyük köylerden ikisi savaştaysa zirve tarafsız Demir Ülkesi'nde yapılır (kanon).
## Gündem dünyanın gerçek durumundan çıkar: savaşa ateşkes, gergin ikiliye saldırmazlık, dostlara ticaret / ittifak,
## Akatsuki avı sürüyorsa ortak cephe, ev sahibinin ortak Chūnin Sınavı. İki taraflı maddeler iki tarafın da onayını ister;
## öbür Kage'lerin oyu baskıdır (çoğunluk istediği halde reddeden, destekleyenlerle kırılır). İmzalanan antlaşma
## WorldRelations'ta süreli kalır ve bozulursa bozan taraf herkesin güvenini yitirir. Oyuncu Kage ise ulak şahin haber getirir,
## ev sahibi köye gider, salonda koltuğuna oturur; gelmezse zirve onsuz yapılır ve ev sahibi kırılır.
const GAP := 675.0       # bir buçuk yıl (Aging saati, 450 = 1 yıl); 2026-12-12 oyuncu: "zirveler çok sık" (eski 225 = yarım yıl)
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
	# kaçak oyuncu köyünün Kage'si sayılmaz: zirveye çağrılmaz (2026-11-30 kullanıcı: "köyde kaçağım, Kage zirvesi geliyor")
	return Kage.is_kage() and Progress.home() in members() and not Orgs.is_rogue()


# ------------------------------------------------------------------ zamanlama
static func tick(dt: float) -> void:
	if Game.profile.is_empty() or not WorldPeople.data().get("init", false):
		return
	if not live.is_empty() and Game.player != null:
		Game.player.input_locked = maxf(Game.player.input_locked, 0.25)   # toplantıda yerinde oturur (salonda dolaşıp çıkamaz)
	if Kage.is_kage() and not (_dk()["envoys"] as Array).is_empty():
		_envoy_tick()
	var d := D()
	var c: Dictionary = d["cur"]
	if not c.is_empty():
		# oyuncu Kage'yse zirve onsuz başlamaz (2026-11-30 kullanıcı: "sürekli geç kaldın diyor; biz gitmeden başlamasın,
		# haritada işaretlensin"): süre dolmaz, yeri haritada işaretli kalır, arada hatırlatılır
		if _player_kage():
			if live.is_empty():
				_arrivals()
				_remind(dt)
		elif Aging.clock() > float(c["until"]) and live.is_empty():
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
	_marked_door = false
	_rem_t = 300.0
	d["cur"] = {"host": host, "items": items, "until": Aging.clock() + WAIT, "at": Aging.clock(), "arr": {}, "ann": {}}
	for v in ms:   # her Kage kendi köyünden yola çıkar, yol süresi kadar sonra varır (ev sahibi zaten evinde)
		if v != host and not (_player_kage() and v == Progress.home()):
			d["cur"]["arr"][v] = Aging.clock() + WAIT * randf_range(ARRIVE.x, ARRIVE.y)
	var hn: String = _hn(host)
	WR()._news(L().t("Kage Zirvesi bu kez %s'de toplanıyor. Gündemde %d madde var.") % [hn, items.size()], Color(1, 0.85, 0.5))
	if _player_kage():
		_invite(host)
	else:   # 2026-12-09 Discord: "zirveye gittim, toplantıyı bulamadım" — kanon: zirve kapalı oturum, yalnız Kage'ler ve korumaları
		WR()._news(L().t("Zirve kapalı oturum: yalnız Kage'ler ve korumaları katılır. Kage olursan davet edilirsin."), Color(0.85, 0.85, 0.9))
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
	if String(it.get("by", "")) != "":
		return String(it["by"])   # maddeyi oyuncu sundu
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
			# ev sahibi ister; ötekiler ilişki + mizaçla: soğuk / gergin köy rakibinin evine geninlerini göndermez, atak Kage
			# sınavı kendi köyüne ister (rakip teklif sahibi karşı çıkar)
			if v == a:
				return true
			if WR().at_war(v, a) or String(it.get("rival", "")) == v:
				return false
			return float(WR().rel(v, a)) + lt.y * 25.0 - maxf(0.0, lt.x) * 15.0 >= 0.0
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
	# Chūnin Sınavı çoğunluk (3/5) ister; reddedilirse de bir yerde yapılır: rakip teklif varsa orada, yoksa masada en sevilen köyde
	if t == "sinav" and yes.size() < 3:
		var fb := String(it.get("rival", ""))
		if fb == "" or fb == a:
			var best := -99999
			for v in members():
				if v == a or not v in ChuninExam.HOSTS:
					continue
				var sc := 0
				for w in members():
					if w != v:
						sc += WR().rel(w, v)
				if sc > best:
					best = sc
					fb = v
		if fb != "" and fb != a:
			ChuninExam.set_host(fb, "zirvede ev sahipliği teklifi reddedildi")
		return L().t("Reddedildi: %s. (%d evet, %d hayır) Sınav bu yıl %s'de yapılacak.") % [title(it), yes.size(), no.size(), WR().vn(fb)]
	# çok taraflı: destekleyenler katılır
	if yes.size() < 2:
		return L().t("Destek bulamadı: %s. (%d evet, %d hayır)") % [title(it), yes.size(), no.size()]
	for i in yes.size():
		for j in range(i + 1, yes.size()):
			WR().change(String(yes[i]), String(yes[j]), 4 if t == "akatsuki" else 2)
	if t == "akatsuki":   # gerçek etki: bir yıl boyunca katılan köylerin jinchūriki'si korunur (WorldAkatsuki av şansı yarıya iner)
		WR().D()["akatsuki_front"] = {"until": Aging.clock() + WR().TREATY_LEN, "members": yes.duplicate()}
	if t == "sinav":   # gerçek etki: bu yılın Chūnin Sınavı gerçekten ev sahibinde yapılır + ev sahibine sınav geliri
		ChuninExam.set_host(a, "Kage Zirvesi kararı")
		if Kage.is_kage() and a == Progress.home():
			Kage.st()["funds"] = int(Kage.st()["funds"]) + 4000 * yes.size()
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
	if randf() < raid_chance():   # AI eşitliği: oyuncusuz zirve de basılabilir; ilk maddeden sonra dağılır
		items = items.slice(0, 1)
		var who: String = _raider().get("name", L().t("kimliği bilinmeyen bir kaçak"))
		WR()._news(L().t("Kage Zirvesi (%s) basıldı! Saldırgan: %s. Toplantı yarıda kaldı.") % [_hn(host), who], Color(1, 0.5, 0.4))
		for v in members():
			WR().change(v, host, -3)   # ev sahibi güvenliği sağlayamadı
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
	var best := {}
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
				# köyde birden çok Kage kapısı varsa yürüyerek ulaşılanı (en alçak): Iwa'da ilk kapı 50 m yukarıdaki kule
				# kapısıydı, ok oraya gösteriyordu; meydandaki yer kapısı aynı ofise girer
				if best.is_empty() or float(it["pos"].y) < float(best["pos"].y):
					best = it
	return best


static func _invite(host: String) -> void:
	var msg: String = L().t("Kage-sama, Kage Zirvesi bu kez %s'de toplanıyor. Diğer Kage'ler korumalarıyla yola çıktı; siz gelmeden zirve açılmaz. Yeri haritada işaretledim.") % _hn(host)
	if host == Progress.home():
		msg = L().t("Kage-sama, Kage Zirvesi'ne bu kez biz ev sahipliği yapıyoruz. Kage'ler korumalarıyla köyümüze geliyor; kulemizdeki zirve salonunda toplanacağız.")
	_mark(host)
	var pl = Game.player
	if pl != null and LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) == Progress.home() and (Interiors.inst == null or Interiors.inst.inside == ""):
		LazyFx.g("ClanIssues").messenger(Progress.home(), "", msg, true, host, "", {}, journey_options(host))
	else:
		Hud.banner(L().t("ULAK ŞAHİN"), msg, Color(1, 0.85, 0.5))
		if host != Progress.home() and not Hud.dialog_open():
			Hud.dialog(L().t("ULAK ŞAHİN"), msg, journey_options(host))
	Kage.add_log(L().t("Kage Zirvesi'ne davet: %s.") % _hn(host))


## Haritada zirvenin kapısını işaretle (köy yüklü değilse köyün kendisi; yaklaşınca kapı)
static func _mark(host: String) -> void:
	var dr := host_door(host)
	var p: Vector3
	if not dr.is_empty():
		p = dr["pos"]
	else:
		var v: Dictionary = Game.village(host)
		if v.is_empty():
			return
		p = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
		p.y = Game.ground_height(p.x, p.z)
	Game.profile["waypoint"] = [p.x, p.y, p.z, L().t("Kage Zirvesi — %s") % _hn(host)]
	Game.profile["track"] = "waypoint"


static var _rem_t := 0.0
static var _marked_door := false


## Zirve sürerken: işaret yerinde kalsın (köy yaklaşınca kapıya iner), arada hatırlatma
static func _remind(dt: float) -> void:
	_rem_t -= dt
	var host := String(cur()["host"])
	if in_hall(host):
		return
	var wp = Game.profile.get("waypoint")
	var ours: bool = wp is Array and wp.size() > 3 and String(wp[3]) == L().t("Kage Zirvesi — %s") % _hn(host)
	if not _marked_door and not host_door(host).is_empty():
		_marked_door = true
		if ours or not (wp is Array):
			_mark(host)
	if _rem_t > 0.0:
		return
	_rem_t = 300.0
	if not (wp is Array) and Missions.active().is_empty():
		_mark(host)
	if host != Progress.home() or LazyFx.g("VillageFall").vid_at(Game.player.global_position, 1.0) != host:
		Hud.msg(L().t("Kage'ler %s'de zirve için seni bekliyor (haritada işaretli).") % _hn(host), Color(1, 0.85, 0.5), 6.0)


# ------------------------------------------------------------------ yolculuk + geliş
## (2026-11-30 kullanıcı: "Kage zirvesine katıldım, ışınlandı mı, ne ara geldi bu adamlar"): zirve artık görünür bir yolculuk.
## Oyuncu korumalarıyla yola çıkar (yol süresi kartı, ev sahibi köyün kenarına varış, karşılayan muhafız, kuleye işaret);
## NPC Kage'lerin her biri kendi varış anında korumalarıyla gelir: köydeysen kuleye yürüdüklerini görürsün, salondaysan
## kapıdan girip koltuklarına otururlar. Zirve gelmeyen Kage'yi kısa bir süre bekler, sonra açılır.
const ARRIVE := Vector2(0.12, 0.55)   # NPC Kage'nin varışı: davetten sonra WAIT'in bu kesri

static func journey_options(host: String) -> Array:
	if host == Progress.home():
		return []
	return [{"label": L().t("Korumalarımla yola çıkıyorum"), "cb": func(): depart(host)},
		{"label": L().t("Kendim giderim (haritada işaretli)"), "cb": func():
			Hud.msg(L().t("Zirve %s'de; Kage'ler seni bekliyor (haritada işaretli).") % _hn(host), Color(1, 0.85, 0.5), 5.0)}]


## Yol süresi (gün): köyler arası harita uzaklığından
static func travel_days(a: String, b: String) -> int:
	var va: Dictionary = Game.village(a)
	var vb: Dictionary = Game.village(b)
	if va.is_empty() or vb.is_empty():
		return 3
	return clampi(int(round(Vector2(va["x"], va["y"]).distance_to(Vector2(vb["x"], vb["y"])) / 900.0)), 1, 6)


static func depart(host: String) -> void:
	var main = Game.get_tree().current_scene
	if main == null or not main.has_method("fast_travel") or Game.player == null or cur().is_empty():
		return
	var home := Progress.home()
	var days := travel_days(home, host)
	var II = Interiors.inst
	if II != null and II.inside != "":
		II.abort()
	# yol kartı: ekran kararır, kimin nereden nereye kaç günde gittiği yazar
	if II != null:
		II.title_lbl.text = L().t("%s korumalarıyla yola çıktı") % Kage.kage_name(home) + "
" + L().t("%s → %s · %d gün yol") % [WR().vn(home), _hn(host), days]
		await II._fade(1.0, 0.6)
		II.title_lbl.modulate.a = 1.0
		await Game.get_tree().create_timer(2.6).timeout
	await main.fast_travel(host, L().t("Kage Zirvesi için geldin"))
	if II != null:
		II.title_lbl.modulate.a = 0.0
		II._fade(0.0, 0.6)
	_arrive_gate(host)


## Varış: ev sahibi köyün kenarında (geldiğin yönde) korumalarınla; bir muhafız karşılar, kuleyi işaretler
static func _arrive_gate(host: String) -> void:
	var pl = Game.player
	var hv: Dictionary = Game.village(host)
	var gv: Dictionary = Game.village(Progress.home())
	if pl == null or hv.is_empty():
		return
	var dr := host_door(host)
	if not dr.is_empty() and not gv.is_empty():
		var door: Vector3 = dr.get("out", dr["pos"])
		var q: Vector3 = _line_ground(door, _wdir(host, Progress.home()), 110.0)
		q.y = Game.ground_height(q.x, q.z)
		pl.respawn(q + Vector3.UP * 0.5)
	for m in LazyFx.g("KageGuard").nodes:   # korumalar yanında
		var n = m.get("node")
		if n != null and is_instance_valid(n):
			n.global_position = pl.global_position + Vector3(randf_range(-2, 2), 0.3, randf_range(2, 3))
	_mark(host)
	var who: String = L().t("%s Muhafızı") % _hn(host)
	var lk: Dictionary = Interiors.envoy_look(host) if host != "tetsu" else {}
	var waiting: Array = members().filter(func(v): return v != host and v != Progress.home() and not arrived(v)).map(func(v): return Progress.kage_title(v))
	var here_now: Array = members().filter(func(v): return v != Progress.home() and (v == host or arrived(v))).map(func(v): return Progress.kage_title(v))
	var msg: String = L().t("Hoş geldiniz, %s-sama. Zirve salonu kulede; sizi bekliyorlar.") % Progress.kage_title(Progress.home())
	if host == "tetsu":
		msg = L().t("Demir Ülkesi'ne hoş geldiniz, %s-sama. General Mifune kalede, zirve salonunda bekliyor.") % Progress.kage_title(Progress.home())
	if not here_now.is_empty():
		msg += "\n" + L().t("Gelenler: %s.") % ", ".join(PackedStringArray(here_now))
	if not waiting.is_empty():
		msg += "\n" + L().t("Yolda olanlar: %s.") % ", ".join(PackedStringArray(waiting))
	await Game.get_tree().create_timer(1.2).timeout
	if host != "tetsu":
		LazyFx.g("ClanIssues").messenger(host, "", msg, false, host, who, lk)
	else:
		Hud.dialog(L().t("Samuray Muhafız"), msg, [])


## Dünyada ev sahibi köyden konuk köye doğru yön (yatay birim vektör)
static func _wdir(host: String, guest: String) -> Vector3:
	var hv: Dictionary = Game.village(host)
	var gv: Dictionary = Game.village(guest)
	if hv.is_empty() or gv.is_empty():
		return Vector3.BACK
	var d: Vector3 = Game.from_map(Vector2(gv["x"], gv["y"])) - Game.from_map(Vector2(hv["x"], hv["y"]))
	d.y = 0.0
	return d.normalized() if d.length() > 1.0 else Vector3.BACK


## Kapıdan yön boyunca en uzak boş zemin (en çok `far` m; kayalık köylerde open_ground suru aşıp çok uzağa atıyordu)
static func _line_ground(from: Vector3, dir: Vector3, far: float) -> Vector3:
	var space = Game.world.get_world_3d().direct_space_state if Game.world else null
	var d := far
	while d >= 6.0:
		for side in [0.0, 4.0, -4.0]:
			var q: Vector3 = from + dir * d + dir.cross(Vector3.UP) * side
			if Missions._og_ok(q, space):
				q.y = Game.ground_height(q.x, q.z)
				return q
		d -= 3.0
	var p: Vector3 = from + dir * 6.0
	p.y = Game.ground_height(p.x, p.z)
	return p


static func arrived(v: String) -> bool:
	var c := cur()
	if c.is_empty():
		return false
	var arr: Dictionary = c.get("arr", {})
	return not arr.has(v) or Aging.clock() >= float(arr[v])


## Varış anı gelen Kage'ler: duyuru + (köydeysen) kuleye yürüyüş / (salondaysan) kapıdan giriş
static func _arrivals() -> void:
	var c := cur()
	var arr: Dictionary = c.get("arr", {})
	if arr.is_empty():
		return
	if not c.has("ann"):
		c["ann"] = {}
	for v in arr:
		if c["ann"].has(v) or Aging.clock() < float(arr[v]):
			continue
		c["ann"][v] = true
		_announce(String(v))


static func in_hall(host: String) -> bool:
	var II = Interiors.inst
	return II != null and ((host == "tetsu" and II.inside == "summit") or (host != "tetsu" and II.inside == "zirve"))


static func _announce(v: String) -> void:
	var host := String(cur()["host"])
	if in_hall(host):
		Interiors.inst.summit_arrive(v, host)
		return
	var pl = Game.player
	if pl != null and (Interiors.inst == null or Interiors.inst.inside == "") and LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) == host:
		_procession(v, host)
	Hud.msg(L().t("%s korumalarıyla zirve için %s'ye vardı.") % [Kage.kage_name(v), _hn(host)], Color(1, 0.88, 0.6), 5.0)


## Köyde: Kage ve iki koruması geldikleri yönden kuleye yürür, kapıdan girer
static func _procession(v: String, host: String) -> void:
	var dr := host_door(host)
	var hv: Dictionary = Game.village(host)
	var gv: Dictionary = Game.village(v)
	if dr.is_empty() or hv.is_empty() or gv.is_empty():
		return
	var door: Vector3 = dr.get("out", dr["pos"])
	var start: Vector3 = _line_ground(door, _wdir(host, v), 45.0)
	var ks: Array = []
	for k in 3:
		var n := Villager.new()
		n.role = "walker"
		n.display_override = Kage.kage_name(v) if k == 0 else L().t("%s Muhafız") % WR().vn(v)
		var lk: Dictionary = LazyFx.g("KageAttire").look(v) if k == 0 else ClanWorld.clan_look("", "jonin", v, k == 2, "adult")
		lk = lk.duplicate()
		lk["whole"] = true
		n.look_extra = lk
		n.lines_override = [L().t("Zirve için geldik.")] if k else [L().t("Zirvede görüşürüz.")]
		Game.get_tree().current_scene.add_child(n)
		if k == 0:
			LazyFx.g("KageAttire").hat(n.model, v)
		var p0: Vector3 = start + Vector3((k - 1) * 1.2, 0, 0 if k == 0 else 1.4)
		p0.y = Game.ground_height(p0.x, p0.z)
		n.global_position = p0
		n.home = p0
		n.goal = door
		ks.append(n)
	var t := 0.0
	var best := INF
	var best_t := 0.0
	while t < 120.0:
		await Game.get_tree().create_timer(0.3).timeout
		t += 0.3
		if not is_instance_valid(ks[0]):
			break
		var kp: Vector3 = ks[0].global_position
		var hd := Vector2(kp.x - door.x, kp.z - door.z).length()
		if hd < best - 1.0:
			best = hd
			best_t = t
		elif t - best_t > 6.0:
			break   # kapı kayanın tepesinde (Kumo) ya da yol kapalı: buradan kuleye çıkarlar
		ks[0].goal = door
		ks[0].wait = 0.0
		var bk: Vector3 = kp - door
		bk.y = 0.0
		bk = bk.normalized() if bk.length() > 0.1 else Vector3.BACK
		for k in [1, 2]:
			if is_instance_valid(ks[k]):
				ks[k].goal = kp + bk * 1.6 + bk.cross(Vector3.UP) * (0.9 if k == 1 else -0.9)
				ks[k].wait = 0.0
		if Vector2(kp.x - door.x, kp.z - door.z).length() < 2.8:
			break
	for n in ks:
		if is_instance_valid(n):
			n.vanish()


# ------------------------------------------------------------------ salon
## Ev sahibinin kulesinden zirve salonuna (oda türü "zirve"); Demir'de kalenin kendi salonu kullanılır
static func enter_room(host: String) -> void:
	var dr := host_door(host)
	if dr.is_empty() or Interiors.inst == null:
		return
	if host == "tetsu":
		return   # Demir'de zirve kalenin kendi salonunda (kapıdan girilir)
	Interiors.inst.switch_room("zirve", host)   # bina içinden: dışarı çıkmadan


## Salonda oturacak Kage'ler (oyuncu kendi koltuğuna oturur)
static func seated() -> Array:
	var out := []
	for v in SEAT_ORDER:
		if not v in members():
			continue
		if _player_kage() and v == Progress.home():
			out.append({"vid": v, "player": true})
			continue
		if not arrived(v):
			continue   # henüz yolda: gelince kapıdan girip oturur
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
	live = {"nodes": {}}   # salon artık toplantıda (geç kalanlar aşağıda yürüyerek gelir)
	Interact.items = Interact.items.filter(func(x): return String(x.get("kind", "")) != "summit_seat")
	var late: Array = members().filter(func(v): return v != home and not arrived(v))
	if not late.is_empty() and Interiors.inst != null:
		Hud.msg(L().t("Yoldaki Kage'ler bekleniyor: %s") % ", ".join(PackedStringArray(late.map(func(v): return Progress.kage_title(v)))), Color(1, 0.88, 0.6), 5.0)
		for v in late:
			c["arr"][v] = Aging.clock()
			c["ann"][v] = true
			Interiors.inst.summit_arrive(v, host)
			await Game.get_tree().create_timer(3.0).timeout
	var tw := 0.0
	while Interiors.inst != null and Interiors.inst.arriving > 0 and tw < 60.0:
		await Game.get_tree().create_timer(0.3).timeout
		tw += 0.3
	await Game.get_tree().create_timer(1.0).timeout   # oturanlar kuyruktan doğsun
	if not is_instance_valid(room):
		live = {}
		return
	var nodes := {}
	for n in Game.get_tree().get_nodes_in_group("talkers"):
		if n.has_meta("summit_kage"):
			nodes[String(n.get_meta("summit_kage"))] = n
	live = {"nodes": nodes}
	Game.player.input_locked = maxf(Game.player.input_locked, 1.0)
	var hn = nodes.get(host)
	var chair = hn if hn != null else (nodes.values()[0] if not nodes.is_empty() else null)
	_say(chair, L().t("Kage Zirvesi açıldı. Gündemde %d madde var.") % (c["items"] as Array).size() if host != home else "")
	await Game.get_tree().create_timer(2.2).timeout
	if _gone(room):
		return
	await _player_motion(c, room)   # oyuncu da gündeme madde sunar (2026-11-30 kullanıcı: "biz niye hiçbir şey sunamıyoruz")
	var results := []
	var raid_at: int = 0 if (c["items"] as Array).size() <= 1 else 1   # baskın ilk maddeden sonra (kanon: Sasuke toplantının ortasında)
	var raided := false
	for i in (c["items"] as Array).size():
		if _gone(room):
			return
		if i == raid_at and not raided and randf() < raid_chance():
			raided = true
			var ok: bool = await _raid(room, host)
			if not ok:   # baskın püskürtülemedi: zirve dağılır, kalan maddeler görüşülemez
				WR()._news(L().t("Kage Zirvesi (%s) basıldı ve dağıldı. Kalan maddeler görüşülemedi.") % _hn(host), Color(1, 0.5, 0.4))
				live = {}
				_close()
				return
		results.append(await _item(c["items"][i], room))
	_anim_all("yes")
	_say(chair, L().t("Zirve sona erdi. Bir sonraki zirve yarım yıl sonra."))
	WR()._news(L().t("Kage Zirvesi (%s) sona erdi: %s") % [_hn(host), " ".join(PackedStringArray(results))], Color(0.8, 0.95, 1.0))
	if host != home and host in WR().GREAT:
		WR().change(home, host, 3)   # ayağına giden konuk: ev sahibi memnun
	await Game.get_tree().create_timer(2.0).timeout
	_anim_all("sit")
	live = {}
	_close()


## Salon toplantı sürerken yok olduysa (ışınlanma, ölüm): toplantı sessizce kapanır (eskiden silinmiş salona erişip oyun çöküyordu)
static func _gone(room: Node) -> bool:
	if is_instance_valid(room) and room.is_inside_tree():
		return false
	live = {}
	_close()
	return true


## Toplantı sürüyor mu (salon kapısı kilitli: Interiors.exit)
static func meeting_live() -> bool:
	return not live.is_empty()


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
	if by == home:   # oyuncunun maddesi: konuşmayı kendisi yapar, oyu evet
		done[0] = true
		done[1] = true
		Hud.dialog(String(Game.profile.get("name", "")), txt, [])
		await Game.get_tree().create_timer(4.0).timeout
		Hud.close_dialog()
	else:
		Hud.dialog(who, txt, opts)
	while not done[0]:
		await Game.get_tree().create_timer(0.2).timeout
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
	await Game.get_tree().create_timer(1.6).timeout
	# oyuncunun tavrı taraflarca hatırlanır
	if not party and b != "":
		var d := 2 if done[1] else -3
		for x in [a, b]:
			WR().change(home, x, d if it["t"] in ["ateskes", "saldirmazlik", "ittifak", "ticaret"] else 0)
	var r := _apply(String(cur()["host"]), it, votes)
	Hud.dialog(L().t("Kage Zirvesi"), r, [])
	await Game.get_tree().create_timer(2.4).timeout
	Hud.close_dialog()
	_anim_all("sit")
	return r


# ------------------------------------------------------------------ zirve baskını
## Zirve basılabilir (kanon: Sasuke'nin Demir Ülkesi'ndeki Beş Kage Zirvesi baskını; Zetsu'nun sızması). Olasılık dünyanın
## durumundan: Akatsuki varsa ve canavar avlıyorsa, büyük köyler savaştaysa artar; Demir Ülkesi'nde samuraylar korur.
static func raid_chance() -> float:
	if OS.get_environment("SUMMIT_RAID") != "":   # test
		return float(OS.get_environment("SUMMIT_RAID"))
	if WorldAkatsuki.player_in():
		return 0.0   # oyuncu Akatsuki'de: baskını kendi örgütü yapmaz (oyuncunun haberi olmadan)
	var ch := 0.08
	if WorldAkatsuki.exists():
		ch += 0.12
	if Orgs.is_hunting():
		ch += 0.08
	var G: Array = members()
	for i in G.size():
		for j in range(i + 1, G.size()):
			if WR().at_war(String(G[i]), String(G[j])):
				ch += 0.05
	if host_of_cur() == "tetsu":
		ch *= 0.6
	return minf(ch, 0.4)


static func host_of_cur() -> String:
	return String(cur().get("host", ""))


## Saldırgan: Akatsuki'nin gerçek bir üyesi (oyuncunun ortağı değil), yoksa dünyanın en güçlü kaçağı
static func _raider() -> Dictionary:
	var ps: Array = []
	if WorldAkatsuki.exists():
		ps = WorldAkatsuki.members().filter(func(p): return String(p.get("id", "")) != WorldAkatsuki.partner_of("player"))
	if ps.is_empty():
		ps = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and WorldPeople.is_rogue(q) and not q.get("missing", false) and not q.get("porg", false))
	if ps.is_empty():   # dünyada henüz kaçak yok: köyüne küsmüş güçlü bir jōnin kaçak olur ve zirveyi basar (gerçek kişi)
		var cs: Array = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and not WorldPeople.is_rogue(q) and String(q.get("kage", "")) == "" and int(q.get("rank", 0)) >= 3 and not q.get("porg", false))
		cs.sort_custom(func(a, b): return int(a.get("loyalty", 50)) < int(b.get("loyalty", 50)))
		if not cs.is_empty():
			WorldPeople.defect(cs[0], "Kage Zirvesi'ni basmak için köyünü terk etti")
			return cs[0]
	ps.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	return ps[0] if not ps.is_empty() else {}


## Oyuncu salondayken baskın: saldırgan kapıdan girer; Kage'ler ayağa kalkar. Püskürtülürse true.
static func _raid(room: Node, host: String) -> bool:
	var p := _raider()
	if p.is_empty() or Interiors.inst == null:
		return true
	Hud.close_dialog()
	var II = Interiors.inst
	var door: Vector3 = II.L(0, 0.1, 2.5)
	var e: Enemy = WorldAkatsuki._spawn(p, door, "rogue")
	if not WorldAkatsuki.is_member(p):
		e.remove_meta("akatsuki")
	e.set_meta("summit_raid", true)
	_anim_all("idle")
	var nm: String = String(p.get("name", ""))
	Hud.banner(L().t("ZİRVE BASILDI"), L().t("%s salona daldı! Kage'leri koru.") % nm, Color(1, 0.35, 0.3))
	for n in (live.get("nodes", {}) as Dictionary).values():
		_say(n, [L().t("Muhafızlar!"), L().t("Bu saldırı kimin işi?!"), L().t("Geri çekilin!")].pick_random())
	Game.player.input_locked = 0.0
	var tw := 0.0
	while is_instance_valid(e) and not e.dead and tw < 150.0 and is_instance_valid(room) and Interiors.inst != null and Interiors.inst.inside == "zirve" and not Game.player.is_dead():
		await Game.get_tree().create_timer(0.5).timeout
		tw += 0.5
	var won: bool = not is_instance_valid(e) or e.dead
	if is_instance_valid(e) and not e.dead:
		e.queue_free()
	if won:
		for v in members():
			if v != Progress.home():
				WR().change(Progress.home(), v, 5)   # Kage'leri koruyan köy itibar kazanır
		Hud.banner(L().t("SALDIRI PÜSKÜRTÜLDÜ"), L().t("%s yenildi. Kage'ler sana minnettar; zirve sürüyor.") % nm, Color(0.6, 0.9, 0.6))
		Kage.add_log(L().t("Kage Zirvesi'ni basan %s'yi püskürttün.") % nm)
		if is_instance_valid(room):
			await Game.get_tree().create_timer(2.5).timeout
		_anim_all("sit")
		return true
	for v in members():
		WR().change(v, host, -3)
	Kage.add_log(L().t("Kage Zirvesi %s tarafından basıldı; toplantı dağıldı.") % nm)
	return false


## Oyuncunun önergesi: en çok iki madde; seçenekler dünyanın gerçek durumundan (savaş -> ateşkes, ilişki -> ticaret / ittifak...)
static func _player_motion(c: Dictionary, room: Node) -> void:
	var home := Progress.home()
	var added := 0
	while added < 2 and is_instance_valid(room):
		var ch := [""]
		var opts := []
		for m in motions(c):
			var mm: Dictionary = m
			opts.append({"label": title(mm), "cb": func(): ch[0] = JSON.stringify(mm)})
		if opts.is_empty():
			return
		opts.append({"label": L().t("Sunacak maddem yok"), "cb": func(): ch[0] = "-"})
		var q: String = L().t("Gündeme bir madde sunmak ister misin, %s-sama?") % Progress.kage_title(home) if added == 0 else L().t("Başka bir madde?")
		Hud.dialog(L().t("Kage Zirvesi"), q, opts)
		while ch[0] == "" and is_instance_valid(room):
			await Game.get_tree().create_timer(0.2).timeout
			if not Hud.dialog_open() and ch[0] == "":
				Hud.dialog(L().t("Kage Zirvesi"), q, opts)
		if ch[0] == "-" or ch[0] == "":
			return
		var it: Dictionary = JSON.parse_string(ch[0])
		var items: Array = c["items"]
		if String(it["t"]) == "sinav":   # gündemdeki başka ev sahibinin teklifi rakip olur
			for o in items.duplicate():
				if String(o["t"]) == "sinav":
					it["rival"] = String(o["a"])
					items.erase(o)
		items.append(it)
		added += 1


## Oyuncunun sunabileceği maddeler (gündemde olmayanlar)
static func motions(c: Dictionary) -> Array:
	var home := Progress.home()
	var items: Array = c.get("items", [])
	var has := func(t: String, o: String) -> bool:
		return items.any(func(x): return String(x["t"]) == t and (o == "" or o in [String(x["a"]), String(x.get("b", ""))]) and (t != "sinav" or String(x["a"]) == home))
	var out := []
	if home in ChuninExam.HOSTS and not has.call("sinav", ""):
		out.append({"t": "sinav", "a": home, "b": "", "by": home})
	if Orgs.is_hunting() and not has.call("akatsuki", ""):
		out.append({"t": "akatsuki", "a": home, "b": "", "by": home})
	for v in members():
		if v == home:
			continue
		if WR().at_war(home, v):
			if not has.call("ateskes", v):
				out.append({"t": "ateskes", "a": home, "b": v, "by": home})
			continue
		if WR().treaty(home, v) == "" and not has.call("saldirmazlik", v):
			out.append({"t": "saldirmazlik", "a": home, "b": v, "by": home})
		if WR().pact(home, v) == "" and not has.call("ticaret", v):
			out.append({"t": "ticaret", "a": home, "b": v, "by": home})
		elif WR().pact(home, v) == "ticaret" and not has.call("ittifak", v):
			out.append({"t": "ittifak", "a": home, "b": v, "by": home})
	return out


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
				ChuninExam.set_host(home, "ortak sınav daveti")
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

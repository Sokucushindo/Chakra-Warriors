extends RefCounted
## Kuyruklu canavarı başkasına mühürleme (2026-11-30; kullanıcı istek.png "sealing tailed beast inside someone else").
## Kanon: canavar mühür kabından bir insana aktarılır (Kushina → Naruto, Chiyo → Gaara, Kumo'nun Yugito / Bee'si); mühürü
## bilen biri gerekir (fūinjutsu bilen ya da Uzumaki). Kime mühürlenebilir:
##  · Dostun (bağ ≥ 40, razı olmalı): yanında savaşırken canavarın chakrasıyla dövüşür (Enemy arch "beast").
##  · Kage isen köyünün bir ninjası (kayıtlı gerçek kişi; Uzumaki önce): köyün jinchūriki'si olur.
## Taşıyıcı dünyada gerçek bir jinchūriki'dir: Akatsuki onu avlar, canavar sökülürken ölür.

static func TB():
	return TailedBeasts


static func knows_seal() -> bool:
	if String(Game.profile.get("clan", "")) == "uzumaki":
		return true
	for j in Game.profile.get("learned", []):
		if "fuin" in String(j) or "fuuin" in String(j) or "seal" in String(j):
			return true
	return false


static func jar() -> Array:
	return TB().jarred()


static func _bn(id: String) -> String:
	return TB()._bname(id)


## Dost konuşma seçeneği (Friends.options ekler)
static func friend_options(id: String, f: Dictionary) -> Array:
	var L = LazyFx.g("Lang")
	if jar().is_empty() or f.has("beast") or String(f.get("status", "")) != "":
		return []
	if not knows_seal():
		return [{"label": L.t("Kuyruklu canavar mühürle (mühür bilgisi gerekir)"), "cb": func():
			Hud.msg(L.t("Canavarı bir insana aktarmak için fūinjutsu bilmen gerekir (ya da Uzumaki olmalısın)."), Color(1, 0.7, 0.4))}]
	var out := []
	for bid in jar():
		var b2: String = bid
		out.append({"label": L.t("İçine %s mühürle (Jinchūriki yap)") % _bn(b2), "cb": func(): _ask_friend(id, f, b2)})
	return out


static func _ask_friend(id: String, f: Dictionary, bid: String) -> void:
	var L = LazyFx.g("Lang")
	var nm := String(f["name"])
	if int(f.get("bond", 0)) < 40:
		Hud.dialog(nm, L.t("Bir canavarı içimde taşımak mı? Sana o kadar güvenmiyorum... Hayır."), [])
		return
	Hud.dialog(nm, L.t("Bir jinchūriki olmak... Köy beni farklı görecek, Akatsuki peşime düşecek. Ama sen istiyorsan, yanındayım."), [
		{"label": L.t("Mühürü başlat"), "cb": func(): seal_into_friend(id, bid)},
		{"label": L.t("Vazgeç"), "cb": func(): pass}])


static func seal_into_friend(id: String, bid: String) -> void:
	var f: Dictionary = LazyFx.g("Friends").all().get(id, {})
	if f.is_empty() or not bid in jar():
		return
	var b: Dictionary = TB().beasts()[bid]
	b["state"] = "host"
	b["host"] = {"name": String(f["name"]), "village": String(f.get("village", Progress.home())), "rogue": LazyFx.g("Friends").is_rogue(f), "level": maxi(100, int(Game.profile.get("level", 1))), "gender": String(f["look"].get("gender", "m")), "friend": id}
	f["beast"] = bid
	LazyFx.g("Friends").log_event(f, "İçine %s mühürlendi; artık bir jinchūriki" % _bn(bid))
	_done(String(f["name"]), bid)


## Kage: köyün jinchūriki'sini seç (danışmandan)
static func kage_options(vid: String) -> Array:
	var L = LazyFx.g("Lang")
	if jar().is_empty() or not Kage.is_kage() or Progress.home() != vid:
		return []
	return [{"label": L.t("Köyün jinchūriki'sini seç (mühür kabındaki canavar)"), "cb": func(): _kage_pick_beast(vid)}]


static func _kage_pick_beast(vid: String) -> void:
	var L = LazyFx.g("Lang")
	var opts := []
	for bid in jar():
		var b2: String = bid
		opts.append({"label": _bn(b2), "cb": func(): _kage_pick_host(vid, b2)})
	Hud.dialog(L.t("Kıdemli Danışman"), L.t("Hangi canavar, Kage-sama? Mühürü köyün mühür ustaları yapar (−20.000 Ryō)."), opts)


static func candidates(vid: String) -> Array:
	var CF = LazyFx.g("ClanFolk")
	var out := []
	for c in CF.clans(vid):
		for p in CF.members(vid, c):
			if p.get("d", false) or p.has("beast") or p.get("hd", false) or int(p["r"]) < 1:
				continue
			out.append([c, p])
	# kanon: Uzumaki'nin güçlü yaşam gücü önce (Mito, Kushina); sonra en güçlüler
	out.sort_custom(func(a, b): return (1000 if a[0] == "uzumaki" else 0) + CF.level_of(a[1]) > (1000 if b[0] == "uzumaki" else 0) + CF.level_of(b[1]))
	return out.slice(0, 5)


static func _kage_pick_host(vid: String, bid: String) -> void:
	var L = LazyFx.g("Lang")
	var CF = LazyFx.g("ClanFolk")
	var opts := []
	for x in candidates(vid):
		var c: String = x[0]
		var p: Dictionary = x[1]
		opts.append({"label": "%s (%s, Güç %d)" % [CF.pname(p, c), L.t({1: "Genin", 2: "Chūnin", 3: "Jōnin"}.get(int(p["r"]), "Genin")), CF.level_of(p)], "cb": func():
			var k = Kage.st()
			if int(k["funds"]) < 20000:
				Hud.dialog(L.t("Kıdemli Danışman"), L.t("Hazinede yeterli para yok, Kage-sama."), [])
				return
			k["funds"] = int(k["funds"]) - 20000
			seal_into_folk(vid, c, p, bid)})
	Hud.dialog(L.t("Kıdemli Danışman"), L.t("Adaylar (Uzumaki'nin yaşam gücü canavarı en iyi taşır):"), opts)


static func seal_into_folk(vid: String, c: String, p: Dictionary, bid: String) -> void:
	var CF = LazyFx.g("ClanFolk")
	var b: Dictionary = TB().beasts()[bid]
	b["state"] = "host"
	b["host"] = {"name": CF.pname(p, c), "village": vid, "rogue": false, "level": maxi(100, CF.level_of(p) + 60), "gender": "f" if p.get("f", false) else "m", "folk": [c, String(p["id"])]}
	p["beast"] = bid
	Kage.add_log(LazyFx.g("Lang").t("%s köyün jinchūriki'si oldu: içine %s mühürlendi.") % [CF.pname(p, c), _bn(bid)])
	_done(CF.pname(p, c), bid)


static func _done(nm: String, bid: String) -> void:
	var L = LazyFx.g("Lang")
	Sfx.play("seal", Game.player.global_position if Game.player else null, 0.6)
	Hud.banner(L.t("JİNCHŪRİKİ"), L.t("%s artık %s taşıyor.") % [nm, _bn(bid)], LazyFx.g("BeastModels").INFO[bid]["chakra"])
	TB()._news(L.t("HABER"), L.t("%s, %s'nin yeni jinchūriki'si oldu.") % [nm, _bn(bid)], Color(1.0, 0.75, 0.4))
	Game.save_game()


## Akatsuki taşıyıcıyı yakalayınca: dost ya da kayıtlı köylü gerçekten ölür (WorldAkatsuki.capture çağırır)
static func on_extracted(h: Dictionary, bn: String) -> void:
	if h.has("friend"):
		var f: Dictionary = LazyFx.g("Friends").all().get(String(h["friend"]), {})
		if not f.is_empty():
			f.erase("beast")
			LazyFx.g("KinDrama").slain_far(String(h["friend"]), "İçindeki %s Akatsuki tarafından söküldü" % bn)
	elif h.has("folk"):
		var fk: Array = h["folk"]
		var CF = LazyFx.g("ClanFolk")
		var p: Dictionary = CF.rec(String(h["village"]), String(fk[0])).get("m", {}).get(String(fk[1]), {})
		if not p.is_empty():
			p.erase("beast")
			CF.kill_one(String(h["village"]), String(fk[0]), p, "içindeki %s Akatsuki tarafından söküldü" % bn)

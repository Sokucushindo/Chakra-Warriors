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


## Kuyruklu canavar mühürleyebilen kanon teknikleri (2026-12-10 kullanıcı: "millet çerez gibi canavar topluyor"): Shiki Fūjin
## (Minato), Shishō Fūin / Hakke no Fūin Shiki (Minato -> Naruto), Bijū Fūin, Genryū Kyū Fūjin (Akatsuki'nin canavar söküm
## mühürü), Uzumaki mühürleri + Kongō Fūsa (Kushina). Fūin Kai gibi çözme / küçük mühürler canavar mühürlemez.
const BEAST_SEALS := ["shiki_fujin", "shisho_fuin", "hakke_no_fuin_shiki", "biju_fuin", "fuinjutsu_genryu_kyufujin", "uzumaki_fuinjutsu", "kongo_fuin_enyo_fusatsu"]


static func can_seal_beast() -> bool:
	if String(Game.profile.get("clan", "")) == "uzumaki":
		return true
	var ln: Array = Game.profile.get("learned", [])
	for j in BEAST_SEALS:
		if ln.has(j):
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
static func on_extracted(h: Dictionary, bn: String, why := "") -> void:
	if why == "":
		why = "İçindeki %s Akatsuki tarafından söküldü" % bn
	# 2026-12-10 Discord: "aynı adamı 5 kez öldürdüm, her seferinde jinchūriki olarak döndü" — ölen taşıyıcının adı bir daha verilmez
	var dh: Array = Game.profile.get("dead_hosts", [])
	if not String(h.get("name", "")) in dh:
		dh.append(String(h.get("name", "")))
	Game.profile["dead_hosts"] = dh
	# dünya kişisi taşıyıcı (hırslı rakip, aranan jin): kayıtta da ölür. Eskiden yaşamaya devam edip intikam peşine düşüyor,
	# yeniden canavar avlayıp tekrar jinchūriki oluyordu (2026-12-10 Discord)
	var hw: Dictionary = WorldPeople.get_p(String(h.get("wp", "")))
	if not hw.is_empty() and WorldPeople.alive(hw):
		hw.erase("beast")
		WorldPeople._die(hw, why)
		var bg: Dictionary = WorldPeople.bingo_of(hw)
		if not bg.is_empty():
			bg["status"] = "dead"
			bg["tracked"] = false
	if h.has("friend"):
		var f: Dictionary = LazyFx.g("Friends").all().get(String(h["friend"]), {})
		if not f.is_empty():
			f.erase("beast")
			LazyFx.g("KinDrama").slain_far(String(h["friend"]), why)
	elif h.has("folk"):
		var fk: Array = h["folk"]
		var CF = LazyFx.g("ClanFolk")
		var p: Dictionary = CF.rec(String(h["village"]), String(fk[0])).get("m", {}).get(String(fk[1]), {})
		if not p.is_empty():
			p.erase("beast")
			CF.kill_one(String(h["village"]), String(fk[0]), p, why.to_lower())


## Dost gerçekten bu canavarın kayıtlı taşıyıcısı mı (tek doğru kaynak: TailedBeasts kaydı). fid verilmezse kayıt sözlüğü
## Friends.all() içindekiyle aynı mı diye bakılır. Kayıt başkasını / kabı / dünyayı gösteriyorsa dostun "beast" alanı bayattır.
static func holds(f: Dictionary, fid := "") -> bool:
	var bid := String(f.get("beast", ""))
	if bid == "":
		return false
	var h: Dictionary = TB().host_of(bid)
	if h.is_empty():
		return false
	var hf := String(h.get("friend", ""))
	if hf != "":
		return hf == fid if fid != "" else (is_same(LazyFx.g("Friends").all().get(hf), f) or String(h.get("name", "")) == String(f.get("name", "")))
	return String(h.get("name", "")) == String(f.get("jin_name", f.get("name", "")))


## Canavar oyuncuya geçer (mirasçı jinchūriki dost oyuncu olunca canavar onunla gelir)
static func _to_player(bid: String) -> void:
	var pr: Dictionary = Game.profile
	var bs: Dictionary = TB().beasts()
	bs[bid] = {"state": "sealed_player", "trust": float((bs.get(bid, {}) as Dictionary).get("trust", 0.0))}
	var hl: Array = TB().held()
	if not bid in hl:
		hl.append(bid)
	if String(pr.get("jinchuriki", "")) == "":
		pr["jinchuriki"] = bid
	if not pr.has("skills"):
		pr["skills"] = []
	if not "jinchuriki" in pr["skills"]:
		pr["skills"].append("jinchuriki")


## Mirasçı (Legacy.inherit): içinde canavar taşıyan çocuk oyuncu olunca canavar dost kaydıyla birlikte kaybolmasın
static func heir_took(fid: String, cf: Dictionary) -> void:
	var bid := String(cf.get("beast", ""))
	if bid != "" and holds(cf, fid):
		_to_player(bid)


## Kayıt yüklenince canavar tek yerde olsun: dünyada serbest, mühür kabında ya da TEK bir taşıyıcıda.
## Eski sürümde dost taşıyıcının canavarı (kontrol kaybı / yenilgi olayıyla) kayıtta serbest kalıyor ama dostta "beast" kalıyordu:
## dost pelerinle dövüşüyor, jinchūriki listesinde görünmüyor, canavar ininde doğuyor, yeniden yakalanıp kaba da konabiliyordu.
## Yaşayan dost canavarı hâlâ taşıyorsa ve canavar serbest / kapta ise kayıt ona bağlanır (kaptan / dünyadan çıkar);
## kayıt başka bir taşıyıcıyı ya da oyuncuyu gösteriyorsa dostun bayat alanı sessizce silinir (ölüm yok: hata kaynaklı).
const RESTORABLE := ["wild", "free", "sealed_jar"]


static func sweep() -> void:
	var FR = LazyFx.g("Friends")
	var bs: Dictionary = TB().beasts()
	var fs: Dictionary = FR.all()
	# 1) kayıt -> kişi: dost taşıyıcı öldüyse canavar serbest; kaydı yoksa (mirasçı oyuncu olduysa) oyuncuya geçer
	for bid in bs.keys():
		var b: Dictionary = bs[bid]
		if String(b.get("state", "")) != "host":
			continue
		var h: Dictionary = b.get("host", {})
		var hf := String(h.get("friend", ""))
		if hf == "":
			continue
		var f: Dictionary = fs.get(hf, {})
		if f.is_empty():
			if String(h.get("name", "")) == String(Game.profile.get("name", "")):
				_to_player(String(bid))
			else:
				h.erase("friend")   # unutulan dost: kişi dünyada yaşar, köyün sıradan taşıyıcısı olarak kalır
			continue
		if String(f.get("status", "")) == "öldü":
			b["state"] = "wild"
			b.erase("host")
			f.erase("beast")
			continue
		if String(f.get("beast", "")) == "":
			f["beast"] = String(bid)
	# 2) kişi -> kayıt
	for id in fs.keys():
		var f: Dictionary = fs[id]
		var bid := String(f.get("beast", ""))
		if bid == "":
			continue
		if String(f.get("status", "")) == "öldü":
			f.erase("beast")
			continue
		if not bs.has(bid) or holds(f, String(id)):
			continue
		var b: Dictionary = bs[bid]
		if String(b.get("state", "wild")) in RESTORABLE:
			b["state"] = "host"
			for k in ["ctrl_by", "seal_end", "seal_by"]:
				b.erase(k)
			b["host"] = {"name": String(f.get("jin_name", f.get("name", "?"))), "village": String(f.get("village", Progress.home())), "rogue": FR.is_rogue(f),
				"level": maxi(100, int(f.get("pupil_lv", 100))), "gender": String((f.get("look", {}) as Dictionary).get("gender", "m")), "friend": String(id)}
			if TB().spawned.has(bid):
				if is_instance_valid(TB().spawned[bid]):
					TB().spawned[bid].queue_free()
				TB().spawned.erase(bid)
		else:
			f.erase("beast")
			FR.log_event(f, "İçindeki %s artık onda değil" % _bn(bid))

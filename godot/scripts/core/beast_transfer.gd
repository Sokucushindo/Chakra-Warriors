extends RefCounted
## Kuyruklu canavarı başkasına mühürleme (2026-11-30; kullanıcı istek.png "sealing tailed beast inside someone else").
## Kanon: canavar mühür kabından bir insana aktarılır (Kushina → Naruto, Chiyo → Gaara, Kumo'nun Yugito / Bee'si); mühürü
## bilen biri gerekir (fūinjutsu bilen ya da Uzumaki). Kime mühürlenebilir:
##  · Dostun (bağ ≥ 40, razı olmalı): yanında savaşırken canavarın chakrasıyla dövüşür (Enemy arch "beast").
##  · Kage isen köyünün bir ninjası (kayıtlı gerçek kişi; Uzumaki önce): köyün jinchūriki'si olur.
## Taşıyıcı dünyada gerçek bir jinchūriki'dir: Akatsuki onu avlar, canavar sökülürken ölür.

static func TB():
	return TailedBeasts


## Canavarı kaptan bir insana aktarmak da aynı canavar mühürünü ister (inceleme 2026-12-17 #72: eskiden adında "fuin/seal"
## geçen her teknik sayılıyordu; Shiki Fūjin bilen Uzumaki olmayan oyuncu canavarı yakalayıp kaba koyabiliyor ama dosta aktaramıyordu)
static func knows_seal() -> bool:
	return can_seal_beast()


## Kuyruklu canavar mühürleyebilen kanon teknikleri (2026-12-10 kullanıcı: "millet çerez gibi canavar topluyor"): Shiki Fūjin
## (Minato), Shishō Fūin / Hakke no Fūin Shiki (Minato -> Naruto), Bijū Fūin, Genryū Kyū Fūjin (Akatsuki'nin canavar söküm
## mühürü), Uzumaki mühürleri (Uzumaki Fūinjutsu, Uzumaki Fūin) + Kongō Fūsa (Kushina'nın Kurama'yı bağlayan zincirleri).
## Fūin Kai gibi çözme / küçük mühürler (Keiyaku, Shikoku, Gogyō, Fūja Hōin, Ura Shishō...) canavar mühürlemez. Tek liste: yakalama
## penceresi, kaba koyma, dosta / köylüye aktarma hep buna bakar.
const BEAST_SEALS := ["shiki_fujin", "shisho_fuin", "hakke_no_fuin_shiki", "biju_fuin", "fuinjutsu_genryu_kyufujin", "uzumaki_fuinjutsu", "uzumaki_uzu_fuin", "kongo_fusa_rasen_no_jin"]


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
	# gerçekten bir canavar taşıyan dost (kayıt onu gösteriyor) yeni mühür almaz; bayat / bilinmeyen "beast" alanı menüyü gizlemez (#76)
	if jar().is_empty() or String(f.get("status", "")) != "" or holds(f, id) or not beasts_of_friend(id).is_empty():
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
	# aktarım anında yeniden doğrula (#75): pencere açıkken dost ölmüş / başka canavar almış olabilir; bir dost tek canavarın taşıyıcısı
	if f.is_empty() or not bid in jar() or String(f.get("status", "")) != "" or holds(f, id) or not beasts_of_friend(id).is_empty():
		return
	var b: Dictionary = TB().beasts()[bid]
	b["state"] = "host"
	b["host"] = new_host_rec(bid, {"name": String(f["name"]), "village": String(f.get("village", Progress.home())), "rogue": LazyFx.g("Friends").is_rogue(f), "level": maxi(100, int(Game.profile.get("level", 1))), "gender": String(f["look"].get("gender", "m")), "friend": id})
	f["beast"] = bid
	f.erase("jin_name")   # taşıyıcı adı = dostun adı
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
			if not bid in jar() or p.get("d", false) or p.has("beast"):
				return   # pencere açıkken aday öldü / canavar başka yere gitti: para kesilmez
			if int(k["funds"]) < 20000:
				Hud.dialog(L.t("Kıdemli Danışman"), L.t("Hazinede yeterli para yok, Kage-sama."), [])
				return
			k["funds"] = int(k["funds"]) - 20000
			seal_into_folk(vid, c, p, bid)})
	Hud.dialog(L.t("Kıdemli Danışman"), L.t("Adaylar (Uzumaki'nin yaşam gücü canavarı en iyi taşır):"), opts)


static func seal_into_folk(vid: String, c: String, p: Dictionary, bid: String) -> void:
	var CF = LazyFx.g("ClanFolk")
	if not bid in jar() or p.get("d", false) or p.has("beast"):
		return
	var b: Dictionary = TB().beasts()[bid]
	b["state"] = "host"
	b["host"] = new_host_rec(bid, {"name": CF.pname(p, c), "village": vid, "rogue": false, "level": maxi(100, CF.level_of(p) + 60), "gender": "f" if p.get("f", false) else "m", "folk": [c, String(p["id"])]})
	p["beast"] = bid
	Kage.add_log(LazyFx.g("Lang").t("%s köyün jinchūriki'si oldu: içine %s mühürlendi.") % [CF.pname(p, c), _bn(bid)])
	_done(CF.pname(p, c), bid)


static func _done(nm: String, bid: String) -> void:
	var L = LazyFx.g("Lang")
	Sfx.play("seal", Game.player.global_position if Game.player else null, 0.6)
	Hud.banner(L.t("JİNCHŪRİKİ"), L.t("%s artık %s taşıyor.") % [nm, _bn(bid)], LazyFx.g("BeastModels").INFO[bid]["chakra"])
	TB()._news(L.t("HABER"), L.t("%s, %s'nin yeni jinchūriki'si oldu.") % [nm, _bn(bid)], Color(1.0, 0.75, 0.4))
	Game.save_game()


## Yeni taşıyıcı kaydı güncel şemayla (inceleme #73): irade, başlangıç zamanı, kontrol ve ctl_v=2 baştan yazılır. Eskiden
## aktarım kayıtlarında ctl_v yoktu: yıllık antrenman kontrolü kazandırınca host_controls onu "eski kayıt" sayıp yeniden zarlıyordu.
static func new_host_rec(bid: String, base: Dictionary) -> Dictionary:
	var h := base.duplicate()
	h["will"] = randf()
	h["since"] = Aging.clock()
	h["ctl_v"] = 2
	h["control"] = randf() < TB()._control_chance(bid, int(h.get("level", 100)), float(h["will"]))
	return h


## Bu dost kimliğine bağlı (kayıtta host.friend == fid) canavarlar
static func beasts_of_friend(fid: String) -> Array:
	var out := []
	if fid == "":
		return out
	var bs: Dictionary = TB().beasts()
	for bid in bs:
		if String(bs[bid].get("state", "")) == "host" and String((bs[bid].get("host", {}) as Dictionary).get("friend", "")) == fid:
			out.append(String(bid))
	return out


## Sözlük Friends.all() içinde hangi kimlikte (aynı nesne); yoksa ""
static func _fid_of(f: Dictionary) -> String:
	var fs: Dictionary = LazyFx.g("Friends").all()
	for id in fs:
		if is_same(fs[id], f):
			return String(id)
	return ""


## Kimliksiz (eski) taşıyıcı kaydı için doğrulanabilir tek eşleşme: yaşayan, alanında bu canavar olan ve taşıyıcı adını taşıyan
## TEK dost. İki aday varsa ya da hiç yoksa "" (aynı adlı başka biri canavarı sahiplenemez).
static func unique_name_match(bid: String, h: Dictionary) -> String:
	var nm := String(h.get("name", ""))
	if nm == "":
		return ""
	var fs: Dictionary = LazyFx.g("Friends").all()
	var hit := ""
	for id in fs:
		var f: Dictionary = fs[id]
		if String(f.get("beast", "")) != bid or String(f.get("status", "")) == "öldü":
			continue
		if String(f.get("jin_name", f.get("name", ""))) != nm and String(f.get("name", "")) != nm:
			continue
		if hit != "":
			return ""
		hit = String(id)
	return hit


## Köylü (Kage'nin seçtiği klan üyesi) taşıyıcının kaydı: önce kayıttaki köy, klan taşındıysa diğer köylerde aranır. Bulunamazsa {}
static func _folk_rec(h: Dictionary) -> Dictionary:
	var fk = h.get("folk", [])
	if not (fk is Array) or (fk as Array).size() < 2:
		return {}
	var d: Dictionary = LazyFx.g("ClanFolk").D()
	var vids := [String(h.get("village", ""))]
	for v in d.keys():
		if not String(v) in vids:
			vids.append(String(v))
	for v in vids:
		var cr = (d.get(v, {}) as Dictionary).get(String(fk[0]), {})
		if cr is Dictionary:
			var p = (cr.get("m", {}) as Dictionary).get(String(fk[1]), {})
			if p is Dictionary and not (p as Dictionary).is_empty():
				return p
	return {}


## Köylü taşıyıcı öldü mü (kayıt bulunamıyorsa bilinmez: ölü sayılmaz, canavar yerinde kalır)
static func folk_dead(h: Dictionary) -> bool:
	if not h.has("folk"):
		return false
	return bool(_folk_rec(h).get("d", false))


## Taşıyıcının ölen adı bir daha yeni taşıyıcıya verilmez
static func _mark_dead_name(h: Dictionary) -> void:
	var dh: Array = Game.profile.get("dead_hosts", [])
	if not String(h.get("name", "")) in dh:
		dh.append(String(h.get("name", "")))
	Game.profile["dead_hosts"] = dh


## Kayıtlı klan üyesi taşıyıcı başka bir yoldan öldü (yaşlılık, savaş): canavar serbest kalır, kayıt kapanır (ClanFolk.kill_one
## çağırır; inceleme #69). Söküm yolu (on_extracted) "beast" alanını önce sildiği için aynı ölüm iki kez işlenmez.
static func folk_died(vid: String, c: String, p: Dictionary, why: String) -> void:
	var bid := String(p.get("beast", ""))
	p.erase("beast")
	if bid == "":
		return
	var b: Dictionary = TB().beasts().get(bid, {})
	if String(b.get("state", "")) != "host":
		return
	var h: Dictionary = b.get("host", {})
	var fk = h.get("folk", [])
	if not (fk is Array) or (fk as Array).size() < 2 or String(fk[0]) != c or String(fk[1]) != String(p.get("id", "")):
		return   # kayıt başka bir taşıyıcıyı gösteriyor: bu kişinin alanı bayattı
	b["state"] = "wild"
	b["free_t"] = Time.get_unix_time_from_system()
	b.erase("host")
	_mark_dead_name(h)
	if h.has("friend"):
		LazyFx.g("KinDrama").died_far(String(h["friend"]), "%s (%s)" % [why, _bn(bid)])
	TB()._news("SÖYLENTİ", "%s köyünün jinchūriki'si %s öldü; %s serbest kalıp inine döndü." % [TB()._vname(vid), String(h.get("name", "")), _bn(bid)])


## Taşıyıcı öldü (Akatsuki sökümü, yenilgi, kontrol kaybı, avcılar): dost ya da kayıtlı köylü gerçekten ölür.
## revenge=false: katil yok ya da katil oyuncunun kendisi (kontrol kaybı, oyuncunun yendiği taşıyıcı) — yalnız ölüm kaydı,
## uydurma Bingo katili / izlenen av değişmez (#71).
static func on_extracted(h: Dictionary, bn: String, why := "", revenge := true) -> void:
	if why == "":
		why = "İçindeki %s Akatsuki tarafından söküldü" % bn
	# 2026-12-10 Discord: "aynı adamı 5 kez öldürdüm, her seferinde jinchūriki olarak döndü" — ölen taşıyıcının adı bir daha verilmez
	_mark_dead_name(h)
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
	var FR = LazyFx.g("Friends")
	var fid := String(h.get("friend", ""))
	if fid == "":
		# eski kimliksiz kayıt: yalnız doğrulanabilir tek eşleşme (canavar alanı kayıttan önce silindiği için ada + bayat alana bakılır)
		for bid in TB().beasts().keys():
			if LazyFx.g("BeastModels").INFO.has(bid) and bn == _bn(bid):
				fid = unique_name_match(bid, h)
				break
	if fid != "":
		var f: Dictionary = FR.all().get(fid, {})
		if not f.is_empty() and String(f.get("status", "")) != "öldü":   # zaten ölmüşse ikinci kez işlenmez
			f.erase("beast")
			if revenge:
				LazyFx.g("KinDrama").slain_far(fid, why)
			else:
				LazyFx.g("KinDrama").died_far(fid, why)
	if h.has("folk"):   # dost olarak da tanışılmış olabilir: köylü kaydı da kapanır
		var fk: Array = h["folk"]
		var p: Dictionary = _folk_rec(h)
		if not p.is_empty():
			p.erase("beast")
			var vid := String(h.get("village", ""))
			for v in LazyFx.g("ClanFolk").D():
				var cr = (LazyFx.g("ClanFolk").D()[v] as Dictionary).get(String(fk[0]), {})
				if cr is Dictionary and is_same((cr.get("m", {}) as Dictionary).get(String(fk[1])), p):
					vid = String(v)
					break
			LazyFx.g("ClanFolk").kill_one(vid, String(fk[0]), p, why.to_lower())


## Dost gerçekten bu canavarın kayıtlı taşıyıcısı mı (tek doğru kaynak: TailedBeasts kaydı). fid verilmezse sözlüğün Friends.all()
## içindeki kimliği aranır. Kayıtta dost kimliği varsa yalnız o kimlik tutar (aynı adlı başka sözlük / bayat alan sayılmaz, #77);
## kimliksiz eski kayıtta yalnız doğrulanabilir tek ad eşleşmesi kabul edilir.
static func holds(f: Dictionary, fid := "") -> bool:
	var bid := String(f.get("beast", ""))
	if bid == "" or not TB().beasts().has(bid):
		return false
	var h: Dictionary = TB().host_of(bid)
	if h.is_empty():
		return false
	if fid == "":
		fid = _fid_of(f)
	if fid == "":
		return false
	var hf := String(h.get("friend", ""))
	if hf != "":
		return hf == fid
	return unique_name_match(bid, h) == fid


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


## Mirasçı (Legacy.inherit): içinde canavar taşıyan çocuk oyuncu olunca canavar dost kaydıyla birlikte kaybolmasın.
## Oyuncu olan dost kimlikleri kaydedilir (heir_fids): sweep, kaydı silinmiş dostu ada göre değil bu kimlikle oyuncuya bağlar (#68)
static func heir_took(fid: String, cf: Dictionary) -> void:
	var hf: Array = Game.profile.get("heir_fids", [])
	if not fid in hf:
		hf.append(fid)
	Game.profile["heir_fids"] = hf
	var bid := String(cf.get("beast", ""))
	if bid != "" and holds(cf, fid):
		_to_player(bid)
	for x in beasts_of_friend(fid):   # bayat alan yüzünden kaçan ikinci bağlı canavar da (kayıt onu gösteriyor)
		_to_player(x)


## Kayıt yüklenince canavar tek yerde olsun: dünyada serbest, mühür kabında ya da TEK bir taşıyıcıda. Önce geçerli bağlar
## toplanır, sonra dost kayıtları tek geçişte düzeltilir: iki kez çalışmak aynı sonucu verir (#74).
## Eski sürüm onarımı (serbest kalmış ama dostta "beast" alanı duran canavarı dosta geri bağlamak) yalnız bir kez, SWEEP_V'den
## eski kayıtlarda yapılır: sonradan yapılan yeni mühürleme (kap, başka taşıyıcı) bayat dost alanıyla geri alınmaz (#67).
const SWEEP_V := 2
const RESTORABLE := ["wild", "free"]
## eski kayıtlarda görülebilecek canavar kimlikleri -> bugünkü
const OLD_IDS := {"ichibi": "shukaku", "nibi": "matatabi", "sanbi": "isobu", "yonbi": "son_goku", "gobi": "kokuo", "rokubi": "saiken",
	"nanabi": "chomei", "hachibi": "gyuki", "kyubi": "kurama", "kyuubi": "kurama", "songoku": "son_goku", "son": "son_goku", "gyuuki": "gyuki", "chōmei": "chomei"}


static func sweep() -> void:
	var FR = LazyFx.g("Friends")
	var pr: Dictionary = Game.profile
	var bs: Dictionary = TB().beasts()
	if bs.is_empty():
		return
	var fs: Dictionary = FR.all()
	var migrate := int(pr.get("beast_sweep_v", 0)) < SWEEP_V
	var heirs: Array = pr.get("heir_fids", [])
	# 0) bilinmeyen canavar kimliği taşıyan dost (#76): bilinen eski kimlik çevrilir, bilinmeyen kenara alınır (kayıt + uyarı)
	for id in fs:
		var f: Dictionary = fs[id]
		var bid := String(f.get("beast", ""))
		if bid == "" or bs.has(bid):
			continue
		var nb := String(OLD_IDS.get(bid, ""))
		if nb != "" and bs.has(nb):
			f["beast"] = nb
			continue
		var lost: Array = f.get("beast_unknown", [])
		if not bid in lost:
			lost.append(bid)
		f["beast_unknown"] = lost
		f.erase("beast")
		push_warning("BeastTransfer.sweep: dost %s bilinmeyen canavar kimliği taşıyordu (%s), kenara alındı" % [String(id), bid])
	# 1) kayıt -> kişi: her taşıyıcı bağını doğrula, geçerli olanları topla
	var linked := {}   # dost kimliği -> [canavar]
	for bid in bs.keys():
		var b: Dictionary = bs[bid]
		if String(b.get("state", "")) != "host":
			continue
		var h: Dictionary = b.get("host", {})
		if folk_dead(h):   # ölmüş klan üyesi taşıyıcı (eski sürüm: yaşlılıkla ölünce kayıt açık kalıyordu, #69)
			b["state"] = "wild"
			b["free_t"] = Time.get_unix_time_from_system()
			b.erase("host")
			_mark_dead_name(h)
			continue
		var hf := String(h.get("friend", ""))
		if hf == "":
			continue
		var f: Dictionary = fs.get(hf, {})
		if f.is_empty():
			if hf in heirs:
				_to_player(String(bid))   # mirasçı oyuncu oldu (kimlikle; ad eşleşmesi değil, #68)
			else:
				h.erase("friend")   # unutulan dost: kişi dünyada yaşar, köyün sıradan taşıyıcısı olarak kalır
			continue
		if String(f.get("status", "")) == "öldü":
			b["state"] = "wild"
			b["free_t"] = Time.get_unix_time_from_system()
			b.erase("host")
			continue
		if not linked.has(hf):
			linked[hf] = []
		(linked[hf] as Array).append(String(bid))
	# 2) bir dost iki canavara bağlıysa (eski kayıt, #75): dostun gösterdiği (yoksa ilki) kalır; diğerinin bağı çözülür, canavar
	# kaybolmaz (dünyada aynı kişinin adıyla köy taşıyıcısı olarak sürer), çakışma dost kaydına yazılır
	for fid in linked:
		var f: Dictionary = fs[fid]
		var bl: Array = linked[fid]
		var keep := String(f.get("beast", ""))
		if not keep in bl:
			keep = String(bl[0])
		for x in bl:
			if x == keep:
				continue
			(bs[x]["host"] as Dictionary).erase("friend")
			var cf: Array = f.get("beast_conflict", [])
			if not x in cf:
				cf.append(x)
				FR.log_event(f, "Kayıtta %s da ona bağlı görünüyordu; çakışma ayrıldı" % _bn(x))
			f["beast_conflict"] = cf
		f["beast"] = keep
	# 3) kişi -> kayıt
	for id in fs:
		var f: Dictionary = fs[id]
		var bid := String(f.get("beast", ""))
		if bid == "" or linked.has(id):
			continue
		if String(f.get("status", "")) == "öldü":
			f.erase("beast")
			continue
		var h: Dictionary = TB().host_of(bid)
		if not h.is_empty() and not h.has("friend") and unique_name_match(bid, h) == String(id):
			h["friend"] = String(id)   # eski kimliksiz bağ (köyde tanışılan taşıyıcı): kalıcı kimlik bağı bir kez yazılır
			continue
		var b: Dictionary = bs[bid]
		if migrate and String(b.get("state", "wild")) in RESTORABLE:
			b["state"] = "host"
			for k in ["ctrl_by", "seal_end", "seal_by"]:
				b.erase(k)
			b["host"] = new_host_rec(bid, {"name": String(f.get("jin_name", f.get("name", "?"))), "village": String(f.get("village", Progress.home())), "rogue": FR.is_rogue(f),
				"level": maxi(100, int(f.get("pupil_lv", 100))), "gender": String((f.get("look", {}) as Dictionary).get("gender", "m")), "friend": String(id)})
			if TB().spawned.has(bid):
				if is_instance_valid(TB().spawned[bid]):
					TB().spawned[bid].queue_free()
				TB().spawned.erase(bid)
		else:
			f.erase("beast")
			FR.log_event(f, "İçindeki %s artık onda değil" % _bn(bid))
	pr["beast_sweep_v"] = SWEEP_V

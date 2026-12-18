extends RefCounted
## Kage – klan ilişkileri, darbe girişimi, iç işleri (2026-11-28 madde 34).
## Kanon örnek: Uchiha – Konoha. Kyūbi saldırısından sonra güvensizlik → gözetim → klan darbe planlar → ihbar / kırım.
## Her köyde her klanın Kage'ye bağlılığı (-100..100) tutulur; dünya kendi kendine işler (oyuncu merkezli değil):
##  · Kage'nin kendi klanı, konseyde koltuğu olan klanlar ve ödenek bağlılığı yükseltir; gözetim, kayırmacılık, görevde
##    ölen üyeler düşürür. NPC Kage de aynı araçları kullanır (yapay zekâ eşitliği): bağlılığı düşen klana ödenek / koltuk.
##  · Bağlılık ≤ PLOT_AT → klan gizlice darbe hazırlar (gözetimdeyse Kage önceden öğrenir). Bağlılık ≥ CALM'a çıkarsa plan dağılır.
##  · Darbe günü: Kage oyuncuysa ve köydeyse Kage binasında gerçek dövüş; değilse güç karşılaştırması. Başarı = klanın
##    en güçlüsü Kage olur (oyuncu devrilir); başarısızlık = klan kırımı (üyelerin çoğu ölür).
##  · Oyuncu darbeci klandansa (Kage değilken): katıl / reddet / Kage'ye ihbar et (Itachi'nin ikilemi).
const PLOT_AT := -60
const CALM := -35
const TICK := 60.0             # gerçek sn
const PLOT_MIN := 300.0        # darbe hazırlığı (dünya saati; 450 = 1 yıl)
const PLOT_MAX := 520.0
const LIVE_MAX := 600.0        # canlı darbe en çok bu kadar sürer (gerçek sn)
const GIFT := 8000
const PACIFY := 30000
## Kanon başlangıç bağlılıkları (köy, klan): Kyūbi saldırısı sonrası Konoha Uchiha'ya güvenmez
const CANON_START := {"konoha|uchiha": -25, "konoha|hyuga": 35, "konoha|senju": 50, "kiri|yuki": -30, "kiri|kaguya": -40}

static var _t := 20.0
static var live := {}           # canlı darbe: {vid, clan, nodes: [Enemy], t}


static func D() -> Dictionary:
	if not Game.profile.has("clan_pol"):
		Game.profile["clan_pol"] = {}
	return Game.profile["clan_pol"]


## Köyün klanları: kanon listesi (ClanFolk.POP, gerçek nüfus) — yok olmuşlar hariç (all=true: onlar da)
static func clans_of(vid: String, all := false) -> Array:
	var CF = LazyFx.g("ClanFolk")
	return CF.clans(vid).filter(func(c): return not CF.is_fam(c) and (all or CF.count(vid, c) > 0))   # aileler siyasette yok


static func rec(vid: String, clan: String) -> Dictionary:
	var d := D()
	if not d.has(vid):
		d[vid] = {}
	if not d[vid].has(clan):
		var base := int(CANON_START.get(vid + "|" + clan, randi_range(5, 30)))
		d[vid][clan] = {"rel": base, "plot": 0, "plot_at": 0.0, "watch": false, "seat": false}
	return d[vid][clan]


static func members(vid: String, clan: String) -> Array:
	var out := WorldPeople.all().values().filter(func(p): return String(p.get("clan", "")) == clan and String(p["village"]) == vid and WorldPeople.alive(p) and not WorldPeople.is_rogue(p))
	out.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	return out


## Klanın gücü: kayıtlı ninjaları (rütbe) + isimli üyeleri
static func power(vid: String, clan: String) -> float:
	return float(LazyFx.g("ClanFolk").power(vid, clan))


static func pop(vid: String, clan: String) -> int:
	return int(LazyFx.g("ClanFolk").count(vid, clan))


static func change(vid: String, clan: String, n: int) -> void:
	var r := rec(vid, clan)
	r["rel"] = clampi(int(r["rel"]) + n, -100, 100)


static func player_kage_of(vid: String) -> bool:
	return Kage.is_kage() and Progress.home() == vid


static func cn(clan: String) -> String:
	return ClanWorld.clan_name(clan) if ClanWorld.clan_name(clan) != "" else clan.capitalize()


# ------------------------------------------------------------------ dünya saati
static func tick(dt: float) -> void:
	if Game.profile.is_empty() or Game.player == null or not WorldPeople.data().get("init", false):
		return
	if not live.is_empty():
		_live_tick(dt)
	# köy turları ayrı karelere yayılır (2026-11-30: beş köy aynı karede ~1 sn takılma yapıyordu)
	if not _q.is_empty():
		# her karede tek klan: bir köyün bütün klanları aynı karede 35-77 ms tutuyordu
		var q = _q.pop_front()
		if q is String:
			if not LazyFx.g("VillageFall").down(q):
				var todo: Array = clans_of(q).map(func(c): return [q, c])
				todo.append([q, ""])
				_q = todo + _q
		elif String(q[1]) == "":
			LazyFx.g("ClanCouncil").tick(q[0])   # konsey: mevsimlik / olağanüstü toplantı
		else:
			_clan_tick(q[0], q[1])
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = TICK
	_q = Kage.GREAT.duplicate()


static var _q: Array = []


static func _clan_tick(vid: String, c: String) -> void:
	var kclan := Kage.kage_clan(vid)
	var cs := clans_of(vid)
	var seats := 0
	for k in cs:
		if bool(rec(vid, k).get("seat", false)):
			seats += 1
	var r := rec(vid, c)
	# yavaş kayma: Kage'nin klanı ve konseydeki klan yukarı, gözetimdeki aşağı, yoksa nötre (10) doğru
	var target := 10 + (40 if c == kclan else 0) + (20 if r.get("seat", false) else 0) - (25 if r.get("watch", false) else 0)
	r["rel"] = int(r["rel"]) + signi(target - int(r["rel"])) * mini(2, absi(target - int(r["rel"])))
	# olaylar (dünyanın kendi akışı)
	if randf() < 0.18:
		_grievance(vid, c, kclan)
	# NPC Kage iç işleri: bağlılığı düşen klana ödenek / konsey koltuğu (oyuncu Kage ise masadan kendisi yapar)
	if not player_kage_of(vid) and int(r["rel"]) < -30 and randf() < 0.35:
		if seats < LazyFx.g("ClanCouncil").SEATS and not r.get("seat", false) and randf() < 0.5:
			r["seat"] = true
			seats += 1
			_log(vid, "%s, %s klanına konseyde koltuk verdi." % [Kage.kage_name(vid), cn(c)])
		else:
			change(vid, c, 12)
	_plot_tick(vid, c, r)
	LazyFx.g("ClanIssues").scan(vid, c)   # gerçek durumdan doğan klan dertleri (sözcüler makama gelir)


static func _grievance(vid: String, c: String, kclan: String) -> void:
	var roll := randf()
	if c != kclan and kclan != "" and roll < 0.4:
		change(vid, c, -randi_range(6, 14))
		_log(vid, "%s klanı, Kage'nin %s klanını kayırdığından yakınıyor." % [cn(c), cn(kclan)])
	elif roll < 0.7:
		change(vid, c, -randi_range(4, 9))
		_log(vid, "%s klanından bir ninja tehlikeli bir görevde öldü; klan görev dağılımını sorguluyor." % cn(c))
	else:
		change(vid, c, randi_range(5, 10))
		_log(vid, "%s klanının başarısı köyde anıldı." % cn(c))


static func _log(vid: String, text: String) -> void:
	if player_kage_of(vid):
		Kage.add_log(text)


static func _plot_tick(vid: String, c: String, r: Dictionary) -> void:
	var plot := int(r.get("plot", 0))
	if plot == 0 and int(r["rel"]) <= PLOT_AT and pop(vid, c) >= 10:
		r["plot"] = 1
		r["plot_at"] = Aging.clock() + randf_range(PLOT_MIN, PLOT_MAX)
		r["told"] = false
		if player_kage_of(vid) and r.get("watch", false):
			_tell_kage(vid, c)
		_invite_player(vid, c)
	elif plot == 1:
		if int(r["rel"]) >= CALM:
			r["plot"] = 0
			_log(vid, "%s klanındaki huzursuzluk yatıştı." % cn(c))
			return
		if player_kage_of(vid) and r.get("watch", false) and not r.get("told", false):
			_tell_kage(vid, c)
		_anbu_recruit(vid, c, r)
		if Aging.clock() >= float(r["plot_at"]) and live.is_empty():
			_coup(vid, c)


## Gözetimdeki klanın planı Kage'ye ulaşır (kanon: Itachi'nin ihbarı / ANBU gözetimi)
static func _tell_kage(vid: String, c: String) -> void:
	var r := rec(vid, c)
	r["told"] = true
	Kage.add_log("ANBU: %s klanı darbe hazırlığında." % cn(c))
	LazyFx.g("ClanIssues").messenger(vid, c, LazyFx.g("Lang").t("Kage-sama, gözetimdeki %s klanı gizlice toplanıyor: darbe hazırlığı. Makamınızda ANBU komutanı ayrıntıları bekliyor.") % cn(c), true)


## DARBECİ ANBU'YU YÖNETİR (2026-12-10, kanon: Danzō / Kök — darbe Kage'nin gölge birimini ele geçirmeden yürümez):
## oyuncu ANBU ise ve başka bir klan darbe hazırlıyorsa, darbecilerin elindeki maskeli bir kaptan gece gelip onu ister.
## Kabul: darbe gecesi Kage'nin nöbeti çekilir (darbe güçlenir). Ret: sır tutulur. İhbar: Kage önceden bastırır.
static func _anbu_recruit(vid: String, c: String, r: Dictionary) -> void:
	if r.has("anbu_ask") or int(Game.profile.get("rank", 0)) != 4 or Kage.is_kage() or Progress.home() != vid or String(Game.profile.get("clan", "")) == c or Orgs.is_rogue():
		return
	if not HomeLife.night() or Game.player == null or Hud.dialog_open() or not Missions.active().is_empty():
		return
	r["anbu_ask"] = true
	var msg: String = LazyFx.g("Lang").t("Sesini alçalt. %s klanı Kage'yi devirecek ve ANBU'nun yarısı bizimle. Darbe gecesi Kage'nin nöbetini sen çekeceksin: kulenin batı kanadı boş kalacak. Karşılığında yeni düzende birliğin başına geçersin.") % cn(c)
	var opts := [
		{"label": LazyFx.g("Lang").t("Kabul et: nöbeti çekeceğim"), "cb": func():
			r["anbu_turned"] = true
			LazyFx.g("Journal").add("%s klanının darbesi için ANBU nöbetini çekmeyi kabul ettim." % cn(c))},
		{"label": LazyFx.g("Lang").t("Reddet ve sus"), "cb": func(): r["anbu_refused"] = true},
		{"label": LazyFx.g("Lang").t("Kage'ye ihbar et"), "cb": func(): _inform(vid, c)}]
	LazyFx.g("ClanIssues").messenger(vid, c, msg, true, "", LazyFx.g("Lang").t("Maskeli ANBU Kaptanı"), Interiors.anbu_look("anbu_yilan", randi(), vid), opts)


## Oyuncu darbeci klandansa: katıl / reddet / ihbar et
static func _invite_player(vid: String, c: String) -> void:
	if Kage.is_kage() or Progress.home() != vid or String(Game.profile.get("clan", "")) != c or Orgs.is_rogue():
		return
	var head = members(vid, c)
	var hn := String(head[0]["name"]) if not head.is_empty() else cn(c)
	var opts := [{"label": "Klanımın yanındayım (darbeye katıl)", "cb": func(): _join(vid, c)}]
	if int(Game.profile.get("rank", 0)) == 4:   # oyuncu ANBU: darbeyi gölge birimle yönetir (Kage'nin nöbetini çeker)
		opts.append({"label": "Katıl ve ANBU'yu yönet: darbe gecesi Kage'nin nöbetini çek", "cb": func(): _join_anbu(vid, c)})
	opts.append({"label": "Katılmayacağım", "cb": func(): change(vid, c, -5)})
	opts.append({"label": "Kage'ye ihbar et", "cb": func(): _inform(vid, c)})
	Hud.dialog("Klan Toplantısı", "%s seni gece toplantısına çağırdı: %s klanı, %s'i devirip köyün yönetimini almaya karar verdi. Darbe yakında. Klanın senden yanında olmanı bekliyor." % [hn, cn(c), Kage.kage_name(vid)], opts)


static func _join_anbu(vid: String, c: String) -> void:
	_join(vid, c)
	rec(vid, c)["anbu_turned"] = true
	LazyFx.g("Journal").add("Darbe gecesi ANBU nöbetini çekecek, gölge birimi klanım için yöneteceğim.")


static func _join(vid: String, c: String) -> void:
	rec(vid, c)["joined"] = true
	LazyFx.g("Journal").add("%s klanının darbe planına katıldım." % cn(c))


## İhbar: Kage önceden bilir, klanı darbe gününden önce bastırır (kırım). İhbar eden köyde saygı görür, klanında hain
static func _inform(vid: String, c: String) -> void:
	var r := rec(vid, c)
	Missions._rep(vid, 40)
	LazyFx.g("Journal").add("%s klanının darbe planını Kage'ye ihbar ettim." % cn(c), "milestone")
	Hud.banner("İHBAR", "%s planı öğrendi. Darbe gününden önce klanın üzerine gidilecek." % Kage.kage_name(vid), Color(0.85, 0.75, 0.5))
	r["informed"] = true
	_purge(vid, c, 0.75, "darbe planı ihbar edilince düzenlenen baskında öldürüldü")


# ------------------------------------------------------------------ darbe günü
static func _coup(vid: String, c: String) -> void:
	var r := rec(vid, c)
	r["plot"] = 2
	if player_kage_of(vid):
		var at_home: bool = LazyFx.g("VillageFall").vid_at(Game.player.global_position, 1.1) == vid
		if at_home and not Game.player.is_dead():
			_live_start(vid, c)
			return
	_abstract(vid, c)


## Uzaktan sonuç: klanın gücü ↔ Kage + sadık ninjalar
static func _abstract(vid: String, c: String) -> void:
	var cp := power(vid, c) * randf_range(0.8, 1.2)
	if bool(rec(vid, c).get("joined", false)):
		cp += float(Game.profile.get("level", 1)) * 1.5   # oyuncu darbeye katıldı
	if bool(rec(vid, c).get("anbu_turned", false)):
		cp += 160.0   # ANBU nöbeti çekildi: Kage'nin gölge muhafızı darbe gecesi yok
	var kp := 0.0
	if player_kage_of(vid):
		kp += float(Game.profile.get("level", 1)) * 1.5
	else:
		var kw := _kage_person(vid)
		kp += float(kw.get("level", 200)) * 1.5
	for p in WorldPeople.all().values():   # klansız isimli ninjalar Kage'nin yanında
		if String(p["village"]) == vid and String(p.get("clan", "")) == "" and WorldPeople.alive(p) and not WorldPeople.is_rogue(p) and int(p["rank"]) >= 2:
			kp += float(p["level"]) * 0.5
	for c2 in clans_of(vid):   # sadık klanlar (bağlılığı olumlu) darbeye karşı Kage'yi savunur
		if c2 != c and int(rec(vid, c2)["rel"]) > 0:
			kp += power(vid, c2) * 0.4
	kp *= randf_range(0.8, 1.2)
	if cp > kp:
		_succeed(vid, c)
	else:
		_fail(vid, c)


static func _kage_person(vid: String) -> Dictionary:
	var wid := String(Kage.reign(vid).get("wid", ""))
	return WorldPeople.all().get(wid, {}) if wid != "" else {}


static func _succeed(vid: String, c: String) -> void:
	var r := rec(vid, c)
	var ms := members(vid, c)
	var vn := WorldPeople.vname(vid)
	var title := Progress.kage_title(vid)
	var old := Kage.kage_name(vid) if not player_kage_of(vid) else String(Game.profile.get("name", ""))
	var exiled := false
	var old_kw := _kage_person(vid) if not player_kage_of(vid) else {}
	if player_kage_of(vid):
		# 2026-11-30 (kullanıcı: "bastıramazsa Kage'liği düşsün, köyden kovulsun, kaçak ninja olsun"): devrilen Kage köyde kalamaz
		Game.profile["rank"] = 5
		LazyFx.g("Journal").add("%s klanının darbesiyle %s makamından düşürüldüm ve köyden kovuldum." % [cn(c), title], "milestone")
		exiled = true
	var fh: Dictionary = LazyFx.g("ClanFolk").head(vid, c)
	if not ms.is_empty():
		_crown(vid, ms[0], "%s klanının darbesiyle devrildi" % cn(c))
	elif not fh.is_empty():
		_crown_folk(vid, c, fh, "%s klanının darbesiyle devrildi" % cn(c))
	else:
		Kage.succeed(vid, "darbeyle devrildi")
	r["plot"] = 0
	r["rel"] = 60
	for c2 in clans_of(vid):
		if c2 != c:
			change(vid, c2, -15)
	TailedBeasts._news("DARBE", "%s'de darbe! %s klanı %s'i devirdi; yeni %s %s." % [vn, cn(c), old, title, Kage.kage_name(vid)], Color(0.9, 0.3, 0.25))
	if exiled and not Orgs.is_rogue():
		LazyFx.g("KageGuard").despawn()
		Hud.banner(LazyFx.g("Lang").t("KÖYDEN KOVULDUN"), LazyFx.g("Lang").t("Yeni %s seni köyden sürdü. Alın bandın çizildi; artık kaçak bir ninjasın.") % title, Color(0.9, 0.25, 0.2))
		Orgs._defect_apply()
	elif not old_kw.is_empty() and WorldPeople.alive(old_kw) and randf() < 0.6:
		WorldPeople.defect(old_kw, "darbeyle devrilip köyden kovuldu")   # AI eşitliği: devrilen NPC Kage de çoğunlukla sürülür
	if bool(r.get("joined", false)) and not Kage.is_kage():
		Missions._rep(vid, 20)


static func _fail(vid: String, c: String) -> void:
	var r := rec(vid, c)
	var vn := WorldPeople.vname(vid)
	_purge(vid, c, 0.7, "%s klanının darbe girişiminde öldürüldü" % cn(c))
	TailedBeasts._news("DARBE BASTIRILDI", "%s'de %s klanının darbe girişimi bastırıldı. Klanın çoğu öldü." % [vn, cn(c)], Color(0.85, 0.5, 0.3))
	if bool(r.get("joined", false)) and Progress.home() == vid and not Orgs.is_rogue():
		Hud.banner("DARBE BAŞARISIZ", "Darbeye katıldığın öğrenildi. Köyünden kaçmak zorundasın.", Color(0.9, 0.25, 0.2))
		Orgs._defect_apply()


## Kırım: klanın bir kısmı ölür (kanon: Uchiha), kalanın bağlılığı sıfırlanır, plan biter
static func _purge(vid: String, c: String, frac: float, why: String) -> void:
	var r := rec(vid, c)
	var ms := members(vid, c)
	var n := int(ceil(ms.size() * frac))
	for i in n:
		WorldPeople._die(ms[i], why)
	var CF = LazyFx.g("ClanFolk")   # kayıtlı nüfus: siviller dahil (kanon: Uchiha kırımı)
	CF.kill(vid, c, int(ceil(CF.members(vid, c).size() * frac)), why, false)
	r["plot"] = 0
	r["rel"] = -10
	r["joined"] = false
	r["watch"] = true


## Darbecinin başı Kage olur (WorldDay ile aynı yol: gerçek kişi şapkayı alır)
static func _crown(vid: String, wp: Dictionary, why: String) -> void:
	var gen := int(Kage.reign(vid).get("gen", 4)) + 1
	WorldDay.kage_leave(vid, why)
	WorldDay.kage_take(wp, vid)
	var persona := {}
	var wl := WorldPeople.look_of(wp)
	for k in ["gender", "hair", "hair_style", "skin"]:
		if wl.has(k):
			persona[k] = [wl[k].r, wl[k].g, wl[k].b] if wl[k] is Color else wl[k]
	if not Game.profile.has("reigns"):
		Game.profile["reigns"] = {}
	Game.profile["reigns"][vid] = {"name": String(wp["name"]), "gen": gen, "persona": persona, "friend": "", "wid": String(wp["id"]), "clan": String(wp.get("clan", ""))}
	Hud.banner("YENİ %s: %s" % [Progress.kage_title(vid).to_upper(), String(wp["name"]).to_upper()], "%s, %s." % [WorldPeople.vname(vid), why], Color(0.9, 0.4, 0.3))


## Darbeci klanın başı (kayıtlı üye) Kage olur
static func _crown_folk(vid: String, c: String, p: Dictionary, why: String) -> void:
	var gen := int(Kage.reign(vid).get("gen", 4)) + 1
	WorldDay.kage_leave(vid, why)
	var nm: String = LazyFx.g("ClanFolk").pname(p, c)
	if not Game.profile.has("reigns"):
		Game.profile["reigns"] = {}
	Game.profile["reigns"][vid] = {"name": nm, "gen": gen, "persona": {"gender": "f" if p.get("f", false) else "m"}, "friend": "", "clan": c, "folk": String(p["id"])}
	p["kage"] = vid
	Hud.banner("YENİ %s: %s" % [Progress.kage_title(vid).to_upper(), nm.to_upper()], "%s, %s." % [WorldPeople.vname(vid), why], Color(0.9, 0.4, 0.3))


# ------------------------------------------------------------------ canlı darbe (Kage oyuncu, köyde)
static func _live_start(vid: String, c: String) -> void:
	var at: Vector3 = LazyFx.g("VillageFall").flag_pos(vid)   # Kage binasının kapısı
	var nodes := []
	var ms := members(vid, c)
	var CF = LazyFx.g("ClanFolk")
	var want: int = mini(10, 3 + int(CF.ninjas(vid, c).size() / 25))   # kalabalık klan daha çok darbeci getirir
	var fused := {}
	for i in range(mini(3, ms.size()), want):   # isimlilerin yanında klanın kayıtlı ninjaları
		var fp: Dictionary = CF.pick_fighter(vid, c, fused)
		if fp.is_empty():
			break
		var fe: Enemy = CF.make_enemy(vid, c, fp)
		fe.set_meta("coup", c)
		fe.display_name = "%s (darbeci)" % CF.pname(fp, c)
		Game.get_tree().current_scene.add_child(fe)
		var fq: Vector3 = Missions.open_ground(at + Vector3(cos(i * 0.7) * 11.0, 0, sin(i * 0.7) * 11.0), 20.0)
		fe.global_position = fq
		fe.home = fq
		fe.wander_to = Game.player.global_position
		nodes.append(fe)
	for i in mini(3, ms.size()):
		var e: Enemy = Kage._real_ninja(ms[i], "enemy")
		e.set_meta("coup", c)
		e.display_name = "%s (darbeci)" % String(ms[i]["name"])
		Game.get_tree().current_scene.add_child(e)
		var q: Vector3 = Missions.open_ground(at + Vector3(cos(i * 1.05) * 9.0, 0, sin(i * 1.05) * 9.0), 20.0)
		e.global_position = q
		e.home = q
		e.wander_to = Game.player.global_position
		nodes.append(e)
	# ANBU (2026-12-10): darbeciler gölge birimi ele geçirdiyse maskeliler onların yanında; yoksa sadık ANBU çatılardan iner
	var r0 := rec(vid, c)
	if not r0.has("anbu_side"):
		r0["anbu_side"] = "coup" if (bool(r0.get("anbu_turned", false)) or randf() < clampf(0.15 - float(r0["rel"]) * 0.004, 0.1, 0.45)) else "kage"
	var turned: bool = String(r0["anbu_side"]) == "coup" and not bool(r0.get("watch", false))   # gözetimdeki klan ANBU'yu devşiremez
	for i in (2 if turned else 3):
		var a: Dictionary = Orgs._village_arch(vid, i, "anbu")
		a["respawn"] = false
		a["look"] = Interiors.anbu_look(["anbu_kurt", "anbu_kedi", "anbu_kus", "anbu_ayi"][i % 4], randi(), vid)
		a["name"] = "ANBU (darbeci)" if turned else "ANBU"
		LazyFx.g("Stats").npc_ninja(a, randi_range(80, 100))
		var ae := Enemy.new()
		ae.setup(a)
		if turned:
			ae.set_meta("coup", c)
		else:
			ae.team = "player"
			ae.set_meta("teammate", true)
		Game.get_tree().current_scene.add_child(ae)
		var aq: Vector3 = Missions.open_ground(at + Vector3(cos(i * 2.1 + 0.4) * 7.0, 0, sin(i * 2.1 + 0.4) * 7.0), 15.0)
		ae.global_position = aq + Vector3.UP * 7.0   # çatıdan iner (Shunshin): düşüp yere konar
		ae.home = aq
		ae.state = "leap"
		ae.velocity = Vector3(0, -2.0, 0)
		if ae.nameplate and not turned:
			ae.nameplate.modulate = Color(0.55, 0.85, 1.0)
		if turned:
			nodes.append(ae)
	live = {"vid": vid, "clan": c, "nodes": nodes, "t": 0.0}
	Hud.banner("DARBE!", "%s klanı Kage binasını kuşattı. Makamını savun!" % cn(c), Color(0.95, 0.2, 0.2))
	if turned:
		Hud.msg("ANBU'nun bir kısmı darbecilere katıldı! Gölge birimin sana ihanet etti.", Color(1, 0.5, 0.4))
	else:
		Hud.msg("ANBU çatılardan indi: \"Kage-sama, yanınızdayız!\"", Color(0.6, 0.85, 1.0))
	Game.profile["waypoint"] = [at.x, at.y, at.z, "Kage binası"]
	Game.profile["track"] = "waypoint"
	Sfx.play("roar", null, 0.6, 0.5)


static func _live_tick(dt: float) -> void:
	live["t"] = float(live["t"]) + dt
	var alive_n := 0
	for e in live["nodes"]:
		if is_instance_valid(e) and not e.is_dead():
			alive_n += 1
	var vid := String(live["vid"])
	var c := String(live["clan"])
	if alive_n == 0:
		live = {}
		_fail(vid, c)
		Hud.banner("DARBE BASTIRILDI", "%s klanının darbecileri düştü. Makamın senin." % cn(c), Color(1.0, 0.85, 0.45))
		LazyFx.g("Journal").add("%s klanının darbesini bizzat bastırdım." % cn(c), "milestone")
		return
	if float(live["t"]) > LIVE_MAX or Game.player.is_dead():
		for e in live["nodes"]:
			if is_instance_valid(e) and not e.is_dead():
				e.queue_free()
		live = {}
		_succeed(vid, c)


# ------------------------------------------------------------------ Kage masası (oyuncu Kage): iç işleri
static func gift(vid: String, c: String) -> String:
	var k = Kage.st()
	if int(k["funds"]) < GIFT:
		return "Hazinede yeterli para yok."
	k["funds"] = int(k["funds"]) - GIFT
	change(vid, c, 12)
	return "%s klanına ödenek verildi (+12 bağlılık)." % cn(c)


static func toggle_seat(vid: String, c: String) -> String:
	var r := rec(vid, c)
	if r.get("seat", false):
		r["seat"] = false
		change(vid, c, -15)
		return "%s klanı konseyden çıkarıldı (−15 bağlılık)." % cn(c)
	var seats := clans_of(vid).filter(func(x): return bool(rec(vid, x).get("seat", false))).size()
	if seats >= LazyFx.g("ClanCouncil").SEATS:
		return "Konseyde boş koltuk yok (en çok altı klan)."
	r["seat"] = true
	change(vid, c, 15)
	for c2 in clans_of(vid):
		if c2 != c:
			change(vid, c2, -4)
	return "%s klanı konseye alındı (+15; diğer klanlar −4)." % cn(c)


static func toggle_watch(vid: String, c: String) -> String:
	var r := rec(vid, c)
	r["watch"] = not r.get("watch", false)
	if r["watch"]:
		change(vid, c, -10)
		if int(r.get("plot", 0)) == 1:
			_tell_kage(vid, c)
		return "%s klanı ANBU gözetimine alındı (−10 bağlılık; darbe hazırlığı olursa önceden öğrenirsin)." % cn(c)
	return "%s klanı üzerindeki gözetim kaldırıldı." % cn(c)


## Kage masası olay kartı: darbe hazırlığı
static func resolve(ev: Dictionary, choice: String) -> String:
	var vid := String(ev["village"])
	var c := String(ev["clan"])
	var r := rec(vid, c)
	match choice:
		"uzlas":
			var k = Kage.st()
			if int(k["funds"]) < PACIFY:
				return "Hazinede yeterli para yok."
			k["funds"] = int(k["funds"]) - PACIFY
			r["plot"] = 0
			r["rel"] = maxi(int(r["rel"]) + 45, CALM + 5)
			return "%s klanıyla uzlaşıldı: istekleri karşılandı, plan dağıldı." % cn(c)
		"baskin":
			_purge(vid, c, 0.5, "darbe hazırlığı yüzünden düzenlenen önleyici baskında öldürüldü")
			for c2 in clans_of(vid):
				if c2 != c:
					change(vid, c2, -10)
			Missions._rep(vid, -10)
			return "Önleyici baskın: %s klanının darbecileri ezildi. Diğer klanlar tedirgin (−10)." % cn(c)
		_:
			return "Darbe gününü bekliyorsun. Köydeysen Kage binasında karşılayacaksın."


# ------------------------------------------------------------------ makamda konuşmalar (menü yok; oyun içinde insanlarla)
static func loyalty_word(rel: int) -> String:
	var L = LazyFx.g("Lang")
	if rel >= 40:
		return L.t("sadık")
	if rel >= 10:
		return L.t("memnun")
	if rel >= -20:
		return L.t("kırgın")
	if rel >= -59:
		return L.t("öfkeli")
	return L.t("darbe fısıltıları var")


## Kıdemli Danışman: köyün klanlarını sözle anlatır (nüfus, ninja, gönül durumu, bekleyen sözcüler)
static func advisor_report(vid: String) -> void:
	_advisor_report2(vid)


static func _advisor_report2(vid: String) -> void:
	var L = LazyFx.g("Lang")
	var CF = LazyFx.g("ClanFolk")
	var cs: Array = clans_of(vid)
	var lines := []
	var tot := 0
	for c in cs:
		tot += pop(vid, c)
	lines.append(L.t("Köyümüzde %d klan, toplam %d klan üyesi yaşıyor.") % [cs.size(), tot])
	for c in cs.slice(0, 5):
		lines.append(L.t("%s: %d kişi, %d ninja — %s.") % [cn(c), pop(vid, c), CF.ninjas(vid, c).size() + members(vid, c).size(), loyalty_word(int(rec(vid, c)["rel"]))])
	var angry := cs.filter(func(c): return int(rec(vid, c)["rel"]) < -20)
	if not angry.is_empty():
		lines.append(L.t("Öfkeli klanlar: %s. Onlara kulak verin.") % ", ".join(PackedStringArray(angry.map(func(c): return cn(c)))))
	var seats := cs.filter(func(c): return bool(rec(vid, c).get("seat", false)))
	lines.append((L.t("Konseyde oturan klanlar: %s.") % ", ".join(PackedStringArray(seats.map(func(c): return cn(c))))) if not seats.is_empty() else L.t("Konseyde henüz klan temsilcisi yok; klan başlarını mahallelerinde ziyaret edip davet edebilirsiniz."))
	var w: int = LazyFx.g("ClanIssues").waiting(vid).size()
	if w > 0:
		lines.append(L.t("Makamın önünde %d klan sözcüsü sizi bekliyor.") % w)
	var VR = LazyFx.g("VillageRise")
	if vid in VR.minors():
		lines.append(VR.status_line(vid))
		if not VR.waiting(vid).is_empty():
			lines.append(L.t("Kapıda %d göçmen aile grubu bekliyor.") % VR.waiting(vid).size())
	Hud.dialog(L.t("Kıdemli Danışman"), "
".join(PackedStringArray(lines)), LazyFx.g("BeastTransfer").kage_options(vid) + LazyFx.g("VillageRise").options(vid) + LazyFx.g("KageOrders").clan_options(vid))


## ANBU komutanı: gözetim emirleri + bilinen darbe hazırlığına karşı karar
static func anbu_talk(vid: String) -> void:
	var L = LazyFx.g("Lang")
	var cs: Array = clans_of(vid)
	var watched := cs.filter(func(c): return bool(rec(vid, c).get("watch", false)))
	var plots := watched.filter(func(c): return int(rec(vid, c).get("plot", 0)) == 1)
	var txt: String = L.t("Emredin, Kage-sama.")
	if not watched.is_empty():
		txt += " " + L.t("Gözetimimizdeki klanlar: %s.") % ", ".join(PackedStringArray(watched.map(func(c): return cn(c))))
	for c in plots:
		txt += "
" + L.t("%s klanı gizlice toplanıyor: %d kişi, toplam Güç %d. Darbe yakın.") % [cn(c), pop(vid, c), int(power(vid, c))]
	var opts := []
	for c in plots:
		var cc: String = c
		var ev := {"village": vid, "clan": cc}
		opts.append({"label": L.t("%s ile uzlaş (−30.000)") % cn(cc), "cb": func(): Hud.dialog(L.t("ANBU Komutanı"), resolve(ev, "uzlas"), [])})
		opts.append({"label": L.t("%s klanına önleyici baskın") % cn(cc), "cb": func(): Hud.dialog(L.t("ANBU Komutanı"), resolve(ev, "baskin"), [])})
	opts.append_array(LazyFx.g("KageGuard").options())   # korumaları bırak / geri çağır
	opts.append_array(LazyFx.g("KageOrders").war_options(vid))   # savaş ilanı (gerekçesizi de: bedelli) ANBU komutanından
	opts.append({"label": L.t("Gizli operasyon düzenle (casusluk, sabotaj, suikast)"), "cb": func(): LazyFx.g("KageOrders").ops_menu(vid)})
	opts.append({"label": L.t("Bir klanı gözetime al"), "cb": func(): _anbu_pick(vid, false)})
	if not watched.is_empty():
		opts.append({"label": L.t("Gözetimi kaldır"), "cb": func(): _anbu_pick(vid, true)})
	Hud.dialog(L.t("ANBU Komutanı"), txt, opts)


static func _anbu_pick(vid: String, lift: bool) -> void:
	var L = LazyFx.g("Lang")
	var opts := []
	for c in clans_of(vid):
		if bool(rec(vid, c).get("watch", false)) != lift:
			continue
		var cc: String = c
		opts.append({"label": cn(cc), "cb": func(): Hud.dialog(L.t("ANBU Komutanı"), toggle_watch(vid, cc), [])})
	Hud.dialog(L.t("ANBU Komutanı"), L.t("Hangi klan?") , opts)


## Klan başıyla mahallesinde görüşme (ClanResident.talk ekler): ödenek, konsey daveti, klanın hali
static func head_options(r: Node) -> Array:
	if not r.has_meta("clan_folk"):
		return []
	var cf: Array = r.get_meta("clan_folk")
	var vid := String(cf[0])
	var c := String(cf[1])
	var p: Dictionary = LazyFx.g("ClanFolk").rec(vid, c).get("m", {}).get(String(cf[2]), {})
	if p.is_empty() or not p.get("hd", false) or not player_kage_of(vid):
		return []
	var L = LazyFx.g("Lang")
	var who := String(r.display)
	var rr := rec(vid, c)
	var out := []
	out.append({"label": L.t("Klanın hali nasıl?"), "cb": func():
		var t: String = L.t("Klanımız %d kişi; %d ninjamız var. Size karşı gönlümüz: %s.") % [pop(vid, c), LazyFx.g("ClanFolk").ninjas(vid, c).size(), loyalty_word(int(rr["rel"]))]
		var iss: Array = LazyFx.g("ClanIssues").issues(vid, c)
		if not iss.is_empty():
			t += " " + L.t("Derdimizi makamınızda anlattık: %s.") % LazyFx.g("ClanIssues").title(vid, c, iss[0])
		Hud.dialog(who, t, [])})
	out.append({"label": L.t("Klanına ödenek ver (−8.000)"), "cb": func(): Hud.dialog(who, gift(vid, c), [])})
	out.append({"label": L.t("Konseyden çıkar") if rr.get("seat", false) else L.t("Konseye davet et"), "cb": func(): Hud.dialog(who, toggle_seat(vid, c), [])})
	return out

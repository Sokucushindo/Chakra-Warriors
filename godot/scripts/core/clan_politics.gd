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


## Köyün klanları (en az 2 yaşayan, kaçak olmayan üye)
static func clans_of(vid: String) -> Array:
	var cnt := {}
	for p in WorldPeople.all().values():
		var c := String(p.get("clan", ""))
		if c == "" or c == "none" or String(p["village"]) != vid or not WorldPeople.alive(p) or WorldPeople.is_rogue(p):
			continue
		cnt[c] = int(cnt.get(c, 0)) + 1
	return cnt.keys().filter(func(c): return int(cnt[c]) >= 2)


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


static func power(vid: String, clan: String) -> float:
	var s := 0.0
	for p in members(vid, clan):
		s += float(p["level"])
	return s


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
	_t -= dt
	if _t > 0.0:
		return
	_t = TICK
	for vid in Kage.GREAT:
		if LazyFx.g("VillageFall").down(vid):
			continue
		_village_tick(vid)


static func _village_tick(vid: String) -> void:
	var kclan := Kage.kage_clan(vid)
	var cs := clans_of(vid)
	var seats := 0
	for c in cs:
		if bool(rec(vid, c).get("seat", false)):
			seats += 1
	for c in cs:
		var r := rec(vid, c)
		# yavaş kayma: Kage'nin klanı ve konseydeki klan yukarı, gözetimdeki aşağı, yoksa nötre (10) doğru
		var target := 10 + (40 if c == kclan else 0) + (20 if r.get("seat", false) else 0) - (25 if r.get("watch", false) else 0)
		r["rel"] = int(r["rel"]) + signi(target - int(r["rel"])) * mini(2, absi(target - int(r["rel"])))
		# olaylar (dünyanın kendi akışı)
		if randf() < 0.18:
			_grievance(vid, c, kclan)
		# NPC Kage iç işleri: bağlılığı düşen klana ödenek / konsey koltuğu (oyuncu Kage ise masadan kendisi yapar)
		if not player_kage_of(vid) and int(r["rel"]) < -30 and randf() < 0.35:
			if seats < 2 and not r.get("seat", false) and randf() < 0.5:
				r["seat"] = true
				seats += 1
				_log(vid, "%s, %s klanına konseyde koltuk verdi." % [Kage.kage_name(vid), cn(c)])
			else:
				change(vid, c, 12)
		_plot_tick(vid, c, r)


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
	if plot == 0 and int(r["rel"]) <= PLOT_AT and members(vid, c).size() >= 3:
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
		if Aging.clock() >= float(r["plot_at"]) and live.is_empty():
			_coup(vid, c)


## Gözetimdeki klanın planı Kage'ye ulaşır (kanon: Itachi'nin ihbarı / ANBU gözetimi)
static func _tell_kage(vid: String, c: String) -> void:
	var r := rec(vid, c)
	r["told"] = true
	var k = Kage.st()
	for e in k["events"]:
		if String(e.get("type", "")) == "darbe" and String(e.get("clan", "")) == c:
			return
	k["events"].append({"id": randi(), "type": "darbe", "clan": c, "village": vid, "title": "%s klanı darbe hazırlığında" % cn(c),
		"text": "Gözetimdeki ANBU haber getirdi: %s klanı seni devirmek için gizlice toplanıyor (%d ninja, toplam Güç %d). Ne yapacaksın?" % [cn(c), members(vid, c).size(), int(power(vid, c))]})
	Hud.banner("DARBE HAZIRLIĞI", "%s klanı seni devirmeyi planlıyor. Kage masası > Olaylar." % cn(c), Color(0.9, 0.3, 0.25))


## Oyuncu darbeci klandansa: katıl / reddet / ihbar et
static func _invite_player(vid: String, c: String) -> void:
	if Kage.is_kage() or Progress.home() != vid or String(Game.profile.get("clan", "")) != c or Orgs.is_rogue():
		return
	var head = members(vid, c)
	var hn := String(head[0]["name"]) if not head.is_empty() else cn(c)
	Hud.dialog("Klan Toplantısı", "%s seni gece toplantısına çağırdı: %s klanı, %s'i devirip köyün yönetimini almaya karar verdi. Darbe yakında. Klanın senden yanında olmanı bekliyor." % [hn, cn(c), Kage.kage_name(vid)], [
		{"label": "Klanımın yanındayım (darbeye katıl)", "cb": func(): _join(vid, c)},
		{"label": "Katılmayacağım", "cb": func(): change(vid, c, -5)},
		{"label": "Kage'ye ihbar et", "cb": func(): _inform(vid, c)}])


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
	var kp := 0.0
	if player_kage_of(vid):
		kp += float(Game.profile.get("level", 1)) * 1.5
	else:
		var kw := _kage_person(vid)
		kp += float(kw.get("level", 200)) * 1.5
	for p in WorldPeople.all().values():
		if String(p["village"]) == vid and String(p.get("clan", "")) != c and WorldPeople.alive(p) and not WorldPeople.is_rogue(p) and int(p["rank"]) >= 2:
			kp += float(p["level"]) * 0.25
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
	if player_kage_of(vid):
		Game.profile["rank"] = 5   # şapka gider; köyünde jōnin olarak kalırsın
		LazyFx.g("Journal").add("%s klanının darbesiyle %s makamından düşürüldüm." % [cn(c), title], "milestone")
	if ms.is_empty():
		Kage.succeed(vid, "darbeyle devrildi")
	else:
		_crown(vid, ms[0], "%s klanının darbesiyle devrildi" % cn(c))
	r["plot"] = 0
	r["rel"] = 60
	for c2 in clans_of(vid):
		if c2 != c:
			change(vid, c2, -15)
	TailedBeasts._news("DARBE", "%s'de darbe! %s klanı %s'i devirdi; yeni %s %s." % [vn, cn(c), old, title, String(ms[0]["name"]) if not ms.is_empty() else Kage.kage_name(vid)], Color(0.9, 0.3, 0.25))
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


# ------------------------------------------------------------------ canlı darbe (Kage oyuncu, köyde)
static func _live_start(vid: String, c: String) -> void:
	var at: Vector3 = LazyFx.g("VillageFall").flag_pos(vid)   # Kage binasının kapısı
	var nodes := []
	var ms := members(vid, c)
	for i in mini(6, ms.size()):
		var e: Enemy = Kage._real_ninja(ms[i], "enemy")
		e.set_meta("coup", c)
		e.display_name = "%s (darbeci)" % String(ms[i]["name"])
		Game.get_tree().current_scene.add_child(e)
		var q: Vector3 = Missions.open_ground(at + Vector3(cos(i * 1.05) * 9.0, 0, sin(i * 1.05) * 9.0), 20.0)
		e.global_position = q
		e.home = q
		e.wander_to = Game.player.global_position
		nodes.append(e)
	live = {"vid": vid, "clan": c, "nodes": nodes, "t": 0.0}
	Hud.banner("DARBE!", "%s klanı Kage binasını kuşattı. Makamını savun!" % cn(c), Color(0.95, 0.2, 0.2))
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
	if seats >= 2:
		return "Konseyde boş koltuk yok (en çok iki klan)."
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

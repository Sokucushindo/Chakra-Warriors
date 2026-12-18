class_name WorldAkatsuki
extends RefCounted
## Akatsuki — animedeki işleyişiyle, dünyanın kendi verisinden (kullanıcı 2026-11-15: "lore accurate Akatsuki sistemi, katılma,
## mağarası; şimdikinden farklı olarak"). Eski sabit dokuz kişilik liste (Orgs.AKATSUKI) yalnız eski hikâye görevlerinde kalır.
##  · KURULUŞ  — güce takmış güçlü bir kaçak (WorldAmbition) örgütü kurar; S-rütbe GERÇEK kaçakları (WorldPeople) tek tek alır.
##  · YÜZÜKLER — on yüzük, on yer (零 lider). Üyeler ikişerli takım; ölenin yüzüğü boşalır, yerine yenisi alınır.
##  · PARA     — lider Rinnegan'a ulaşana dek örgüt ödül avcılığıyla para toplar (kanon: Kakuzu'nun kasası).
##  · AV       — lider Rinnegan sahibi olunca her takıma bir canavar düşer. Yakalanan canavar (taşıyıcı sökülürken ölür) mağarada
##               SEAL_T süren mühürle Gedō Mazō'ya girer (WorldJubi "mazo"); dokuzu dolunca On Kuyruk zinciri başlar.
##  · MAĞARA   — Ateş ile Rüzgâr ülkeleri arasında (kanon: Nehir Ülkesi); mühürlü kaya kapı, içeride heykel (world/akatsuki_cave.gd).
##  · OYUNCU   — yeterince ünlü kaçaksa çağrılır; kapıdaki üye dövüşle sınar; yüzük + pelerin + gerçek ortak. Ayrılan hain sayılır.
## Kayıt: Game.profile["aka"] = {leader, slots[10] (kişi kimliği | "" | "player"), cave [x, z], phase, assign {takım: canavar},
##        funds, me {ring, partner, test}, traitor}
## Canavar durumu: "aka_seal" (mağarada mühürleniyor; kayıtta seal_end)

const RINGS := ["Rei", "Sei", "Byaku", "Shu", "Gen", "Kū", "Nan", "Hoku", "San", "Gyoku"]
const KANJI := ["零", "青", "白", "朱", "玄", "空", "南", "北", "三", "玉"]
const FOUND_LV := 180       # kurucu: bu Güç'e ulaşmış güce takmış kaçak
const FOUND_AFTER := 3600.0 # kimse kurmazsa NPC'nin kurması için geçen süre (Aging saati: ~1.5 yıl, ~1 saat oyun)
const SUMMON_CHAKRA := 1000.0   # Gedō Mazō'yu çağırmak için azami chakra (Discord önerisi; 2026-12-01 kullanıcı: 2000 -> 1000)
const MEMBER_LV := 95       # jōnin üstü: S-rütbe kaçak olacak güç
const HUNT_MIN := 10        # canavar avı için üye: bütün yüzükler dolmadan av başlamaz (2026-12-02 kullanıcı; kanon: on yüzük, sonra av)
const SEAL_T := 270.0       # üç gün üç gece süren mühür (dünya saati sn)
# zamana yayma (2026-12-02 kullanıcı: "çok çabuk yapabiliyor her şeyi, zamana yayılması lazım"; kanon: Akatsuki yıllarca hazırlanır,
# av Part II'de 2-3 yıl sürer). Aging.YEAR = 40 dk oyun.
const FOUND_AGE := 18.0       # Rinnegan'lı yetim bu yaştan önce örgüt kurmaz (kanon: Yahiko'nun ölümü / Hanzō pususu)
const LEAD_SAFE_AGE := 16.0   # yetimlerin lideri bu yaştan önce sıradan görevlerde ölmez (çocuk takımın bir görevde dağılması kanonda yok)
const RECRUIT_GAP := 0.5      # yıl: iki üye alımı arası en az (oyuncunun ortağı hariç)
const KANE_YEARS := 3.0       # yıl: para dönemi (kasa erken dolarsa erken biter)
const HUNT_GAP := 0.5         # yıl: iki canavar yakalama arası en az
const MARK_ID := "aka_cave"   # mağara hedef işaretinin sabit kimliği (waypoint[4]): katılınca yalnız bu silinir

static var _t := 0.0


static func D() -> Dictionary:
	var pr: Dictionary = Game.profile
	if not pr.has("aka") or not pr["aka"] is Dictionary:
		pr["aka"] = {"leader": "", "slots": [], "cave": [], "phase": "", "assign": {}, "funds": 0, "me": {}}
	return pr["aka"]


static func exists() -> bool:
	return not Game.profile.is_empty() and Game.profile.has("aka") and String(D()["leader"]) != ""


static func _ok(id: String) -> bool:
	if id == "" or id == "player":
		return false
	var p = WorldPeople.get_p(id)
	return not p.is_empty() and WorldPeople.alive(p) and not p.get("missing", false)


static func leader() -> Dictionary:
	return WorldPeople.get_p(String(D()["leader"])) if exists() else {}


## Lider oyuncu mu (2026-11-30: Akatsuki liderliği — lideri düelloda yenmek ya da örgütü kurmak)
static func player_leads() -> bool:
	return exists() and String(D()["leader"]) == "player"


## Yaşayan üyeler (oyuncu hariç): kişi kayıtları
static func members() -> Array:
	var out = []
	if exists():
		for id in D()["slots"]:
			if _ok(String(id)):
				out.append(WorldPeople.get_p(String(id)))
	return out


## Bütün yüzükler dolu mu (oyuncu dahil): canavar avı ancak o zaman başlar (NPC lider ve oyuncu lider aynı kural)
static func full() -> bool:
	if not exists():
		return false
	var n := 0
	for id in D()["slots"]:
		if String(id) == "player" or _ok(String(id)):
			n += 1
	return n >= HUNT_MIN


static func slot_of(id: String) -> int:
	return (D()["slots"] as Array).find(id) if exists() else -1


static func is_member(p: Dictionary) -> bool:
	return exists() and slot_of(String(p.get("id", "?"))) >= 0


static func ring(i: int) -> String:
	return "%s (%s)" % [RINGS[i], KANJI[i]]


## Takım arkadaşı: 0-1, 2-3, 4-5 ... (kimlik ya da "")
static func partner_of(id: String) -> String:
	var i = slot_of(id)
	if i < 0:
		return ""
	return String(D()["slots"][i ^ 1])


static func player_in() -> bool:
	return exists() and slot_of("player") >= 0


static func cave_pos() -> Vector3:
	var c: Array = D()["cave"]
	if c.size() < 2:
		# mağara örgütten önce de vardır (boş, heykelsiz): yeri bir kez seçilir, kuran kim olursa orayı kullanır
		if Game.profile.is_empty() or Game.world == null:
			return Vector3.ZERO
		D()["cave"] = _pick_cave()
		c = D()["cave"]
		if c.size() < 2:
			return Vector3.ZERO
	return Vector3(float(c[0]), Game.ground_height(float(c[0]), float(c[1])), float(c[1]))


static func _news(text: String, big := false) -> void:
	LazyFx.g("WorldNews").headline(text, Color(0.9, 0.3, 0.32))
	if big:
		Hud.banner("AKATSUKI", text, Color(0.85, 0.15, 0.18))
		LazyFx.g("Journal").add(text, "milestone")


# ------------------------------------------------------------------ dünya turu
static func world_tick() -> void:
	if Game.profile.is_empty():
		return
	var __a0 := Time.get_ticks_usec()  # HPROF
	_ensure_heir()
	if Time.get_ticks_usec() - __a0 > 5000: print("HA _ensure_heir() %.0f" % ((Time.get_ticks_usec() - __a0) / 1000.0))  # HPROF
	if not exists():
		var __af := Time.get_ticks_usec()  # HPROF
		_found()
		if Time.get_ticks_usec() - __af > 5000: print("HA _found() %.0f" % ((Time.get_ticks_usec() - __af) / 1000.0))  # HPROF
		return
	var __a1 := Time.get_ticks_usec()  # HPROF
	_cleanup()
	if Time.get_ticks_usec() - __a1 > 5000: print("HA _cleanup() %.0f" % ((Time.get_ticks_usec() - __a1) / 1000.0))  # HPROF
	if not exists():
		return
	var ld: Dictionary = leader()
	if not ld.is_empty() and ld.get("heir", false) and Aging.person_years(ld) < FOUND_AGE:
		Aging.set_years(ld, FOUND_AGE)   # eski kayıt: çocuk yaşta kurulmuş örgüt (Discord bug3) — lider yetişkin sayılır
	var __a2 := Time.get_ticks_usec()  # HPROF
	_recruit()
	if Time.get_ticks_usec() - __a2 > 5000: print("HA _recruit() %.0f" % ((Time.get_ticks_usec() - __a2) / 1000.0))  # HPROF
	var __a3 := Time.get_ticks_usec()  # HPROF
	bond_tick()
	if Time.get_ticks_usec() - __a3 > 5000: print("HA bond_tick() %.0f" % ((Time.get_ticks_usec() - __a3) / 1000.0))  # HPROF
	var __a4 := Time.get_ticks_usec()  # HPROF
	_phase()
	if Time.get_ticks_usec() - __a4 > 5000: print("HA _phase() %.0f" % ((Time.get_ticks_usec() - __a4) / 1000.0))  # HPROF
	var __a5 := Time.get_ticks_usec()  # HPROF
	_seals()
	if Time.get_ticks_usec() - __a5 > 5000: print("HA _seals() %.0f" % ((Time.get_ticks_usec() - __a5) / 1000.0))  # HPROF
	if String(D()["phase"]) == "biju":
		var __a6 := Time.get_ticks_usec()  # HPROF
		_hunt()
		if Time.get_ticks_usec() - __a6 > 5000: print("HA _hunt() %.0f" % ((Time.get_ticks_usec() - __a6) / 1000.0))  # HPROF
	else:
		var __a7 := Time.get_ticks_usec()  # HPROF
		_bounty()
		if Time.get_ticks_usec() - __a7 > 5000: print("HA _bounty() %.0f" % ((Time.get_ticks_usec() - __a7) / 1000.0))  # HPROF


## Oyuncu liderken gönlü kırık üye (gönül < 10) zamanla örgütü bırakır: yüzüğü boşalır (AkatsukiPanel gönül sistemi)
static func bond_tick() -> void:
	if not player_leads():
		return
	var AP = LazyFx.g("AkatsukiPanel")
	var sl: Array = D()["slots"]
	for i in range(1, sl.size()):
		var id := String(sl[i])
		if _ok(id) and AP.bond(id) < 10 and randf() < 0.08:
			sl[i] = ""
			_news("%s, liderine güvenmediği için Akatsuki yüzüğünü bırakıp gitti." % String(WorldPeople.get_p(id)["name"]), true)
			return


static func _candidates(min_lv: int) -> Array:
	return WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and WorldPeople.is_rogue(q) and not q.get("missing", false) and not q.has("run") and String(q.get("kage", "")) == "" and int(q["level"]) >= min_lv and not is_member(q) and not q.get("porg", false) and LazyFx.g("WorldAmbition").beast_of(q) == "")


static func _found() -> void:
	# örgüt hemen kurulmaz (2026-11-30 Discord önerisi, kullanıcı onayı): Rinnegan'lı oyuncu boş mağarada Gedō Mazō'yu çağırıp
	# kendisi kurabilir; kimse kurmazsa FOUND_AFTER sonra güce takmış bir kaçak Rinnegan'a ulaşıp kurar
	var pr: Dictionary = Game.profile
	if not pr.has("aka_t0"):
		pr["aka_t0"] = Aging.clock()
	var p: Dictionary = {}
	# Amegakure'nin Rinnegan'lı yetimi (kanon: Nagato; Discord önerisi): büyüyünce Gedō Mazō'yu o çağırır
	var heir: Dictionary = WorldPeople.get_p(String(pr.get("aka_heir", "")))
	var orph: Dictionary = pr.get("orphans", {})
	if not heir.is_empty() and WorldPeople.alive(heir) and not orph.get("saved", false):
		if not orph.has("grief_t") or Aging.clock() < float(orph["grief_t"]):
			return   # turuncu saçlı arkadaşı ölmeden (ya da yas bitmeden) kızıl bulutlar toplanmaz
		if Aging.person_years(heir) < FOUND_AGE:
			return   # çocuk örgüt kurmaz: yetişkin olana dek yasını tutar, güçlenir
		heir["level"] = maxi(int(heir["level"]), FOUND_LV)
		WorldPeople._learn(heir)
		if not WorldPeople.is_rogue(heir):
			WorldPeople.defect(heir, "Gedō Mazō'yu çağırıp Akatsuki'yi kurmak için köyünü terk etti")
		p = heir
	else:
		if Aging.clock() - float(pr["aka_t0"]) < FOUND_AFTER:
			return
		var cs = _candidates(FOUND_LV).filter(func(q): return LazyFx.g("WorldAmbition").is_amb(q))
		if cs.is_empty():
			return
		cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
		p = cs[0]
	var d = D()
	d["leader"] = String(p["id"])
	var sl = []
	sl.resize(10)
	sl.fill("")
	sl[0] = String(p["id"])
	d["slots"] = sl
	d["phase"] = "kane"
	d["assign"] = {}
	d["funds"] = 0
	if (d.get("cave", []) as Array).size() < 2:
		d["cave"] = _pick_cave()
	give_rinnegan(p, "")   # kurucu lider Rinnegan sahibi (kanon: Nagato)
	if p.get("heir", false):   # kanon: Konan liderin yanında ilk üye
		var gq: Dictionary = WorldPeople.get_p(String(orph.get("girl", "")))
		if not gq.is_empty() and WorldPeople.alive(gq):
			gq["level"] = maxi(int(gq["level"]), MEMBER_LV)
			if not WorldPeople.is_rogue(gq):
				WorldPeople.defect(gq, "Arkadaşının yanında Akatsuki'ye katıldı")
			sl[1] = String(gq["id"])
	if LazyFx.g("WorldAmbition").is_amb(p):
		LazyFx.g("WorldAmbition")._crime(p, "Akatsuki'yi kurdu")
	else:
		WorldPeople.log_event(p, "Gedō Mazō'yu çağırdı ve Akatsuki'yi kurdu")
	_news("%s, kızıl bulutlu siyah pelerinler giyen bir kaçaklar örgütü kurdu: Akatsuki. En tehlikeli kaçakları yanına çağırıyor." % String(p["name"]), true)


## Yeni dünyada (örgüt yokken) Amegakure'de Rinnegan'lı bir çocuk doğar; kaydı bir kez kurulur
static func _ensure_heir() -> void:
	var pr: Dictionary = Game.profile
	if pr.has("aka_heir") or exists() or Game.village("ame").is_empty():
		return
	# üç savaş yetimi tek takım (Discord önerisi, kullanıcı "yap"; kanon: Nagato, Yahiko, Konan):
	#  · Rinnegan'lı çocuk (Güç 70, heykel onu korur)  · turuncu saçlı oğlan (takımın lideri, Güç 50'de kalır)  · mavi saçlı, turuncu gözlü kız
	var me_orphan: bool = bool(pr.get("orphan_start", false))   # oyuncu Rinnegan'lı yetimin kendisi
	var p: Dictionary = {} if me_orphan else WorldPeople.new_person("ame", 0)
	var lead: Dictionary = WorldPeople.new_person("ame", 0)
	var girl: Dictionary = WorldPeople.new_person("ame", 0)
	if (p.is_empty() and not me_orphan) or lead.is_empty() or girl.is_empty():
		return
	if me_orphan:
		_player_orphans(pr, lead, girl)
		return
	p["eye"] = [6, 1]
	p["heir"] = true
	p["level"] = 70   # çocuk ama Rinnegan'lı: erken oyuncu gidip gözlerini kolayca alamaz (kullanıcı: "Nagato gibi zorlasın")
	lead["female"] = false
	lead["level"] = 30
	lead["orphan_lead"] = true
	girl["female"] = true
	girl["level"] = 35
	girl["orphan_girl"] = true
	var nrng := RandomNumberGenerator.new()
	nrng.randomize()
	lead["name"] = ChuninExam.gen_name(false, nrng)   # cinsiyet ad verildikten sonra belirlendi: ad da ona uysun
	girl["name"] = ChuninExam.gen_name(true, nrng)
	_orphan_look(lead, Color(0.95, 0.5, 0.12), Color(0.3, 0.25, 0.2), "m")
	_orphan_look(girl, Color(0.35, 0.45, 0.85), Color(0.95, 0.55, 0.15), "f")
	for q in [p, lead, girl]:
		q["clan"] = String(q.get("clan", "")) if q == p else ""
		Aging.set_years(q, 11.0 if q == p else 12.0)
		q["close"] = ""
	WorldPeople.log_event(p, "Amegakure'nin savaş yetimi; gözlerinde mor halkalar var")
	WorldPeople.log_event(lead, "Amegakure'nin savaş yetimi; yağmuru durduracağına, savaşı bitireceğine yemin etti")
	WorldPeople.log_event(girl, "Amegakure'nin savaş yetimi; kâğıttan çiçekler katlar")
	pr["aka_heir"] = String(p["id"])
	var v: Dictionary = Game.village("ame")
	var home := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	pr["orphans"] = {"lead": String(lead["id"]), "girl": String(girl["id"]), "pos": [home.x, home.z], "dest": [home.x, home.z], "missions": 0, "rest": 60.0}
	LazyFx.g("WorldNews").headline(LazyFx.g("Lang").t("Söylenti: Amegakure'de gözlerinde mor halkalar olan bir yetim yaşıyor. Kehanete göre bir gün dünyayı ya kurtaracak ya da yakacak."), Color(0.75, 0.65, 0.95))


## Oyuncu yetimse: lider oğlan + kız oyuncunun yakın arkadaşı ve takım üyesi (Friends: takımda yürür, birlikte dövüşür);
## dünya kaydı onları tutar (pusu, ölüm, Akatsuki yolu). Rinnegan'lı NPC kurulmaz.
static func _player_orphans(pr: Dictionary, lead: Dictionary, girl: Dictionary) -> void:
	lead["female"] = false
	lead["level"] = 12
	lead["orphan_lead"] = true
	girl["female"] = true
	girl["level"] = 12
	girl["orphan_girl"] = true
	var nrng := RandomNumberGenerator.new()
	nrng.randomize()
	lead["name"] = ChuninExam.gen_name(false, nrng)
	girl["name"] = ChuninExam.gen_name(true, nrng)
	_orphan_look(lead, Color(0.95, 0.5, 0.12), Color(0.3, 0.25, 0.2), "m")
	_orphan_look(girl, Color(0.35, 0.45, 0.85), Color(0.95, 0.55, 0.15), "f")
	for q in [lead, girl]:
		q["clan"] = ""
		Aging.set_years(q, 11.5)
		q["close"] = ""
	WorldPeople.log_event(lead, "Amegakure'nin savaş yetimi; yağmuru durduracağına, savaşı bitireceğine yemin etti")
	WorldPeople.log_event(girl, "Amegakure'nin savaş yetimi; kâğıttan çiçekler katlar")
	var F = LazyFx.g("Friends")
	for q in [lead, girl]:
		var lk: Dictionary = WorldPeople.look_of(q)
		var fid: String = F._make_friend(String(q["name"]), "", lk, 85, "Amegakure'nin yetimi")
		var f: Dictionary = F.all()[fid]
		f["wid"] = String(q["id"])
		f["village"] = "ame"
		f["orphan_mate"] = true
		f["party"] = true
	pr["aka_heir"] = "player"
	var v: Dictionary = Game.village("ame")
	var home := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	pr["orphans"] = {"lead": String(lead["id"]), "girl": String(girl["id"]), "player": true, "pos": [home.x, home.z], "dest": [home.x, home.z], "missions": 0, "rest": 60.0}


## Yetimlerin kalıcı görünüşü (saç / göz rengi): dünya kaydında
static func _orphan_look(q: Dictionary, hair: Color, eye: Color, g: String) -> void:
	var lk: Dictionary = (q.get("look", {}) as Dictionary).duplicate()
	lk["hair"] = Missions._hex(hair)
	lk["eye"] = Missions._hex(eye)
	lk["gender"] = g
	q["look"] = lk


## Takım dünyada görevden göreve yürür (Amegakure <-> Yağmur Ülkesi ve çevresinin yerleri); oyuncu yaklaşınca gerçek kişiler
## olarak yolda görünür. Görev bitince oğlanın ölme ihtimali artar (Güç 50'de kalır, görevler zorlaşır). Oğlan ölünce sayaç
## başlar; Rinnegan'lı çocuk Gedō Mazō'yu çağırır. Oğlan hiç ölmezse 18 yaşında pusu (kanon: Hanzō); oyuncu yanındaysa kurtarabilir.
const ORPHAN_SPEED := 2.5   # m/sn (soyut yürüyüş)
const GRIEF_T := 900.0      # oğlanın ölümünden sonra kuruluşa dek (Aging saati, ~15 dk)
static var orphan_nodes: Array = []
static var _amb_left := -1.0
static var amb_nodes: Array = []

static func orphan_tick(dt: float) -> void:
	var pr: Dictionary = Game.profile
	if pr.is_empty() or not pr.has("orphans") or exists():
		_orphan_drop()
		return
	var o: Dictionary = pr["orphans"]
	if o.get("player", false):   # oyuncu yetimin kendisi: takım oyuncuyla gezer (Friends), yalnız ölüm / pusu kuralları işler
		_player_orphan_tick(dt, o)
		return
	var heir: Dictionary = WorldPeople.get_p(String(pr.get("aka_heir", "")))
	var lead: Dictionary = WorldPeople.get_p(String(o.get("lead", "")))
	if heir.is_empty() or not WorldPeople.alive(heir):
		_orphan_drop()
		return
	var lead_alive: bool = not lead.is_empty() and WorldPeople.alive(lead)
	if not lead_alive and not o.has("grief_t") and not o.get("saved", false):
		o["grief_t"] = Aging.clock() + GRIEF_T
		WorldPeople.log_event(heir, "Turuncu saçlı arkadaşı öldü; o günden sonra yağmur hiç dinmedi")
		LazyFx.g("WorldNews").headline(LazyFx.g("Lang").t("Amegakure'nin yetimlerinden turuncu saçlı genç öldü. Halkalı gözlü arkadaşının artık kimseye güvenmediği söyleniyor."), Color(0.75, 0.65, 0.95))
	# soyut yürüyüş (sahnede değilken) ya da liderin gerçek yeri
	var pos := Vector3(float(o["pos"][0]), 0, float(o["pos"][1]))
	var dest := Vector3(float(o["dest"][0]), 0, float(o["dest"][1]))
	var leader_n = _orphan_leader_node()
	if leader_n != null:
		pos = Vector3(leader_n.global_position.x, 0, leader_n.global_position.z)
	elif float(o.get("rest", 0.0)) > 0.0:
		o["rest"] = float(o["rest"]) - dt
	else:
		var to := dest - pos
		if to.length() > 3.0:
			pos += to.normalized() * minf(to.length(), ORPHAN_SPEED * dt)
	o["pos"] = [pos.x, pos.z]
	if pos.distance_to(dest) < 6.0 and float(o.get("rest", 0.0)) <= 0.0:
		_orphan_arrive(o, lead_alive)
	# 18 yaşında oğlan hâlâ yaşıyorsa pusu (kanon: Hanzō)
	if lead_alive and not o.get("saved", false) and not o.has("ambush_done") and Aging.person_years(heir) >= 18.0:
		_orphan_ambush(o, lead, pos)
	_ambush_tick(dt, o, lead)
	# sahne: oyuncu yaklaşınca gerçek kişiler
	var near: bool = Game.player != null and (Interiors.inst == null or Interiors.inst.inside == "") and Vector3(Game.player.global_position.x, 0, Game.player.global_position.z).distance_to(pos) < 200.0
	if near and orphan_nodes.is_empty() and not _orphan_busy:
		_orphan_spawn([heir, lead if lead_alive else {}, WorldPeople.get_p(String(o.get("girl", "")))])
	elif not near and not orphan_nodes.is_empty() and (leader_n == null or Game.player.global_position.distance_to(leader_n.global_position) > 260.0):
		_orphan_drop()
	elif leader_n != null:
		(leader_n as Villager).goal = Vector3(dest.x, Game.ground_height(dest.x, dest.z), dest.z)


static func _player_orphan_tick(dt: float, o: Dictionary) -> void:
	var lead: Dictionary = WorldPeople.get_p(String(o.get("lead", "")))
	# oğlan takımında tanıdık (Friends) olarak dövüşüp ölünce dünya kaydı da ölür (2026-12-02 kullanıcı: "turuncu saçlı çocuk ölünce
	# hiçbir şey olmuyor" — tanıdık kaydı ölüyor, dünya kaydı yaşıyordu, yas / Gedō yolu tetiklenmiyordu)
	if not lead.is_empty() and WorldPeople.alive(lead):
		for f in LazyFx.g("Friends").all().values():
			if f is Dictionary and String(f.get("wid", "")) == String(lead["id"]) and String(f.get("status", "")) == "öldü":
				WorldPeople._die(lead, "Takım arkadaşlarının yanında öldü")
				break
	var lead_alive: bool = not lead.is_empty() and WorldPeople.alive(lead)
	if not lead_alive and not o.has("grief_t") and not o.get("saved", false):
		o["grief_t"] = Aging.clock()
		LazyFx.g("Journal").add("Turuncu saçlı arkadaşım öldü. O günden sonra yağmur hiç dinmedi.", "milestone")
		Hud.banner(LazyFx.g("Lang").t("YAĞMUR DİNMEDİ"), LazyFx.g("Lang").t("Turuncu saçlı arkadaşın öldü. Rinnegan'ın Gedō Mazō'yu çağırabilir; kızıl bulutların yolu açık."), Color(0.75, 0.65, 0.95))
	var pp: Vector3 = Game.player.global_position if Game.player else Vector3.ZERO
	o["pos"] = [pp.x, pp.z]
	# kanon: Hanzō pususu (oyuncu 18 yaşında, takım yanındayken)
	if lead_alive and not o.get("saved", false) and not o.has("ambush_done") and Aging.player_years() >= 18.0:
		_orphan_ambush(o, lead, pp)
	_ambush_tick(dt, o, lead)


static func _orphan_leader_node() -> Node3D:
	orphan_nodes = orphan_nodes.filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion())
	return orphan_nodes[0] if not orphan_nodes.is_empty() else null


## Görev yerine ulaştı: görev biter (oğlanın ölme ihtimali her görevde artar), sonra eve / yeni göreve
static func _orphan_arrive(o: Dictionary, lead_alive: bool) -> void:
	var v: Dictionary = Game.village("ame")
	var home := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var dest := Vector3(float(o["dest"][0]), 0, float(o["dest"][1]))
	o["rest"] = 90.0
	if Vector2(dest.x, dest.z).distance_to(Vector2(home.x, home.z)) < 50.0:
		# evde: yeni görev (Yağmur Ülkesi ve komşularında bir yer)
		var q: Array = Missions._spot("ame", 900.0, 2600.0)
		var nd := Game.from_map(Vector2(float(q[0]), float(q[1])))
		o["dest"] = [nd.x, nd.z]
		return
	o["missions"] = int(o.get("missions", 0)) + 1
	o["dest"] = [home.x, home.z]
	if lead_alive and not o.get("saved", false):
		var lead: Dictionary = WorldPeople.get_p(String(o["lead"]))
		lead["level"] = mini(50, int(lead["level"]) + 4)   # Güç 50'de kalır
		var die_ch: float = minf(0.45, 0.03 + int(o["missions"]) * 0.025)
		var heir: Dictionary = WorldPeople.get_p(String(Game.profile.get("aka_heir", "")))
		if not heir.is_empty() and Aging.person_years(heir) < LEAD_SAFE_AGE:
			die_ch = 0.0
		if randf() < die_ch:
			WorldPeople._die(lead, "Amegakure dışında bir görevde öldü")


## Pusu: oyuncu yakınsa (300 m) gerçek düşmanlar takımı basar; oğlanı korursan kurtulur, Akatsuki onlarla kurulmaz
static func _orphan_ambush(o: Dictionary, lead: Dictionary, pos: Vector3) -> void:
	o["ambush_done"] = true
	var near: bool = Game.player != null and Vector3(Game.player.global_position.x, 0, Game.player.global_position.z).distance_to(pos) < 300.0
	if not near:
		WorldPeople._die(lead, "Amegakure'nin efendisinin kurduğu pusuda öldü")
		return
	var L = LazyFx.g("Lang")
	Hud.banner(L.t("PUSU"), L.t("Amegakure'nin efendisinin adamları yetimleri kuşattı! Turuncu saçlı genci koru."), Color(0.85, 0.3, 0.3))
	var lv := 90
	for k in 4:
		var a = Enemy.archetype("rogue", k)
		LazyFx.g("Stats").npc_ninja(a, lv, 1.2)
		a["name"] = L.t("Pusucu")
		a["respawn"] = false
		var e := Enemy.new()
		e.setup(a)
		Game.player.get_tree().current_scene.add_child(e)
		var at: Vector3 = Missions.open_ground(Vector3(pos.x, Game.ground_height(pos.x, pos.z), pos.z) + Vector3(cos(k * 1.6) * 14.0, 0, sin(k * 1.6) * 14.0), 8.0)
		e.global_position = at
		e.home = at
		e.team = "enemy"
		e.target = Game.player
		amb_nodes.append(e)
	_amb_left = 120.0


static func _ambush_tick(dt: float, o: Dictionary, lead: Dictionary) -> void:
	if _amb_left < 0.0:
		return
	_amb_left -= dt
	amb_nodes = amb_nodes.filter(func(e): return is_instance_valid(e) and not e.dead)
	var L = LazyFx.g("Lang")
	if amb_nodes.is_empty():
		_amb_left = -1.0
		o["saved"] = true
		WorldPeople.log_event(lead, LazyFx.g("Lang").t("Pusudan %s sayesinde kurtuldu") % String(Game.profile.get("name", "")))
		Hud.banner(L.t("KURTARDIN"), L.t("Pusucular yenildi. Turuncu saçlı genç yaşıyor; halkalı gözlü arkadaşı kızıl bulutların yoluna girmeyecek."), Color(0.6, 0.9, 0.6))
		var lf: String = WorldDay.friend_of(String(lead["id"]))
		if lf != "":
			LazyFx.g("Friends").add_bond(lf, 20, true)
		return
	if _amb_left <= 0.0 or (Game.player != null and Game.player.is_dead()):
		_amb_left = -1.0
		for e in amb_nodes:
			e.queue_free()
		amb_nodes = []
		if WorldPeople.alive(lead):
			WorldPeople._die(lead, "Amegakure'nin efendisinin kurduğu pusuda öldü")
		Hud.banner(L.t("PUSU"), L.t("Turuncu saçlı genç pusuda öldü."), Color(0.85, 0.3, 0.3))


static var _orphan_busy := false
static func _orphan_spawn(ps: Array) -> void:
	_orphan_busy = true
	await _orphan_spawn_body(ps)
	_orphan_busy = false


## Üçü önce sahne dışında, aşama aşama hazırlanır (tek karede 120-150 ms donduruyordu); hazır olunca birlikte sahneye girerler
static func _orphan_spawn_body(ps: Array) -> void:
	var scene: Node = Game.player.get_tree().current_scene
	var made: Array = []
	for p in ps:
		if (p as Dictionary).is_empty() or not WorldPeople.alive(p):
			continue
		var lk: Dictionary = WorldPeople.look_of(p)
		lk["whole"] = true
		var n := Villager.new()
		n.display_override = String(p["name"])
		n.look_extra = lk
		n.lines_override = ["Bu yağmur bir gün dinecek.", "Amegakure'nin yetimleriyiz. Savaşı bitireceğiz."] if p.get("orphan_lead", false) else (["...", "Gözlerime bakma. Herkes korkuyor."] if p.get("heir", false) else ["Kâğıttan bir çiçek katlıyor.", "..."])
		n.plan_look()
		await CharacterModel.ready_turn(scene, n.look)
		var pm = await CharacterModel.staged_model(scene, n.look)
		if pm != null:
			n.model = pm
		made.append([p, n])
	# hazırlık sürerken oyuncu gitmiş, kayıt değişmiş ya da biri ölmüş olabilir
	var o: Dictionary = Game.profile.get("orphans", {})
	var ok: bool = is_instance_valid(scene) and scene.is_inside_tree() and Game.player != null and Game.player.is_inside_tree() and not o.is_empty() and not exists() \
		and (Interiors.inst == null or Interiors.inst.inside == "") and orphan_nodes.is_empty()
	if not ok:
		for e in made:
			if e[1].model != null and is_instance_valid(e[1].model):
				e[1].model.queue_free()
				e[1].model = null
			e[1].free()
		return
	var pos := Vector3(float(o["pos"][0]), 0, float(o["pos"][1]))
	var dest := Vector3(float(o["dest"][0]), 0, float(o["dest"][1]))
	var lead_n: Villager = null
	var k := 0
	for e in made:
		var p: Dictionary = e[0]
		var n: Villager = e[1]
		if k > 0:   # her biri ayrı karede girer (üçü birden 90 ms)
			await Engine.get_main_loop().process_frame
		if not WorldPeople.alive(p) or not is_instance_valid(scene) or not scene.is_inside_tree() or (k > 0 and orphan_nodes.is_empty()):   # öldü / bu arada uzaklaşıldı
			if n.model != null and is_instance_valid(n.model):
				n.model.queue_free()
				n.model = null
			n.free()
			continue
		scene.add_child(n)
		var at: Vector3 = Missions.open_ground(Vector3(pos.x, Game.ground_height(pos.x, pos.z), pos.z) + Vector3(k * 1.6, 0, k * -1.2), 12.0)
		n.global_position = at
		n.home = at
		n.speed = 3.0
		n.wander_r = 0.0
		n.set_meta("world_person", String(p["id"]))
		if p.get("heir", false):
			n.set_meta("heir", true)
			heir_node = n
		var fid: String = WorldDay.friend_of(String(p["id"]))
		if fid != "":
			n.set_meta("friend_id", fid)
			LazyFx.g("Friends").tag(n)
		elif n.has_method("set_name_tag"):
			n.set_name_tag("%s\n%s" % [String(p["name"]), LazyFx.g("Lang").t("Rinnegan'lı yetim") if p.get("heir", false) else LazyFx.g("Lang").t("Amegakure'nin yetimi")], Color(0.75, 0.65, 0.95))
		if lead_n == null:
			lead_n = n
			n.goal = Vector3(dest.x, Game.ground_height(dest.x, dest.z), dest.z)
		else:
			n.follow = lead_n
			n.follow_off = Vector3(-1.4 if k % 2 else 1.4, 0, -1.6)
		orphan_nodes.append(n)
		k += 1
	if orphan_nodes.is_empty():
		return
	var pr: Dictionary = Game.profile
	if not pr.get("heir_seen", false):
		pr["heir_seen"] = true
		Hud.msg(LazyFx.g("Lang").t("Yolda üç genç yürüyor; birinin gözlerinde mor halkalar var. Kehanetteki çocuk o mu?"), Color(0.75, 0.65, 0.95), 6.0)


static func _orphan_drop() -> void:
	for n in orphan_nodes:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
	orphan_nodes = []


## Yetim gerçek bir kişidir (Discord: "tanışılabilen, arkadaş olunabilen, öldürüp gözleri alınabilen gerçek NPC: kehaneti durdurmak"):
## oyuncu Amegakure'ye yaklaşınca köyün meydanında durur (dünya kişisi: arkadaşlık, saldırı, ölünce göz alma hep ortak sistemlerle)
static var heir_node: Villager = null
static func heir_tick(dt: float) -> void:
	heir_fight(dt)
	orphan_tick(dt)


## Yetimle dövüş (kullanıcı: "dövüşte kesin Gedō kullansın; ölümsüz olmasın, tek atıp öldürmesin, Nagato gibi zorlasın"):
## canı %60'ın altına inince Gedō Mazō'yu çağırır (oyunun gerçek tekniği: kuchiyose_gedo_mazo; hasar o tekniğin kendi kuralıyla,
## yüzdelik ve kaçınılabilir), %5'in altına inince çaresizce bir kez daha. Yenilirse ölür, gözleri alınabilir.
static var _hf := 0.0
static func heir_fight(dt: float) -> void:
	_hf -= dt
	if _hf > 0.0:
		return
	_hf = 0.25
	var hid := String(Game.profile.get("aka_heir", ""))
	if hid == "" or Game.player == null:
		return
	for f in Game.player.get_tree().get_nodes_in_group("fighters"):
		if not f is Enemy or f.dead or String(f.get_meta("world_person", "")) != hid:
			continue
		var r: float = f.hp / maxf(1.0, f.max_hp)
		var jid := "kuchiyose_gedo_mazo"
		if r < 0.6 and not f.has_meta("heir_g1"):
			f.set_meta("heir_g1", true)
			f.chakra = maxf(f.chakra, f.jutsu_cost(jid) + 10.0)
			(f.jcd as Dictionary).erase(jid)
			f.jgap = 0.0
			f.set_meta("force_jutsu", jid)
			Combat.popup_text(f.global_position + Vector3.UP * 2.6, LazyFx.g("Lang").t("\"Gedō Mazō!\""), Color(0.75, 0.6, 1.0))
		elif r < 0.05 and not f.has_meta("heir_g2"):
			f.set_meta("heir_g2", true)
			f.chakra = maxf(f.chakra, f.jutsu_cost(jid) + 10.0)
			(f.jcd as Dictionary).erase(jid)
			f.jgap = 0.0
			f.set_meta("force_jutsu", jid)
			Combat.popup_text(f.global_position + Vector3.UP * 2.6, LazyFx.g("Lang").t("\"Ölmeyeceğim... Burada değil!\""), Color(0.75, 0.6, 1.0))


## Mağara: Ateş ile Rüzgâr ülkeleri arasında, köylerin dışında karada bir yer
static func _pick_cave() -> Array:
	var a = Game.village("konoha")
	var b = Game.village("suna")
	var mid = Vector2(a["x"], a["y"]).lerp(Vector2(b["x"], b["y"]), 0.5) if not a.is_empty() and not b.is_empty() else Vector2.ZERO
	var at = Game.from_map(mid)
	for k in 400:   # karada bir yer: sarmal arama (nehir / deniz üstüne kurulmaz)
		var ang = k * 2.4
		var q = Game.from_map(mid) + Vector3(cos(ang), 0, sin(ang)) * (k * 12.0)
		var h = Game.ground_height(q.x, q.z)
		if h < 8.0:
			continue
		var rough = 0.0   # düzlük: kaya kütlesi yamaca / kıyıya gömülmesin
		for j in 12:
			var o = Vector3(cos(j * TAU / 12.0), 0, sin(j * TAU / 12.0)) * (55.0 if j % 2 == 0 else 110.0)
			rough = maxf(rough, absf(Game.ground_height(q.x + o.x, q.z + o.z) - h))
		if rough < 7.0 or k > 360:
			at = q
			break
	return [at.x, at.z]


static func _cleanup() -> void:
	var d = D()
	var sl: Array = d["slots"]
	for i in sl.size():
		var id = String(sl[i])
		if id == "" or id == "player":
			continue
		if not _ok(id):
			var q = WorldPeople.get_p(id)
			sl[i] = ""
			(d["assign"] as Dictionary).erase(str(i / 2))
			if i > 0:
				_news("Akatsuki üyesi %s öldü; %s yüzüğü sahipsiz kaldı." % [String(q.get("name", "biri")), ring(i)])
	if String(d["leader"]) == "player":
		if Game.player != null and not Orgs.is_rogue():
			_dissolve("%s köyüne döndü; liderini kaybeden Akatsuki dağıldı." % String(Game.profile.get("name", "")))
		return
	if not _ok(String(d["leader"])):
		var old = WorldPeople.get_p(String(d["leader"]))
		var ms = members()
		if ms.is_empty():
			_dissolve("Akatsuki'nin lideri %s öldü ve örgüt dağıldı." % String(old.get("name", "")), true)
			return
		ms.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
		var nl: Dictionary = ms[0]
		sl[slot_of(String(nl["id"]))] = ""
		sl[0] = String(nl["id"])
		d["leader"] = String(nl["id"])
		# lider oyuncunun önünde öldüyse gözler hâlâ cesette: yeni lider onları ancak ceset sahipsiz kalırsa alır
		# (oyuncu 2026-12-12: lideri öldürüp gözlerini aldı, bildirim yine de "yeni lider Rinnegan'ını aldı" dedi)
		var body = _body_of(String(old.get("id", "")))
		if body != null:
			d["rin_pending"] = {"id": String(old.get("id", "")), "name": String(old.get("name", "lider"))}
			_news(LazyFx.g("Lang").t("Akatsuki'nin lideri %s öldü. Örgütün başına %s geçti.") % [String(old.get("name", "")), String(nl["name"])], true)
			return
		give_rinnegan(nl, String(old.get("name", "lider")))   # kanon: Obito, Nagato'nun Rinnegan'ını aldı
		_news(LazyFx.g("Lang").t("Akatsuki'nin lideri %s öldü. Örgütün başına %s geçti ve onun Rinnegan'ını aldı.") % [String(old.get("name", "")), String(nl["name"])], true)


## Ölen kişinin sahnedeki bedeni (oyuncunun yakınında yatıyorsa); yoksa null
static func _body_of(id: String) -> Node3D:
	var w = WorldPeople._active.get(id)
	var b = w.get_ref() if w != null else null
	if b == null or not is_instance_valid(b) or Game.player == null:
		return null
	if (b as Node3D).global_position.distance_to(Game.player.global_position) > 200.0:
		return null
	return b


## Ölen liderin cesedi: gözleri oyuncu aldıysa yeni lider Rinnegan'sız kalır; ceset sahipsiz kalırsa yeni lider alır
static func _rin_pending() -> void:
	var d = D()
	if not d.has("rin_pending"):
		return
	var rp: Dictionary = d["rin_pending"]
	var b = _body_of(String(rp.get("id", "")))
	if b != null and b.has_meta("eyes_taken"):
		d.erase("rin_pending")
		d["rin_taken"] = true
		return
	if b != null:
		return
	d.erase("rin_pending")
	var l = leader()
	if l.is_empty():
		return
	give_rinnegan(l, String(rp.get("name", "lider")))
	_news(LazyFx.g("Lang").t("%s, ölen lider %s'nin Rinnegan'ını aldı.") % [String(l["name"]), String(rp.get("name", ""))], true)


static func _dissolve(text: String, all_dead := false) -> void:
	var d = D()
	var bs = TailedBeasts.beasts()
	for id in bs:
		if String(bs[id].get("state", "")) == "aka_seal":
			bs[id]["state"] = "wild"
			bs[id].erase("seal_end")
	# son üye de öldü (2026-12-02 kullanıcı): heykele mühürlü canavarlar da zincirlerinden kurtulup inlerine döner
	# (On Kuyruk henüz uyanmadıysa; heykeli tutan örgütün kendisiydi)
	if all_dead:
		var J: Dictionary = WorldJubi.D()
		var mz: int = (J.get("mazo", []) as Array).size()
		if String(J.get("stage", "")) in ["", "gather"] and mz > 0:
			WorldJubi._release()
			J["by"] = ""
			J["stage"] = ""
			text += " " + LazyFx.g("Lang").t("Gedō Mazō'ya mühürlü %d canavar zincirlerinden kurtulup inlerine döndü.") % mz
	var was_in = player_in()
	d["leader"] = ""
	d["slots"] = []
	d["phase"] = ""
	d["assign"] = {}
	d["me"] = {}
	if was_in:
		Exams.flags()["akatsuki_member"] = false
	_news(text, true)


## 2026-12-09 Discord (23shot): "NPC birden çok örgütte olmasın (Akatsuki + Kekkei no Mori)". Bir kişi tek örgütte:
## eski kayıtta iki yerde olan, oyuncunun örgütünde kalır, Akatsuki yüzüğü boşalır.
static func dedupe_orgs() -> void:
	if not exists():
		return
	var sl: Array = D()["slots"]
	for i in range(1, sl.size()):
		var pid := String(sl[i])
		if pid == "" or pid == "player":
			continue
		var q: Dictionary = WorldPeople.get_p(pid)
		if not q.is_empty() and q.get("porg", false):
			sl[i] = ""
			(D().get("assign", {}) as Dictionary).erase(str(i / 2))
			WorldPeople.log_event(q, "Akatsuki yüzüğünü bıraktı (başka örgüte bağlı)")


static func _recruit() -> void:
	dedupe_orgs()
	if player_leads():
		return   # oyuncu liderken otomatik alım yok: üye yalnız Gedō Mazō'nun adayıyla gelir (AkaRecruit)
	var d = D()
	var sl: Array = d["slots"]
	# oyuncunun ortağı yoksa ilk yeni üye onun ortağı olur (ve beklemez)
	var ps := slot_of("player")
	var for_player: bool = ps >= 0 and (ps ^ 1) < sl.size() and String(sl[ps ^ 1]) == ""
	var free = (ps ^ 1) if for_player else sl.find("", 1)
	var kt: int = LazyFx.g("AkatsukiPanel").tier()
	if free < 0 or (randf() > (0.3 if kt >= 3 else 0.15) and not for_player):   # kara pazar ağı: boş yüzükler daha çabuk dolar
		return
	if not for_player and _ring_held():
		return
	if not for_player and Aging.clock() - float(d.get("rec_t", -1e9)) < Aging.YEAR * RECRUIT_GAP * (0.5 if kt >= 3 else 1.0):
		return   # örgüt yavaş büyür: en çok yarım yılda bir yeni yüzük
	var cs = _candidates(MEMBER_LV)
	if kt >= 3:   # kara pazar ağı: en güçlü kaçaklar önce
		cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	if cs.is_empty() and for_player:
		cs = _candidates(60)   # oyuncunun ortağı beklemez (2026-11-30 Discord: eski kayıtta ortak hiç gelmiyordu): daha zayıf kaçak da olur
	if cs.is_empty():
		# hazır kaçak yok: lider, köyüne bağı zayıf (yaslı, sadakatsiz) güçlü bir ninjayı ikna eder; o da köyünden kaçar
		var min_lv: int = 60 if for_player else MEMBER_LV
		var base = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and not WorldPeople.is_rogue(q) and not q.get("missing", false) and String(q.get("kage", "")) == "" and int(q["level"]) >= min_lv and not is_member(q) and not q.get("porg", false) and LazyFx.g("WorldAmbition").beast_of(q) == "")
		var vs = base.filter(func(q): return int(q.get("loyalty", 50)) < 45 or q.get("grief", false))
		if vs.is_empty() and for_player:
			vs = base   # oyuncunun ortağı için: en güçlü jōnin'lerden biri Akatsuki'nin teklifine kanar
		if vs.is_empty():
			return
		vs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
		var v: Dictionary = vs[0]
		if WorldPeople.defect(v, "Akatsuki'nin çağrısına uyup köyüne sırt çevirdi").is_empty() and not WorldPeople.is_rogue(v):
			return
		cs = [v]
	cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var p: Dictionary = cs[0]
	sl[free] = String(p["id"])
	d["rec_t"] = Aging.clock()
	WorldPeople.log_event(p, "Akatsuki'ye katıldı; %s yüzüğünü taktı" % ring(free))
	if for_player:
		Hud.banner("AKATSUKI", "Yeni ortağın: %s (%s yüzüğü). Mağarada seni bekliyor." % [String(p["name"]), ring(free)], Color(0.85, 0.15, 0.18))
	var mate = partner_of(String(p["id"]))
	_news("%s Akatsuki'ye katıldı ve %s yüzüğünü taktı%s." % [String(p["name"]), ring(free), ". Takım arkadaşı: %s" % String(WorldPeople.get_p(mate)["name"]) if _ok(mate) else ""])


static func _phase() -> void:
	var d = D()
	if player_leads():
		return   # dönemi lider (oyuncu) seçer
	var l = leader()
	_rin_pending()
	if not d.has("rin_pending") and not bool(d.get("rin_taken", false)):
		give_rinnegan(l, "")   # eski kayıt: Rinnegan'sız NPC lider (artık lider hep Rinnegan sahibi)
	if String(d["phase"]) == "biju":
		return
	if not d.has("kane_t"):
		d["kane_t"] = Aging.clock()
	# önce para, sonra canavarlar (kanon): kasa ilk hedefe (1 milyon) dolunca ya da bir yıl dolunca av başlar
	# (2026-11-30 Discord: NPC lider para döneminde takılı kalıyordu; Rinnegan şartını hiç karşılamıyordu)
	var paid: bool = LazyFx.g("AkatsukiPanel").tier() >= 1
	var long_wait: bool = Aging.clock() - float(d["kane_t"]) >= Aging.YEAR * KANE_YEARS
	if (paid or long_wait) and full():
		d["phase"] = "biju"
		d["biju_why"] = "paid" if paid else "time"   # panel neden başladığını söyler
		_news(LazyFx.g("Lang").t("Akatsuki artık kuyruklu canavarların peşinde: %s her takıma bir canavar verdi.") % String(l["name"]), true)


## Akatsuki'nin lideri Rinnegan sahibidir (2026-11-30 Discord önerisi, kullanıcı onayı; kanon: Nagato, sonra gözü alan Obito).
## Kurucu NPC Rinnegan'la gelir; ölen liderin yerine geçen onun Rinnegan'ını alır. Oyuncu Rinnegan'sız lider olamaz.
static func give_rinnegan(p: Dictionary, from: String) -> void:
	if p.is_empty() or int((p.get("eye", [0, 0]) as Array)[0]) == 6:
		return
	if int((p.get("eye", [0, 0]) as Array)[0]) == 5:
		p["ems_line"] = true   # Ebedi Mangekyō sahibi: Rinnegan'la Susanoo'su kalır
	p["eye"] = [6, 3]
	WorldPeople.log_event(p, ("%s'nin Rinnegan'ını aldı" % from) if from != "" else "Rinnegan sahibi")
	WorldPeople._learn(p)


## Para dönemi: takımlar ödül avına çıkar (Bingo Kitabı'ndaki başka kaçaklar, yüksek ödüllü ninjalar)
static func _bounty() -> void:
	if randf() > 0.12:
		return
	var d = D()
	var ms = members()
	if ms.size() < 2:
		return
	var hunter: Dictionary = ms.pick_random()
	var lv = int(hunter["level"])
	var prey = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and not is_member(q) and not q.get("missing", false) and String(q.get("kage", "")) == "" and int(q["rank"]) >= 2 and int(q["level"]) < lv - 20 and not LazyFx.g("WorldAmbition").is_amb(q))
	if prey.is_empty():
		return
	var q: Dictionary = prey.pick_random()
	WorldPeople._die(q, "Başına konan ödül için Akatsuki'den %s tarafından öldürüldü" % String(hunter["name"]))
	d["funds"] = int(d["funds"]) + int((3000 + int(q["level"]) * 150) * (1.5 if LazyFx.g("AkatsukiPanel").tier() >= 2 else 1.0))   # kiralık ninjalar: +%50
	LazyFx.g("WorldAmbition")._crime(hunter, "%s'yi başındaki ödül için öldürdü" % String(q["name"]))
	_news("Akatsuki'den %s, %s'yi öldürüp cesedini ödül karşılığı teslim etti." % [String(hunter["name"]), String(q["name"])])


## Takımların avlayabileceği canavarlar (oyuncunun elindekiler hariç: onlar için oyuncuya gelinir)
static func _free_beasts() -> Array:
	var out = []
	var bs = TailedBeasts.beasts()
	for id in TailedBeasts.LAIRS:
		var b: Dictionary = bs.get(id, {})
		var st = String(b.get("state", "wild"))
		if not st in ["wild", "free", "host"] or (TailedBeasts.spawned.has(id) and is_instance_valid(TailedBeasts.spawned[id])):
			continue
		if st == "host" and (Missions.bingo_host_spawned(id) or is_member(WorldPeople.get_p(String((b.get("host", {}) as Dictionary).get("wp", ""))))):
			continue
		out.append(String(id))
	return out


## Av görevi listesinden artık avlanamayan (teslim edilmiş / heykelde / mühürde) canavarları çıkarır (eski kayıtlar dahil)
static func _fix_assign() -> void:
	var asg: Dictionary = D()["assign"]
	var bs = TailedBeasts.beasts()
	for key in asg.keys():
		var st = String((bs.get(String(asg[key]), {}) as Dictionary).get("state", ""))
		if not st in ["wild", "free", "host"]:
			asg.erase(key)


static func _hunt() -> void:
	var d = D()
	var sl: Array = d["slots"]
	_fix_assign()
	if not sealing().is_empty():
		return   # mühür töreni bütün üyeleri mağaraya bağlar (kanon): o sürerken ava çıkılmaz
	if Aging.clock() - float(d.get("hunt_t", -1e9)) < Aging.YEAR * HUNT_GAP:
		return   # bir avdan sonra takımlar yeni hedefi aylarca izler (kanon: av yıllara yayılır)
	var free = _free_beasts()
	var asg: Dictionary = d["assign"]
	for pair in range(1, 5):   # lider takımı ava çıkmaz (kanon: Pain ve Konan Ame'de kalır)
		var team = [String(sl[pair * 2]), String(sl[pair * 2 + 1])].filter(func(id): return _ok(id))
		if team.is_empty():
			continue
		var key = str(pair)
		var tgt = String(asg.get(key, ""))
		if tgt != "" and not tgt in free and ((TailedBeasts.spawned.has(tgt) and is_instance_valid(TailedBeasts.spawned[tgt])) or Missions.bingo_host_spawned(tgt)):
			continue   # hedef şu an sahnede canlı (yüklendi): atama korunur, bu tur soyut av yok
		if tgt == "" or not tgt in free:
			var open = free.filter(func(id): return not id in asg.values())
			if open.is_empty():
				asg.erase(key)
				continue
			tgt = String(open.pick_random())
			asg[key] = tgt
		var pw = 0.0
		for id in team:
			pw += float(WorldPeople.get_p(id)["level"])
		if randf() > 0.15:
			continue
		var names = " ve ".join(team.map(func(id): return String(WorldPeople.get_p(id)["name"])))
		var bn = TailedBeasts._bname(tgt)
		var chance := clampf((pw - 180.0) / 500.0, 0.05, 0.6)
		var ktier: int = LazyFx.g("AkatsukiPanel").tier()
		if ktier > 0:   # kasa kademesi: av ağı x1.5, kiralık ninjalar x1.75, kara pazar ağı x2
			chance = minf(0.85, chance * [1.0, 1.5, 1.75, 2.0][ktier])
		# Kage Zirvesi'nin "Akatsuki'ye karşı ortak cephe" kararı: cepheye katılan köyün jinchūriki'si korunur, av yarı yarıya zorlaşır
		var bh: Dictionary = (TailedBeasts.beasts().get(tgt, {}) as Dictionary).get("host", {})
		var fr: Dictionary = LazyFx.g("WorldRelations").D().get("akatsuki_front", {})
		if not bh.is_empty() and Aging.clock() < float(fr.get("until", 0.0)) and String(bh.get("village", "")) in fr.get("members", []):
			chance *= 0.5
		if randf() > chance:
			if randf() < 0.3:
				_news("Akatsuki'den %s, %s'nin peşinde; bu kez eli boş döndü." % [names, bn])
			continue
		capture(tgt, names, team)
		d["hunt_t"] = Aging.clock()
		asg.erase(key)
		return


## Canavar örgütün elinde: taşıyıcısı varsa sökülürken ölür; mağarada mühürleme başlar
static func capture(id: String, by_names: String, by_ids: Array = []) -> void:
	var b: Dictionary = TailedBeasts.beasts()[id]
	var bn = TailedBeasts._bname(id)
	if String(b.get("state", "")) == "host":
		var h: Dictionary = b["host"]
		var hw = WorldPeople.get_p(String(h.get("wp", "")))
		if not hw.is_empty() and WorldPeople.alive(hw):
			hw.erase("beast")
			WorldPeople._die(hw, "İçindeki %s Akatsuki tarafından söküldü" % bn)
		if h.get("rogue", false):
			Missions.remove_rogue_jinchuriki(id)
		LazyFx.g("BeastTransfer").on_extracted(h, bn)   # dost / kayıtlı köylü taşıyıcı da gerçekten ölür
		b.erase("host")
	b.erase("ctrl_by")
	b["state"] = "aka_seal"
	b["seal_end"] = Aging.clock() + SEAL_T
	b["seal_by"] = by_ids
	var asg: Dictionary = D()["assign"]
	for key in asg.keys():   # teslim edilen / yakalanan canavar hiçbir takımın av hedefi olarak kalmaz (oyuncunun takımı dahil)
		if String(asg[key]) == id:
			asg.erase(key)
	var n = sealed_n()   # durum zaten aka_seal: sayıma girmiş (eskiden +1 ile 2..10 sayıyordu)
	_news("Akatsuki %s'yi ele geçirdi (%s). Mağaralarında üç gün sürecek mühürleme başladı — örgütün elindeki %d. canavar." % [bn, by_names, n], n == 1 or n >= 6)


static func sealed_n() -> int:
	var n = 0
	var bs = TailedBeasts.beasts()
	for id in bs:
		if String(bs[id].get("state", "")) in ["mazo", "aka_seal"]:
			n += 1
	return n


## Heykele gerçekten girmiş (mühürü tamamlanmış) canavar sayısı: heykelin açık gözleri
static func mazo_n() -> int:
	var n = 0
	var bs = TailedBeasts.beasts()
	for id in bs:
		if String(bs[id].get("state", "")) == "mazo":
			n += 1
	return n


## Mühürlemesi süren canavarlar: [kimlik, kalan sn]
static func sealing() -> Array:
	var out = []
	var bs = TailedBeasts.beasts()
	for id in bs:
		if String(bs[id].get("state", "")) == "aka_seal":
			out.append([String(id), float(bs[id].get("seal_end", 0.0)) - Aging.clock()])
	return out


## Mührü bitiren lider kaydı (oyuncu liderse onun adına); yoksa boş
static func _seal_leader() -> Dictionary:
	if player_leads():
		return {"id": "player", "name": String(Game.profile.get("name", "")), "log": []}
	return leader()


## Süresi dolan mühür: canavar Gedō Mazō'da (On Kuyruk zincirine girer). Döner: gerçekten heykele geçen kimlikler
static func _seals() -> Array:
	var done: Array = []
	var l = _seal_leader()
	if l.is_empty():
		return done
	for s in sealing():
		if float(s[1]) <= 0.0:
			TailedBeasts.beasts()[s[0]].erase("seal_end")
			TailedBeasts.beasts()[s[0]].erase("seal_by")
			LazyFx.g("WorldJubi").D()["by"] = String(l["id"])
			LazyFx.g("WorldJubi")._into_mazo(l, String(s[0]))
			if String(TailedBeasts.beasts()[s[0]].get("state", "")) == "mazo":
				done.append(String(s[0]))
	return done


# ------------------------------------------------------------------ görünüş
## WorldPeople.arch_of: üye sahneye kızıl bulutlu pelerin ve çizik alın koruyucusuyla çıkar
static func dress(a: Dictionary, p: Dictionary) -> void:
	if not is_member(p):
		return
	var lk: Dictionary = a.get("look", {})
	# oyuncununkiyle aynı el yapımı Akatsuki seti: kişinin kendi seti (set_id) varsa pelerinin önüne geçiyor, üye pelerinsiz görünüyordu
	var keep = {}
	for k in ["hair", "hair_style", "gender", "skin", "eye", "age", "face_paint", "face_paint_col", "keep_hair", "own_hair", "face_id", "face_cut", "face_v", "years", "age_seed"]:
		if lk.has(k):
			keep[k] = lk[k]
	LazyFx.g("Gear").preview_set_look(lk, "set_akatsuki")
	lk.merge(keep, true)
	lk["set_id"] = "set_akatsuki"
	lk["outer_style"] = "org_pelerin"
	lk["outer"] = Color(0.13, 0.14, 0.26)
	lk["outer_pattern"] = 6
	lk["outer_accent"] = Color(0.72, 0.07, 0.14)
	lk["band_style"] = "slashed"
	a["look"] = lk
	a["faction"] = "akatsuki"
	a["akatsuki"] = slot_of(String(p["id"]))


# ================================================================== sahne: mağara kapısı, sınav, katılma, tören, baskın
static var recruiter: Enemy = null
static var _cleared := Vector3.INF
static var mate: Enemy = null
static var raid: Array = []
static var hunters: Array = []


static func _inside() -> String:
	return Interiors.inst.inside if Interiors.inst else ""


static func _spawn(p: Dictionary, at: Vector3, team: String, parent: Node = null) -> Enemy:
	var e = Enemy.new()
	e.setup(WorldPeople.arch_of(p))
	(parent if parent != null else Game.player.get_tree().current_scene).add_child(e)
	e.global_position = at
	e.home = at
	e.team = team
	e.set_meta("akatsuki", String(p.get("name", "")))   # Akatsuki teması (Main._music_state)
	return e


static func tick(dt: float) -> void:
	if Game.profile.is_empty() or Game.player == null or not Game.profile.has("aka"):
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.5
	if exists() and _cleared != cave_pos():   # mağaranın çevresinde ağaç çıkmaz (bitki örtüsü parçaları kurulmadan önce)
		_cleared = cave_pos()
		Roadside._add_clear(_cleared.x, -(_cleared.z - 15.0), 125.0)
	AkatsukiCave.sync()
	if not exists():
		return
	_beast_rule()
	var d = D()
	var fl: Dictionary = Exams.flags()
	if player_in() != bool(fl.get("akatsuki_member", false)):
		if player_in():
			fl["akatsuki_member"] = true
		else:   # eski kayıt (tek tıkla katılmış) ya da örgüt yeniden kuruldu: boş yüzük varsa onu takar
			var free = (d["slots"] as Array).find("", 1)
			if free >= 0 and not d.get("traitor", false):
				d["slots"][free] = "player"
				d["me"] = {"ring": free}
			else:
				fl["akatsuki_member"] = false
	if player_in():   # üyeler üye oyuncuya saldırmaz
		for f in Game.player.get_tree().get_nodes_in_group("fighters"):
			# liderliğe meydan okunan rakip hariç (2026-11-30: düello açılınca lider her karede tarafsıza dönüp geziniyordu)
			if f is Enemy and f != duel and f.team == "enemy" and int((f.arch as Dictionary).get("akatsuki", -1)) >= 0:
				f.team = "neutral"
	_invite_tick()
	_gate_tick()
	if is_instance_valid(mate) and not mate.is_dead() and player_in() and _inside() == "":
		Exams.follow_player([mate])   # ortak oyuncuyla yürür (takım arkadaşı takibiyle aynı sistem)
	_raid_tick()
	_come_tick()
	_duel_tick()


# ------------------------------------------------------------------ çağrı
## Örgütün yapısı (2026-12-14 kullanıcı): Akatsuki kuyruklu canavarları AVLAR — jinchūriki ya da bir canavarı emrine almış biri
## örgütte duramaz. Oyuncu: canavar içine mühürlenince / Mangekyō ile canavar bağlayınca doğrudan kovulur; NPC üyeler aynı kural.
static func player_beast() -> bool:
	return String(Game.profile.get("jinchuriki", "")) != "" or not (Game.profile.get("beast_ms", []) as Array).is_empty()


static func npc_beast(p: Dictionary) -> bool:
	return LazyFx.g("WorldAmbition").beast_of(p) != "" or not LazyFx.g("WorldAmbition").ctrl_of(p).is_empty()


static var _rule_t := 0.0
static func _beast_rule() -> void:
	_rule_t -= 0.5
	if _rule_t > 0.0:
		return
	_rule_t = 3.0
	var d0 = D()
	# Discord 2026-12-14: lider oyuncu (gözüyle canavar bağlamıştı) kendi örgütünden kovulup mağaraya giremedi. Kanon: Obito / Madara liderken
	# Kurama'yı Sharingan'la yönetti — lider bu kurala girmez. v0.610'da yanlışlıkla kovulan lider yerine döner.
	if String(d0.get("leader", "")) == "player" and slot_of("player") < 0:
		var sl0: Array = d0["slots"]
		if sl0.size() > 0 and String(sl0[0]) == "":
			sl0[0] = "player"
			d0["me"] = {"ring": 0}
			d0["traitor"] = false
			Exams.flags()["akatsuki_member"] = true
			for f in (Game.player.get_tree().get_nodes_in_group("fighters") if Game.player else []):
				if f is Enemy and int((f.arch as Dictionary).get("akatsuki", -1)) >= 0 and f.team == "enemy":
					f.team = "neutral"
			Hud.msg(LazyFx.g("Lang").t("Rei yüzüğü yeniden parmağında: örgütün lideri sensin."), Color(0.9, 0.4, 0.4), 6.0)
	if player_in() and player_beast() and String(d0.get("leader", "")) != "player":
		var why = "içinde kuyruklu bir canavar taşıyorsun" if String(Game.profile.get("jinchuriki", "")) != "" else "gözlerinle bir kuyruklu canavarı emrine aldın"
		leave()
		Hud.banner("AKATSUKİ'DEN KOVULDUN", LazyFx.g("Lang").t("Lider yüzüğünü geri istedi: %s. Artık sen de avlanacak canavarlardan birisin.") % LazyFx.g("Lang").t(why), Color(0.85, 0.15, 0.15))
		LazyFx.g("Journal").add("Akatsuki beni kovdu: canavar taşıyan örgütte duramazmış. Artık av benim.", "milestone")
	var lid = String(D().get("leader", ""))
	for p in members():
		if String(p["id"]) != lid and npc_beast(p):
			expel(String(p["id"]))


static func can_invite() -> bool:
	if not exists() or player_in() or D().get("traitor", false) or String((D()["me"] as Dictionary).get("test", "")) != "":
		return false
	if player_beast():
		return false   # jinchūriki / canavar sahibi örgüte alınmaz
	# bütün yüzükler doluysa da çağırırlar: en zayıf üyeyle yüzüğü için dövüşülür (eskiden örgüt dolunca davet bir daha hiç gelmiyordu)
	return Orgs.is_rogue() and Orgs.rogue_rank() >= INVITE_RANK and ((D()["slots"] as Array).find("", 1) >= 0 or not _weakest().is_empty())


const INVITE_RANK := 2   # «Tehaisha» (900 şöhret); 2000 şöhrette kimse görmüyordu (2026-12-19 Discord: "davet gelmiyor")


static func _weakest() -> Dictionary:
	var ms = members().filter(func(q): return String(q["id"]) != String(D()["leader"]))
	ms.sort_custom(func(a, b): return int(a["level"]) < int(b["level"]))
	return ms[0] if not ms.is_empty() else {}


## Davet neden yok (simsar söyler; eskiden seçenek sessizce çıkmıyordu)
static func why_not() -> String:
	if not exists():
		return Lang.t("örgüt daha kurulmadı")
	if D().get("traitor", false):
		return Lang.t("yüzüğünü bırakan haini geri almazlar")
	if player_beast():
		return Lang.t("kuyruklu canavar taşıyanı ya da bağlayanı almazlar, avlarlar")
	if Orgs.rogue_rank() < INVITE_RANK:
		return Lang.t("%d şöhrette seni fark ederler (şimdi %d)") % [int(Orgs.ROGUE_RANKS[INVITE_RANK][0]), Orgs.infamy()]
	return ""


## Davet oyuncunun ayağına gelir: sığınağa gidip simsarı bulmak gerekmez. Dövüşte / görevde / pencere açıkken beklenir;
## kabul edilmezse bir oyun yılı sonra yeniden sorulur
static func _invite_tick() -> void:
	if not can_invite() or Game.paused or Missions.quiet() or not _inside() in ["", "rogue_hideout"] or Hud.dialog_open():
		return
	var d = D()
	if d.has("inv_t") and Aging.clock() - float(d["inv_t"]) < Aging.YEAR:
		return
	var pl = Game.player
	if pl.is_dead() or float(pl.input_locked) > 0.0 or (_inside() == "" and pl.global_position.y - Game.jutsu_floor_at(pl.global_position).y > 1.0) or Combat.nearest_enemy(pl, 45.0) != null:
		return
	d["inv_t"] = Aging.clock()
	Sfx.play("th_crow", pl.global_position, 1.0)
	invite_dialog(true)


## Yüzük sınavda kazanıldı: boş yüzük yoksa sınayanın yüzüğü boşalır
static func _vacate(me: Dictionary) -> void:
	var sl: Array = D()["slots"]
	var i := slot_of(String(me.get("by", "")))
	if sl.find("", 1) >= 0 or i <= 0:
		return
	var q: Dictionary = WorldPeople.get_p(String(me["by"]))
	sl[i] = ""
	(D()["assign"] as Dictionary).erase(str(i / 2))
	if not q.is_empty():
		WorldPeople.log_event(q, "Akatsuki yüzüğünü bir sınavda kaybetti")
		_news(Lang.t("%s yüzüğünü sınavda kaybetti; Akatsuki'den ayrıldı.") % String(q["name"]))


## Sınava çağrılan / sınavı geçen oyuncunun yüzüğü bir oyun yılı başkasına verilmez
static func _ring_held() -> bool:
	var me: Dictionary = D()["me"]
	return String(me.get("test", "")) != "" and not player_in() and Aging.clock() - float(me.get("t", -1e9)) < Aging.YEAR


## Sınavı geçmiş (ya da bariyeri kırmış) kaçağın yüzük takma hakkı hâlâ geçerli mi: "" = geçerli, değilse sebep (oyuncuya).
## Kalıcı üyelik şartları ödülden ÖNCE: hain değil, canavar taşımıyor / gözüyle bağlamamış, kaçak, boş yüzük var.
static func _accept_why() -> String:
	if not exists() or player_in():
		return "Örgüt yok."
	if D().get("traitor", false):
		return "Yüzüğünü bir kez çıkardın. Akatsuki hainleri geri almaz; onları avlar."
	if String(Game.profile.get("jinchuriki", "")) != "":
		return "İçinde kuyruklu bir canavar taşıyorsun. Akatsuki canavar taşıyanı üye yapmaz; onu avlar."
	if not (Game.profile.get("beast_ms", []) as Array).is_empty():
		return "Gözlerinle bir kuyruklu canavarı emrine almışsın. Canavar bağlayan örgütte duramaz; önce o bağ kopmalı."
	if not Orgs.is_rogue():
		return "Köyünün alın koruyucusunu hâlâ taşıyorsun. Yüzük yalnız köyünü bırakmış kaçağa verilir."
	if (D()["slots"] as Array).find("", 1) < 0 and slot_of(String((D()["me"] as Dictionary).get("by", ""))) <= 0:   # dolu: sınayanın yüzüğü için dövüşülür
		return "Sahipsiz yüzük kalmadı."
	return ""


## Eski sınav daveti ("go" / "pass") artık geçerli değilse siler; döner: sebep ("" = dokunulmadı)
static func _drop_stale_invite() -> String:
	if not exists() or player_in():
		return ""
	var me: Dictionary = D()["me"]
	if not String(me.get("test", "")) in ["go", "pass"]:
		return ""
	var why := _accept_why()
	if why != "":
		me.erase("test")
		me.erase("by")
	return why


## Yeni üyeyi, ortağı olacak kişi karşılar (kanon); o yoksa lider dışındaki en güçlü üye
static func _recruiter_p() -> Dictionary:
	var sl: Array = D()["slots"]
	var free = sl.find("", 1)
	if free < 0:
		return _weakest()   # yer yok: en zayıf üye yüzüğünü ortaya koyar
	if free >= 0 and (free ^ 1) != 0 and _ok(String(sl[free ^ 1])):
		return WorldPeople.get_p(String(sl[free ^ 1]))
	var ms = members().filter(func(q): return String(q["id"]) != String(D()["leader"]))
	if ms.is_empty():
		return leader()
	ms.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	return ms[0]


static func _mark() -> void:
	var c = AkatsukiCave.gate_pos() if is_instance_valid(AkatsukiCave.ext) else cave_pos() + Vector3(0, 0, 20.0)
	Game.profile["waypoint"] = [c.x, c.y, c.z, "Akatsuki mağarası", MARK_ID]
	Game.profile["track"] = "waypoint"


## Mağara işareti mi (sabit kimlik; eski kayıtlarda yazı: "Akatsuki mağarası" / "Akatsuki Mağarası" / çevrilmiş "Akatsuki: mühürlü kaya")
static func is_cave_mark(wp) -> bool:
	if not wp is Array or (wp as Array).size() < 4:
		return false
	if (wp as Array).size() >= 5:
		return String(wp[4]) == MARK_ID
	var L = LazyFx.g("Lang")
	return String(wp[3]) in ["Akatsuki mağarası", "Akatsuki Mağarası", "Akatsuki: mühürlü kaya", L.t("Akatsuki Mağarası"), L.t("Akatsuki: mühürlü kaya")]


## Simsar aracılığıyla gelen çağrı (Orgs simsar penceresi)
static func invite_dialog(crow := false) -> void:
	var l = leader()
	var r = _recruiter_p()
	if l.is_empty() or r.is_empty():
		return
	var full_now: bool = (D()["slots"] as Array).find("", 1) < 0
	var acts := [
		{"label": "Gideceğim", "tip": "Haritada mağara işaretlenir. Kapıda dövüşle sınanırsın.", "cb": func():
			D()["me"] = {"test": "go", "by": String(r["id"]), "t": Aging.clock()}
			_mark()
			Hud.msg("Akatsuki mağarası haritada işaretlendi.", Color(0.9, 0.4, 0.4))},
		{"label": "İlgilenmiyorum", "cb": func(): pass}]
	if crow:
		Hud.dialog(Lang.t("Kızıl gözlü karga"), Lang.t("Bir karga omzuna konuyor; bacağında kızıl bulutlu bir not var:\n\n\"Adını duyduk. Başımızda %s var. %s seni mağaramızın önünde, torii'nin altında bekleyecek. Gelirsen sınanırsın.\"") % [String(l["name"]), String(r["name"])] \
			+ (("\n\n" + Lang.t("On yüzüğün onu da dolu: %s'yi yenersen onun yüzüğünü alırsın.") % String(r["name"])) if full_now else ""), acts)
		return
	if full_now:
		Hud.dialog("Yeraltı Simsarı", Lang.t("Simsar sesini alçaltıyor: \"Kızıl bulutlular seni soruyor. Başlarında %s var. On yüzüğün onu da dolu; ama %s yüzüğünü ortaya koydu. Mağaralarının önünde onu yenersen yüzük senin.\"") % [String(l["name"]), String(r["name"])], acts)
		return
	Hud.dialog("Yeraltı Simsarı", "Simsar sesini alçaltıyor: \"Kızıl bulutlular seni soruyor. Başlarında %s var; şu an %d kişiler ve bir yüzükleri sahipsiz. Seni görmek isteyen %s. Ateş ile Rüzgâr ülkeleri arasındaki mağaralarının önünde, torii'nin altında bekleyecek. Gidersen sınanırsın; gitmezsen uzun süre sormazlar.\"" % [String(l["name"]), members().size(), String(r["name"])], acts)


static func _gate_tick() -> void:
	var d = D()
	var me: Dictionary = d["me"]
	var st = String(me.get("test", ""))
	var out = _inside() == "" and is_instance_valid(AkatsukiCave.ext)
	var gp = AkatsukiCave.gate_pos() if out else Vector3.ZERO
	var near = out and Game.player.global_position.distance_to(gp) < 260.0
	if st == "go" or st == "duel":
		if not _ok(String(me.get("by", ""))):
			var r = _recruiter_p()
			if st == "duel" or r.is_empty():   # sınayan dövüşte öldü: yüzüğü boşaldı, yer senin
				me["test"] = "pass"
				Hud.banner("AKATSUKI", "Seni sınayan öldü. Mağaranın kapısı sana açık; içeride lider bekliyor.", Color(0.85, 0.15, 0.18))
				return
			me["by"] = String(r["id"])
		if near and not is_instance_valid(recruiter):
			if st == "duel":
				me["test"] = "go"
			recruiter = _spawn(WorldPeople.get_p(String(me["by"])), Missions.open_ground(gp + Vector3(3.0, 0, 2.0), 12.0), "neutral")
		elif st == "duel" and is_instance_valid(recruiter) and (not near or Game.player.is_dead() or Game.player.hp <= maxf(1.5, Game.player.max_hp * 0.04)):
			# sınavı kaybettin / bıraktın: sınayan durur, sonra yeniden denenebilir (eskiden tek atıp öldürüyor, sınav "dövüşte" kilitleniyordu)
			recruiter.team = "neutral"
			recruiter.target = null
			recruiter.hp = recruiter.max_hp
			recruiter.remove_meta("duel_rival")
			me["test"] = "go"
			if near and not Game.player.is_dead():
				Hud.dialog("%s — Akatsuki" % String(recruiter.arch.get("name", "")), "Dövüşü kesip sana tepeden bakıyor: \"Bu kadar mı? Yüzük ağırdır. Güçlenince yine gel; burada bekliyor olacağım.\"", [])
		elif st == "duel" and is_instance_valid(recruiter) and recruiter.hp <= recruiter.max_hp * 0.5:
			recruiter.team = "neutral"
			recruiter.remove_meta("duel_rival")
			recruiter.hp = recruiter.max_hp
			me["test"] = "pass"
			me["t"] = Aging.clock()
			_vacate(me)
			Hud.dialog("%s — Akatsuki" % String(recruiter.arch.get("name", "")), "Elini kaldırıp dövüşü kesiyor: \"Yeter. Yüzüğü taşıyabilirsin. İçeri gir; lider seni bekliyor.\"", [])
	# ortak değişti / oyuncu ayrıldı: sahnedeki eski ortak (ve panonun aynı kişiye tuttuğu ref) temizlenir — kimlikle eşleşir
	if is_instance_valid(mate) and not mate.is_dead() and (not player_in() or String(mate.get_meta("aka_pid", "")) != partner_of("player")):
		if LazyFx.g("AkatsukiPanel").mate == mate:
			LazyFx.g("AkatsukiPanel").mate = null
		mate.queue_free()
		mate = null
	# üye oyuncunun ortağı: av görevi varken torii'nin altında bekler, oyuncuyla yola çıkar
	if player_in() and near and not is_instance_valid(mate) and (d["assign"] as Dictionary).has(str(slot_of("player") / 2)):
		var pid = partner_of("player")
		if _ok(pid):
			var pm = LazyFx.g("AkatsukiPanel").mate
			if is_instance_valid(pm) and String(pm.get_meta("aka_pid", "")) == pid:   # panodan takıma alınmış ortak zaten yanında: ikinci kopya yok
				return
			mate = Kage._real_ninja(WorldPeople.get_p(pid), "player")
			var tpid: String = pid
			mate.set_meta("aka_pid", tpid)
			mate.set_meta("on_talk", func(_n): LazyFx.g("AkatsukiPanel").talk_member(tpid))
			mate.set_meta("talk_face", true)
			Game.player.get_tree().current_scene.add_child(mate)
			var q = Missions.open_ground(gp + Vector3(-3.0, 0, 2.0), 12.0)
			mate.global_position = q
			mate.home = q
			Hud.msg("Ortağın %s torii'nin altında seni bekliyor." % String(mate.arch.get("name", "")), Color(0.9, 0.4, 0.4))


## Haritadaki eski "Kızıl Bulut Sığınağı" (taş kapı): içi boş; örgüt mağarada toplanır (2026-11-30 Discord: "Akatsuki üyesiyim,
## kızıl bulut sığınağına giremiyorum, kaya nerede?"). Kapı açıklama verir; üyeye / sınavdakine gerçek mağarayı işaretler.
static func old_hideout() -> void:
	var L = LazyFx.g("Lang")
	if not exists():
		Hud.dialog(L.t("Mühürlü taş kapı"), L.t("Kapı içeriden mühürlenmiş, kızıl şerit solmuş. Burada artık kimse yok."), [])
		return
	_drop_stale_invite()
	var known: bool = player_in() or String((D()["me"] as Dictionary).get("test", "")) != ""
	if player_in() or String((D()["me"] as Dictionary).get("test", "")) == "pass":
		# üye için bu kapı da mağaranın gizli girişi: içeri girer (dışarı çıkınca yine bu kapının önüne)
		for it in Interact.items:
			if String(it.get("kind", "")) == "hideout" and Game.player and (it["pos"] as Vector3).distance_to(Game.player.global_position) < 12.0:
				if Interiors.inst:
					Interiors.inst.enter({"pos": it["pos"], "out": (it["pos"] as Vector3) + Vector3(0, 0, 2.0), "room": "akatsuki_cave", "kind": "enter"})
				return
	if known:
		var c: Vector3 = cave_pos() + Vector3(0, 0, 20.0)
		Game.profile["waypoint"] = [c.x, c.y, c.z, L.t("Akatsuki Mağarası"), MARK_ID]
		Game.profile["track"] = "waypoint"
		Hud.dialog(L.t("Mühürlü taş kapı"), L.t("Örgütün eski sığınağı; içi boşaltılmış. Akatsuki artık Nehir Ülkesi'ndeki mağarada, mühürlü kayanın ardında toplanıyor. Yeri haritada işaretlendi."), [])
	else:
		Hud.dialog(L.t("Mühürlü taş kapı"), L.t("Kızıl bulut işaretli kapı içeriden mühürlenmiş. Kimin sığınağıysa çoktan taşınmış; izleri sürmek için önce onların seni bulması gerek."), [])


## Kaya kapı ([F]): üyeye / sınavı geçene / bariyeri kırana açılır
static func gate(it: Dictionary) -> void:
	var me: Dictionary = D()["me"]
	var stale := _drop_stale_invite()   # eski sınav sonucu geçersizse (hain / canavar / köye döndü / yüzük yok) silinir
	var st = String(me.get("test", ""))
	# yüzük takılmadan içeri girilmez (2026-11-30 kullanıcı: "Akatsuki'ye kabul edilmeden mağarasına girebiliyoruz"):
	# sınavı geçen kaçak (dövüş ya da dört etiketi söküp bariyeri düşürmek) liderin gölgesiyle kayanın önünde konuşur, yüzüğü
	# orada takar; ancak sonra girer. Köyüne bağlı ninja bariyeri kırarsa içeri baskına girer (av ekibi kanonu).
	if not player_in() and _accept_why() == "" and (st == "pass" or AkatsukiCave.broken):
		me["test"] = "pass"
		if AkatsukiCave.broken:   # davet geçerli ama bariyer de düştü: yüzük ya da baskın, ayrı seçim
			Hud.dialog(Lang.t("Mühürlü Kaya"), Lang.t("Bariyer düştü, kaya kapı açık. Liderin gölgesi kayanın önünde seni bekliyor; istersen yüzüğü takmadan içeri baskına da girebilirsin."), [
				{"label": "Lidere seslen", "cb": leader_dialog},
				{"label": "Baskın: içeri gir", "tip": "Yüzük daveti geri çevrilir; içeridekiler seni düşman sayar.", "cb": func():
					(D()["me"] as Dictionary).erase("test")
					if Interiors.inst:
						Interiors.inst.enter({"pos": it["pos"], "out": (it["pos"] as Vector3) + Vector3(0, 0, 7.0), "room": "akatsuki_cave", "kind": "enter"})},
				{"label": "Vazgeç", "cb": func(): pass}])
		else:
			leader_dialog()
		return
	if stale != "" and not player_in() and not AkatsukiCave.broken:
		Hud.dialog(Lang.t("Mühürlü Kaya"), Lang.t("Kaya kıpırdamıyor; davet artık geçerli değil: %s") % Lang.t(stale), [])
		return
	if player_in() or AkatsukiCave.broken:
		if Interiors.inst:
			Interiors.inst.enter({"pos": it["pos"], "out": (it["pos"] as Vector3) + Vector3(0, 0, 7.0), "room": "akatsuki_cave", "kind": "enter"})
	elif st == "go" and is_instance_valid(recruiter):
		Hud.dialog("%s — Akatsuki" % String(recruiter.arch.get("name", "")), "Kızıl bulutlu pelerinli ninja torii'nin altından sana bakıyor: \"Lider seni istiyor. Ben henüz ikna olmadım. Bu kayanın ardına yalnız yüzük taşıyanlar geçer; taşıyabilecek misin, göreceğiz.\"", [
			{"label": "Dövüş", "tip": "Onu canının yarısına indirirsen sınavı geçersin.", "cb": func():
				if is_instance_valid(recruiter):
					recruiter.team = "enemy"
					recruiter.set_meta("duel_rival", true)   # sınav: seni öldürmez (dostça düello kuralı), canın dibe inerse sınav biter
					me["test"] = "duel"
					Hud.banner("SINAV", "%s seni sınıyor" % String(recruiter.arch.get("name", "")), Color(0.85, 0.15, 0.18))},
			{"label": "Henüz değil", "cb": func(): pass}])
	elif st == "duel":
		Hud.msg("Önce sınavı bitir.", Color(0.9, 0.4, 0.4))
	else:
		Hud.dialog("Mühürlü Kaya", "Dev bir kaya mağaranın ağzını tıkıyor; üstündeki 禁 etiketi chakrayla yanıyor: Gofū Kekkai. Kaya itmekle kıpırdamıyor.\n\nBu bariyer beş etiketle kurulur: biri burada, dördü çevredeki kayalarda. Dışarıdaki dördü birlikte sökülmeden kapıdaki düşmez.", [])


# ------------------------------------------------------------------ içerisi
## AkatsukiCave._dress bitince çağırır
static func inside_built(I: Interiors) -> void:
	raid = []
	if D().has("extracting") and not LazyFx.g("AkaExtract").running:
		# sahne yarıda kalmış (oyun kapandı / yüklendi): eski işaret baskını sonsuza dek kapatıyordu (2026-12-16 Discord: mağaraya
		# girdim, ne üyeler geldi ne canavarı kurtarabildim)
		D().erase("extracting")
	if D().has("extracting"):
		return   # çıkarma sahnesi (AkaExtract): baskın / mühür bozma yok, tören sahnede oynar
	_drop_stale_invite()
	var me: Dictionary = D()["me"]
	if player_in() or String(me.get("test", "")) == "pass":
		I.act(0, AkatsukiCave.STATUE_D - 48.0, 8.0, "aka_leader", "[F] Lidere seslen")
		if player_in():
			I.act(12.0, AkatsukiCave.STATUE_D - 56.0, 3.0, "aka_panel", "[F] Akatsuki panosu (üyeler, kasa, Bingo Kitabı)")
		if not player_in():
			leader_dialog()
		return
	# baskın (bariyeri kıran yabancı): mühür sürüyorsa canavarı getiren takım bedenen buradadır (ötekiler yalnız gölge)
	var ids = []
	var bs = TailedBeasts.beasts()
	for s in sealing():
		for id in bs[s[0]].get("seal_by", []):
			if _ok(String(id)) and not id in ids:
				ids.append(String(id))
	var k = 0
	for id in ids:
		raid.append(_spawn(WorldPeople.get_p(id), I.L(-6.0 + k * 12.0, 0.1, AkatsukiCave.STATUE_D - 52.0), "enemy", I.room))
		k += 1
	if not raid.is_empty():
		Hud.banner("AKATSUKI", "Mühür töreni sürüyor. Canavarı getirenler seni karşılıyor; onları durdurursan tören bozulur.", Color(0.85, 0.15, 0.18))
	elif not sealing().is_empty():
		_break_seal()
	else:
		Hud.msg("Salon boş. Heykelin açık gözleri: %d." % mazo_n(), Color(0.8, 0.75, 0.9))


static func _raid_tick() -> void:
	if raid.is_empty() or _inside() != "akatsuki_cave":
		raid = []
		return
	raid = raid.filter(func(e): return is_instance_valid(e) and not e.is_dead())
	if raid.is_empty():
		_break_seal()


## Tören bozuldu: yarım kalan canavar heykelden kurtulur
static func _break_seal() -> void:
	var bs = TailedBeasts.beasts()
	var names = []
	sealing_was = []
	for s in sealing():
		sealing_was.append(String(s[0]))
		bs[s[0]]["state"] = "wild"
		bs[s[0]].erase("seal_end")
		bs[s[0]].erase("seal_by")
		names.append(TailedBeasts._bname(String(s[0])))
	AkatsukiCave.seal_fx_off()
	if not names.is_empty():
		_news("Akatsuki'nin mağarası basıldı ve mühür töreni bozuldu: %s heykelden kurtulup inine döndü." % ", ".join(names), true)
	# 2026-12-17 Discord: baskını yapan (köylü ya da Akatsuki dışı kaçak) yarıda kalan canavarı kendine de alabilsin:
	# tören bozulunca canavar bitkin; canavar mühürü biliyorsan kendi kabına mühürlersin, yoksa inine döner
	if not player_in() and _inside() == "akatsuki_cave":
		var freed: Array = []
		for s in sealing_was:
			freed.append(String(s))
		_raid_offer(freed)


static var sealing_was: Array = []


## Kurtulan canavarlar için sırayla seçim: kendi kabına mühürle / serbest bırak
static func _raid_offer(ids: Array) -> void:
	if ids.is_empty():
		return
	var id := String(ids[0])
	var rest := ids.slice(1)
	var TB = TailedBeasts
	var bn := String(TB._bname(id))
	var can: bool = LazyFx.g("BeastTransfer").can_seal_beast()
	var num := int(LazyFx.g("BeastModels").INFO.get(id, {}).get("num", 1))
	var cost := 40.0 + 12.0 * float(num)
	var opts: Array = []
	if can and Game.player and Game.player.chakra >= cost:
		opts.append({"label": "Kendi kabına mühürle", "tip": "Heykelden yarı çekilmiş canavar bitkin: mühür kabına hapsedersin, sonra Tab > Kuyruklu Canavarlar'dan içine aktarabilirsin.", "cb": func():
			Game.player.chakra -= cost
			TB.beasts()[id]["state"] = "sealed_jar"
			Sfx.play("seal", Game.player.global_position, 0.6)
			Orgs.add_infamy(150)   # Akatsuki'nin avını çaldın: örgüt bunu unutmaz
			Hud.banner("MÜHÜRLENDİ", "%s Akatsuki'nin elinden alındı ve senin kabına mühürlendi." % bn, Color(1, 0.8, 0.4))
			_news("%s Akatsuki'nin mühür törenini bozdu ve %s'yi kendi kabına mühürledi." % [String(Game.profile.get("name", "Biri")), bn], true)
			_raid_offer(rest)})
	opts.append({"label": "Serbest bırak", "tip": "Canavar inine döner.", "cb": func(): _raid_offer(rest)})
	var body := Lang.t("Tören yarıda kaldı: canavar heykelden kopup bitkin hâlde salonda.")
	if not can:
		body += "\n\n" + Lang.t("Kabına mühürlemek için bir canavar mühürleme tekniği gerekir (Shiki Fūjin, Shishō Fūin, Hakke no Fūin Shiki, Bijū Fūin, Genryū Kyū Fūjin ya da Uzumaki mühürleri).")
	elif Game.player and Game.player.chakra < cost:
		body += "\n\n" + Lang.t("Mühürlemek için %d chakra gerekli.") % int(cost)
	Hud.dialog("%s — Mühürleme" % bn, body, opts)


static func _join() -> void:
	var d = D()
	if player_in():
		return   # aynı pencereden ikinci tık: yüzük ve kötü şöhret bir kabulde bir kez
	# yüzük takılırken kabul hakkı yeniden denetlenir (ayrılan hain / canavar taşıyan / köye dönen / sınavı olmayan alamaz)
	var why := _accept_why()
	if why == "" and String((d["me"] as Dictionary).get("test", "")) != "pass":
		why = "Önce sınanman gerek."
	if why != "":
		_drop_stale_invite()
		Hud.msg(Lang.t(why), Color(0.9, 0.4, 0.4))
		return
	var sl: Array = d["slots"]
	# ortağı olan boş yüzük önce (Discord 2026-11-29: "katıldım ama ortak gelmedi" — ilk boş yüzüğün eşi de boştu)
	var free := -1
	for i in range(1, sl.size()):
		if String(sl[i]) == "" and (i ^ 1) < sl.size() and _ok(String(sl[i ^ 1])):
			free = i
			break
	if free < 0:
		free = sl.find("", 1)
	if free < 0:
		_vacate(d["me"])
		free = sl.find("", 1)
	if free < 0:
		Hud.msg("Sahipsiz yüzük kalmadı.", Color(0.9, 0.4, 0.4))
		return
	sl[free] = "player"
	d["me"] = {"ring": free}
	d.erase("traitor")
	Exams.flags()["akatsuki_member"] = true
	LazyFx.g("Gear").grant(Game.profile, "set_akatsuki", "set")
	LazyFx.g("Gear").apply_look(Game.profile)
	Game.player.rebuild_model()
	Orgs.add_infamy(300)
	if partner_of("player") == "":
		_recruit()   # eşi boş yüzük: ortak hemen gelir (dünyanın alım sırasını beklemez)
	var pid = partner_of("player")
	var pn = String(WorldPeople.get_p(pid)["name"]) if _ok(pid) else ""
	Hud.banner("AKATSUKI", "%s yüzüğü artık senin. %s" % [ring(free), ("Ortağın: %s." % pn) if pn != "" else "Ortağın henüz yok; yüzüğü sahipsiz."], Color(0.85, 0.15, 0.18))
	_news("%s Akatsuki'ye katıldı ve %s yüzüğünü taktı." % [String(Game.profile.get("name", "Bir kaçak")), ring(free)])
	if Game.profile.has("waypoint") and is_cave_mark(Game.profile["waypoint"]):   # yalnız mağara işareti; oyuncunun başka işareti kalır
		Game.profile.erase("waypoint")
		Game.profile["track"] = ""
	Game.save_game()


## Liderin gölgesiyle konuşma (heykelin önünde [F])
static func leader_dialog() -> void:
	var d = D()
	if player_leads():
		boss_dialog()
		return
	var l = leader()
	if l.is_empty():
		return
	var ln = String(l["name"])
	if not player_in():
		# yüzük teklifi yalnız geçerli kabulde (2026-12 inceleme: mağarada ayrılan aynı heykelde yeniden yüzük alıyordu)
		var why := _accept_why()
		if why == "" and String((d["me"] as Dictionary).get("test", "")) != "pass":
			why = "Önce sınanman gerek."
		if why != "":
			_drop_stale_invite()
			Hud.dialog(Lang.t("%s — Akatsuki'nin lideri") % ln, Lang.t("Liderin gölgesi sana soğuk soğuk bakıyor: \"%s\"") % Lang.t(why), [])
			return
		Hud.dialog("%s — Akatsuki'nin lideri" % ln, "Kayanın önünde liderin gölgesi beliriyor: \"Sınandın ve geçtin. Akatsuki'de herkes bir yüzük taşır, bir ortakla yürür. Yüzüğü takan geri çıkaramaz: ayrılan haindir ve peşine düşülür.\"", [
			{"label": "Yüzüğü tak", "cb": _join},
			{"label": "Vazgeç ve çık", "cb": func(): pass}])
		return
	_fix_assign()   # teslim edilmiş / heykeldeki canavar av görevi olarak kalmaz (eski kayıtlar)
	var opts = []
	var seal = sealing()
	for id in TailedBeasts.jarred():
		var bid = String(id)
		opts.append({"label": "Teslim et: %s" % TailedBeasts._bname(bid), "tip": "Kaptaki canavar heykelin önüne bırakılır; mühür töreni başlar.", "cb": func():
			capture(bid, String(Game.profile.get("name", "Sen")), ["player"])
			d["funds"] = int(d["funds"]) + 20000
			if Interiors.inst and _inside() == "akatsuki_cave":
				AkatsukiCave.gather(Interiors.inst)})
	if not seal.is_empty():
		opts.append({"label": "Mühür törenine katıl", "tip": "Genryū Kyū Fūjin: bütün üyeler toplanır, tören bitene dek mağaradan çıkılmaz (dünyada zaman geçer).", "cb": ritual})
	elif String(d["phase"]) == "biju":
		var key = str(slot_of("player") / 2)
		var cur = String((d["assign"] as Dictionary).get(key, ""))
		opts.append({"label": "Av görevi iste" if cur == "" else "Avım neredeydi? (%s)" % TailedBeasts._bname(cur), "tip": "Takımına bir canavar düşer. Onu yen, mühür kabına al ve buraya getir.", "cb": func():
			var free = _free_beasts().filter(func(id): return not id in (d["assign"] as Dictionary).values())
			var tgt = cur if cur != "" else (String(free.pick_random()) if not free.is_empty() else "")
			if tgt == "":
				Hud.msg("%s: \"Şu an boşta canavar yok. Bekle.\"" % ln, Color(0.9, 0.4, 0.4))
				return
			d["assign"][key] = tgt
			var lp = Game.from_map(TailedBeasts.LAIRS[tgt])
			var wl: Vector3 = TailedBeasts.where_is(tgt)
			if wl != Vector3.INF:
				lp = wl
			Game.profile["waypoint"] = [lp.x, Game.ground_height(lp.x, lp.z), lp.z, "Av: %s" % TailedBeasts._bname(tgt), "beast:" + tgt]   # ok canavarın şimdiki yerini izler
			Game.profile["track"] = "waypoint"
			var pid = partner_of("player")
			Hud.msg("%s: \"%s senin. %s\"" % [ln, TailedBeasts._bname(tgt), ("Ortağın %s kapıda bekliyor." % String(WorldPeople.get_p(pid)["name"])) if _ok(pid) else "Ortağın yok; yalnız gideceksin."], Color(0.9, 0.4, 0.4))})
	else:
		opts.append({"label": "Şimdi ne yapıyoruz?", "cb": func():
			Hud.msg("%s: \"Önce para. Bingo Kitabı'ndaki ödüllü başlar kasamızı doldurur. Canavarların sırası sonra gelecek.\" (Kasa: %d Ryō)" % [ln, int(d["funds"])], Color(0.9, 0.4, 0.4))})
	var need_lv := int(int(l["level"]) * 0.8)
	if int(Game.profile.get("level", 1)) >= need_lv:
		opts.append({"label": "Liderliğe meydan oku", "tip": "Akatsuki'yi yalnız Rinnegan sahibi yönetir. Rinnegan'ın varsa lideri yenersen yüzükler sana bağlanır.", "cb": func(): _challenge()})
	else:   # seçenek gizlenmez: gereken güç görünür, seçilince yalnız açıklar
		opts.append({"label": Lang.t("Liderliğe meydan oku (Güç %d gerekli)") % need_lv, "tip": "Lider seni ancak gücün onunkine yaklaşınca ciddiye alır.", "cb": func():
			Hud.msg(Lang.t("%s: \"Önce güçlen. Güç %d olmadan bu yüzüklere el uzatma.\"") % [ln, need_lv], Color(0.9, 0.4, 0.4))})
	opts.append({"label": "Örgütten ayrıl", "tip": "Yüzüğü bırakan haindir: üyeler seni gördüğü yerde saldırır, peşine takım yollanır.", "cb": func():
		Hud.dialog("%s — Akatsuki'nin lideri" % ln, "\"Akatsuki'den ayrılan olmaz. Yalnız hainler olur.\"", [{"label": "Yüzüğü çıkar", "cb": leave}, {"label": "Kalıyorum", "cb": func(): pass}])})
	Hud.dialog("%s — Akatsuki'nin lideri" % ln, "Gölge konuşuyor: \"%s.\"\n\nHeykeldeki canavar: %d / 9    Kasa: %d Ryō    Üye: %d" % ["Canavarları topluyoruz" if String(d["phase"]) == "biju" else "Örgüt güç ve para topluyor", sealed_n(), int(d["funds"]), members().size() + 1], opts)


static func leave() -> void:
	var d = D()
	var i = slot_of("player")
	if i >= 0:
		d["slots"][i] = ""
		(d["assign"] as Dictionary).erase(str(i / 2))
	d["me"] = {}
	d["traitor"] = true
	Exams.flags()["akatsuki_member"] = false
	_end_duel()   # süren liderlik düellosu ayrılınca biter (sonucu artık liderlik vermez)
	# mağaradaysan heykelin / panonun [F]'si üyeliğe göre yenilenir: hain aynı heykelde yüzük ya da pano bulmaz
	if _inside() == "akatsuki_cave":
		for arr in [Interact.items, Interiors.inst.items]:
			for k in range((arr as Array).size() - 1, -1, -1):
				if String((arr[k] as Dictionary).get("kind", "")) in ["aka_leader", "aka_panel"]:
					(arr as Array).remove_at(k)
	for f in Game.player.get_tree().get_nodes_in_group("fighters"):
		if f is Enemy and int((f.arch as Dictionary).get("akatsuki", -1)) >= 0 and f.team != "enemy":
			f.team = "enemy"
	_news("%s Akatsuki'ye sırt çevirdi. Örgüt hainin peşinde." % String(Game.profile.get("name", "Bir üye")), true)
	Game.save_game()


## Mühür töreni: üyeler parmak uçlarında toplanır, dokuz ejder canavarı heykele çeker; tören bitene dek zaman geçer
static var _ritual_on := false   # tören kilidi: ikinci çağrı (pano + lider penceresi) ikinci ödeme / ikinci saat ilerletmesi yapmaz
static var _ritual_pr: Dictionary = {}   # kilidin bağlı olduğu kayıt (kayıt değişince eski kilit geçersiz)


## Tören başladığı kayda / odaya / canavarlara hâlâ bağlı mı: kalan (hâlâ aka_seal olan) başlangıç kimlikleri; geçersizse boş
static func _ritual_ids(pr: Dictionary, I, ids: Array) -> Array:
	if not is_same(Game.profile, pr) or Interiors.inst != I or not is_instance_valid(I) or _inside() != "akatsuki_cave":
		return []
	if not (player_in() or player_leads()) or _seal_leader().is_empty():
		return []
	var bs = TailedBeasts.beasts()
	return ids.filter(func(id): return String((bs.get(id, {}) as Dictionary).get("state", "")) == "aka_seal")


static func _ritual_cancel(I, pr: Dictionary) -> void:
	if not is_same(_ritual_pr, pr):
		return   # bu kilit artık başka kaydın töreninin
	_ritual_on = false
	if is_instance_valid(I) and I.fade:
		I.fade.color.a = 0.0   # ekran kararmasını aç (tören yarıda kaldı: ödeme / saat / kayıt yok)


static func ritual() -> void:
	var I = Interiors.inst
	if _ritual_on and is_same(Game.profile, _ritual_pr):
		return   # tören sürüyor
	if I == null or _inside() != "akatsuki_cave" or sealing().is_empty():
		return
	var pr: Dictionary = Game.profile
	var ids: Array = sealing().map(func(s): return String(s[0]))
	if _ritual_ids(pr, I, ids).is_empty():
		return
	_ritual_on = true   # ilk await'ten ÖNCE
	_ritual_pr = pr
	Hud.close_dialog()
	AkatsukiCave.gather(I)
	Hud.banner("GENRYŪ KYŪ FŪJIN", "Dokuz hayalet ejder canavarın chakrasını heykele çekiyor. Üç gün, üç gece.", Color(0.4, 0.65, 1.0))
	await I.get_tree().create_timer(7.0).timeout
	if _ritual_ids(pr, I, ids).is_empty():
		_ritual_cancel(I, pr)
		return
	await I._fade(1.0, 1.4)
	ids = _ritual_ids(pr, I, ids)
	if ids.is_empty():
		_ritual_cancel(I, pr)
		return
	var left = 0.0
	for s in sealing():
		if String(s[0]) in ids:
			left = maxf(left, float(s[1]))
	Game.profile["clock"] = Aging.clock() + maxf(0.0, left) + 1.0
	var done: Array = _seals().filter(func(id): return id in ids)
	AkatsukiCave.seal_fx_off()
	if is_instance_valid(AkatsukiCave.statue):
		AkatsukiCave.statue.shake = 1.5
	if not done.is_empty():
		Progress.add_ryo(12000)   # tören başına bir pay
	await I._fade(0.0, 1.4)
	if is_same(_ritual_pr, pr):
		_ritual_on = false
	if not is_same(Game.profile, pr):
		return   # beklerken kayıt değişti: başka kayda yazılmaz
	if done.is_empty():
		Hud.msg(Lang.t("Tören bir canavarı bile heykele çekemedi."), Color(0.9, 0.4, 0.4))
		return
	Hud.banner("MÜHÜR TAMAMLANDI", "Heykelde %d canavar var. Payın: 12000 Ryō." % mazo_n(), Color(0.4, 0.65, 1.0))
	Game.save_game()


# ------------------------------------------------------------------ örgütün hedefi oyuncuysa
## Oyuncu jinchūriki ise (ya da hainse) bir takım onun için yola çıkar: önce haber, sonra gerçek üyeler gelir
static func _come_tick() -> void:
	var d = D()
	hunters = hunters.filter(func(e): return is_instance_valid(e) and not e.is_dead())
	var want = d.get("traitor", false) or (String(d["phase"]) == "biju" and not player_in() and not TailedBeasts.held().is_empty())
	if not want:
		d.erase("come")
		return
	if not hunters.is_empty():
		return
	var now = Aging.clock()
	if not d.has("come"):
		if now < float(d.get("come_cd", 0.0)) or not sealing().is_empty():
			return
		var sl: Array = d["slots"]
		var pairs = [1, 2, 3, 4].filter(func(k): return _ok(String(sl[k * 2])) or _ok(String(sl[k * 2 + 1])))
		if pairs.is_empty():
			return
		var k: int = pairs.pick_random()
		var ids = [String(sl[k * 2]), String(sl[k * 2 + 1])].filter(func(id): return _ok(id))
		d["come"] = {"ids": ids, "at": now + 240.0}
		var names = " ve ".join(ids.map(func(id): return String(WorldPeople.get_p(id)["name"])))
		_news("Akatsuki'den %s yola çıktı: hedef sensin (%s)." % [names, "örgüte ihanet" if d.get("traitor", false) else "içindeki canavar"], true)
		return
	var c: Dictionary = d["come"]
	if now < float(c["at"]) or Missions.quiet() or _inside() != "":
		return
	var m = Game.to_map(Game.player.global_position)
	for v in Game.world_info.get("villages", []):
		if m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) * 1.2:
			return   # köyün içinde gelmezler: dışarıda beklerler
	var pp = Game.player.global_position
	var dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var n = 0
	for id in c["ids"]:
		if _ok(String(id)):
			hunters.append(_spawn(WorldPeople.get_p(String(id)), Missions.open_ground(pp + dir * 85.0 + Vector3(n * 5.0, 0, 0), 30.0), "enemy"))
			n += 1
	d.erase("come")
	d["come_cd"] = now + 1500.0
	if n > 0:
		Hud.banner("KIZIL BULUTLAR", "Akatsuki seni buldu.", Color(0.85, 0.15, 0.18))


# ------------------------------------------------------------------ liderlik (oyuncu)
static var duel: Enemy = null
static var _duel_ctx: Dictionary = {}   # düello başındaki bağlam: kayıt, rakip liderin kimliği, oyuncunun yüzüğü (tek düello)

## Lidere meydan okuma: gölge bedenlenir, heykelin önünde düello; yenersen lider sensin
static func _challenge() -> void:
	var l = leader()
	if l.is_empty() or Interiors.inst == null or _inside() != "akatsuki_cave":
		return
	if not Progress.has_eye("rinnegan"):   # lider Rinnegan sahibi olur (oyuncu dahil)
		Hud.dialog("%s — Akatsuki" % String(l["name"]), LazyFx.g("Lang").t("Liderin gölgesi halkalı gözleriyle sana bakıyor: \"Bu yüzükleri yalnız Rinnegan'ı taşıyan yönetir. Sende o göz yok.\""), [])
		return
	if not player_in():
		return
	if is_instance_valid(duel) and not duel.is_dead():
		Hud.msg(Lang.t("Düello zaten sürüyor."), Color(0.9, 0.4, 0.4))
		return   # tek düello: ikinci meydan okuma eski rakibin ref'ini ezmez
	var I = Interiors.inst
	_duel_ctx = {"pr": Game.profile, "lid": String(l["id"]), "slot": slot_of("player")}
	duel = _spawn(l, I.L(0.0, 0.1, AkatsukiCave.STATUE_D - 44.0), "enemy", I.room)
	duel.remove_meta("akatsuki")
	duel.set_meta("faction", "akatsuki_lead")
	duel.target = Game.player
	Hud.banner("AKATSUKI", "%s: \"Demek yüzüklerin sahibi olmak istiyorsun. Gel o zaman.\"" % String(l["name"]), Color(0.85, 0.15, 0.18))


static func _duel_tick() -> void:
	if duel == null:
		return
	if not is_instance_valid(duel):
		duel = null
		_duel_ctx = {}
		return
	if Game.player != null and Game.player.is_dead():
		_end_duel()
		return
	if duel.is_dead():
		duel = null
		var ctx := _duel_ctx
		_duel_ctx = {}
		# sonuç ancak bağlam aynıysa: aynı kayıt, oyuncu hâlâ aynı yüzükle üye, hain değil, lider hâlâ düellodaki rakip
		if not ctx.is_empty() and is_same(Game.profile, ctx["pr"]) and player_in() and slot_of("player") == int(ctx["slot"]) \
				and not D().get("traitor", false) and String(D()["leader"]) == String(ctx["lid"]):
			_take_lead(String(ctx["lid"]))


## Süren liderlik düellosunu sonuçsuz bitirir (ayrılınca / kovulunca)
static func _end_duel() -> void:
	if is_instance_valid(duel) and not duel.is_dead():
		duel.queue_free()
	duel = null
	_duel_ctx = {}


static func _take_lead(lid: String) -> void:
	var d = D()
	var l = WorldPeople.get_p(lid)   # düellodaki rakip (o arada başa geçen yeni lider değil)
	if not l.is_empty() and WorldPeople.alive(l):
		WorldPeople._die(l, "Akatsuki'nin liderliği için %s ile düelloda öldü" % String(Game.profile.get("name", "")))
	var sl: Array = d["slots"]
	var i := slot_of("player")
	if i >= 0:
		sl[i] = ""
		(d["assign"] as Dictionary).erase(str(i / 2))
	sl[0] = "player"
	d["leader"] = "player"
	d["me"] = {"ring": 0}
	Hud.banner("AKATSUKI'NİN LİDERİ", "Rei yüzüğü artık senin. Örgütü sen yönetiyorsun: heykelin önünde [F] Lidere seslen yerine emir verirsin.", Color(0.85, 0.15, 0.18))
	_news("%s, Akatsuki'nin liderini öldürüp örgütün başına geçti." % String(Game.profile.get("name", "")), true)
	Game.save_game()


## Örgüt yokken güçlü bir kaçak oyuncu Akatsuki'yi kurabilir (PlayerOrg masasından)
static func found_by_player() -> void:
	if not Progress.has_eye("rinnegan"):
		Hud.dialog(LazyFx.g("Lang").t("Akatsuki"), LazyFx.g("Lang").t("Kızıl bulutları ancak Rinnegan sahibi toplayabilir. Önce o göze ulaş."), [])
		return
	if Aging.player_years() < FOUND_AGE:   # kanon: örgütü yetişkin yetimler kurar; çocuğun peşine S-rütbe kaçaklar düşmez
		Hud.dialog(LazyFx.g("Lang").t("Akatsuki"), LazyFx.g("Lang").t("Kaçaklar bir çocuğun peşine düşmez. Büyü, güçlen; %d yaşına geldiğinde kızıl bulutlar seni dinler.") % int(FOUND_AGE), [])
		return
	var d = D()
	d["leader"] = "player"
	var sl = []
	sl.resize(10)
	sl.fill("")
	sl[0] = "player"
	d["slots"] = sl
	d["phase"] = "kane"
	d["assign"] = {}
	d["funds"] = 0
	if (d.get("cave", []) as Array).size() < 2:
		d["cave"] = _pick_cave()
	d["me"] = {"ring": 0}
	d.erase("traitor")
	Exams.flags()["akatsuki_member"] = true
	LazyFx.g("Gear").grant(Game.profile, "set_akatsuki", "set")
	_news("%s, kızıl bulutlu siyah pelerinler giyen bir kaçaklar örgütü kurdu: Akatsuki." % String(Game.profile.get("name", "")), true)
	_mark()
	Game.save_game()


## Lider (oyuncu) yönetimi: dönem, takımlara av, üye alma / kovma, kasa, mühür töreni
static func boss_dialog() -> void:
	if Interiors.inst != null and Interiors.inst.inside == "akatsuki_cave":
		LazyFx.g("AkatsukiPanel").open("lider")   # mağarada liderlik panosu (diyalog yerine)
		return
	var d = D()
	var sl: Array = d["slots"]
	var opts := []
	if String(d["phase"]) != "biju":
		opts.append({"label": "Canavar avını başlat", "tip": "Takımlar kuyruklu canavarların peşine düşer (bütün yüzükler, %d üye, dolu olmalı)." % HUNT_MIN, "cb": func():
			if not full():
				Hud.msg(LazyFx.g("Lang").t("Yüzükler eksik: bütün %d yüzük sahibini bulmadan canavar avı başlamaz.") % HUNT_MIN, Color(0.9, 0.4, 0.4))
				return
			d["phase"] = "biju"
			_news("Akatsuki artık kuyruklu canavarların peşinde.", true)
			boss_dialog()})
	else:
		opts.append({"label": "Para dönemine dön (ödül avı)", "cb": func():
			d["phase"] = "kane"
			boss_dialog()})
		for pair in range(1, 5):
			var a := String(sl[pair * 2]) if pair * 2 < sl.size() else ""
			var b := String(sl[pair * 2 + 1]) if pair * 2 + 1 < sl.size() else ""
			var team: Array = [a, b].filter(func(id): return _ok(id))
			if team.is_empty():
				continue
			var pr: int = pair
			var cur := String((d["assign"] as Dictionary).get(str(pr), ""))
			opts.append({"label": "Takım %d (%s): hedef %s" % [pr, " ve ".join(PackedStringArray(team.map(func(id): return String(WorldPeople.get_p(id)["name"])))), TailedBeasts._bname(cur) if cur != "" else "yok"], "cb": func(): _assign_pick(pr)})
	if sl.find("", 1) >= 0:
		# üye yalnız Gedō Mazō'nun adayıyla gelir (AkaRecruit; anında yüzük gönderme kaldırıldı): heykel / pano Liderlik sekmesi
		opts.append({"label": "Gedō Mazō'nun bulduğu aday", "cb": func(): LazyFx.g("AkatsukiPanel").open("lider")})
	if not members().is_empty():
		opts.append({"label": "Bir üyeyi kov", "cb": _expel_pick})
	if int(d["funds"]) > 0:
		opts.append({"label": "Kasadan al (%d Ryō)" % int(d["funds"]), "cb": func():
			Progress.add_ryo(int(d["funds"]))
			d["funds"] = 0
			boss_dialog()})
	if not sealing().is_empty():
		opts.append({"label": "Mühür törenini yönet", "cb": ritual})
	for id in TailedBeasts.jarred():
		var bid = String(id)
		opts.append({"label": "Heykele mühürle: %s" % TailedBeasts._bname(bid), "cb": func(): capture(bid, String(Game.profile.get("name", "")), ["player"])})
	Hud.dialog("Akatsuki — Lider", "Örgüt senin emrinde.\nDönem: %s    Heykeldeki canavar: %d / 9    Kasa: %d Ryō    Üye: %d" % ["canavar avı" if String(d["phase"]) == "biju" else "para (ödül avı)", sealed_n(), int(d["funds"]), members().size() + 1], opts)


static func _assign_pick(pair: int) -> void:
	var d = D()
	var opts := []
	for id in _free_beasts():
		var bid := String(id)
		opts.append({"label": TailedBeasts._bname(bid), "cb": func():
			d["assign"][str(pair)] = bid
			boss_dialog()})
	Hud.dialog("Akatsuki — Lider", "Takım %d hangi canavarın peşine düşsün?" % pair, opts)


## Lider: yüzüğe aday (kaçak az ise köyüne bağı zayıf güçlüler de)
static func ring_candidates() -> Array:
	var cs: Array = _candidates(MEMBER_LV)
	if cs.size() < 5:   # kaçak az: köyüne bağı zayıf güçlüler de yüzüğe ikna edilebilir (katılırsa köyünden kaçar)
		cs.append_array(WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and not WorldPeople.is_rogue(q) and not q.get("missing", false) and String(q.get("kage", "")) == "" and int(q["level"]) >= MEMBER_LV and not q.get("porg", false) and LazyFx.g("WorldAmbition").beast_of(q) == "" and (int(q.get("loyalty", 50)) < 50 or q.get("grief", false))))
	cs = cs.filter(func(q): return not is_member(q) and not npc_beast(q))   # canavar taşıyan / yöneten yüzük alamaz   # zaten yüzük taşıyan aday olmaz
	cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	return cs.slice(0, 6)


## Lider: birine yüzük gönder; sonuç metni döner
static func offer_ring(pid: String) -> String:
	var sl: Array = D()["slots"]
	var free = sl.find("", 1)
	if free < 0:
		return "Sahipsiz yüzük kalmadı."
	var q = WorldPeople.get_p(pid)
	if q.is_empty():
		return ""
	if randf() < clampf(0.45 + (float(Game.profile.get("level", 1)) - float(q["level"])) / 200.0 - (0.0 if WorldPeople.is_rogue(q) else 0.2), 0.1, 0.9):
		if not WorldPeople.is_rogue(q):
			WorldPeople.defect(q, "Akatsuki'nin çağrısına uyup köyüne sırt çevirdi")
		sl[free] = pid
		WorldPeople.log_event(q, "Akatsuki'ye katıldı; %s yüzüğünü taktı" % ring(free))
		_news("%s Akatsuki'ye katıldı ve %s yüzüğünü taktı." % [String(q["name"]), ring(free)])
		return LazyFx.g("Lang").t("%s yüzüğü taktı.") % String(q["name"])
	return LazyFx.g("Lang").t("%s çağrını geri çevirdi: \"Kimsenin emrine girmem.\"") % String(q["name"])


## Yüzük ücreti: güçle üstel artar (Güç 100 ~80.000, 200 ~190.000, 300 ~330.000); köyünden koparılacak ninja %50 pahalı
static func ring_price(q: Dictionary) -> int:
	var lv := float(q.get("level", 60))
	var p := 20000.0 + pow(lv, 1.5) * 60.0
	if not WorldPeople.is_rogue(q):
		p *= 1.5
	return int(round(p / 1000.0)) * 1000


## Lider: bir üyenin yüzüğünü al
static func expel(pid: String) -> void:
	var sl: Array = D()["slots"]
	var i := slot_of(pid)
	if i > 0:
		sl[i] = ""
		(D()["assign"] as Dictionary).erase(str(i / 2))
	WorldPeople.log_event(WorldPeople.get_p(pid), "Akatsuki'den kovuldu")
	_news("%s Akatsuki'den kovuldu." % String(WorldPeople.get_p(pid)["name"]))


static func _recruit_pick() -> void:
	var opts := []
	for p in ring_candidates().slice(0, 5):
		var pid := String(p["id"])
		opts.append({"label": "%s (Güç %d, %s)" % [String(p["name"]), int(p["level"]), WorldPeople.vname(String(p["village"]))], "cb": func():
			Hud.dialog("Akatsuki — Lider", offer_ring(pid), [])})
	if opts.is_empty():
		Hud.dialog("Akatsuki — Lider", "Şu an yüzüğe layık bir kaçak yok (Güç %d+)." % MEMBER_LV, [])
		return
	Hud.dialog("Akatsuki — Lider", "Kime yüzük gönderilsin?", opts)


static func _expel_pick() -> void:
	var opts := []
	for p in members():
		var pid := String(p["id"])
		opts.append({"label": String(p["name"]), "cb": func():
			var sl: Array = D()["slots"]
			var i := slot_of(pid)
			if i > 0:
				sl[i] = ""
				(D()["assign"] as Dictionary).erase(str(i / 2))
			WorldPeople.log_event(WorldPeople.get_p(pid), "Akatsuki'den kovuldu")
			_news("%s Akatsuki'den kovuldu." % String(WorldPeople.get_p(pid)["name"]))
			boss_dialog()})
	Hud.dialog("Akatsuki — Lider", "Kimin yüzüğü alınsın?", opts)


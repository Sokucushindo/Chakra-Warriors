class_name WorldPeople
extends Node
## Dünya nüfusu (kullanıcı 2026-11-11: "oyun spontane gelişmeli; Bingo Book'taki karakterler bile aynı geliyor").
## Her köyde kalıcı ninjalar yaşar: adı, klanı, kan soyu, element(ler)i, rütbesi, Güç'ü, gözü, öğrendiği jutsular, hayat kaydı.
## Oyuncudan bağımsız zamanla gelişirler (antrenman, terfi, görev, kayıp, uyanış, kaçış). Bingo Kitabı'nın kaçakları zar değil,
## bu insanlardan çıkar: kaçışın sebebi ve suçları gerçekten yaşadıklarıdır; yetenekleri de kendi öğrendikleri.
## Kayıt: Game.profile["world_people"] = {"seq", "list": {id: kişi}, "init": bool}

const MAJOR := ["konoha", "suna", "kiri", "kumo", "iwa"]
const MINOR := ["ame", "kusa", "taki", "oto"]
const PER_MAJOR := 22
const PER_MINOR := 8
const TICK := 90.0            # sn (gerçek zaman) — her turda birkaç kişinin hayatında bir şey olur
const EVENTS_PER_TICK := 4
const ELS := ["katon", "suiton", "fuuton", "doton", "raiton"]
const VIL_EL := {"konoha": "katon", "suna": "fuuton", "kiri": "suiton", "kumo": "raiton", "iwa": "doton", "ame": "suiton", "kusa": "doton", "taki": "suiton", "oto": "fuuton"}
## rütbe -> Güç aralığı (dünya ölçeği: Güç 60 = başı-ortası, jōnin ~90, Kage 200)
const RANK_LV := [[12, 40], [35, 75], [75, 125], [120, 175]]
const RANK_NAMES := ["Genin", "Chūnin", "Jōnin", "Elit Jōnin"]
## Yollar (LegendPaths): hangi köyde/kimde yetişir, en az Güç; rogue = yalnız kaçaklar (Jashin, Kakuzu'nun kalpleri)
const PATHS := {"kapi": {"v": ["konoha"], "lv": 60, "name": "Sekiz Kapı"}, "hiraishin": {"v": ["konoha"], "lv": 110, "name": "Hiraishin"},
	"sumi": {"v": ["konoha"], "lv": 40, "name": "Ninpō Chōjū Giga"}, "gama": {"v": ["konoha"], "lv": 55, "name": "Myōboku kurbağaları"},
	"yilan": {"v": ["oto", "konoha"], "lv": 70, "name": "Yılan yolu"}, "akasuna": {"v": ["suna"], "lv": 55, "name": "Kukla ustalığı"},
	"kil": {"v": ["iwa"], "lv": 60, "name": "Patlayıcı kil"}, "kagit": {"v": ["ame"], "lv": 55, "name": "Kâğıt sanatı"},
	"silah": {"v": [], "lv": 40, "name": "Silah ustalığı"}, "jashin": {"v": [], "lv": 80, "name": "Jashin tarikatı", "rogue": true},
	"kakuzu": {"v": ["taki"], "lv": 120, "name": "Jiongu (yasak kalpler)", "rogue": true}}
const BIG_CLANS := {"uchiha": 3.0, "hyuga": 3.0, "nara": 2.0, "akimichi": 2.0, "yamanaka": 2.0, "inuzuka": 2.0, "aburame": 2.0, "sarutobi": 1.5,
	"hozuki": 2.0, "yuki": 1.5, "kaguya": 1.5, "yotsuki": 2.0, "kamizuru": 1.5, "sabaku": 1.0}
const ALIAS := ["Kızıl Tilki", "Sessiz Çekiç", "Sis Hayaleti", "Kemik Kıran", "Gece Kargası", "Kum Akrebi", "Fırtına Dişi", "Zehirli Gül",
	"Kara Kanat", "Yalnız Kurt", "Kırık Bant", "Dönek", "Kayıp Gölge", "Gümüş Diken", "Kanlı Ay", "Kül Yürüyüşçüsü", "Taş Kalp", "Ölü Rüzgâr"]

var _t := 20.0


static func data() -> Dictionary:
	var pr: Dictionary = Game.profile
	if not pr.has("world_people") or not pr["world_people"] is Dictionary:
		pr["world_people"] = {"seq": 0, "list": {}, "init": false}
	return pr["world_people"]


static func all() -> Dictionary:
	_clean_signatures()
	return data()["list"]


static func get_p(id: String) -> Dictionary:
	return all().get(id, {})


func _process(dt: float) -> void:
	if Game.profile.is_empty() or Game.world_info.is_empty():
		return
	var d = data()
	if not d.get("init", false):
		populate()
		if bool(Game.profile.get("orphan_start", false)):
			WorldAkatsuki._ensure_heir()   # Ame yetimi: arkadaşları (yetim takımı) ilk andan yanında
		return
	if Game.paused:
		return
	var __h0 := Time.get_ticks_usec()  # HPROF
	Aging.tick(dt)
	if Time.get_ticks_usec() - __h0 > 20000: print("HP Aging.tick(dt) %.0f" % ((Time.get_ticks_usec() - __h0) / 1000.0))  # HPROF
	var __h3 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("WorldKin").tick(dt)
	LazyFx.g("Adoption").tick(dt)   # yuva bahçesindeki yetimler (evlat edinme)
	if Time.get_ticks_usec() - __h3 > 20000: print("HP LazyFx.g('WorldKin').tick(dt) %.0f" % ((Time.get_ticks_usec() - __h3) / 1000.0))  # HPROF
	var __h6 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("WorldNews").tick(dt)
	if Time.get_ticks_usec() - __h6 > 20000: print("HP LazyFx.g('WorldNews').tick(dt) %.0f" % ((Time.get_ticks_usec() - __h6) / 1000.0))  # HPROF
	var __h9 := Time.get_ticks_usec()  # HPROF
	WorldDay.tick(dt)
	if Time.get_ticks_usec() - __h9 > 20000: print("HP WorldDay.tick(dt) %.0f" % ((Time.get_ticks_usec() - __h9) / 1000.0))  # HPROF
	var __h12 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("WorldAmbition").tick(dt)
	if Time.get_ticks_usec() - __h12 > 20000: print("HP LazyFx.g('WorldAmbition').tick(dt) %.0f" % ((Time.get_ticks_usec() - __h12) / 1000.0))  # HPROF
	var __h15 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("WorldRelations").tick(dt)   # köyler arası ilişki, savaş, ittifak
	if Time.get_ticks_usec() - __h15 > 20000: print("HP LazyFx.g('WorldRelations').tick(dt) %.0f" % ((Time.get_ticks_usec() - __h15) / 1000.0))  # HPROF
	var __h18 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("VillageRise").tick(dt)      # küçük köyler: göçmen aileler, gizli köy ilanı (oyuncu ve yapay zekâ liderler)
	if Time.get_ticks_usec() - __h18 > 20000: print("HP LazyFx.g('VillageRise').tick(dt) %.0f" % ((Time.get_ticks_usec() - __h18) / 1000.0))  # HPROF
	LazyFx.g("WorldAmbition").pump()   # dünya adımının işleri karelere yayılmış
	_t -= dt
	if _t > 0.0:
		return
	_t = TICK
	var __h25 := Time.get_ticks_usec()  # HPROF
	world_tick()
	if Time.get_ticks_usec() - __h25 > 20000: print("HP world_tick() %.0f" % ((Time.get_ticks_usec() - __h25) / 1000.0))  # HPROF
	var __h28 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("WorldKin").world_tick(TICK)
	LazyFx.g("Adoption").world_tick(TICK)   # dünya çiftleri de yetim evlat edinir
	if Time.get_ticks_usec() - __h28 > 20000: print("HP LazyFx.g('WorldKin').world_tick(TICK) %.0f" % ((Time.get_ticks_usec() - __h28) / 1000.0))  # HPROF
	var __h31 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("WorldAmbition").world_tick()   # güce takmış kişiler hedeflerine doğru adım atar
	if Time.get_ticks_usec() - __h31 > 20000: print("HP LazyFx.g('WorldAmbition').world_tick() %.0f" % ((Time.get_ticks_usec() - __h31) / 1000.0))  # HPROF
	var __h34 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("Capture").npc_tick()   # hapisteki kaçaklar: kaçış / kurtarılma / ölüm (oyuncunun hücresiyle aynı kurallar)
	if Time.get_ticks_usec() - __h34 > 20000: print("HP LazyFx.g('Capture').npc_tick() %.0f" % ((Time.get_ticks_usec() - __h34) / 1000.0))  # HPROF


# ------------------------------------------------------------------ nüfus
static func populate() -> void:
	var d = data()
	d["init"] = true
	for v in Game.world_info.get("villages", []):
		var vid = String(v["id"])
		var n = PER_MAJOR if vid in MAJOR else (PER_MINOR if vid in MINOR else 0)
		for i in n:
			var r = randf()
			var rank = 0 if r < 0.38 else (1 if r < 0.74 else (2 if r < 0.95 else 3))
			new_person(vid, rank)
	clan_floor()


## Köyün büyük klanları (kanon: Uchiha ve Hyūga Konoha'nın en kalabalık klanlarıdır; mahalleleri köyde durur) dünyadaki
## ninjalar arasında da hep temsil edilir: yaşayan üyesi CLAN_MIN'in altına düşerse klan mahallesinden yeni ninjalar yetişir.
## (Ölçüm 2026-11-14: 142 kişilik dünyada hiç Uchiha doğmuyordu -> Sharingan / Mangekyō / Rinnegan zinciri hiç başlamıyordu.)
## Klan nüfusu (2026-11-28: "hepsi ölürse klan yok olsun, Uchiha gibi"): bir köyde klanın yaşayan son üyesi de ölünce klan
## o köyde YOK OLUR — yeni üye doğmaz, mahallesi boşalır. Senin öldürdüğün üyelerin yerine yenisi yetişmez (aşağıdaki taban
## o kadar düşer); köyün bütün klanları tükenmiş ve Kage'si de senin elinden ölmüşse köy yok olur.
static func clan_extinct(c: String, vid: String) -> bool:
	return (data().get("extinct", {}) as Dictionary).has(c + "@" + vid)


static func clan_alive(c: String, vid: String) -> int:
	# isimli ninjalar + klanın kayıtlı nüfusu (ClanFolk: gerçek klan üyeleri)
	return all().values().filter(func(p): return String(p["clan"]) == c and String(p["village"]) == vid and alive(p) and not is_rogue(p)).size() 		+ LazyFx.g("ClanFolk").members(vid, c).size()


## Köyde klan üyesi olarak yaşayan toplam ninja
static func clans_left(vid: String) -> int:
	var CF = LazyFx.g("ClanFolk")   # teslim olup dağılan klanlar sayılmaz
	var n: int = all().values().filter(func(p): return String(p["clan"]) != "" and String(p["village"]) == vid and alive(p) and not is_rogue(p) and not CF.dispersed(vid, String(p["clan"]))).size()
	for c in CF.POP.get(vid, {}):
		if not CF.dispersed(vid, c):
			n += CF.ninjas(vid, c).size()   # klanların savaşabilen ninjaları (siviller kuşatmada kaçar)
	return n


static func _clan_check(p: Dictionary) -> void:
	var c = String(p.get("clan", ""))
	var vid = String(p.get("village", ""))
	if c == "" or vid == "" or clan_extinct(c, vid):
		return
	if clan_alive(c, vid) == 0:
		var d = data()
		if not d.has("extinct"):
			d["extinct"] = {}
		d["extinct"][c + "@" + vid] = true
		var cn = ClanWorld.clan_name(c)
		Hud.banner("%s KLANI YOK OLDU" % cn.to_upper(), "%s köyünde bu klandan yaşayan kimse kalmadı." % vname(vid), Color(0.85, 0.3, 0.3))
		LazyFx.g("Journal").add("%s klanı %s köyünde yok oldu." % [cn, vname(vid)], "milestone")
	LazyFx.g("VillageFall").check(vid)


const CLAN_MIN := 3
static func clan_floor() -> void:
	for vid in MAJOR:
		if Game.village(vid).is_empty():
			continue
		for c in BIG_CLANS:
			if float(BIG_CLANS[c]) < 3.0 or not Data.clans.has(c) or not vid in Data.clans[c].get("villages", []):
				continue
			if clan_extinct(String(c), vid) or LazyFx.g("VillageFall").siege(vid):
				continue
			var n = clan_alive(String(c), vid) - LazyFx.g("ClanFolk").members(vid, String(c)).size()   # yalnız isimli ninjalar (Sharingan zinciri bunlara dayanır)
			var slain = all().values().filter(func(p): return String(p["clan"]) == c and String(p["village"]) == vid and p.get("slain_by_player", false)).size()
			for i in maxi(0, CLAN_MIN - slain - n):
				var r = randf()
				var np = new_person(vid, 0 if r < 0.3 else (1 if r < 0.7 else 2), String(c))
				log_event(np, "%s klanının mahallesinde yetişti" % ClanWorld.clan_name(String(c)))


## Köyde doğup büyümüş biri: klanı köyün klanlarından (ya da klansız), kan soyu köyün soylarından nadiren, elementi köyün eğilimiyle
static func new_person(vid: String, rank: int, force_clan := "") -> Dictionary:
	var d = data()
	d["seq"] = int(d["seq"]) + 1
	var id = "w%d" % int(d["seq"])
	var female = randf() < 0.4
	var clan = force_clan
	if clan == "" and randf() < 0.42 and not LazyFx.g("VillageFall").siege(vid):   # kuşatma altındaki köyde yeni klan üyesi yetişmez
		var cands = []
		for c in Data.clans:
			if c != "none" and not c in Progress.UNPLAYABLE_CLANS and vid in Data.clans[c].get("villages", []) and not clan_extinct(String(c), vid):
				cands.append(c)
		if not cands.is_empty():
			# kanonda kalabalık klanlar (Uchiha, Hyūga, Nara, Akimichi...) daha sık; küçük klanlar nadir
			var wsum = 0.0
			for c in cands:
				wsum += float(BIG_CLANS.get(c, 1.0))
			var rr = randf() * wsum
			for c in cands:
				rr -= float(BIG_CLANS.get(c, 1.0))
				if rr <= 0.0:
					clan = String(c)
					break
	var nat = []
	for k in LazyFx.g("KgPaths").SOY:
		var s: Dictionary = LazyFx.g("KgPaths").SOY[k]
		if vid in s.get("villages", []) and randf() < float(s.get("chance", 0.07)):   # klansız kan soyu: köyünde nadiren doğar (Darui, Kurotsuchi, Pakura gibi)
			nat.append(String(s["nature"]))
			break
	var el = String(VIL_EL.get(vid, ELS.pick_random())) if randf() < 0.5 else String(ELS.pick_random())
	var lr: Array = RANK_LV[rank]
	var lv = randi_range(int(lr[0]), int(lr[1]))
	var given = (ClanWorld.GIVEN_F if female else ClanWorld.GIVEN_M).pick_random()
	var name = ClanWorld.person_name(clan, female) if clan != "" else "%s %s" % [String(Missions.BB_FAMILY.pick_random()), given]
	var p = {"id": id, "name": name, "female": female, "village": vid, "clan": clan, "nat": nat, "els": [el], "rank": rank, "level": lv,
		"eye": [0, 0], "jutsu": [], "status": "", "log": [], "born": Time.get_unix_time_from_system(), "close": "", "loyalty": randi_range(25, 95)}
	# klan gözü (Uchiha'nın hepsinde değil: uyanmamış olanlar var)
	var ek = int(ClanWorld.EYE_KIND.get(clan, 0))
	if ek == 2 or ek == 3:
		p["eye"] = [ek, clampi(1 + lv / 50, 1, 3)]
	elif ek == 1 and randf() < (0.35 + rank * 0.18):
		p["eye"] = [1, clampi(1 + lv / 45, 1, 3)]
	if lv >= 90 and randf() < 0.45:
		_second_element(p)
	p["look"] = _make_look(p)
	_learn(p)
	all()[id] = p
	# köyde biri ona yakın olur (takım arkadaşı/kardeş): kayıp ve uyanış olayları bu bağla işler
	var same = all().keys().filter(func(k): return k != id and String(all()[k]["village"]) == vid and String(all()[k].get("close", "")) == "")
	if not same.is_empty() and randf() < 0.6:
		var o = String(same.pick_random())
		p["close"] = o
		all()[o]["close"] = id
	return p


static func _second_element(p: Dictionary) -> void:
	var els: Array = p["els"]
	var rest = ELS.filter(func(e): return not e in els)
	if not rest.is_empty():
		els.append(rest.pick_random())


static func _make_look(p: Dictionary) -> Dictionary:
	var vid = String(p["village"])
	var arch = ["genin", "chunin", "jonin", "jonin"][int(p["rank"])]
	var lk: Dictionary
	if String(p["clan"]) != "":
		lk = ClanWorld.clan_look(String(p["clan"]), arch, vid, bool(p["female"]))
	else:
		lk = CharacterModel.default_look()
		lk.merge(LazyFx.g("Outfits").roll(arch, vid), true)
		lk["hair"] = [Color(0.08, 0.07, 0.07), Color(0.3, 0.2, 0.12), Color(0.55, 0.35, 0.18), Color(0.85, 0.7, 0.4), Color(0.55, 0.55, 0.6), Color(0.6, 0.15, 0.12), Color(0.2, 0.25, 0.4)].pick_random()
	lk["gender"] = "f" if p["female"] else "m"
	var hs = CharacterModel.hair_styles_for(lk["gender"]).filter(func(h): return CharacterModel.AnimeHair.has(h))
	if not hs.is_empty():
		lk["hair_style"] = hs.pick_random()   # kalıcı kimlik: her karşılaşmada aynı saç
	lk["face_id"] = randi() % 64
	lk["village"] = vid
	lk.erase("age")
	return _ser(lk)


static func _ser(lk: Dictionary) -> Dictionary:
	var o = {}
	for k in lk:
		var v = lk[k]
		o[k] = Missions._hex(v) if v is Color else v
	return o


static func look_of(p: Dictionary) -> Dictionary:
	var lk = Missions._bb_look({"look": p.get("look", {})})
	lk["keep_hair"] = true
	# eski kayıtlardaki genin: üç ortak setten biri (çoğu aynı tulum / çocuk kosodesi) -> yeniden seçilir
	var plain_genin: bool = int(p.get("rank", 0)) == 0 and String(lk.get("set_id", "")) in ["", "set_kodomo", "set_genin", "set_shinobi"]
	if not is_rogue(p) and (lk.get("set_id") in [null, ""] or plain_genin):
		var uni = LazyFx.g("Outfits").type_set(String(p.get("clan", "")), String(p.get("village", "")), int(p.get("rank", 0)), String(p.get("id", "")), bool(p.get("female", false)))
		if uni == "" and int(p.get("rank", 0)) == 0:
			# genin: ninja setleri havuzundan, kişinin kimliğiyle hep aynı (eskiden çoğu aynı tulum / çocuk kosodesi)
			var grng := RandomNumberGenerator.new()
			grng.seed = hash(String(p.get("id", "")) + "|genin")
			grng.randf()   # yakın tohumların ilk değeri birbirine benziyor (havuzun sonundaki seyrek setler fazla çıkıyordu)
			uni = LazyFx.g("Outfits").genin_wear(String(p.get("village", "")), bool(p.get("female", false)), grng)
		if uni != "":
			lk = LazyFx.g("Outfits").wear_set(lk, uni)
			lk["keep_hair"] = true
		elif int(p.get("rank", 0)) >= 1 and LazyFx.g("Outfits").has_uniform(String(p.get("village", ""))):
			# chūnin ve üstü köyünün üniformasını giyer (azı kendi kıyafetiyle: kanonda da öyle)
			var rng = RandomNumberGenerator.new()
			rng.seed = hash(String(p.get("id", "")) + "|uniforma")
			if rng.randf() < 0.85:
				LazyFx.g("Outfits").village_set(lk, String(p["village"]), int(p["rank"]) >= 2)
	if p.get("porg", false):   # kendi örgütünün üyesi: örgütün forması
		lk = LazyFx.g("PlayerOrg").dress(lk)
	if WorldAkatsuki.is_member(p):   # Akatsuki üyesi her görünüşte (yolda, sahnede, takımda) pelerinli (2026-12-02 bug: yalnız dövüşte giyiyordu)
		var a := {"look": lk}
		WorldAkatsuki.dress(a, p)
		lk = a["look"]
	Aging.dress_person(lk, p)
	LazyFx.g("Friends").wear_given(lk, p)   # örgüt üyesine verdiğin aksesuar (sırt / kafa eşyası) üstünde
	return lk


## Öğrendikleri: klan teknikleri, kan soyu, element(ler)inden Güç'üne yakışan rütbede jutsular (sıradan havuzla sınırlı değil:
## S rütbe, iki element, kan soyu jutsuları dahil) — önceki bildiklerini unutmaz
static func _learn(p: Dictionary) -> void:
	var lv = int(p["level"])
	var cap = Enemy._lv_cap(lv) + (1 if lv >= 110 else 0)
	var js: Array = (p.get("jutsu", []) as Array).duplicate()
	if String(p["clan"]) != "":
		var has_eye = int((p.get("eye", [0, 0]) as Array)[0]) > 0
		for j in ClanWorld.clan_jutsu(String(p["clan"]), lv, 4 + int(p["rank"])):
			if not has_eye and String(Data.jutsu.get(j, {}).get("learn", "")).begins_with("eye:"):
				continue   # gözü uyanmamış Uchiha/Hyūga göz tekniği bilmez
			if not j in js:
				js.append(j)
	for n in p.get("nat", []):
		var pool = []
		for id in Data.jutsu:
			var j = Data.jutsu[id]
			if j is Dictionary and (String(j.get("learn", "")) == "kg:" + String(n) or (String(j.get("element", "")) == String(n) and ordinary_ok(String(id)))):
				if int(Enemy.RANK_I.get(String(j.get("canon_rank", "")), 2)) <= cap:
					pool.append(id)
		pool.shuffle()
		for id in pool.slice(0, 1 + int(p["rank"])):
			if not id in js:
				js.append(id)
	for el in p["els"]:
		for id in Enemy.auto_jutsu("rogue", String(el), lv).slice(0, 2):
			if not id in js:
				js.append(id)
	# köyünün eğitmeninin öğrettiği, kendi doğasına uyan teknikler (oyuncuyla aynı kaynak; ör. Kusagakure'nin Katon: Onidōrō'su)
	var vt := "trainer:" + String(p.get("village", ""))
	var vpool: Array = _pool([vt], cap).filter(func(id): return ordinary_ok(String(id)) and (Data.jutsu[id].get("elements", []) as Array).all(func(e): return e in p["els"]))
	for id in vpool.slice(0, 1 + int(int(p["rank"]) >= 2)):
		if not id in js:
			js.append(id)
	# gözün kendi teknikleri (Mangekyō: Amaterasu/Kamui/Tsukuyomi..., EMS, Rinnegan, Byakugan)
	var ek = int((p.get("eye", [0, 0]) as Array)[0])
	var eye_tags = {1: ["eye:sharingan"], 2: ["eye:byakugan"], 4: ["eye:sharingan", "eye:mangekyo"], 5: ["eye:sharingan", "eye:mangekyo", "eye:ems"], 6: ["eye:rinnegan"]}.get(ek, [])
	if not eye_tags.is_empty():
		var ep = _pool(eye_tags, cap + 1)
		for id in ep.slice(0, 2 + (1 if ek >= 4 else 0)):
			if not id in js:
				js.push_front(id)
	if int((p.get("eye", [0, 0]) as Array)[0]) == 0:
		js = js.filter(func(j): return not String(Data.jutsu.get(j, {}).get("learn", "")).begins_with("eye:"))
	# en güçlüler önde, en fazla 7
	js.sort_custom(func(a, b): return int(Enemy.RANK_I.get(String(Data.jutsu.get(a, {}).get("canon_rank", "")), 0)) > int(Enemy.RANK_I.get(String(Data.jutsu.get(b, {}).get("canon_rank", "")), 0)))
	p["jutsu"] = js.filter(func(j): return eye_ok(p, String(j))).slice(0, 7)


## Kişinin gözü bu tekniği taşır mı (oyuncuyla aynı kural, 2026-12-02 bug: çift Rinnegan'lı yetim Susanoo kullanıyordu):
## göz tekniği kendi gözünün soyundan olmalı; Susanoo teknikleri Mangekyō / Ebedi Mangekyō ya da Ebedi Mangekyō'dan uyanan
## Rinnegan ister (kanon: Madara evet, Nagato hayır)
## Sıradan bir ninjanın doğasından / köy eğitmeninden öğrenebileceği teknik mi: ünlü ninjaların imza teknikleri (Darui'nin
## Kara Yıldırım'ı ve kara panterleri...), görev / yol / yasak / göz / başka klan / sözleşme teknikleri bu havuzlara girmez.
## (2026-12-10: doğa havuzu bu süzgeci atlıyordu; en güçlüler önde tutulunca her Raiton ninjasında aynı iki imza teknik vardı)
static func ordinary_ok(id: String) -> bool:
	var j: Dictionary = Data.jutsu.get(id, {})
	if id in Enemy.SIGNATURE or String(j.get("need", "")) != "":
		return false
	var lp := String(j.get("learn", "")).split(":")[0]
	if lp in ["clan", "eye", "kinjutsu", "quest", "sage", "path", "beast", "contract"]:
		return false
	return not (bool(j.get("signature", false)) and lp == "trainer")


## Eski kayıtlarda sıradan ninjalara düşmüş imza teknikleri bir kez temizlenir; boşalan yer kendi doğasından yeniden dolar
static func _clean_signatures() -> void:
	var d = data()
	if d.get("sig_clean", 0) >= 1:
		return
	d["sig_clean"] = 1
	var n_fix := 0
	for id in d["list"]:
		var p: Dictionary = d["list"][id]
		if not p.has("jutsu"):
			continue
		var keep: Array = (p["jutsu"] as Array).filter(func(j):
			var jd: Dictionary = Data.jutsu.get(String(j), {})
			var own_clan := String(jd.get("clan", "")) != "" and String(jd.get("clan", "")) == String(p.get("clan", ""))
			var lp := String(jd.get("learn", "")).split(":")[0]
			return own_clan or not (String(j) in Enemy.SIGNATURE or (bool(jd.get("signature", false)) and lp in ["quest", "trainer"])))
		if keep.size() != (p["jutsu"] as Array).size():
			p["jutsu"] = keep
			if p.has("level") and p.has("els"):
				_learn(p)
			n_fix += 1
	if n_fix > 0:
		print("WorldPeople: %d kişiden imza teknik temizlendi" % n_fix)


static func eye_ok(p: Dictionary, jid: String) -> bool:
	var k := int((p.get("eye", [0, 0]) as Array)[0])
	var ems6: bool = k == 6 and (bool(p.get("ems_line", false)) or (String(p.get("clan", "")) == "uchiha" and not p.get("heir", false)))
	if Susanoo.need_tier(jid) > 0 or jid.begins_with("susanoo") or jid in ["iso_susanoo", "kanseitai_susanoo_kishin"]:
		return k in [4, 5] or ems6
	var lr := String(Data.jutsu.get(jid, {}).get("learn", ""))
	if not lr.begins_with("eye:"):
		return true
	var tag := lr.substr(4)
	var ok_tags: Array = {1: ["sharingan"], 2: ["byakugan"], 3: ["ketsuryugan"], 4: ["sharingan", "mangekyo"], 5: ["sharingan", "mangekyo", "ems"], 6: ["rinnegan"], 7: ["tenseigan"], 8: ["jogan"]}.get(k, [])
	if ems6:
		ok_tags = ok_tags + ["sharingan", "mangekyo", "ems"]
	return tag in ok_tags or not Progress.EYE_KINDS.has(tag)


static func log_event(p: Dictionary, text: String) -> void:
	var lg: Array = p["log"]
	lg.append(text)
	if lg.size() > 12:
		lg.pop_front()


static func alive(p: Dictionary) -> bool:
	return String(p.get("status", "")) != "öldü"


static func is_rogue(p: Dictionary) -> bool:
	return String(p.get("status", "")) == "kaçak"


static func vname(vid: String) -> String:
	return String(Game.village(vid).get("name", vid))


# ------------------------------------------------------------------ dünya döngüsü
func world_tick() -> void:
	var ids = all().keys().filter(func(k): return alive(all()[k]))
	if ids.is_empty():
		return
	ids.shuffle()
	for id in ids.slice(0, EVENTS_PER_TICK):
		_life(all()[id])
	# nüfus azalırsa köyde yeni nesil yetişir (akademiden mezun genin)
	for vid in MAJOR + MINOR:
		var n = all().values().filter(func(p): return String(p["village"]) == vid and alive(p) and not is_rogue(p)).size()
		if n < (PER_MAJOR - 4 if vid in MAJOR else PER_MINOR - 3) and not Game.village(vid).is_empty():
			var np = new_person(vid, 0)
			log_event(np, "Akademiden mezun oldu")
	clan_floor()


static func _life(p: Dictionary) -> void:
	if p.get("missing", false) or p.has("run"):
		return   # kayıp: kaderi WorldNews'te (kurtarılır ya da ölür); görevde: kaderi dönüşte (WorldDay)
	var r = randf()
	var rank = int(p["rank"])
	if is_rogue(p):
		_rogue_life(p, r)
		return
	# antrenman: herkes zamanla güçlenir (Güç tavanı rütbesinin biraz üstü; elit jōnin Kage seviyesine yaklaşabilir)
	var cap = int(RANK_LV[rank][1]) + 25
	if int(p["level"]) < cap:
		p["level"] = mini(cap, int(p["level"]) + randi_range(1, 4))
	if r < 0.22 and rank < 3 and int(p["level"]) >= int(RANK_LV[rank + 1][0]):
		p["rank"] = rank + 1
		log_event(p, "%s oldu" % RANK_NAMES[rank + 1])
		p["look"] = _make_look_keep(p)
		_learn(p)
		WorldDay.on_promote(p)
	elif r < 0.30:
		_learn(p)
		# oyuncuyla aynı yol: güçlendikçe yeni doğa (Güç 90 / 130 / 170 / 200), iki doğada ustalaşan onları birleştirir
		var el_n = (p["els"] as Array).size()
		var el_max = 1 + int(int(p["level"]) >= 90) + int(int(p["level"]) >= 130) + int(int(p["level"]) >= 170) + int(int(p["level"]) >= 200)
		if el_n < el_max and randf() < 0.3:
			_second_element(p)
			_learn(p)
			log_event(p, "%s doğasını uyandırdı (%s)" % [["", "İkinci", "Üçüncü", "Dördüncü", "Beşinci"][mini(el_n, 4)], ", ".join(p["els"])])
		elif int(p["level"]) >= 120 and randf() < 0.12:
			for kn in LazyFx.g("KgPaths").RECIPES:
				var rc: Array = LazyFx.g("KgPaths").RECIPES[kn]
				if rc[0] in p["els"] and rc[1] in p["els"] and not kn in p.get("nat", []):
					if not p.has("nat"):
						p["nat"] = []
					(p["nat"] as Array).append(kn)
					_learn(p)
					log_event(p, "İki doğasını birleştirdi (%s)" % String(LazyFx.g("KgPaths").NAMES.get(kn, kn)))
					break
	elif r < 0.30 + _defect_p(p):   # görev ölümleri artık yaşanan görevden gelir (WorldDay.resolve)
		defect(p, _defect_reason(p))
	elif r < 0.37 and _try_path(p):
		pass
	elif r < 0.42 and _grow_eye(p):
		pass
	elif r < 0.62:
		LazyFx.g("WorldKin").life(p)   # evlilik, çocuk


static func _make_look_keep(p: Dictionary) -> Dictionary:
	# terfide kıyafet rütbesine göre değişir, kimlik (yüz, saç, ten) aynı kalır
	var old: Dictionary = p.get("look", {})
	var nw = _make_look(p)
	for k in ["gender", "hair", "hair_style", "skin", "eye", "face", "face_id", "face_cut", "face_v", "eye_art", "beard", "face_mark"]:
		if old.has(k):
			nw[k] = old[k]
	return nw


static func _defect_p(p: Dictionary) -> float:
	# kaçış nadirdir (kanon: nukenin azınlık). Eski değerler (0.012 / 0.05 / 0.03) saatte 3-4 kaçış veriyordu: 10 saatte nüfusun dörtte biri
	var x = 0.0015 + (0.01 if p.get("grief", false) else 0.0) + (0.006 if int(p.get("loyalty", 50)) < 35 else 0.0)
	var dr = WorldDay.dream(p)
	if dr == "guc":
		x += 0.006   # güç peşinde: köy ona dar gelir
	elif dr in ["aile", "hoca", "kage"]:
		x *= 0.3    # köye bağlayan bir şeyi var
	return x


static func _defect_reason(p: Dictionary) -> String:
	if WorldDay.dream(p) == "guc":
		return "Güç peşinde köyünden kaçtı"
	if p.get("grief", false):
		return "Kaybının acısıyla köyüne sırt çevirdi"
	if int(p.get("loyalty", 50)) < 35:
		return "Köyün emirlerine itaat etmeyi reddetti"
	return ["Yasak bir parşömen için köyünü terk etti", "Güç peşinde köyünden kaçtı", "Bir görevde takımını bırakıp kaçtı"][randi() % 3]


## Ölüm: yakını yasa boğulur; Uchiha ise en yakınını kaybetmek Mangekyō'yu uyandırabilir (kanon şartı: Sharingan'ı tam açık olmalı)
static func _die(p: Dictionary, why: String) -> void:
	p["status"] = "öldü"
	p["missing"] = false
	log_event(p, why)
	LazyFx.g("WorldKin").on_death(p)   # aile yası, intikam
	WorldDay.on_death(p, why)
	LazyFx.g("WorldNews").on_death(p, why)
	_clan_check(p)
	var cid = String(p.get("close", ""))
	if cid == "" or not all().has(cid):
		return
	var c: Dictionary = all()[cid]
	if not alive(c):
		return
	c["grief"] = true
	log_event(c, "Yakını %s'yi kaybetti" % String(p["name"]))
	var eye: Array = c.get("eye", [0, 0])
	if int(eye[0]) == 0 and String(c.get("clan", "")) == "uchiha":
		# kanon: Sharingan büyük bir kaybın acısıyla uyanır
		c["eye"] = [1, 1]
		eye = c["eye"]
		log_event(c, "%s'nin ölümünün acısıyla Sharingan'ı uyandı" % String(p["name"]))
		_learn(c)
	if int(eye[0]) == 4 and int((p.get("eye", [0, 0]) as Array)[0]) == 4:
		# kanon (Madara-Izuna): Mangekyō'lu yakının gözleri nakledilir -> Ebedi Mangekyō, körlük biter
		c["eye"] = [5, 3]
		log_event(c, "%s'nin gözlerini nakletti: Ebedi Mangekyō Sharingan" % String(p["name"]))
		_learn(c)
		Hud.msg("Söylenti: bir Uchiha, ölen yakınının gözlerini almış...", Color(0.95, 0.35, 0.35), 6.0)
	elif int(eye[0]) == 1 and int(eye[1]) >= 3 and randf() < 0.6:
		c["eye"] = [4, 3]
		log_event(c, "%s'nin ölümüyle Mangekyō Sharingan'ı uyandı" % String(p["name"]))
		_learn(c)
		if randf() < 0.5:
			Hud.msg("Söylenti: %s köyünde bir Uchiha'nın gözleri değişmiş..." % vname(String(c["village"])), Color(0.95, 0.4, 0.4), 6.0)


## Kaçak hayatı: güçlenir, suç işler; suçları Bingo kaydına da yazılır
static func _rogue_life(p: Dictionary, r: float) -> void:
	p["level"] = mini(int(p["level"]) + randi_range(1, 5), 260)
	if r < 0.4:
		var near = String(Game.world_info["villages"].pick_random()["id"])
		var ci = randi() % 5
		var crime = ["%s yakınında bir kervanı soydu" % vname(near), "%s sınır karakoluna saldırdı" % vname(near), "%s'den bir ninjayı öldürdü" % vname(near),
			"%s'de bir yasak parşömenin izini sürdü" % vname(near), "%s'de bir evi ateşe verdi" % vname(near)][ci]
		log_event(p, crime)
		LazyFx.g("WorldNews").on_crime(p, ci, near, crime)
		var cr: Array = p.get("crimes", [])
		cr.append(crime)
		p["crimes"] = rank_crimes(cr)
		var e = bingo_of(p)
		if not e.is_empty():
			_sync_bingo(p, e)
	elif r < 0.47 and (_try_path(p) or _kinjutsu(p)):
		var e3 = bingo_of(p)
		if not e3.is_empty():
			_sync_bingo(p, e3)
	elif r < 0.5 and _grow_eye(p):
		var e4 = bingo_of(p)
		if not e4.is_empty():
			_sync_bingo(p, e4)
	elif r < 0.58 and r >= 0.55 and randf() < clampf(1.2 - float(p["level"]) / 150.0, 0.15, 0.9):
		# uzakta da av ninjaları peşinde: zayıf kaçak daha kolay yakalanır (oyuncunun gördüğü dövüşteki kural)
		LazyFx.g("Capture").npc_jail(p, LazyFx.g("Capture")._npc_where(p, false), "Av ninjalarınca yakalandı")
	elif r < 0.55:
		_learn(p)
		var e2 = bingo_of(p)
		if not e2.is_empty():
			_sync_bingo(p, e2)


## Bu etiketlerden (learn) şartsız (need boş) ve rütbesi izin verilen jutsular, karışık
static func _pool(tags: Array, cap: int) -> Array:
	var out = []
	for id in Data.jutsu:
		var j = Data.jutsu[id]
		if not j is Dictionary or String(j.get("need", "")) != "":
			continue
		var l = String(j.get("learn", ""))
		if l in tags and int(Enemy.RANK_I.get(String(j.get("canon_rank", "")), 2)) <= cap:
			out.append(id)
	out.shuffle()
	return out


## Bir yola girer: köyünün yolu (Konoha'da Sekiz Kapı, Suna'da kukla, Iwa'da kil...), kaçaksa karanlık yollar (Jashin, Jiongu)
static func _try_path(p: Dictionary) -> bool:
	if p.has("path") or int(p["level"]) < 40:
		return false
	var opts = []
	for k in PATHS:
		var d: Dictionary = PATHS[k]
		if int(p["level"]) < int(d["lv"]) or bool(d.get("rogue", false)) != is_rogue(p) and bool(d.get("rogue", false)):
			continue
		var vs: Array = d["v"]
		if not vs.is_empty() and not String(p["village"]) in vs:
			continue
		opts.append(k)
	if opts.is_empty() or randf() > 0.35:
		return false
	var k = String(opts.pick_random())
	var cap = Enemy._lv_cap(int(p["level"])) + 1
	var got = _pool(["path:" + k], cap).slice(0, 3)
	if got.is_empty():
		return false
	p["path"] = k
	for id in got:
		if not id in p["jutsu"]:
			(p["jutsu"] as Array).push_front(id)
	p["jutsu"] = (p["jutsu"] as Array).slice(0, 8)
	log_event(p, "%s yolunu öğrendi" % String(PATHS[k]["name"]))
	if is_rogue(p):
		var cr: Array = p.get("crimes", [])
		cr.append("%s öğrendi" % String(PATHS[k]["name"]))
		p["crimes"] = rank_crimes(cr)
	return true


## Kaçak yasak bir parşömen bulur: kinjutsu (Shikabane Bunshin, Sōzō Saisei...)
static func _kinjutsu(p: Dictionary) -> bool:
	if not is_rogue(p) or int(p["level"]) < 70 or randf() > 0.4:
		return false
	var got = _pool(["kinjutsu"], Enemy._lv_cap(int(p["level"])) + 1).filter(func(j): return not j in p["jutsu"])
	if got.is_empty():
		return false
	var id = String(got[0])
	(p["jutsu"] as Array).push_front(id)
	p["jutsu"] = (p["jutsu"] as Array).slice(0, 8)
	var nm = String(Data.jutsu[id].get("name", id))
	log_event(p, "Yasak bir parşömenden %s öğrendi" % nm)
	var cr: Array = p.get("crimes", [])
	cr.append("Yasak jutsu kullanıyor: %s" % nm)
	p["crimes"] = rank_crimes(cr)
	return true


## Göz gelişimi: Sharingan antrenmanla tomoe kazanır; çok güçlü bir EMS sahibi Senju hücresi edinirse Rinnegan uyanır (kanon: Madara)
static func _grow_eye(p: Dictionary) -> bool:
	var e: Array = p.get("eye", [0, 0])
	var k = int(e[0])
	if k == 0 and String(p.get("clan", "")) == "uchiha" and int(p["level"]) >= 25 and not p.get("eye_lost", false):
		# kanon: gözü uyanmamış Uchiha'nın Sharingan'ı ölüm kalım anında / güçlü bir duyguyla açılır
		p["eye"] = [1, 1]
		log_event(p, "Zorlu bir çarpışmada Sharingan'ı uyandı")
		_learn(p)
		return true
	if k == 1 and int(e[1]) < 3 and int(p["level"]) >= 30 + int(e[1]) * 25:
		p["eye"] = [1, int(e[1]) + 1]
		log_event(p, "Sharingan'ı %d tomoe oldu" % (int(e[1]) + 1))
		_learn(p)
		return true
	if k == 5 and int(p["level"]) >= 150 and randf() < 0.08:
		p["eye"] = [6, 3]
		log_event(p, "Bir Senju'nun hücrelerini edindi: Rinnegan uyandı")
		_learn(p)
		Hud.msg("Söylenti: halkalı gözlü biri görülmüş... efsaneler geri mi dönüyor?", Color(0.75, 0.6, 1.0), 7.0)
		return true
	return false


# ------------------------------------------------------------------ kaçış ve Bingo Kitabı
static func defect(p: Dictionary, why: String) -> Dictionary:
	if is_rogue(p) or not alive(p):
		return {}
	p["status"] = "kaçak"
	log_event(p, why)
	p["crimes"] = [why, "%s köyünden kaçtı" % vname(String(p["village"]))]
	var lk: Dictionary = p["look"]
	var rog = LazyFx.g("Outfits").roll("rogue", String(p["village"]))
	var keep = {}
	for k in ["gender", "hair", "hair_style", "skin", "eye", "face", "face_id", "face_cut", "face_v", "eye_art", "beard", "face_mark"]:
		if lk.has(k):
			keep[k] = lk[k]
	var nl = CharacterModel.default_look()
	nl.merge(rog, true)
	var sid = LazyFx.g("Outfits").rogue_set(String(p["clan"]), String(p["village"]), p["els"], p.get("nat", []), bool(p["female"]), String(p["id"]))
	if sid != "":
		nl = LazyFx.g("Outfits").wear_set(nl, sid)   # karakterine uyan gerçek set (klan / kan soyu / doğa / köy)
		nl["band"] = rog.get("band")
	p["set"] = sid
	nl = _ser(nl)
	nl.merge(keep, true)
	nl["band_style"] = "slashed"
	nl["vest"] = null
	nl["village"] = String(p["village"])
	p["look"] = nl
	p["alias"] = ALIAS.pick_random()
	var e = make_bingo(p)
	Missions._bingo()["list"].append(e)
	LazyFx.g("WorldNews").on_defect(p)
	if randf() < 0.6:
		Hud.msg("Haber: %s köyünden %s kaçtı — Bingo Kitabı'nda «%s»" % [vname(String(p["village"])), String(p["name"]), String(p["alias"])], Color(1, 0.6, 0.5), 6.0)
	return e


static func rank_letter(lv: int) -> String:
	return "C" if lv < 70 else ("B" if lv < 120 else ("A" if lv < 175 else "S"))


static func make_bingo(p: Dictionary) -> Dictionary:
	var bb = Missions._bingo()
	var lv = int(p["level"])
	var rank = rank_letter(lv)
	var rd: Array = Missions.BB_RANKS[rank]
	var near: String = Game.world_info["villages"].pick_random()["id"]
	var hide = Missions._spot(near, 250, 1100)
	var e = {"id": int(bb["next"]), "name": String(p["name"]), "alias": String(p.get("alias", ALIAS.pick_random())), "village": String(p["village"]),
		"rank": rank, "bounty": int(randi_range(int(rd[0]), int(rd[1])) / 50) * 50, "crimes": [],
		"element": String((p["els"] as Array)[0]), "hide": hide, "area": [hide[0] + randf_range(-300, 300), hide[1] + randf_range(-300, 300)],
		"known": 450.0, "status": "alive", "tracked": false, "level": lv, "hp": 260.0 + lv * 24.0, "power": LazyFx.g("Stats").npc_power(lv),
		"escorts": int(rd[4]), "escort_kind": rd[5], "look": (p["look"] as Dictionary).duplicate(), "person_id": String(p["id"])}
	bb["next"] = int(bb["next"]) + 1
	# suçları: gerçekten yaptıkları (kaçış sebebi + kaçaklıkta işledikleri); kaçışın arka planı (yas) sebepte zaten var
	for line in (p.get("crimes", []) as Array).slice(-4):
		(e["crimes"] as Array).append(line)
	_sync_bingo(p, e)
	return e


## Bingo kaydı kişinin güncel hâlini taşır (Güç, jutsu, göz, klan, kan soyu)
## Eski kayıttaki kaçak: seti yoksa şimdi giyer (kimliği aynı kalır)
static func rogue_dress(p: Dictionary) -> void:
	if p.has("set") or not is_rogue(p):
		return
	var sid = LazyFx.g("Outfits").rogue_set(String(p["clan"]), String(p["village"]), p["els"], p.get("nat", []), bool(p["female"]), String(p["id"]))
	p["set"] = sid
	if sid == "":
		return
	var lk = Missions._bb_look({"look": p.get("look", {})})
	lk.erase("keep_hair")
	var nl = _ser(LazyFx.g("Outfits").wear_set(lk, sid))
	nl["band_style"] = "slashed"
	p["look"] = nl


static func _sync_bingo(p: Dictionary, e: Dictionary) -> void:
	if not p.has("set") and is_rogue(p):
		rogue_dress(p)
		e["look"] = (p["look"] as Dictionary).duplicate()
	var lv = int(p["level"])
	e["level"] = lv
	e["hp"] = 260.0 + lv * 24.0
	e["power"] = LazyFx.g("Stats").npc_power(lv)
	var rk = rank_letter(lv)
	if rk != String(e.get("rank", "C")):
		e["rank"] = rk
		var rd: Array = Missions.BB_RANKS[rk]
		e["bounty"] = int(randi_range(int(rd[0]), int(rd[1])) / 50) * 50
	e["jutsu"] = (p["jutsu"] as Array).duplicate()
	var all_cr: Array = (e.get("crimes", []) as Array).duplicate()
	all_cr.append_array(p.get("crimes", []))
	e["crimes"] = rank_crimes(all_cr)   # kişinin dünyadaki suçları Bingo kaydına da (eskiden köy saldırısı kayda hiç geçmiyordu)
	if (p.get("nat", []) as Array).size() > 0:
		e["nat"] = (p["nat"] as Array).duplicate()
	if String(p["clan"]) != "":
		e["clan"] = String(p["clan"])
	var eye: Array = p.get("eye", [0, 0])
	if int(eye[0]) > 0:
		e["eye"] = int(eye[0])


## Suç ağırlığı (Bingo / sabıka sırası): köy silme > Kage öldürme > köy saldırısı > cinayet > yasak teknik > kaçış > soygun
static func crime_weight(t: String) -> int:
	var s := t.to_lower()
	# "emrine aldı": gözleriyle kuyruklu canavarı köleleştirmek en büyük suç (2026-12-14 Discord: listenin dibinde kayboluyordu)
	for kw in [["emrine aldı", 100], ["haritadan sildi", 100], ["yerle bir", 95], ["kage'yi öldürdü", 90], ["binaları yıktı", 85], ["saldırdı", 80], ["kuyruklu canavar", 75],
			["öldürdü", 60], ["feda etti", 60], ["yasak", 50], ["ateşe verdi", 45], ["çaldı", 40], ["kaçtı", 30], ["soydu", 20], ["kervan", 20], ["izini sürdü", 15]]:
		if s.find(String(kw[0])) >= 0:
			return int(kw[1])
	return 35


## Tekrarsız, en ağır önde; en fazla 6 suç (en hafifler düşer, en yeniler değil)
static func rank_crimes(arr: Array) -> Array:
	var seen := {}
	var out: Array = []
	for i in range(arr.size() - 1, -1, -1):   # aynı ağırlıkta yeni olan önde
		var t := String(arr[i])
		if t == "" or seen.has(t):
			continue
		seen[t] = true
		out.append(t)
	out.sort_custom(func(a, b): return crime_weight(String(a)) > crime_weight(String(b)))
	return out.slice(0, 6)


static func bingo_of(p: Dictionary) -> Dictionary:
	for e in Missions._bingo()["list"]:
		if String(e.get("person_id", "")) == String(p["id"]) and e["status"] == "alive":
			return e
	return {}


## Bingo Kitabı yeni bir ad istediğinde: kalıp kaçak yerine dünyadan gerçek biri. Henüz listede olmayan bir kaçak varsa o;
## yoksa köyünden kaçmaya en yatkın kişi (yaslı, sadakatsiz) şimdi kaçar. Kimse yoksa {} (eski kalıp devreye girer).
static func bingo_from_world(vid := "", force := true) -> Dictionary:
	if not data().get("init", false):
		return {}
	for id in all():
		var p: Dictionary = all()[id]
		if is_rogue(p) and alive(p) and not p.has("jailed") and bingo_of(p).is_empty() and (vid == "" or String(p["village"]) == vid):
			var e = make_bingo(p)
			Missions._bingo()["list"].append(e)
			return e
	if not force:
		return {}   # liste doldurmak için kimse zorla kaçırılmaz: yalnız zaten kaçmış olanlar
	var cands = all().values().filter(func(p): return alive(p) and not is_rogue(p) and int(p["rank"]) >= 1 and (vid == "" or String(p["village"]) == vid))
	if cands.is_empty():
		return {}
	cands.sort_custom(func(a, b): return (100 - int(a.get("loyalty", 50)) + (40 if a.get("grief", false) else 0)) > (100 - int(b.get("loyalty", 50)) + (40 if b.get("grief", false) else 0)))
	var pick: Dictionary = cands[randi() % mini(4, cands.size())]
	return defect(pick, _defect_reason(pick))


## Bingo hedefi öldürüldü: kişi de ölür (yakını yasa girer — o da kaçabilir, uyanabilir)
static func on_bingo_killed(e: Dictionary) -> void:
	var pid = String(e.get("person_id", ""))
	if pid == "" or not all().has(pid):
		return
	all()[pid]["slain_by_player"] = true
	_die(all()[pid], "Bingo avcısı tarafından öldürüldü")


# ------------------------------------------------------------------ sahaya çıkış (köy takımı, düello, karşılaşma)
## Kişinin dövüş kalıbı: kendi Güç'ü, klanı, element(ler)i ve öğrendiği jutsular (AI eşitliği: aynı jutsu sistemi)
## Dünya ninjasının silahı: her üç kişiden biri silah taşır. Kişiye bağlı ve kalıcı (kimliğinden türer, her karşılaşmada aynı);
## havuz sabit liste değil, dükkânda satılan sıradan silahların tamamı (yeni eklenen silah kendiliğinden girer).
static func weapon_of(p: Dictionary) -> String:
	if p.has("weapon"):
		return String(p["weapon"])
	var h = absi(String(p.get("id", "")).hash())
	if h % 100 >= 34:
		return ""
	var ws: Array = ChuninExam._plain_weapons()
	if ws.is_empty():
		return ""
	return String(ws[absi((String(p.get("id", "")) + "/silah").hash()) % ws.size()])


static func arch_of(p: Dictionary, outfit := "") -> Dictionary:
	var lv = int(p["level"])
	var a: Dictionary
	var vid = String(p["village"])
	if String(p["clan"]) != "":
		a = ClanWorld.make_enemy(String(p["clan"]), lv, {"outfit": outfit if outfit != "" else ("rogue" if is_rogue(p) else "chunin"), "village": vid, "female": bool(p["female"])})
	else:
		a = Enemy.archetype("rogue", 0)
		a["no_clan"] = true
	a["element"] = String((p["els"] as Array)[0])
	var js: Array = (p["jutsu"] as Array).filter(func(j): return Data.jutsu.has(j) and eye_ok(p, String(j)))
	if not js.is_empty():
		a["jutsu"] = js.slice(0, 6)
		a.erase("auto_jutsu")
	a["name"] = String(p["name"])
	a["respawn"] = false
	if is_rogue(p):
		# av ninjalarından sağ kurtulmuş kaçak: en az C-rank gücünde ve Bingo kaçakları gibi elit dövüşür
		lv = maxi(lv, 35)
		LazyFx.g("Stats").npc_ninja(a, lv, 1.3)
		a["guard"] = 0.55
		a["sub"] = 0.4
		a["skill"] = clampf(0.18 + lv * 0.0045, 0.3, 0.85)
		for jid in Enemy.auto_jutsu("rogue", String(a["element"]), lv):
			if (a.get("jutsu", []) as Array).size() >= 6:
				break
			if not jid in a.get("jutsu", []):
				a["jutsu"] = (a.get("jutsu", []) as Array) + [jid]
	else:
		LazyFx.g("Stats").npc_ninja(a, lv)
	a["look"] = look_of(p)
	var wpn = weapon_of(p)
	if wpn != "" and String(a["look"].get("weapon_r", "") if a["look"].get("weapon_r") != null else "") == "":
		a["look"] = (a["look"] as Dictionary).duplicate()
		a["look"]["weapon_r"] = wpn   # silahını taşır, dövüşte çeker ve o silahın kombosuyla vurur (oyuncuyla aynı kurallar)
	LazyFx.g("Friends").arm_given(a, p)   # verdiğin Altı Yol hazinesi: tekniğini de kullanır (oyuncuyla aynı "own:" şartı)
	a["world_person"] = String(p["id"])
	if p.get("heir", false):   # Amegakure'nin Rinnegan'lı yetimi: Rinnegan teknikleriyle dövüşür (Gedō Mazō dahil; WorldAkatsuki.heir_fight)
		a["jutsu"] = ["shinra_tensei", "bansho_ten_in", "gakido", "shurado", "kuchiyose_gedo_mazo"] + (a.get("jutsu", []) as Array).filter(func(j): return not j in ["shinra_tensei", "bansho_ten_in", "gakido", "shurado", "kuchiyose_gedo_mazo"]).slice(0, 2)   # aynı teknik iki kez olmasın (Gedō Mazō iki yuvada: çağrı sıklığı ikiye katlanıyordu)
		a.erase("auto_jutsu")
		a["skill"] = maxf(float(a.get("skill", 0.4)), 0.6)
	LazyFx.g("WorldAmbition").arch(a, p)   # bedenine canavar mühürlüyse jinchūriki olarak dövüşür
	WorldAkatsuki.dress(a, p)  # Akatsuki üyesi: kızıl bulutlu pelerin
	return a


## Sahneye çıktıktan sonra: gözleri (Sharingan, uyanmış Mangekyō...) ve klan davranışı
static func after_spawn(e: Node, p: Dictionary) -> void:
	var eye: Array = p.get("eye", [0, 0])
	if String(p["clan"]) != "" or int(eye[0]) > 0:
		ClanWorld.after_spawn_enemy(e, String(p["clan"]), int(p["level"]), int(eye[0]))
	e.set_meta("world_person", String(p["id"]))


## Köy takımı için gerçek insanlar: jōnin hoca + 3 genin / chūnin üçlüsü (yoksa boş: eski üretim)
static func team_people(vid: String, chunin: bool, used: Dictionary) -> Array:
	if not data().get("init", false):
		return []
	var pool = all().values().filter(func(p): return String(p["village"]) == vid and alive(p) and not is_rogue(p) and not p.get("missing", false) and not used.has(String(p["id"])))
	var out = []
	var need = [1, 1, 1] if chunin else [2, 0, 0, 0]
	for rk in need:
		var c = pool.filter(func(p): return int(p["rank"]) == rk and not used.has(String(p["id"])))
		if c.is_empty():
			return []
		var p: Dictionary = c.pick_random()
		used[String(p["id"])] = true
		out.append(p)
	return out


# ------------------------------------------------------------------ her düşman kaynağı (yol, görev, köy, örgüt...) dünyadan gerçek biri
## Enemy.setup başında: adı özelleştirilmemiş sıradan kaçak / köy ninjası kalıbı, dünyada uygun Güç'teki gerçek birine dönüşür
## (kimliği, klanı, gözü, element(ler)i, kendi jutsuları). Kalıbın Güç'ü ve canı korunur (görev zorluğu bozulmaz).
const GENERIC_NAMES := ["Kaçak Ninja", "Ses Ninjası", "Kumo Chunin", "Kiri Chunin", "Iwa Chunin", "Suna Chunin", "Konoha Chunin"]
const FILL_P := 0.8
static var _active := {}   # kişi -> sahadaki düşman (aynı kişi aynı anda iki yerde olmasın)


static func fill_enemy(a: Dictionary) -> void:
	if Game.profile.is_empty() or not data().get("init", false):
		return
	if a.has("world_person") or a.get("no_world", false) or a.has("beast") or a.has("legend") or a.has("clan") or a.has("clan_force"):
		return
	if not String(a.get("name", "")) in GENERIC_NAMES or randf() > FILL_P:
		return
	var k = String(a.get("kind", ""))
	var rogue = k in ["rogue", "oto"]
	var vid = String((a.get("look", {}) as Dictionary).get("village", k))
	if not rogue and not vid in MAJOR + MINOR:
		return
	var lv = int(a.get("level", 20))
	var tol = maxf(15.0, lv * 0.3)
	var cands = []
	for id in all():
		var p: Dictionary = all()[id]
		if not alive(p) or p.get("missing", false) or is_rogue(p) != rogue or absf(int(p["level"]) - lv) > tol:
			continue
		if not rogue and String(p["village"]) != vid:
			continue
		var on = _active.get(id)
		if on is WeakRef and on.get_ref() != null:
			continue
		cands.append(p)
	if cands.is_empty():
		return
	var p: Dictionary = cands.pick_random()
	a["name"] = String(p["name"]) + (" (Kaçak)" if rogue else "")
	var keep_band = (a.get("look", {}) as Dictionary).get("band")
	a["look"] = look_of(p)
	if not rogue and keep_band != null:
		a["look"]["band"] = keep_band
	a["element"] = String((p["els"] as Array)[0])
	var js: Array = (p["jutsu"] as Array).filter(func(j): return Data.jutsu.has(j) and eye_ok(p, String(j)))
	if not js.is_empty():
		a["jutsu"] = js.slice(0, 6)
		a.erase("auto_jutsu")
	if String(p["clan"]) != "":
		a["clan"] = String(p["clan"])
	else:
		a["no_clan"] = true
	a["world_person"] = String(p["id"])


## Enemy._ready: gözler / klan davranışı, sahada işaretle
static func on_enemy_ready(e: Node) -> void:
	var p = get_p(String(e.arch.get("world_person", "")))
	if p.is_empty():
		return
	_active[String(p["id"])] = weakref(e)
	var eye: Array = p.get("eye", [0, 0])
	var c = String(p["clan"])
	if c != "" and (int(eye[0]) > 0 or int(ClanWorld.EYE_KIND.get(c, 0)) == 0) and not e.has_node("ClanTrait"):
		ClanWorld.after_spawn_enemy(e, c, int(p["level"]), int(eye[0]))   # klan davranışı + kendi gözü (uyanmamışa göz yok)
	elif int(eye[0]) > 0 and not e.has_meta("eyes"):
		Eyes.give_enemy_eyes(e, int(eye[0]), int(eye[1]))
	if e.has_meta("eyes") and int(eye[0]) > 0:
		e.set_meta("eyes", {"kind": int(eye[0]), "lvl": int(eye[1]), "ems": bool(p.get("ems_line", false)) or (int(eye[0]) == 6 and c == "uchiha" and not p.get("heir", false))})   # Sharingan seviyesi kişininki; ems: Rinnegan Mangekyō soyundan mı (Susanoo şartı)
	e.set_meta("world_person", String(p["id"]))
	LazyFx.g("WorldAmbition").arm(e, p)   # güce takmış kişi / Kage: Susanoo kademesi, emrindeki canavarlar


## Kamui boyutuna yutuldu: ölmedi, kayıp (dünya akışlarının dışında); boyuttan salınınca on_kamui_released geri getirir
static func on_kamui_taken(e: Node) -> void:
	var p = get_p(String(e.arch.get("world_person", "")))
	if p.is_empty() or not alive(p):
		return
	p["missing"] = true
	p["kamui"] = true
	log_event(p, "Kamui boyutuna çekildi")


static func on_kamui_released(id: String) -> void:
	var p = get_p(id)
	if p.is_empty() or not alive(p) or not p.get("kamui", false):
		return
	p.erase("kamui")
	p["missing"] = false
	log_event(p, "Kamui boyutundan döndü")


## Enemy.die: dünyadaki kişi de ölür (Bingo kaydı varsa o da kapanır); yakını yas tutar, intikam/uyanış zinciri başlar
static func on_enemy_died(e: Node, info: Dictionary) -> void:
	var p = get_p(String(e.arch.get("world_person", "")))
	if p.is_empty() or not alive(p):
		return
	var by_player = info.get("attacker") == Game.player
	if by_player:
		p["slain_by_player"] = true
	elif is_rogue(p):
		# AI eşitliği: oyuncu gibi kaçak NPC de yasanın adamına yenilince çoğu zaman yakalanır, hapse götürülür
		var where = LazyFx.g("Capture").npc_capture_where(p, info.get("attacker"))
		if where != "":
			LazyFx.g("Capture").npc_jail(p, where, "Av ninjalarına yenilip yakalandı")
			return
	_die(p, "%s ile savaşırken öldü" % (String(Game.profile.get("name", "bir ninja")) if by_player else "düşmanları"))
	var b = bingo_of(p)
	if not b.is_empty():
		b["status"] = "dead"
		b["tracked"] = false

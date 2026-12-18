extends Node
## Çevrede gezen ninja takımları: bir jōnin + üç genin (bazen chūnin üçlüsü), köyler arası yollarda göreve gider ya da döner.
## Oyuncu büyüse de görünürler (dünya oyuncuya göre değil). Konuşulabilir: nereye gittiklerini, hangi rütbe görevde olduklarını söylerler.
## Aynı anda en fazla 2 takım; oyuncudan 260 m uzaklaşan takım dağılır (yerine bir süre sonra başkası çıkar).

const MAX_TEAMS := 2
const GENIN_M := ["Haruto", "Kaito", "Sōta", "Ren", "Daiki", "Yūma", "Takumi", "Riku", "Kenji", "Shin"]
const GENIN_F := ["Hina", "Kotone", "Aiko", "Suzuha", "Nanami", "Yui", "Ayane", "Emi", "Kaede", "Mio"]   # kanon isim yok (Sakura/Rin/Mei çıkarıldı)
## Kanon karakter adları: eski kayıtlarda kalmışsa özgün adla değiştirilir
const CANON := ["Naruto", "Sasuke", "Sakura", "Kakashi", "Hinata", "Shikamaru", "Ino", "Chōji", "Choji", "Neji", "Lee", "Tenten", "Gaara", "Temari",
	"Kankurō", "Kankuro", "Rin", "Obito", "Minato", "Kushina", "Itachi", "Mei", "Jiraiya", "Tsunade", "Orochimaru", "Kiba", "Shino", "Sai", "Yamato",
	"Asuma", "Kurenai", "Gai", "Iruka", "Konohamaru", "Boruto", "Sarada", "Mitsuki", "Himawari", "Haku", "Zabuza", "Hashirama", "Tobirama", "Madara",
	"Nagato", "Konan", "Yahiko", "Deidara", "Sasori", "Kisame", "Hidan", "Kakuzu", "Karin", "Suigetsu", "Jūgo", "Kabuto", "Shisui", "Hiruzen"]
const LINES := ["D-rank bir işten dönüyoruz. Bütün gün bir kedinin peşindeydik...", "Hocamız bizi sınır karakoluna götürüyor. İlk C-rank görevimiz!",
	"Bir tüccarı yanındaki köye kadar koruyacağız.", "Chūnin Sınavı yaklaşıyor, her gün antrenman yapıyoruz.",
	"Takım olmak zormuş... ama birbirimizi bırakmıyoruz.", "Yolda kaçak izleri gördük, dikkatli ol."]
const SENSEI_LINES := ["Öğrencilerimle göreve gidiyoruz. Yolumuzdan sapma, genç.", "Bu üçünden iyi ninjalar çıkacak, göreceksin.",
	"Sınırda hareket var. Sen de gözünü açık tut."]

var teams: Array = []   # [{"nodes": [...], "dest": Vector3, "dir": Vector3}]
var t := 20.0


func _process(dt: float) -> void:
	if Game.paused or Game.player == null or Game.profile.is_empty():
		return
	var pp: Vector3 = Game.player_anchor()   # Kamui boyutunda: bıraktığı yere göre
	# takımları yürüt: lider hedefe, diğerleri liderin arkasında üçgen dizilişte
	for tm in teams.duplicate():
		var ns: Array = tm["nodes"].filter(func(n): return is_instance_valid(n) and not n.dead)
		if Orgs.is_rogue() and not Missions.quiet() and not ns.is_empty() and not Orgs.welcome(String((ns[0].get_meta("vt", [""]) as Array)[0])) and ns[0].global_position.distance_to(pp) < 22.0 and not tm.get("hostile", false):
			Hud.msg("«Kaçak! Bu o — alnındaki çizik!» Köyün takımı seni tanıdı.", Color(1, 0.45, 0.35))
			_team_attack(tm, false)
			continue
		if ns.is_empty() or ns[0].global_position.distance_to(pp) > 260.0 or ns[0].global_position.distance_to(tm["dest"]) < 6.0:
			for n in tm["nodes"]:
				if is_instance_valid(n):
					n.queue_free()
			teams.erase(tm)
			continue
		# üyelerden biri düelloda: takım yerinde bekler (2026-12-08 Discord: gizlenen hoca takımla yürümeye devam ediyor,
		# düello bedeniyle birlikte "aynı adlı iki jōnin" görünüyordu)
		if ns.any(func(x): return x.has_meta("sparring")):
			for x in ns:
				x.goal = x.global_position
			continue
		var lead = ns[0]
		# yol boyunca: sıradaki yol noktasına yürür, varınca bir sonrakine geçer (eskiden kırdan dümdüz kesip geçiyorlardı)
		var path: Array = tm.get("path", [])
		while path.size() > 1 and Vector2(lead.global_position.x - path[0].x, lead.global_position.z - path[0].z).length() < 5.0:
			path.pop_front()
		var aim: Vector3 = path[0] if not path.is_empty() else tm["dest"]
		lead.goal = aim
		var fw: Vector3 = (aim - lead.global_position)
		fw.y = 0
		fw = fw.normalized() if fw.length() > 0.1 else Vector3.FORWARD
		var sd = fw.cross(Vector3.UP)
		for i in range(1, ns.size()):
			var off = -fw * (2.2 + 1.6 * int((i + 1) / 2)) + sd * (1.6 if i % 2 == 1 else -1.6) * (1.0 if i < 3 else 0.0)
			ns[i].goal = lead.global_position + off
			ns[i].speed = lead.speed * 1.15 if ns[i].global_position.distance_to(ns[i].goal) > 3.0 else lead.speed
	t -= dt
	if t > 0.0:
		return
	t = randf_range(50.0, 90.0)
	if teams.size() >= MAX_TEAMS or not _outdoors(pp) or Missions.quiet():
		return   # sınav sürerken gezen takım çıkmaz
	_spawn(pp)


## Oyuncu baygınken: uyanacağı yerin çevresindeki takımlar yoluna gider, birkaç dakika yenisi çıkmaz
func clear_near(pos: Vector3, r: float) -> void:
	for tm in teams.duplicate():
		var ns: Array = tm["nodes"].filter(func(n): return is_instance_valid(n))
		if ns.any(func(n): return n.global_position.distance_to(pos) < r):
			for n in ns:
				n.queue_free()
			teams.erase(tm)
	t = maxf(t, 240.0)


func _outdoors(p: Vector3) -> bool:
	if Interiors.inst and Interiors.inst.inside != "":
		return false
	if p.y > Game.terrain_height(p.x, p.z) + 300.0 or Game.terrain_height(p.x, p.z) < -1.0:
		return false
	return true


## Oyuncunun yakınındaki yolda, yol boyunca ~120 m ötede başlayıp oyuncunun yanından geçerek ~400 m giden nokta dizisi.
## Yakında yol yoksa boş.
func _road_path(pp: Vector3) -> Array:
	var ang = randf() * TAU
	var a: Array = Game.road_walk(pp, pp + Vector3(cos(ang), 0, sin(ang)) * 50.0, 150.0, randf_range(100.0, 140.0))
	if a.size() < 2:
		return []
	var start: Vector3 = a[a.size() - 1]
	if start.distance_to(pp) < 60.0 or Game.terrain_height(start.x, start.z) < -0.5:
		return []
	var out: Array = Game.road_walk(start, start + (start - pp), 20.0, 400.0)   # oyuncuya doğru olan yön
	if out.size() < 2 or (out[0] as Vector3).distance_to(out[out.size() - 1]) < 60.0:
		return []
	return out


func _spawn(pp: Vector3) -> void:
	# oyuncunun önünde, yanından geçecek bir rota: yan taraftan çıkıp karşıya doğru yürürler
	var fw: Vector3 = Game.player.face_dir() if Game.player.has_method("face_dir") else Vector3.FORWARD
	fw.y = 0
	var side = fw.cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0)
	var start = pp + fw * randf_range(60.0, 100.0) + side * randf_range(50.0, 80.0)
	start = Missions.open_ground(start, 25.0)
	start.y = Game.ground_height(start.x, start.z)
	if Game.terrain_height(start.x, start.z) < -0.5:
		return
	if LazyFx.g("VillageFall").dead_at(start) or LazyFx.g("VillageFall").dead_at(pp):
		return   # yok olmuş köyün yıkıntısında devriye / takım gezmez
	var dest = start - side * randf_range(220.0, 320.0) + fw * randf_range(-40.0, 40.0)
	dest.y = Game.ground_height(dest.x, dest.z)
	# yakında yol varsa takım yolun üstünde doğar ve yolu izler (göreve giden / dönen takım); yol yoksa kırdan geçer
	var path: Array = _road_path(pp)
	if not path.is_empty():
		start = path.pop_front()
		dest = path[path.size() - 1]
	var vid = LazyFx.g("Outfits").village_near(start)
	var hi: Dictionary = Progress.HOME_VILLAGES.get(vid, Progress.HOME_VILLAGES["konoha"])
	# köyün kalıcı takımlarından biri (isimleri, görünüşleri, rütbeleri kayıtlı; tanışınca dost olurlar)
	if LazyFx.g("VillageFall").down(vid):
		return   # yok olmuş köyün takımı yollara çıkmaz
	var ros: Array = roster(vid)
	var busy = []
	for tm0 in teams:
		busy.append(tm0.get("key", ""))
	var free = []
	for k in ros.size():
		if not "%s:%d" % [vid, k] in busy:
			free.append(k)
	if free.is_empty():
		return
	var ti: int = free.pick_random()
	var team: Dictionary = ros[ti]
	var nodes = []
	var people: Array = team["people"]
	for pi in people.size():
		var person: Dictionary = people[pi]
		var fid = String(person.get("fid", ""))
		var f: Dictionary = LazyFx.g("Friends").all().get(fid, {})
		if not f.is_empty() and (String(f.get("status", "")) != "" or f.get("party", false)):
			continue   # ölmüş / kaçmış / senin takımında: bu yürüyüşte yok
		var wp0 = WorldPeople.get_p(String(person.get("wid", "")))
		if not wp0.is_empty() and (not WorldPeople.alive(wp0) or WorldPeople.is_rogue(wp0)):
			continue   # dünyada ölmüş ya da köyünden kaçmış
		var rank = int(f.get("rank", person["rank"])) if not f.is_empty() else int(person["rank"])
		var look = LazyFx.g("Friends").look_of({"look": person["look"], "rank": rank})
		look["band"] = hi["band"]
		look["band_style"] = "head"
		look["village"] = vid
		look["age"] = "adult" if rank >= 1 else "teen"
		if rank >= 1:
			# köyün kendi chūnin/jōnin seti (yelek modeli, üst/alt, koruyucular): eskiden yalnız yelek RENGİ köyün, modeli Konoha'nındı
			LazyFx.g("Outfits").village_set(look, vid, rank >= 2)
		await CharacterModel.ready_turn(self, look)   # yüzü / saçı arka planda hazırlanır, üyeler ayrı karelerde kurulur (donma olmasın)
		var n = EncounterNPC.new()
		n.team = "neutral"
		var nm = String(f.get("name", person["name"])) if not f.is_empty() else String(person["name"])
		n.display = "%s (%s)" % [nm, LazyFx.g("Friends").RANKS[clampi(rank, 0, 3)] if rank < 2 else "Jōnin"]
		n.mode = "march"
		n.speed = 4.0
		var lk = CharacterModel.default_look()
		lk.merge(look, true)
		n.look = lk
		var pm = await CharacterModel.staged_model(self, lk)   # model aşama aşama, sahne dışında kurulur
		if not is_inside_tree():
			n.free()
			return
		if pm != null:
			n.model = pm
		n.line = String((SENSEI_LINES if rank >= 2 else LINES).pick_random())
		n.set_meta("vt", [vid, ti, pi])
		n.add_to_group("ambient_team")   # doğrudan vurulunca takım saldırıya geçer (Combat.provoke)
		n.on_talk = _talk
		get_tree().current_scene.add_child(n)
		var q = start + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		q.y = Game.ground_height(q.x, q.z)
		n.global_position = q
		n.home = q
		n.goal = dest
		nodes.append(n)
	if nodes.is_empty():
		return
	teams.append({"nodes": nodes, "dest": dest, "path": path, "key": "%s:%d" % [vid, ti]})


## Köyün kalıcı takımları (ilk görüldüğünde üretilir, kayda yazılır): 4 genin takımı (jōnin hoca + 3 genin) ve 1 chūnin üçlüsü
## Köy takımları için tekrar etmeyen isim: önce kısa genin listesi, tükenince geniş isim havuzu (ClanWorld), en son ek
static func _unique_name(female: bool, used: Dictionary) -> String:
	var pools = [GENIN_F if female else GENIN_M, ClanWorld.GIVEN_F if female else ClanWorld.GIVEN_M]
	for pool in pools:
		var free = (pool as Array).filter(func(x): return not used.has(x))
		if not free.is_empty():
			return free.pick_random()
	var base = String(((GENIN_F if female else GENIN_M) as Array).pick_random())
	var k = 2
	while used.has("%s %d" % [base, k]):
		k += 1
	return "%s %d" % [base, k]


static func roster(vid: String) -> Array:
	var p = Game.profile
	if not p.has("vteams"):
		p["vteams"] = {}
	if p["vteams"].has(vid):
		for tm in p["vteams"][vid]:
			for pe in tm["people"]:
				if String(pe["name"]) in CANON:
					var fem = String((pe.get("look", {}) as Dictionary).get("gender", "m")) == "f"
					pe["name"] = ((GENIN_F if fem else GENIN_M) as Array).pick_random()
		# eski kayıt onarımı: aynı köy takımlarında tekrar eden isim (isim havuzu tükenince chūnin üçlüsünün hepsi "Kenji" oluyordu)
		var seen = {}
		for tm in p["vteams"][vid]:
			for pe in tm["people"]:
				var nm0 = String(pe["name"])
				if seen.has(nm0):
					var fem2 = String((pe.get("look", {}) as Dictionary).get("gender", "m")) == "f"
					var nn = _unique_name(fem2, seen)
					pe["name"] = nn
					var fid0 = String(pe.get("fid", ""))
					if fid0 != "" and LazyFx.g("Friends").all().has(fid0):
						LazyFx.g("Friends").all()[fid0]["name"] = nn
						LazyFx.g("Friends").all()[fid0]["title"] = "%s takımı" % String(tm["people"][0]["name"])
				seen[String(pe["name"])] = true
		return p["vteams"][vid]
	var out = []
	var used = {}
	var wused = {}
	for ti in 5:
		var chunin = ti == 4
		var people = []
		# dünyanın gerçek insanlarından takım (Güç'ü, klanı, jutsuları, hayatı WorldPeople'da): yoksa eski üretim
		for wp in WorldPeople.team_people(vid, chunin, wused):
			used[String(wp["name"])] = true
			people.append({"name": String(wp["name"]), "rank": int(wp["rank"]), "look": wp["look"], "fid": "", "wid": String(wp["id"])})
		if not people.is_empty():
			out.append({"people": people})
			continue
		for i in (3 if chunin else 4):
			var female = randf() < 0.45
			var nm = _unique_name(female, used)
			used[nm] = true
			var rank = 1 if chunin else (2 if i == 0 else 0)
			var look = {"gender": "f" if female else "m", "hair_style": ["kısa", "uzun", "kase", "dağınık", "topuz", "diken", "atkuyruğu"].pick_random(),
				"hair": Color(randf_range(0.05, 0.9), randf_range(0.05, 0.7), randf_range(0.05, 0.6)), "top": Color(randf_range(0.15, 0.8), randf_range(0.15, 0.7), randf_range(0.15, 0.7))}
			people.append({"name": nm, "rank": rank, "look": LazyFx.g("Friends")._ser(look), "fid": ""})
		out.append({"people": people})
	p["vteams"][vid] = out
	return out


## Gezen takım üyesiyle konuşma: tanışmadıysan tanış (kalıcı dost kaydı), tanıştıysan dostluk seçenekleri
func _talk(n: Node) -> void:
	var vt: Array = n.get_meta("vt", [])
	if vt.is_empty():
		Hud.dialog(n.display, n.line, [])
		return
	var ros: Array = roster(String(vt[0]))
	var person: Dictionary = ros[int(vt[1])]["people"][int(vt[2])]
	var fid = String(person.get("fid", ""))
	if fid != "" and LazyFx.g("Friends").all().has(fid):
		var f: Dictionary = LazyFx.g("Friends").all()[fid]
		var opts = LazyFx.g("Friends")._friend_opts(fid, null)
		opts.append({"label": "Nereye gidiyorsunuz?", "cb": func(): Hud.dialog(String(f["name"]), n.line, [])})
		Hud.dialog(String(f["name"]), LazyFx.g("Friends").greeting(fid), opts)
		return
	var nm = String(person["name"])
	var tm_of = func() -> Dictionary:
		for tm in teams:
			if n in tm["nodes"]:
				return tm
		return {}
	if Orgs.is_rogue() and not Orgs.welcome(String((n.get_meta("vt", [""]) as Array)[0])):
		Hud.dialog(n.display, "Kaçak! Alnındaki çizik her şeyi anlatıyor. Teslim ol!", [
			{"label": "Savaş", "cb": func():
				var tm2 = tm_of.call()
				if not tm2.is_empty():
					_team_attack(tm2, false)},
			{"label": "Kaç", "cb": func(): pass}])
		return
	Hud.dialog(n.display, n.line, [
		{"label": "Dostça düello teklif et", "cb": func(): _spar(n, person, String(vt[0]))},
		{"label": "Saldır! (köyde suç sayılır)", "cb": func():
			var tm3 = tm_of.call()
			if not tm3.is_empty():
				_team_attack(tm3, true)},
		{"label": "Kendini tanıt", "cb": func():
			# yoldaki kişinin kendisi tanıdık olur (Discord Cottos: konuşunca aynı adla, başka görünüşte bir kopyası doğuyordu):
			# görünüş yürüyen modelinkiyle aynı (köy yeleği dahil), takım yolda olduğu sürece köyde ayrıca doğmaz
			var lk: Dictionary = (n.look as Dictionary).duplicate(true) if n.get("look") is Dictionary else LazyFx.g("Friends").look_of({"look": person["look"], "rank": person["rank"]})
			lk["gender"] = String(lk.get("gender", "m"))
			var hv := String(vt[0])
			var hvp: Vector3 = Game.from_map(Vector2(float(Game.village(hv).get("x", 0)), float(Game.village(hv).get("y", 0))))
			hvp.y = Game.ground_height(hvp.x, hvp.z)
			var id = LazyFx.g("Friends").add_person(nm, lk, int(person["rank"]), "patrol", hv, hvp, "%s takımı" % String(ros[int(vt[1])]["people"][0]["name"]))
			LazyFx.g("Friends").all()[id]["away"] = Time.get_unix_time_from_system() + 600.0   # görevde: yolda
			person["fid"] = id
			Hud.dialog(nm, "Ben %s, %s. Takımımla göreve gidiyoruz — köyde görürsen selam ver!" % [nm, LazyFx.g("Friends").RANKS[clampi(int(person["rank"]), 0, 3)]], [])},
		{"label": "Kolay gelsin.", "cb": func(): pass}])


## Takım gerçek savaşçıya döner: her üye rütbesine göre köy ninjası (jōnin hoca güçlü, geninler zayıf ve kalabalık).
## crime: oyuncu saldırdıysa köyde suç; kaçağı tanıyıp saldırdılarsa suç yok.
## Oyuncu takımdan birine doğrudan vurdu (Combat.provoke): tüm takım düşmana dönüşür
func provoke(n: Node) -> void:
	for tm in teams:
		if n in tm["nodes"] and not tm.get("hostile", false):
			Hud.msg("«Saldırı! Hepiniz, düzene girin!»", Color(1, 0.45, 0.35))
			_team_attack(tm, not Orgs.is_rogue())   # kaçak zaten aranıyor: ek suç yok
			return


func _team_attack(tm: Dictionary, crime: bool) -> void:
	tm["hostile"] = true
	var at0 := Vector3.ZERO
	for n in tm["nodes"]:
		if not is_instance_valid(n) or n.dead:
			continue
		var vt: Array = n.get_meta("vt", ["konoha", 0, 0])
		var ros: Array = roster(String(vt[0]))
		var person: Dictionary = ros[int(vt[1])]["people"][int(vt[2])]
		var rank := int(person["rank"])
		var wp = WorldPeople.get_p(String(person.get("wid", "")))
		var a: Dictionary
		if not wp.is_empty():
			a = WorldPeople.arch_of(wp, "jonin" if rank >= 2 else "chunin")   # gerçek kişi: kendi Güç'ü, klanı, gözü, jutsuları
		else:
			a = Orgs._village_arch(String(vt[0]), int(vt[2]), "jonin" if rank >= 2 else "chunin")
			a["no_clan"] = true
			LazyFx.g("Stats").npc_ninja(a, [15, 35, 60][clampi(rank, 0, 2)] + randi_range(0, 10))   # genin ~15, chūnin ~35, jōnin ~60   # ortak NPC eğrisi (köy jōnin'iyle aynı)
		a["name"] = String(n.display)
		a["respawn"] = false
		a["look"] = (n.look as Dictionary).duplicate()
		var e := Enemy.new()
		e.setup(a)
		e.adopt_model(n)   # yürüyen NPC'nin modeli düşmana geçer (yeniden kurulmaz: 3-4 model aynı karede donduruyordu)
		get_tree().current_scene.add_child(e)
		if not wp.is_empty():
			WorldPeople.after_spawn(e, wp)
		var at: Vector3 = Missions.open_ground(n.global_position, 6.0)
		e.global_position = at
		e.home = at
		e.team = "enemy"
		e.target = Game.player
		e.state = "chase"
		at0 = at
		n.queue_free()
	tm["nodes"] = []
	if crime:
		LazyFx.g("Crime").commit(LazyFx.g("Crime").ATTACK, "Yoldaki köy takımına saldırdın", at0, String(tm.get("key", "konoha:0")).split(":")[0])   # takım tanık: köyleri bilir


## Dostça düello: tek üye kendi rütbesinin gücüyle dövüşür, canı %25'e inince pes eder; kazanırsan tanışırsınız (bağ +6)
func _spar(n: Node, person: Dictionary, vid: String) -> void:
	if not is_instance_valid(n):
		return
	var rank := int(person["rank"])
	var wp = WorldPeople.get_p(String(person.get("wid", "")))
	var a: Dictionary
	if not wp.is_empty():
		a = WorldPeople.arch_of(wp, "jonin" if rank >= 2 else "chunin")
	else:
		a = Orgs._village_arch(vid, 0, "jonin" if rank >= 2 else "chunin")
		a["no_clan"] = true
		LazyFx.g("Stats").npc_ninja(a, [15, 35, 60][clampi(rank, 0, 2)])
	a["name"] = "%s (düello)" % String(person["name"])
	a["respawn"] = false
	a["look"] = (n.look as Dictionary).duplicate()
	var at: Vector3 = n.global_position
	n.visible = false
	if n.get("model") != null and is_instance_valid(n.model):
		n.model.visible = false
	n.set_meta("sparring", true)
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	if not wp.is_empty():
		WorldPeople.after_spawn(e, wp)
	e.global_position = at
	e.home = at
	e.team = "enemy"
	e.set_meta("faction", "duel")
	e.target = Game.player
	e.state = "chase"
	var t := ClanTrait.new()   # teslim olma mekanizması (can %25 altı): klansız düello rakibi
	t.name = "ClanTrait"
	t.clan = ""
	t.duel = true
	e.add_child(t)
	t.on_yield = func(won: bool):
		if is_instance_valid(n):
			n.visible = true
			if n.get("model") != null and is_instance_valid(n.model):
				n.model.visible = true
			n.remove_meta("sparring")
			n.global_position = e.global_position if is_instance_valid(e) else at
		if won:
			Progress.add_xp(20 + int(a["level"]) * 6)
			var fid = String(person.get("fid", ""))
			if fid == "" or not LazyFx.g("Friends").all().has(fid):
				var lk = LazyFx.g("Friends").look_of({"look": person["look"], "rank": person["rank"]})
				fid = LazyFx.g("Friends").add_person(String(person["name"]), lk, rank, "patrol", vid, at, "")
				person["fid"] = fid
			LazyFx.g("Friends").add_bond(fid, 6)
			Hud.dialog(String(person["name"]), "İyi dövüştün! Bir dahaki sefere ben kazanacağım. Yolun açık olsun.", [])
	Hud.banner("DOSTÇA DÜELLO", String(person["name"]), Color(0.9, 0.85, 0.55))

extends Node
## Kage sistemi (autoload "Kage"):
##  Kage adaylığı ve seçimi (konsey oyları + daimyō desteği + rakip aday + köy savunma denemesi + yemin töreni),
##  Kage olarak köy yönetimi (ninja takımlarına görev dağıtma, bütçe, akademi/hastane/savunma/pazar/istihbarat yatırımları —
##  köyde görünür değişiklikler), diplomasi (diğer köylerle ilişki/ittifak/gerilim), köy olayları, Beş Kage Zirvesi.

signal relations_changed()
signal became_kage()

const GREAT := ["konoha", "suna", "kiri", "kumo", "iwa"]
const DAY_LEN := 240.0          # Kage masasında 1 gün (gerçek saniye)
const RANK_POWER := {"D": 25, "C": 50, "B": 90, "A": 140, "S": 210}
const RANK_PAY := {"D": 4000, "C": 12000, "B": 30000, "A": 70000, "S": 160000}
## Hazineye giren pay (2026-11-30 kullanıcı: "görevden dönen takımlar aşırı para getiriyor, günlük kazanç aşırı fazla"):
## kanonda müşterinin ödediği ücretin çoğu görevi yapan ninjaya gider; köy payı %30
const VILLAGE_CUT := 0.3
## Takım başına günlük maaş (eskiden 600) ve yatırımların bakımı (KageInvest.upkeep): hazine artık kendiliğinden dolmaz
const SQUAD_WAGE := 1500
const IDLE_WAGE := 600
const UPGRADES := {
	"akademi": ["Akademi", "Her seviye yeni bir genin takımı ve daha güçlü mezunlar.", "book"],
	"hastane": ["Hastane", "Yaralı takımlar daha hızlı iyileşir, görevlerde ölüm riski azalır.", "heart"],
	"savunma": ["Savunma", "Sur gözcü kuleleri, istila ve baskınlarda daha az kayıp.", "rock"],
	"pazar": ["Pazar ve Ticaret", "Günlük gelir artar, tüccarlar köye akın eder.", "coin"],
	"istihbarat": ["İstihbarat", "Görev başarı şansı ve Bingo Kitabı ipuçları artar.", "eye"],
}
const SQUAD_NAMES := ["Takım Hayabusa", "Takım Kagerō", "Takım Tsubaki", "Takım Raijin", "Takım Kurenai-ha", "Takım Iwatsuki", "Takım Mizuchi", "Takım Shirasagi"]
const MEMBER_NAMES := ["Arata", "Benika", "Chōji-ro", "Daigo", "Emi", "Fuyuki", "Genma-ro", "Hikari", "Isamu", "Jun", "Kaede", "Ryūsei", "Mai", "Nobu", "Otoha", "Riku", "Sakon", "Tamaki", "Ukyō", "Yae"]
const CLIENTS := ["Daimyō Sarayı", "Tüccar Loncası", "Ateş Tapınağı Rahipleri", "Köy Çiftçileri", "Liman Kaptanı", "Demir Ülkesi Elçisi", "Kaplıca Kasabası Muhtarı", "Sınır Köyü Muhtarı"]
const JOBS := {"D": ["Kayıp kedi", "Tarla işi", "Tapınak temizliği"], "C": ["Kervan eskortu", "Haydut temizliği", "Köprü inşaatı koruması"],
	"B": ["Casus avı", "Sınır devriyesi", "Kaçakçı baskını"], "A": ["Daimyō muhafızlığı", "Kaçak jōnin takibi", "Gizli belge teslimi"], "S": ["Akatsuki istihbaratı", "Savaş önleme müzakeresi", "Kuyruklu canavar takibi"]}
const KAGE_NAMES := {"konoha": "Hokage Hōjō Akitsugu", "suna": "Kazekage Sabaku-ha Raiden", "kiri": "Mizukage Kirisame Utsuho", "kumo": "Raikage Ikazuchi Gōki", "iwa": "Tsuchikage Iwanaga Dosan"}

var _decor: Node3D
var _decor_sig := ""
var _reign_t := 900.0
const REIGN_CHECK := 1500.0    # gerçek sn: her ~25 dk'da bir Kage değişimi zarı
const REIGN_REASONS := ["yaşlandı ve şapkasını bıraktı", "bir savaşta şehit düştü", "konsey tarafından görevden alındı", "bir suikaste kurban gitti", "ağır bir hastalığa yenik düştü"]


## ---------------------------------------------------------------- dinamik Kage (her oyunda farklı)
## Kage'ler zamanla değişir: emeklilik, savaş, suikast... Halef o köyün Elit Jōnin dostlarından biri olabilir
## (Friends: rank 3) ya da köyün klanlarından rastgele bir ninja. Yeni Kage'nin sana bakışı köyler arası ilişkiyi etkiler.
func reign(vid: String) -> Dictionary:
	if Game.profile.is_empty():
		return {}
	return p().get("reigns", {}).get(vid, {})


func kage_name(vid: String) -> String:
	if is_kage() and vid == Progress.home():
		return "%s %s" % [Progress.kage_title(vid), String(p().get("name", ""))]
	var r = reign(vid)
	if not r.is_empty() and LazyFx.g("RogueBonds").generic_name(String(r.get("name", ""))):
		# eski kayıt: unvanla Kage olmuş ("Av-Ninjası") -> gerçek ad (dost kaydı da)
		var nn = "%s %s" % [String(Missions.BB_FAMILY.pick_random()), ClanWorld.GIVEN_M.pick_random()]
		r["name"] = nn
		var fid = String(r.get("friend", ""))
		if fid != "" and LazyFx.g("Friends").all().has(fid):
			LazyFx.g("Friends").all()[fid]["name"] = nn
	if not r.is_empty():
		return "%s %s" % [Progress.kage_title(vid), String(r["name"])]
	return KAGE_NAMES.get(vid, Progress.kage_title(vid))


## KageAttire.look için kişilik (saç/cinsiyet/ten); yoksa boş -> sabit kişilik
func kage_persona(vid: String) -> Dictionary:
	var r = reign(vid)
	if r.is_empty():
		return {}
	var out = {}
	for k in r.get("persona", {}):
		var v = r["persona"][k]
		out[k] = Color(float(v[0]), float(v[1]), float(v[2])) if v is Array else v
	return out


## ---------------------------------------------------------------- köy baskınları (savaşlar kâğıt üstünde kalmasın)
## Arası savaş seviyesinde (ilişki ≤ -40) olan bir köy, sen köyündeyken kapıya baskın düzenler (gergin köyler daha nadir).
## Baskıncılar + komutan kapıdan girer; köyün ninjaları seninle savunur. Püskürtürsen itibar ve ödül; ilişki daha da gerilir.
var _raid_t := 600.0
var raid := {}    # {"from", "nodes": [Enemy], "allies": [Enemy], "t"}


func _raid_tick(dt: float) -> void:
	if not raid.is_empty():
		_raid_watch(dt)
		return
	_raid_t -= dt
	if _raid_t > 0.0:
		return
	_raid_t = randf_range(600.0, 1100.0)
	if Orgs.is_rogue() or Missions.quiet():
		return
	var home = Progress.home()
	var v = Game.village(home)
	if v.is_empty() or Game.to_map(Game.player.global_position).distance_to(Vector2(v["x"], v["y"])) > float(v["r"]) * 1.1:
		return
	# antlaşmalı (ateşkes / saldırmazlık) ya da müttefik köy baskın göndermez (2026-11-30 kullanıcı: "non-aggression
	# ülkelerden raid gelmesin")
	var calm = func(x): return LazyFx.g("WorldRelations").treaty(home, x) != "" or LazyFx.g("WorldRelations").pact(home, x) == "ittifak"
	var foes = GREAT.filter(func(x): return x != home and relation(x) <= -40 and not calm.call(x))
	var tense = GREAT.filter(func(x): return x != home and relation(x) < 0 and relation(x) > -40 and not calm.call(x))
	var from = ""
	if not foes.is_empty() and randf() < 0.6:
		from = String(foes.pick_random())
	elif not tense.is_empty() and randf() < 0.15:
		from = String(tense.pick_random())
	if from != "":
		start_raid(from)


func _ninja_of(vid: String, i: int, lv: int, team: String, look_ov := {}) -> Enemy:
	var kind = vid if vid in ["kumo", "kiri", "iwa", "suna"] else "rogue"
	var a = Enemy.archetype(kind, i)
	a["respawn"] = false
	if kind == "rogue":
		# "kaçak" kalıbı herhangi bir köyün klanını verebiliyordu (2026-12-02 kullanıcı: "Kusa'da baskında Konoha klanları geliyor"):
		# köy ninjası yalnız köyünün kendi klanından olur, yoksa klansız sıradan ninja
		var vcl: Array = Data.clans.keys().filter(func(c): return c != "none" and vid in Data.clans[c].get("villages", []) and not WorldPeople.clan_extinct(String(c), vid))
		if not vcl.is_empty() and randf() < 0.3:
			a["clan_force"] = String(vcl.pick_random())
		else:
			a["no_clan"] = true
	LazyFx.g("Stats").npc_ninja(a, lv)
	a["xp"] = 40 + lv * 8 if team == "enemy" else 0
	a["ryo"] = 10 + lv if team == "enemy" else 0   # ceset parası (2026-12-03: 20 + 3*sv çok kolay para)
	if String(a["element"]) == "":
		a["element"] = ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random()   # 5 doğa eşit
	var auto = Enemy.auto_jutsu(kind, String(a["element"]), lv)
	if not auto.is_empty():
		a["jutsu"] = auto
	var L: Dictionary = a["look"]
	L["village"] = vid
	L["band_style"] = "head"
	if vid == Progress.home():
		var hi = Progress.home_info()
		L["band"] = hi["band"]
	LazyFx.g("Outfits").village_set(L, vid)
	a["name"] = "%s %s" % [String(Game.village(vid).get("name", vid)).trim_suffix("gakure"), "Akıncısı" if team == "enemy" else "Muhafızı"]
	if not look_ov.is_empty():
		a["look"] = look_ov.duplicate(true)   # savaşa katılan köy ninjası: kendi görünüşüyle
	var e = Enemy.new()
	e.setup(a)
	e.team = team
	if team == "player":
		e.set_meta("teammate", true)
		e.set_meta("respawn", false)
	return e


## Dünyadaki gerçek kişi savaş alanına: kendi Güç'ü, klanı, gözü, jutsuları; ölürse dünyada da ölür
func _real_ninja(wp: Dictionary, team: String) -> Enemy:
	var a = WorldPeople.arch_of(wp, "jonin" if int(wp["rank"]) >= 2 else "chunin")
	var lv = int(wp["level"])
	a["xp"] = 40 + lv * 8 if team == "enemy" else 0
	a["ryo"] = 10 + lv if team == "enemy" else 0   # ceset parası (2026-12-03: 20 + 3*sv çok kolay para)
	if team == "player" and String(wp["village"]) == Progress.home():
		a["look"]["band"] = Progress.home_info()["band"]
	var e = Enemy.new()
	e.setup(a)
	e.team = team
	if team == "player":
		e.set_meta("teammate", true)
		e.set_meta("respawn", false)
	return e


func start_raid(from: String) -> void:
	var home = Progress.home()
	var v = Game.village(home)
	var gates: Array = v.get("gates", [180.0])
	var c = Vector2(v["x"], v["y"])
	# oyuncuya en yakın kapı
	var pm = Game.to_map(Game.player.global_position)
	var best = float(gates[0])
	var bd = 1e12
	for g in gates:
		var gp = c + Vector2(sin(deg_to_rad(float(g))), cos(deg_to_rad(float(g)))) * float(v["r"]) * 0.9
		if gp.distance_to(pm) < bd:
			bd = gp.distance_to(pm)
			best = float(g)
	var gate = c + Vector2(sin(deg_to_rad(best)), cos(deg_to_rad(best))) * float(v["r"]) * 0.88
	var at = Missions.open_ground(Game.from_map(gate), 40.0)
	var lv = randi_range(20, 30)   # akın gücü köylerin kendi gücü (oyuncuya göre değil)
	raid = {"from": from, "nodes": [], "allies": [], "t": 0.0, "at": at}
	var n = randi_range(6, 10)
	# akıncılar ve savunanlar dünyanın gerçek ninjaları (en güçlüsü komutan); yetmezse adsız akıncı tamamlar
	var foes: Array = WorldDay.war_party(from, n + 1)
	var guards: Array = WorldDay.war_party(home, maxi(5, n - 1), false)
	if not foes.is_empty():
		var sum = 0
		for wp in foes:
			sum += int(wp["level"])
			WorldPeople.log_event(wp, "%s baskınına katıldı" % String(v.get("name", home)))
		lv = int(sum / float(foes.size()))   # adsız akıncılar da bu takımın gücünde
	for i in n + 1:
		var e: Enemy
		if i == n and not foes.is_empty():
			e = _real_ninja(foes[0], "enemy")
			e.display_name = "Akın Komutanı %s" % String(foes[0]["name"])
		elif i < foes.size() - 1:
			e = _real_ninja(foes[i + 1], "enemy")
		else:
			e = _ninja_of(from, i, lv + (6 if i == n else randi_range(-3, 2)), "enemy")
			if i == n:
				e.display_name = "%s Akın Komutanı" % String(Game.village(from).get("name", from)).trim_suffix("gakure")
				e.max_hp *= 2.0
				e.hp = e.max_hp
		get_tree().current_scene.add_child(e)
		var q = Missions.open_ground(at + Vector3(randf_range(-18, 18), 0, randf_range(-18, 18)), 25.0)
		e.global_position = q
		e.home = q
		e.wander_to = Game.player.global_position
		raid["nodes"].append(e)
	for i in maxi(5, n - 1):   # köyün muhafızları da gelir: akıncı sayısına yakın (10'a 1 savunma olmasın)
		var d: Enemy
		if i < guards.size():
			d = _real_ninja(guards[i], "player")
			WorldPeople.log_event(guards[i], "Köyü %s baskınına karşı savundu" % String(Game.village(from).get("name", from)))
		else:
			d = _ninja_of(home, i, lv + randi_range(-2, 3), "player")
		get_tree().current_scene.add_child(d)
		# kapının köy tarafında, akıncılara 15-30 m: oyuncu uzaktaysa da savunma kapıda başlar (eskiden oyuncu yönünde 700 m ötede boşta kalıyorlardı)
		var inward = (Game.from_map(c) - at)
		inward.y = 0
		inward = inward.normalized() if inward.length() > 1.0 else Vector3.FORWARD
		var q = Missions.open_ground(at + inward * randf_range(15.0, 30.0) + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)), 25.0)
		d.global_position = q
		d.home = q
		d.wander_to = at
		FX.smoke_puff(q + Vector3.UP, 0.8, 10)
		raid["allies"].append(d)
	p()["waypoint"] = [at.x, at.y, at.z, "Olay: Baskın"]
	p()["track"] = "waypoint"
	var fn = String(Game.village(from).get("name", from))
	Hud.banner("BASKIN!", "%s ninjaları köyün kapısına dayandı! Köyünü savun." % fn, Color(1, 0.3, 0.25))
	Sfx.play("roar", null, 0.7, 0.5)


## Baskın sırasında yakındaki köy ninjaları (Chūnin/Jōnin, devriye, nöbetçi, ninja klan sakinleri) izlemez: savaşa katılır.
## Köylü düğümü gizlenir, yerine aynı görünüşte savaşan bir müttefik çıkar; baskın bitince köylü geri gelir.
func _raid_rally() -> void:
	raid["rally_t"] = float(raid.get("rally_t", 0.0)) - get_process_delta_time()
	if float(raid["rally_t"]) > 0.0:
		return
	raid["rally_t"] = 1.0
	if not raid.has("rallied"):
		raid["rallied"] = []
	if (raid["rallied"] as Array).size() >= 12:
		return
	var at: Vector3 = raid["at"]
	var lv = int(p().get("level", 1))
	for vg in get_tree().get_nodes_in_group("talkers"):
		if (raid["rallied"] as Array).size() >= 12:
			break
		if not vg is Villager or not vg.visible or vg.get("interior") or not LazyFx.g("Friends").is_ninja(vg):
			continue
		var gp: Vector3 = vg.global_position
		if gp.distance_to(at) > 180.0 and (Game.player == null or gp.distance_to(Game.player.global_position) > 90.0):
			continue
		var lk = vg.get("look")
		var rw = WorldPeople.get_p(String(vg.get_meta("world_person", "")))
		var d: Enemy
		if not rw.is_empty() and WorldDay._free(rw):
			d = _real_ninja(rw, "player")   # sokaktaki gerçek ninja: kendi gücü ve jutsularıyla savaşa girer
			WorldPeople.log_event(rw, "Baskında köyü savundu")
		else:
			d = _ninja_of(Progress.home(), (raid["rallied"] as Array).size(), lv + randi_range(-3, 2), "player", lk if lk is Dictionary else {})
			d.display_name = String(vg.get("display")) if vg.get("display") else d.display_name
		vg.visible = false
		vg.process_mode = Node.PROCESS_MODE_DISABLED
		(raid["rallied"] as Array).append(vg)
		_rally_add(d, gp, raid, "raid", at)


## Köyünde dövüşürken köy ninjaları yardıma gelir (2026-11-27, kullanıcı: "ben savaşırken izliyorlar"): baskın dışında da,
## oyuncu kendi köyünde ve kaçak değilken 35 m içinde onu hedef almış yabancı düşman varsa 50 m içindeki köy ninjaları (en çok 6)
## baskındaki gibi müttefike döner; düşman 6 sn görünmezse sokaktaki hallerine dönerler. Köyün kendi insanı (suç sonrası),
## düello / antrenman rakibi ve sınav dövüşleri hariç.
var assist := {}
var _assist_cd := 0.0


## Takımdakileri gönder (2026-12-03 Discord: "katılmadığım halde takımdayım, takımdan çıkma seçeneği olmalı"):
## dostlar köyde bekler, genin takımı / öğrenciler bu görevde gelmez, yardıma gelen muhafızlar dağılır, kalan yardımcılar çekilir.
func dismiss_team() -> int:
	var n := 0
	if Exams.cur != "" or int(ChuninExam.stage) != 0:
		Hud.msg("Sınav sürerken takımını gönderemezsin.", Color(1, 0.7, 0.4))
		return 0
	var F = LazyFx.g("Friends")
	for id in F.party_ids():
		if F.set_party(id, false):
			n += 1
	var sq: Dictionary = Game.profile.get("squad", {})
	if not sq.is_empty():
		sq["follow"] = false
	var ps: Dictionary = Game.profile.get("pupils", {})
	if ps is Dictionary and not ps.is_empty():
		ps["follow"] = false
	_assist_cd = 60.0
	if not assist.is_empty():
		assist["calm"] = 99.0
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is Enemy and is_instance_valid(f) and not f.is_dead() and f.get_meta("teammate", false) == true:
			if f.has_meta("escort") or f.has_meta("pain_path") or f.has_meta("kage_guard") or f.has_meta("on_talk"):
				continue   # görevin korunan kişisi, kendi tekniğin (Altı Yol), Kage muhafızın, hikâye yol arkadaşı gönderilmez
			FX.smoke_puff(f.global_position + Vector3.UP, 0.8, 10)
			f.queue_free()
			n += 1
	for vg in assist.get("rallied", []):
		if is_instance_valid(vg):
			vg.visible = true
			vg.process_mode = Node.PROCESS_MODE_INHERIT
	assist = {}
	Hud.msg("Takımındakiler gitti; tek başınasın." if n > 0 else "Yanında takım yok.", Color(0.7, 0.9, 1.0))
	return n
func _assist_tick(dt: float) -> void:
	if not raid.is_empty() or Game.player == null:
		return
	var pp: Vector3 = Game.player.global_position
	var home = Progress.home()
	var hv = Game.village(home)
	var inside = not hv.is_empty() and Vector2(pp.x, -pp.z).distance_to(Vector2(hv["x"], hv["y"])) < float(hv["r"]) * 1.05
	var threats: Array = []
	if inside and not Orgs.is_rogue() and int(ChuninExam.stage) == 0 and Exams.cur == "" and not (Interiors.inst and Interiors.inst.inside != ""):
		for e in get_tree().get_nodes_in_group("fighters"):
			if not e is Enemy or e.dead or e.team != "enemy" or e.target != Game.player:
				continue
			if String(e.get_meta("faction", "")) == home or Combat.friendly_bout(e) or e.global_position.distance_to(pp) > 35.0:
				continue
			# 2026-12-03 Discord ("rastgele muhafızlarla takımdayım, katılmadım"): hedefi hâlâ sen olan ama boşta duran / kaçan
			# düşman (ör. otlukta izini kaybetmiş) tehdit sayılıyordu; muhafızlar hiç dağılmayıp takım panelinde kalıyordu
			if String(e.get("state")) in ["idle", "flee"]:
				continue
			threats.append(e)
	# muhafızların yardımı en çok 90 sn: sonra dağılır, 60 sn yeniden gelmez (bitmeyen kovalamaca takımı kalıcı yapmasın)
	if not assist.is_empty():
		assist["age"] = float(assist.get("age", 0.0)) + dt
		if float(assist["age"]) > 90.0:
			threats.clear()
			assist["calm"] = 99.0
			_assist_cd = 60.0
	_assist_cd = maxf(0.0, _assist_cd - dt)
	if _assist_cd > 0.0 and assist.is_empty():
		return
	if threats.is_empty():
		if not assist.is_empty():
			assist["calm"] = float(assist.get("calm", 0.0)) + dt
			if float(assist["calm"]) > 6.0:
				for d in assist.get("allies", []):
					if is_instance_valid(d):
						FX.smoke_puff(d.global_position + Vector3.UP, 0.8, 10)
						d.queue_free()
				for vg in assist.get("rallied", []):
					if is_instance_valid(vg):
						vg.visible = true
						vg.process_mode = Node.PROCESS_MODE_INHERIT
				assist = {}
		return
	if assist.is_empty():
		assist = {"allies": [], "rallied": [], "t": 0.0, "calm": 0.0}
	assist["calm"] = 0.0
	assist["t"] = float(assist["t"]) - dt
	if float(assist["t"]) <= 0.0 and (assist["rallied"] as Array).size() < 6:
		assist["t"] = 0.8
		var lv = int(p().get("level", 1))
		for vg in get_tree().get_nodes_in_group("talkers"):
			if (assist["rallied"] as Array).size() >= 6:
				break
			if not vg is Villager or not vg.visible or vg.get("interior") or not LazyFx.g("Friends").is_ninja(vg) or vg.global_position.distance_to(pp) > 50.0:
				continue
			var lk = vg.get("look")
			var rw = WorldPeople.get_p(String(vg.get_meta("world_person", "")))
			var d: Enemy
			if not rw.is_empty() and WorldDay._free(rw):
				d = _real_ninja(rw, "player")
			else:
				d = _ninja_of(home, (assist["rallied"] as Array).size(), lv + randi_range(-3, 2), "player", lk if lk is Dictionary else {})
				d.display_name = String(vg.get("display")) if vg.get("display") else d.display_name
			vg.visible = false
			vg.process_mode = Node.PROCESS_MODE_DISABLED
			(assist["rallied"] as Array).append(vg)
			_rally_add(d, vg.global_position, assist, "assist")
	for d in assist["allies"]:
		if not is_instance_valid(d) or d.is_dead() or (d.target != null and is_instance_valid(d.target) and not d.target.is_dead()):
			continue
		var best: Node3D = null
		var bd = 1e9
		for e in threats:
			var dd = d.global_position.distance_to(e.global_position)
			if dd < bd:
				bd = dd; best = e
		if best != null:
			d.home = best.global_position
			d.target = best
			d.state = "chase"


## Yardıma gelen köylünün savaşçı modeli sahne dışında aşama aşama kurulur, sonra sahneye çıkar. Eskiden 6 kişi aynı karede
## tam kuruluyordu: köyde saldırı başlayınca tek karede 280-410 ms donma (2026-12-14 ölçüm; baskında 12 kişiye kadar)
## which: "assist" ya da "raid" (A o sözlük); wander: baskında müttefikin yürüyeceği yer
func _rally_add(d: Enemy, at: Vector3, A: Dictionary, which: String, wander = null) -> void:
	var m = await CharacterModel.staged_model(self, d.look)
	if not is_same(get(which), A) or not is_inside_tree():   # yardım / baskın bitti, sahne değişti: hiç çıkmaz
		if is_instance_valid(m):
			m.free()
		if is_instance_valid(d):
			d.free()
		return
	if is_instance_valid(m):
		d.model = m
	get_tree().current_scene.add_child(d)
	d.global_position = at
	d.home = at
	if wander is Vector3:
		d.wander_to = wander
	(A["allies"] as Array).append(d)
	if which == "assist":
		Combat.popup_text(d.global_position + Vector3.UP * 2.3, "Köyde saldırı! Yardıma geldim!", Color(0.6, 0.9, 1.0))


## Oyuncu baskında öldü: baskıncılar kazanır — köyü yağmalayıp çekilir (itibar ve kasa kaybı), olay biter
func lose_raid() -> void:
	if raid.is_empty():
		return
	var from = String(raid["from"])
	for e in (raid["nodes"] as Array) + (raid["allies"] as Array):
		if is_instance_valid(e) and not e.is_dead():
			FX.smoke_puff(e.global_position + Vector3.UP, 0.8, 10)
			e.queue_free()
	for vg in raid.get("rallied", []):
		if is_instance_valid(vg):
			vg.visible = true
			vg.process_mode = Node.PROCESS_MODE_INHERIT
	if p().has("waypoint") and String(p()["waypoint"][3]) == "Olay: Baskın":
		p().erase("waypoint")
		p()["track"] = ""
	Missions._rep(Progress.home(), -15)
	Hud.banner("BASKIN KAYBEDİLDİ", "%s baskıncıları köyü yağmalayıp çekildi." % Game.village(from).get("name", from), Color(0.9, 0.35, 0.3))
	LazyFx.g("Journal").add("Baskında yenildim; %s köyü yağmalayıp çekildi." % Game.village(from).get("name", from), "milestone")
	raid = {}


func _raid_watch(dt: float) -> void:
	if raid.is_empty():
		return
	raid["t"] = float(raid["t"]) + dt
	_raid_rally()
	var alive = (raid["nodes"] as Array).filter(func(e): return is_instance_valid(e) and not e.is_dead())
	for e in alive:
		if e.target == null and Game.player and e.global_position.distance_to(Game.player.global_position) < 200.0:
			e.wander_to = Game.player.global_position
	# müttefikler boşta beklemez: hedefi yoksa en yakın akıncıya yürür ve ona saldırır
	if not alive.is_empty():
		for d in raid["allies"]:
			if not is_instance_valid(d) or d.is_dead() or (d.target != null and is_instance_valid(d.target) and not d.target.is_dead()):
				continue
			var best: Node3D = null
			var bd = 1e9
			for e in alive:
				var dd = d.global_position.distance_to(e.global_position)
				if dd < bd:
					bd = dd
					best = e
			if best != null:
				d.home = best.global_position   # devriye/takip tasmasi savaş alanına taşınır (eve dönüp boşta kalmasın)
				if bd < 40.0:
					d.target = best
					d.state = "chase"
				else:
					d.wander_to = best.global_position
					d.state_t = 0.0
	if alive.is_empty() or float(raid["t"]) > 600.0:
		var won = alive.is_empty()
		var from = String(raid["from"])
		for e in alive + raid["allies"]:
			if is_instance_valid(e):
				FX.smoke_puff(e.global_position + Vector3.UP, 0.8, 10)
				e.queue_free()
		for vg in raid.get("rallied", []):   # savaşa katılan köy ninjaları yeniden sokakta
			if is_instance_valid(vg):
				vg.visible = true
				vg.process_mode = Node.PROCESS_MODE_INHERIT
		if p().has("waypoint") and String(p()["waypoint"][3]) == "Olay: Baskın":
			p().erase("waypoint")
			p()["track"] = ""
		if won:
			var lv = int(p().get("level", 1))
			Progress.add_ryo(300 + lv * 40)
			Progress.add_xp(200 + lv * 30)
			Missions._rep(Progress.home(), 25)
			change_relation(from, -5)
			Hud.banner("BASKIN PÜSKÜRTÜLDÜ", "Köyün seni kahraman olarak anıyor (+25 itibar, +%d Ryō)" % (300 + lv * 40), Color(0.6, 1.0, 0.7))
		else:
			Missions._rep(Progress.home(), -10)
			Hud.banner("BASKINCILAR ÇEKİLDİ", "Köy hasar gördü; akıncılar ganimetle kaçtı.", Color(1, 0.6, 0.4))
		raid = {}


func _reign_tick(dt: float) -> void:
	_reign_t -= dt
	if _reign_t > 0.0:
		return
	_attire_fix()
	_reign_t = REIGN_CHECK * randf_range(0.7, 1.3)
	var cands = GREAT.filter(func(v): return not (is_kage() and v == Progress.home()))
	if cands.is_empty() or randf() > 0.45:
		return
	succeed(String(cands.pick_random()))


## Eski kayıt onarımı (bir kez): Kage iken üstündeki ortak "Kage Shōzoku" cübbesi köyünün kendi cübbesi + şapkasıyla değişir
## (Kazekage yeşil şapka + kırmızı kenarlı Hokage cübbesi giyiyordu)
func _attire_fix() -> void:
	if not is_kage() or Game.profile.get("flags", {}).get("kage_attire_v2", false):
		return
	Game.profile["flags"]["kage_attire_v2"] = true
	var eq = LazyFx.g("Gear").equipped(Game.profile, "set")
	if eq.is_empty() or String(eq.get("id", "")) != "set_kage":
		return
	_grant_attire()


## Belirli bir dost Kage olur (darbe / seçim kampanyası)
func force_successor(vid: String, fid: String, reason: String) -> void:
	if is_kage() and vid == Progress.home():
		Hud.msg("%s seni devirmeye kalktı ama başaramadı!" % LazyFx.g("Friends").all()[fid]["name"], Color(1, 0.5, 0.4))
		return
	if not p().has("reigns"):
		p()["reigns"] = {}
	var f: Dictionary = LazyFx.g("Friends").all()[fid]
	var title = Progress.kage_title(vid)
	var gen = int(reign(vid).get("gen", 4)) + 1
	var persona = {}
	var lk = LazyFx.g("Friends").look_of(f)
	for k in ["gender", "hair", "hair_style", "skin"]:
		if lk.has(k):
			persona[k] = [lk[k].r, lk[k].g, lk[k].b] if lk[k] is Color else lk[k]
	f["kage"] = vid
	f["party"] = false
	LazyFx.g("Friends").log_event(f, "%s oldu!" % title)
	p()["reigns"][vid] = {"name": String(f["name"]), "gen": gen, "persona": persona, "friend": fid}
	Hud.banner("YENİ %s: %s" % [title.to_upper(), String(f["name"]).to_upper()], reason, Color(1, 0.8, 0.45))
	if vid != Progress.home():
		change_relation(vid, 20 if int(f["bond"]) >= 30 else (-25 if int(f["bond"]) <= -30 else 0))


## Kage'nin klanı (reign kaydı; eski kayıtlarda adın soyadından)
func kage_clan(vid: String) -> String:
	var r = reign(vid)
	if r.has("clan"):
		return String(r["clan"])
	var nm = String(r.get("name", KAGE_NAMES.get(vid, "")))
	for c in Data.clans:
		if c != "none" and ClanWorld.clan_name(c) != "" and nm.begins_with(ClanWorld.clan_name(c)):
			return c
	return ""


## Kage savaşta öldü (baskında oyuncu öldürdü): herkese haber, köy yas tutar, halef seçilir
func kage_killed(vid: String, by_player: bool) -> void:
	var old = kage_name(vid)
	var vn = String(Game.village(vid).get("name", vid))
	Hud.banner("%s ÖLDÜ" % old.to_upper(), "%s'in lideri %s." % [vn, "senin elinden düştü" if by_player else "savaşta düştü"], Color(0.9, 0.2, 0.2))
	LazyFx.g("Journal").add("%s'i öldürdüm." % old if by_player else "%s öldü." % old, "milestone")
	TailedBeasts._news("HABER", "%s öldü! %s yasta." % [old, vn])
	if by_player:
		Orgs.add_infamy(800)
		change_relation(vid, -60)
		var hm := Progress.home()
		if not (hm != "" and hm != vid and LazyFx.g("WorldRelations").at_war(hm, vid)):
			# savaş ilan etmeden Kage suikastı (2026-12-03): köy halkı kan davası güder; köyün varsa o köy de sana savaş açar (kanon)
			Orgs.feud_start(vid)
			if hm != "" and hm != vid and not Orgs.is_rogue():
				LazyFx.g("WorldRelations").declare_war(vid, hm)
		LazyFx.g("VillageFall").on_kage_killed(vid, true)
		if LazyFx.g("VillageFall").siege(vid):
			return   # kuşatma: köy lidersiz kalır, yeni Kage ancak kuşatma kalkınca seçilir
	succeed(vid, "savaşta öldürüldü")


func succeed(vid: String, why := "") -> void:
	if not p().has("reigns"):
		p()["reigns"] = {}
	var old = kage_name(vid)
	var title = Progress.kage_title(vid)
	var gen = int(reign(vid).get("gen", 4)) + 1
	var who = ""
	var persona = {}
	var fid = ""
	if why == "":
		why = String(REIGN_REASONS.pick_random())
	WorldDay.kage_leave(vid, why)   # eski Kage gerçek kişiyse: şapkayı bırakır ya da ölür
	var wkage: Dictionary = {}
	# o köyün Elit Jōnin dostları önce düşünülür
	var fs: Dictionary = LazyFx.g("Friends").all()
	var strong: Array = LazyFx.g("KageArts").STRONG.get(vid, [])
	var elite = fs.keys().filter(func(k): return String(fs[k].get("village", "")) == vid and int(fs[k].get("rank", 0)) >= 3 and LazyFx.g("Friends").available(fs[k]) and String(fs[k].get("clan", "")) in strong)   # Kage hep güçlü klandan
	if not elite.is_empty() and randf() < 0.6:
		fid = String(elite.pick_random())
		var f: Dictionary = fs[fid]
		who = String(f["name"])
		var lk = LazyFx.g("Friends").look_of(f)
		for k in ["gender", "hair", "hair_style", "skin"]:
			if lk.has(k):
				persona[k] = [lk[k].r, lk[k].g, lk[k].b] if lk[k] is Color else lk[k]
		f["kage"] = vid
		f["party"] = false
		LazyFx.g("Friends").log_event(f, "%s oldu!" % title)
		f["news"] = "İnanabiliyor musun? Artık %s benim. Kapım sana her zaman açık." % title
	elif not WorldDay.kage_candidate(vid).is_empty():
		# köyün gerçek ninjalarından: en güçlü, hedefi bu olan, güçlü klandan gelen
		wkage = WorldDay.kage_candidate(vid)
		who = String(wkage["name"])
		var wl = WorldPeople.look_of(wkage)
		for k in ["gender", "hair", "hair_style", "skin"]:
			if wl.has(k):
				persona[k] = [wl[k].r, wl[k].g, wl[k].b] if wl[k] is Color else wl[k]
		WorldDay.kage_take(wkage, vid)
	else:
		var clans: Array = (LazyFx.g("KageArts").STRONG.get(vid, []) as Array).filter(func(c): return Data.clans.has(c) and not WorldPeople.clan_extinct(String(c), vid))   # Kage hep köyün güçlü klanlarından (yok olmuş klandan seçilmez)
		var fem = randf() < 0.3
		var kclan = String(clans.pick_random()) if not clans.is_empty() else ""
		who = ClanWorld.person_name(kclan, fem) if kclan != "" else "%s %s" % [String(Missions.BB_FAMILY.pick_random()), (ClanWorld.GIVEN_F if fem else ClanWorld.GIVEN_M).pick_random()]
		var hc = [Color(0.1, 0.1, 0.12), Color(0.82, 0.82, 0.84), Color(0.35, 0.22, 0.12), Color(0.6, 0.2, 0.15), Color(0.85, 0.8, 0.5)].pick_random()
		persona = {"gender": "f" if fem else "m", "hair": [hc.r, hc.g, hc.b], "hair_style": ["geriye", "kısa", "uzun", "diken", "topuz", "savas_yelesi", "bilge_yelesi"].pick_random(),
			"beard": not fem and randf() < 0.5}
	p()["reigns"][vid] = {"name": who, "gen": gen, "persona": persona, "friend": fid}
	if fid != "":
		p()["reigns"][vid]["clan"] = String(fs[fid].get("clan", ""))
	if not wkage.is_empty():
		p()["reigns"][vid]["wid"] = String(wkage["id"])
		if String(wkage["clan"]) != "":
			p()["reigns"][vid]["clan"] = String(wkage["clan"])
	if fid == "" and who != "":
		for c2 in Data.clans:
			if c2 != "none" and ClanWorld.clan_name(c2) != "" and who.begins_with(ClanWorld.clan_name(c2)):
				p()["reigns"][vid]["clan"] = c2   # Kage'nin klanı: baskında klanının en güçlü teknikleriyle dövüşür
				break
	var vn = String(Game.village(vid).get("name", vid))
	Hud.banner("YENİ %s: %s" % [title.to_upper(), who.to_upper()], "%s %s. %s'in %d. %s'i yemin etti." % [old, why if why != "" else REIGN_REASONS.pick_random(), vn, gen, title], Color(1, 0.8, 0.45))
	if is_kage():
		add_log("%s: %s yeni %s oldu." % [vn, who, title])
	# yeni liderin sana bakışı köyler arası ilişkiyi kaydırır
	if vid != Progress.home() and not Game.profile.is_empty():
		if fid != "":
			var b = int(LazyFx.g("Friends").all()[fid]["bond"])
			change_relation(vid, 20 if b >= 30 else (-25 if b <= -30 else 0))
		else:
			change_relation(vid, randi_range(-15, 15))


func p() -> Dictionary:
	return Game.profile


func is_kage() -> bool:
	# kaçak (köyünü terk eden) Kage değildir: zirve, dilekçe, konsey, olaylar gelmez (2026-11-30 kullanıcı: "köyde kaçağım, zirve geliyor")
	return not Game.profile.is_empty() and int(p().get("rank", 0)) >= 6 and not Orgs.is_rogue()


func st() -> Dictionary:
	if not p().has("kage") or not p()["kage"] is Dictionary:
		p()["kage"] = {"funds": 60000, "day": 1, "t": 0.0, "squads": [], "requests": [], "upg": {"akademi": 0, "hastane": 0, "savunma": 0, "pazar": 0, "istihbarat": 0},
			"rel": {}, "events": [], "log": [], "summit": "none", "trade": {}, "alliance": {}}
		for v in GREAT:
			if v != Progress.home():
				p()["kage"]["rel"][v] = 10
	return p()["kage"]


## Senin köyünle o köy arası (dünyanın ilişki tablosu: WorldRelations)
func relation(vid: String) -> int:
	if Game.profile.is_empty():
		return 0
	return LazyFx.g("WorldRelations").rel(Progress.home(), vid)


func change_relation(vid: String, n: int) -> void:
	if vid == Progress.home() or Game.profile.is_empty():
		return
	LazyFx.g("WorldRelations").change(Progress.home(), vid, n)
	relations_changed.emit()


func add_log(text: String) -> void:
	var lg: Array = st()["log"]
	lg.push_front("Gün %d — %s" % [int(st()["day"]), text])
	if lg.size() > 30:
		lg.resize(30)


# ================================================================== adaylık ve seçim
func candidacy_ready() -> String:
	var pr = p()
	if int(pr["rank"]) < 3:
		return "En az Jōnin olmalısın."
	if int(pr["level"]) < 180:
		return "Kage adaylığı için Güç 180 gerekli (şu an %d)." % int(pr["level"])
	if Missions.rep(Progress.home()) < 150:
		return "Köyünde 150 itibar gerekli (şu an %d)." % Missions.rep(Progress.home())
	if int(pr["missions_done"].get("S", 0)) < 5:
		return "5 S-rank görev gerekli (şu an %d)." % int(pr["missions_done"].get("S", 0))
	if Orgs.is_rogue():
		return "Kaçak bir ninja Kage olamaz."
	return ""


func offer_candidacy() -> void:
	var why = candidacy_ready()
	var kt = Progress.home_info()["kage"]
	if why != "":
		Hud.dialog(kt, "Bir gün bu koltuğa oturacağına inanıyorum. Ama henüz değil: %s" % why, [])
		return
	if Missions.active().get("hook", "") == "Kage.selection_done":
		Hud.dialog(kt, "Seçim süreci devam ediyor.", [])
		return
	Hud.dialog(kt, "Yaşlandım %s. Konsey ve daimyō yeni bir %s arıyor; adın herkesin dilinde. Aday olmak, konseyin, daimyōnun ve jōninlerin güvenini kazanmak; rakip adayla yüzleşmek ve köyü bir krizde korumak demek. Hazır mısın?" % [p()["name"], kt], [
		{"label": "Adaylığımı koyuyorum", "cb": _start_selection},
		{"label": "Henüz değil", "cb": func(): pass}])


func _start_selection() -> void:
	Progress.promote(5)
	Missions.accept(_selection_mission())


func _selection_mission() -> Dictionary:
	var vid = Progress.home()
	var kt = Progress.home_info()["kage"]
	var e1 = Missions._npc("danisman1", "Danışman Tsugumi", "elder")
	var e2 = Missions._npc("danisman2", "Danışman Gonza", "elder")
	var dm = Missions._npc("elci", "Daimyō'nun Elçisi Matsudaira", "vip")
	var rival = Missions._npc("rakip", "Rakip Aday Kurogane Daisuke", "ninja")
	var cur_kage = Missions._npc("kage", kage_name(vid), "elder")
	cur_kage["look"]["top"] = Missions._hex(Color(0.95, 0.94, 0.9))
	var gate = Missions._inside(vid, 0.85, 0.95)
	return {"title": "%s Seçimi" % kt, "rank": "S", "village": vid, "hook": "Kage.selection_done", "giver": "Köy Konseyi",
		"brief": "Konseyin iki danışmanını, daimyōnun elçisini ikna et; rakip adayla yüzleş ve köy kapısına yapılan saldırıyı püskürterek liderliğini kanıtla. Toplanan oylar kararı belirler.",
		"steps": [
			{"kind": "talk", "at": Missions._inside(vid, 0.05, 0.2), "npc": e1, "text": "Danışman Tsugumi ile konuş.", "say": "Bir Kage'nin ilk görevi nedir sence?",
				"choices": [{"label": "Köyün çocuklarını, geleceği korumak", "ok": true, "vote": 2, "reply": "Ateşin İradesi... doğru cevap. Oyum seninle."},
					{"label": "Köyü en güçlü köy yapmak", "ok": true, "vote": 1, "reply": "Güç önemlidir ama tek başına yetmez."},
					{"label": "Düşmanları cezalandırmak", "ok": false, "vote": 0, "reply": "İntikam bir köyü yönetemez."}]},
			{"kind": "talk", "at": Missions._inside(vid, 0.05, 0.2), "npc": e2, "text": "Danışman Gonza ile konuş.", "say": "Bütçe kısıtlı: akademiye mi, sınır savunmasına mı yatırım yaparsın?",
				"choices": [{"label": "İkisine dengeli; önce yaralı ninjaların bakımı", "ok": true, "vote": 2, "reply": "Pragmatik ve vicdanlı. Beğendim."},
					{"label": "Tamamen savunmaya", "ok": true, "vote": 1, "reply": "Temkinli... savaş zamanında işe yarar."},
					{"label": "Kendi birliğime", "ok": false, "vote": 0, "reply": "Bu bir Kage'nin değil, bir hizip liderinin cevabı."}]},
			{"kind": "talk", "at": Missions._inside(vid, 0.1, 0.3), "npc": dm, "text": "Daimyō'nun elçisi ile konuş.", "say": "Daimyō köyünüzden ne bekleyebileceğini bilmek istiyor. Ülkenin askeri gücü sizsiniz.",
				"choices": [{"label": "Ülkeyi koruruz ama köy kendi kararlarını verir", "ok": true, "vote": 2, "reply": "Onurlu bir denge. Daimyō'ya olumlu rapor vereceğim."},
					{"label": "Daimyō ne isterse yaparız", "ok": true, "vote": 1, "reply": "Sadakat güzel... ama köy ninjalarına haksızlık olabilir."},
					{"label": "Bize karışmasın", "ok": false, "vote": 0, "reply": "Bu sözler sarayda iyi karşılanmaz."}]},
			{"kind": "talk", "at": Missions._inside(vid, 0.3, 0.5), "npc": rival, "text": "Rakip aday Kurogane ile yüzleş.", "say": "Konsey seni seviyor ama ben bu köyü yıllardır savunuyorum. Bir Kage'nin gücünü görmeden çekilmem.",
				"choices": [{"label": "Seni yardımcım olarak istiyorum; birlikte daha güçlüyüz", "ok": true, "vote": 2, "reply": "...Bunu beklemiyordum. Yine de gücünü göster, sonra elini sıkarım."},
					{"label": "O halde dövüşelim", "ok": true, "vote": 1, "reply": "Güzel! Arenada görüşürüz."}]},
			{"kind": "kill", "at_npc": "rakip", "at": Missions._inside(vid, 0.3, 0.5), "enemy": "rogue", "n": 1,
				"boss": {"name": "Kurogane Daisuke (rakip aday)", "hp": 4200.0, "level": randi_range(45, 58), "power": 2.6}, "text": "Rakip adayı onurlu bir düelloda yen."},
			{"kind": "defend", "at": gate, "enemy": "rogue", "waves": [4, 5, 6], "text": "KRİZ: Köy kapısına saldırı! Adaylığını savunmayla kanıtla."},
			{"kind": "talk", "at": Missions._inside(vid, 0.0, 0.1), "npc": cur_kage, "text": "%s'in huzuruna çık." % kt, "say": "Konsey toplandı, oylar sayıldı..."}]}


func selection_done(m: Dictionary, ok: bool) -> void:
	var kt = Progress.home_info()["kage"]
	if not ok:
		Progress.promote(3)
		Hud.dialog("Köy Konseyi", "Seçim süreci yarıda kaldı. Adaylığın düştü; hazır olduğunda yeniden başvurabilirsin.", [])
		return
	var votes = int(m.get("flags", {}).get("votes", 0)) + int(Missions.rep(Progress.home()) / 100)
	if votes >= 6:
		if int(p()["level"]) >= 200:
			inaugurate()
		else:
			Exams.flags()["kage_elect"] = true
			Hud.dialog("Köy Konseyi", "Konsey oybirliğiyle seni seçti! Ancak gelenek gereği yemin, ancak ninjalığın zirvesinde (Güç 200) edilebilir. O güne kadar Seçilmiş %s olarak köyün en önemli görevlerini üstleneceksin." % kt, [])
			return
	else:
		Progress.promote(3)
		Hud.dialog("Köy Konseyi", "Oylar yetersiz (%d/6). Konsey seni henüz hazır görmüyor; itibarını artır ve tekrar dene." % votes, [])


func inaugurate() -> void:
	# yemin töreni (Kage Kulesi önünde, eski Kage şapkayı uzatır, halk toplanır): şapka başına konduğu an Kage olursun
	Ceremony.start("kage", {"vid": Progress.home(), "grant": _inaug_grant, "done": _inaug_done})


func _inaug_grant() -> void:
	Progress.promote(6)
	_grant_attire()


func _grant_attire() -> void:
	var pr = p()
	LazyFx.g("Gear").ensure(pr)
	# köyün kendi Kage cübbesi + şapkası (2026-11-29: herkese ortak kırmızı kenarlı cübbe veriliyordu, Kazekage şapkası yeşil cübbe kırmızı)
	var KV: Dictionary = LazyFx.g("Gear").KAGE_VID
	var my_set := "set_kage"
	var my_hat := "kage_sapkasi"
	for k in KV:
		if String(KV[k]) == Progress.home():
			if String(k).begins_with("set_"):
				my_set = String(k)
			elif String(k).ends_with("_sapkasi"):
				my_hat = String(k)
	LazyFx.g("Gear").grant(pr, my_set, "set")
	LazyFx.g("Gear").grant(pr, my_hat, "kafa", Progress.home_info()["band"].lerp(Color.WHITE, 0.6) if my_hat == "kage_sapkasi" else null)
	LazyFx.g("Gear").apply_look(pr)
	if Game.player:
		Game.player.rebuild_model()


func _inaug_done() -> void:
	var kt = Progress.home_info()["kage"]
	var pr = p()
	st()
	add_log("%s yemin etti. Yeni dönem başladı." % pr["name"])
	_ensure_squads()
	_gen_requests()
	became_kage.emit()
	Hud.banner("%s %s" % [String(Game.village(Progress.home()).get("name", "")).to_upper(), kt.to_upper()], "Yemin töreni: köy halkı tezahürat yapıyor!", Color(1, 0.75, 0.3))
	Hud.dialog("Köy Halkı", "%s! %s! Yeni %s'imiz %s!" % [kt, kt, kt, pr["name"]], [{"label": "Kage masasına geç", "cb": func(): LazyFx.g("KageDesk").open()}])
	decorate()


# ================================================================== takımlar ve görev dağıtımı
## Takım üyeleri köyün kayıtlı gerçek ninjaları (2026-11-30): lider jōnin, yanında chūnin / genin; aynı kişi iki takımda olmaz,
## Kage koruması ya da klan başı takıma alınmaz. Görevde ölen gerçekten ölür (klan kaydından düşer).
func _real_member(r: int, used: Array) -> Dictionary:
	var CF = LazyFx.g("ClanFolk")
	var vid := Progress.home()
	var guards: Array = LazyFx.g("KageGuard").D().get("ids", [])
	var cands := []
	for c in CF.clans(vid):
		if CF.dispersed(vid, c):
			continue
		for pp in CF.members(vid, c):
			var key := "%s|%s" % [c, pp["id"]]
			if int(pp["r"]) == r and not pp.get("hd", false) and not pp.get("d", false) and not key in used and not key in guards:
				cands.append([c, pp])
	if cands.is_empty():
		return {}
	var x: Array = cands.pick_random()
	used.append("%s|%s" % [x[0], x[1]["id"]])
	var rk: String = {1: "Genin", 2: "Chūnin", 3: "Jōnin"}[r]
	var pw: int = {1: 15, 2: 30, 3: 55}[r] + clampi(int((CF.level_of(x[1]) - 30) / 5), -5, 10) + randi_range(-3, 4) + int(st()["upg"].get("akademi", 0)) * 4   # akademi: daha iyi yetişmiş mezunlar (eskiden yalnız uydurma üyelere işliyordu); eski takım ölçeği (görev zorlukları buna göre)
	return {"name": CF.pname(x[1], x[0]), "rank": rk, "pow": pw, "cid": x[0], "pid": String(x[1]["id"])}


func _used_members() -> Array:
	var used := []
	for sq in st()["squads"]:
		for mm in sq["members"]:
			if mm.has("pid"):
				used.append("%s|%s" % [mm["cid"], mm["pid"]])
	return used


func _new_squad(i: int, power_bonus := 0) -> Dictionary:
	var used := _used_members()
	var lvl0 = int(st()["upg"].get("akademi", 0))
	var real := []
	for k0 in 3 + (1 if i % 2 == 0 else 0):
		var r0: int = (3 if i % 2 == 0 else 2) if k0 == 0 else (2 if k0 == 1 and lvl0 >= 2 else 1)
		var mm0 := _real_member(r0, used)
		if not mm0.is_empty():
			real.append(mm0)
	if real.size() >= 3:
		var pw0 = power_bonus
		for mm in real:
			pw0 += int(mm["pow"])
		var lead: String = String(real[0]["name"]).get_slice(" ", 1) if " " in String(real[0]["name"]) else String(real[0]["name"])
		return {"name": "Takım %s" % lead, "members": real, "power": pw0, "morale": 70, "status": "hazır", "busy": 0.0, "job": {}, "missions": 0}
	var names = MEMBER_NAMES.duplicate()
	names.shuffle()
	var members = []
	var lvl = int(st()["upg"].get("akademi", 0))
	for k in 3 + (1 if i % 2 == 0 else 0):
		var rk = ("Jōnin" if i % 2 == 0 else "Chūnin") if k == 0 else ("Chūnin" if k == 1 and lvl >= 2 else "Genin")
		members.append({"name": names[k], "rank": rk, "pow": {"Genin": 15, "Chūnin": 30, "Jōnin": 55}[rk] + randi_range(-4, 6) + lvl * 4})
	var pw = power_bonus
	for mm in members:
		pw += int(mm["pow"])
	return {"name": SQUAD_NAMES[i % SQUAD_NAMES.size()], "members": members, "power": pw, "morale": 70, "status": "hazır", "busy": 0.0, "job": {}, "missions": 0}


func _ensure_squads() -> void:
	var sq: Array = st()["squads"]
	# eski kayıt / ölen üyeler: takımı gerçek kişilerle yeniden kur (durumu korunur)
	var CF = LazyFx.g("ClanFolk")
	for i in sq.size():
		var s0: Dictionary = sq[i]
		var bad := false
		for mm in s0["members"]:
			if not mm.has("pid"):
				bad = true
			else:
				var pp: Dictionary = CF.rec(Progress.home(), String(mm["cid"])).get("m", {}).get(String(mm["pid"]), {})
				if pp.is_empty() or pp.get("d", false):
					bad = true
		if bad and s0["status"] == "hazır":
			var nw := _new_squad(i)
			for kk in ["morale", "missions"]:
				nw[kk] = s0[kk]
			sq[i] = nw
	var want = 4 + int(st()["upg"].get("akademi", 0))
	while sq.size() < want:
		sq.append(_new_squad(sq.size()))


func _gen_requests() -> void:
	var rq: Array = st()["requests"]
	while rq.size() < 5:
		var r = ["D", "C", "C", "B", "B", "A", "S"].pick_random()
		var job: String = JOBS[r].pick_random()
		rq.append({"id": randi(), "rank": r, "title": job, "client": CLIENTS.pick_random(), "pay": int(RANK_PAY[r] * randf_range(0.8, 1.25) / 100) * 100,
			"diff": int(RANK_POWER[r] * randf_range(0.85, 1.2)), "days": {"D": 1, "C": 1, "B": 2, "A": 2, "S": 3}[r]})


func success_chance(squad: Dictionary, req: Dictionary) -> float:
	var c = 0.5 + (float(squad["power"]) + LazyFx.g("KageInvest").squad_bonus(Progress.home()) - float(req["diff"])) / (float(req["diff"]) * 1.4)
	c += (float(squad["morale"]) - 50.0) * 0.003 + int(st()["upg"].get("istihbarat", 0)) * 0.06 + LazyFx.g("Stats").skill(p(), "squad") * 0.5
	return clampf(c, 0.05, 0.97)


func assign(squad_i: int, req_id: int) -> void:
	var sq: Dictionary = st()["squads"][squad_i]
	var req = {}
	for r in st()["requests"]:
		if int(r["id"]) == req_id:
			req = r
	if req.is_empty() or sq["status"] != "hazır":
		return
	st()["requests"].erase(req)
	sq["status"] = "görevde"
	sq["busy"] = float(req["days"]) * DAY_LEN
	sq["job"] = req
	add_log("%s → %s (%s-rank, %s)" % [sq["name"], req["title"], req["rank"], req["client"]])
	Sfx.play("seal", null, 1.2)


func _finish_job(sq: Dictionary) -> void:
	var req: Dictionary = sq["job"]
	var ok = randf() < success_chance(sq, req)
	var k = st()
	if req.has("op"):   # ANBU gizli operasyonu (KageOrders): ücret yok, sonuç ANBU Komutanı'ndan
		LazyFx.g("KageOrders").result(sq, req, ok)
		sq["job"] = {}
		return
	if ok:
		var cut: int = int(round(float(req["pay"]) * VILLAGE_CUT / 100.0)) * 100
		k["funds"] = int(k["funds"]) + cut
		sq["morale"] = mini(100, int(sq["morale"]) + 8)
		sq["missions"] = int(sq["missions"]) + 1
		for mm in sq["members"]:
			mm["pow"] = int(mm["pow"]) + 1
		sq["power"] = _sum_pow(sq)
		Missions._rep(Progress.home(), {"D": 1, "C": 2, "B": 4, "A": 7, "S": 12}[req["rank"]])
		sq["status"] = "hazır"
		add_log(LazyFx.g("Lang").t("✔ %s başarıyla döndü: %s (ücret %d, köyün payı +%d Ryō)") % [sq["name"], req["title"], int(req["pay"]), cut])
		sq["report"] = {"ok": true, "title": req["title"], "rank": req["rank"], "client": req["client"], "pay": int(req["pay"]), "cut": cut, "lost": "", "heal": 0.0, "day": int(k["day"])}
	else:
		sq["morale"] = maxi(10, int(sq["morale"]) - 20)
		var heal_days = maxf(0.5, 2.0 - int(k["upg"].get("hastane", 0)) * 0.5)
		sq["status"] = "yaralı"
		sq["busy"] = heal_days * DAY_LEN
		var lost = ""
		var lost_name := ""
		if randf() < (0.25 - int(k["upg"].get("hastane", 0)) * 0.07) and (sq["members"] as Array).size() > 2:
			var who = (sq["members"] as Array).pop_back()
			lost = " — %s şehit düştü. Adı Anıt Taşı'na yazıldı." % who["name"]
			lost_name = String(who["name"])
			if who.has("pid"):   # gerçek kişi: klan kaydından düşer (şehit derdi, yas, nüfus)
				var CFk = LazyFx.g("ClanFolk")
				var pp: Dictionary = CFk.rec(Progress.home(), String(who["cid"])).get("m", {}).get(String(who["pid"]), {})
				if not pp.is_empty():
					CFk.kill_one(Progress.home(), String(who["cid"]), pp, "%s görevinde şehit düştü" % String(req["title"]))
		sq["power"] = _sum_pow(sq)
		Missions._rep(Progress.home(), -3)
		add_log("✘ %s başarısız: %s%s" % [sq["name"], req["title"], lost])
		sq["report"] = {"ok": false, "title": req["title"], "rank": req["rank"], "client": req["client"], "pay": int(req["pay"]), "cut": 0, "lost": lost_name, "heal": heal_days, "day": int(k["day"])}
	sq["job"] = {}
	# 2026-12-05 kullanıcı: "göreve gönderdiğimiz kişiler gelip görevle ilgili rapor versin" — lider gelir, raporu bizzat verir
	LazyFx.g("KageOffice").report_arrived((k["squads"] as Array).find(sq))


func _sum_pow(sq: Dictionary) -> int:
	var pw = 0
	for mm in sq["members"]:
		pw += int(mm["pow"])
	return pw


# ================================================================== yatırımlar
func upgrade_cost(id: String) -> int:
	return 25000 * (int(st()["upg"].get(id, 0)) + 1)


func buy_upgrade(id: String) -> bool:
	var k = st()
	var lv = int(k["upg"].get(id, 0))
	if lv >= 3 or int(k["funds"]) < upgrade_cost(id):
		return false
	k["funds"] = int(k["funds"]) - upgrade_cost(id)
	k["upg"][id] = lv + 1
	add_log("Yatırım: %s seviye %d" % [UPGRADES[id][0], lv + 1])
	if id == "akademi":
		_ensure_squads()
	Missions._rep(Progress.home(), 5)
	decorate()
	Sfx.play("coin")
	return true


func daily_income() -> int:
	var k = st()
	# taban 3.000 (9.000 idi), pazar yükseltmesi 2.500 (5.000), ticaret antlaşması 1.500 (3.500); takım maaşı 1.500 (600)
	var inc = 3000 + int(k["upg"].get("pazar", 0)) * 2500
	for v in k.get("trade", {}):
		if k["trade"][v]:
			inc += 1500
	# görevdeki takım tam maaş, köyde bekleyen IDLE_WAGE (2026-12-01 ölçüm: 4 takım boşta günde −3.000, ilgilenmeyen Kage borca giriyordu;
	# görevden dönen takımlar zaten hazineye pay getiriyor) — tests/dbg_treasury.gd
	for sq0 in k["squads"]:
		inc -= SQUAD_WAGE if String(sq0.get("status", "")) == "görevde" else IDLE_WAGE
	inc -= LazyFx.g("KageInvest").upkeep(Progress.home())   # binaların bakımı
	inc += int(k.get("clan_inc", 0))   # klan konularındaki kararlar (dükkân izni, vergi indirimi, maaş...)
	inc += LazyFx.g("KageInvest").income(Progress.home())   # köy yatırımları (pazar sokağı, han, tema yapıları)
	inc += LazyFx.g("WarHome").income_mod(Progress.home(), inc)   # savaşın yükü: yetim bakımı, protestoda kapanan dükkânlar
	return inc


# ================================================================== diplomasi
func diplomacy(vid: String, action: String) -> String:
	var k = st()
	var vn = String(Game.village(vid).get("name", vid))
	match action:
		"hediye":
			if int(k["funds"]) < 8000:
				return "Hazine yetersiz."
			k["funds"] = int(k["funds"]) - 8000
			change_relation(vid, 12)
			add_log("%s'e hediye gönderildi (+12 ilişki)." % vn)
			return "Hediye gönderildi."
		"ticaret":
			if relation(vid) < 30:
				return "%s ile ilişkiler ticaret anlaşması için yeterli değil (30 gerekli)." % vn
			k["trade"][vid] = true
			if LazyFx.g("WorldRelations").pact(Progress.home(), vid) == "":
				LazyFx.g("WorldRelations").set_pact(Progress.home(), vid, "ticaret")
			add_log("%s ile ticaret anlaşması imzalandı (+3.500 Ryō/gün)." % vn)
			return "Ticaret anlaşması imzalandı."
		"ittifak":
			if vid in LazyFx.g("WorldRelations").MINOR:
				if relation(vid) < 60:
					return "%s himayene girmek için 60 ilişki ister." % vn
				LazyFx.g("WorldRelations").set_pact(Progress.home(), vid, "ittifak")
				LazyFx.g("WorldRelations").D()["sway"][vid] = Progress.home()
				add_log("%s köyümüzün himayesine girdi." % vn)
				return "%s artık himayende." % vn
			if relation(vid) < 70 or String(k.get("summit", "none")) != "done":
				return "İttifak için 70 ilişki ve Beş Kage Zirvesi gerekir."
			k["alliance"][vid] = true
			LazyFx.g("WorldRelations").set_pact(Progress.home(), vid, "ittifak")
			add_log("%s ile resmi ittifak kuruldu." % vn)
			return "İttifak kuruldu!"
		"baris":
			if not LazyFx.g("WorldRelations").at_war(Progress.home(), vid):
				return "%s ile savaşta değilsin." % vn
			if int(k["funds"]) < 20000:
				return "Barış teklifi için 20.000 Ryō tazminat gerekir."
			k["funds"] = int(k["funds"]) - 20000
			# karşı Kage'nin mizacı: temkinli / sıcak olan kabule yatkın; savaşta kayıpları ağır olan da
			var lt = LazyFx.g("WorldRelations").leader(vid)
			var w: Dictionary = LazyFx.g("WorldRelations").D()["war"].get(LazyFx.g("WorldRelations").key(Progress.home(), vid), {})
			var hurt = float(int((w.get("dead", {}) as Dictionary).get(vid, 0))) / LazyFx.g("WorldRelations").WAR_DEAD
			if randf() < 0.35 - lt.x * 0.2 + lt.y * 0.2 + hurt * 0.4:
				LazyFx.g("WorldRelations")._end_war(LazyFx.g("WorldRelations").key(Progress.home(), vid), "%s barış teklifini kabul etti." % kage_name(vid), Progress.home())
				add_log("%s ile ateşkes imzalandı (−20.000 Ryō tazminat)." % vn)
				return "Ateşkes imzalandı!"
			add_log("%s barış teklifini reddetti (−20.000 Ryō)." % vn)
			return "%s teklifi reddetti. Savaş sürüyor." % kage_name(vid)
		"savas":
			if LazyFx.g("WorldRelations").at_war(Progress.home(), vid):
				return "%s ile zaten savaştasın." % vn
			if relation(vid) > -40:
				return "Savaş ilanı için ilişki −40'ın altında olmalı (konsey onaylamaz)."
			LazyFx.g("WorldRelations").break_treaty(Progress.home(), vid)   # antlaşma varken savaş: söz çiğnenir
			LazyFx.g("WorldRelations").declare_war(Progress.home(), vid)
			add_log("Savaş ilan edildi: %s." % vn)
			return "Savaş ilan edildi!"
		"tatbikat":
			change_relation(vid, -15)
			k["upg"]["savunma"] = int(k["upg"].get("savunma", 0))
			Missions._rep(Progress.home(), 6)
			add_log("%s sınırında gövde gösterisi (−15 ilişki, +6 itibar)." % vn)
			return "Sınır tatbikatı yapıldı."
	return ""


# ================================================================== köy olayları
func _gen_event() -> void:
	var k = st()
	var types = ["mektup", "festival", "afet", "baskin"]
	var worst = ""
	for v in k["rel"]:
		if relation(v) < -20 and LazyFx.g("WorldRelations").treaty(Progress.home(), v) == "" and LazyFx.g("WorldRelations").pact(Progress.home(), v) != "ittifak":
			worst = v   # antlaşmalı / müttefik köy istila etmez
	if worst != "":
		types.append("istila")
	# açıkta bekleyen aynı türden olay varken ikincisi gelmez (12 günde iki ayrı "Bahar Festivali" bekliyordu); mektup farklı köylerden olabilir
	var open_t := (k["events"] as Array).map(func(e): return String(e.get("type", "")))
	types = types.filter(func(x): return x == "mektup" or not x in open_t)
	var t = types.pick_random()
	var ev = {"id": randi(), "type": t}
	match t:
		"mektup":
			var v = (k["rel"] as Dictionary).keys().pick_random()
			ev["village"] = v
			ev["title"] = "%s'den diplomatik mektup" % Game.village(v).get("name", v)
			ev["text"] = ["Sınırdaki ortak devriyeler için asker talep ediyorlar.", "Çalınan bir parşömenin iadesi için arabuluculuk istiyorlar.", "Ortak bir Chūnin sınavına ev sahipliği teklif ediyorlar."].pick_random()
		"festival":
			ev["title"] = "Bahar Festivali"
			ev["text"] = "Halk festival istiyor. Masrafı köy karşılarsa moral ve itibar artar."
		"afet":
			ev["title"] = (["Kum fırtınası", "Sel baskını"] if Progress.home() == "suna" else ["Sel baskını", "Orman yangını"]).pick_random()   # kum fırtınası yalnız çölde
			ev["text"] = "Mahalleler zarar gördü. Yardım ekibi ve para gerekiyor."
		"baskin":
			ev["title"] = "Mezraya haydut baskını"
			ev["text"] = "Köyün dışındaki bir mezra haydutların saldırısı altında."
		"istila":
			ev["village"] = worst
			ev["title"] = "%s ordusu sınırda!" % Game.village(worst).get("name", worst)
			ev["text"] = "Gerilim savaşa dönüştü. Öncü birlikler köy kapısına ilerliyor."
	k["events"].append(ev)
	LazyFx.g("KageOffice").event_arrived(ev)   # haberi getiren kişi oyuncuyu bulur; olayı makamda kendisi anlatır


func resolve_event(ev_id: int, choice: String) -> String:
	var k = st()
	var ev = {}
	for e in k["events"]:
		if int(e["id"]) == ev_id:
			ev = e
	if ev.is_empty():
		return ""
	# para yoksa yapılamaz: olay bekler, hazine dolunca yeniden konuşulur
	var cost: int = {"mektup": 5000, "festival": 12000, "afet": 15000}.get(String(ev["type"]), 0) if choice == "kabul" else 0
	if cost > 0 and int(k["funds"]) < cost:
		return "Hazinede yeterli para yok (%s Ryō gerekiyor, hazinede %s). Karar bekliyor." % [cost, int(k["funds"])]
	k["events"].erase(ev)
	var out = ""
	if String(ev["type"]) == "darbe":
		out = LazyFx.g("ClanPolitics").resolve(ev, choice)
		add_log("%s: %s" % [ev["title"], out])
		return out
	match [ev["type"], choice]:
		["mektup", "kabul"]:
			change_relation(String(ev["village"]), 15)
			k["funds"] = int(k["funds"]) - 5000
			out = "Teklif kabul edildi (+15 ilişki, −5.000 Ryō)."
			if "Chūnin" in String(ev.get("text", "")):   # gerçek etki: sınav bu yıl teklif eden köyde
				ChuninExam.set_host(String(ev["village"]), "ortak sınav anlaşması")
				out += " " + LazyFx.g("Lang").t("Bu yılın Chūnin Sınavı orada yapılacak.")
		["mektup", "ret"]:
			change_relation(String(ev["village"]), -12)
			out = "Teklif reddedildi (−12 ilişki)."
		["festival", "kabul"]:
			k["funds"] = int(k["funds"]) - 12000
			Missions._rep(Progress.home(), 12)
			for sq in k["squads"]:
				sq["morale"] = mini(100, int(sq["morale"]) + 15)
			out = "Festival düzenlendi! Moral ve itibar arttı."
			LazyFx.g("ClanScene").add_village(Progress.home(), "toren", "festival")   # meydanda gerçek festival (fener, tezgâh, davul, dans)
		["festival", "ret"]:
			Missions._rep(Progress.home(), -4)
			out = "Festival iptal edildi. Halk biraz kırgın."
			LazyFx.g("ClanScene").add_village(Progress.home(), "protesto", "")
		["afet", "kabul"]:
			k["funds"] = int(k["funds"]) - 15000
			Missions._rep(Progress.home(), 10)
			out = "Yardım ekipleri gönderildi; halk minnettar."
			LazyFx.g("ClanScene").add_village(Progress.home(), "teslim", "pirinc")   # yardım ekibi erzak taşır (dünyada görülür)
		["afet", "ret"]:
			Missions._rep(Progress.home(), -15)
			out = "Yardım gönderilmedi. Halk öfkeli (−15 itibar)."
			LazyFx.g("ClanScene").add_village(Progress.home(), "protesto", "")
		["baskin", "kabul"], ["istila", "kabul"]:
			_personal_defense(ev)
			out = "Bizzat savunmaya gidiyorsun!"
		["baskin", "takim"], ["istila", "takim"]:
			var best = null
			for sq in k["squads"]:
				if sq["status"] == "hazır" and (best == null or int(sq["power"]) > int(best["power"])):
					best = sq
			if best == null:
				out = "Hazır takım yok! Savunma zayıf kaldı."
				Missions._rep(Progress.home(), -10)
			else:
				var diff = 90 if ev["type"] == "baskin" else 200 - int(k["upg"].get("savunma", 0)) * 35
				var fake = {"rank": "B" if ev["type"] == "baskin" else "S", "title": ev["title"], "client": "Köy", "pay": 0, "diff": diff, "days": 1}
				best["status"] = "görevde"
				best["busy"] = DAY_LEN * 0.5
				best["job"] = fake
				out = "%s savunmaya gönderildi." % best["name"]
	add_log("%s: %s" % [ev["title"], out])
	return out


func _personal_defense(ev: Dictionary) -> void:
	var vid = Progress.home()
	var kind = String(ev.get("village", "")) if String(ev.get("village", "")) in ["kumo", "kiri", "iwa", "suna"] else "bandit"
	var at = Missions._inside(vid, 0.85, 0.95) if ev["type"] == "istila" else Missions._spot(vid, 250, 600)
	var waves = [5, 6, 7] if ev["type"] == "istila" else [3, 4]
	Missions.accept({"title": ev["title"], "rank": "S" if ev["type"] == "istila" else "B", "village": vid, "giver": "Kage", "brief": ev["text"],
		"steps": [{"kind": "defend", "at": at, "enemy": kind, "waves": waves, "text": "Saldırıyı püskürt."}]})


# ================================================================== Beş Kage Zirvesi
func summit_ready() -> bool:
	# kanon Beş Kage Zirvesi (Demir): yalnız kriz — Akatsuki kuyruklu canavarları toplamaya başlamışsa
	return is_kage() and String(st().get("summit", "none")) == "none" and Orgs.is_hunting() and Orgs.captured().size() >= 2


func start_summit() -> void:
	st()["summit"] = "active"
	var home = Progress.home()
	var tetsu = Game.village("tetsu")
	# zirve: kalenin önündeki açık salon (kalenin merkezi içi dolu taş kaide — NPC'ler gömülüyordu)
	var hall = [float(tetsu.get("x", 0)), float(tetsu.get("y", 0)) - 101.0] if not tetsu.is_empty() else Missions._spot(home, 1500, 2500)
	var gen = Missions._npc("general", "Samuray Generali Takenouchi", "ninja")
	gen["look"]["vest"] = Missions._hex(Color(0.55, 0.57, 0.6))
	var steps = [{"kind": "goto", "at": hall, "r": 22.0, "name": "Demir Ülkesi — Zirve Salonu", "text": "Demir Ülkesi'ndeki zirve salonuna git."},
		{"kind": "talk", "at": [hall[0], hall[1] - 10.0], "npc": gen, "text": "Arabulucu samuray generaliyle konuş.", "say": "Beş Kage Zirvesi'ne hoş geldiniz. Burada silahlar kınında kalır. Gündem: kuyruklu canavarları avlayan Akatsuki."}]
	var i = 0
	for v in GREAT:
		if v == home:
			continue
		var nm = kage_name(v)
		var k = Missions._npc("kage_" + v, nm, "elder")
		k["look"]["top"] = Missions._hex(Color(0.95, 0.94, 0.9))
		k["look"]["village"] = v
		var rel = relation(v)
		var say = ["Senin köyün de bu tehdide karşı mı, yoksa Akatsuki'yi kendi çıkarına mı kullanıyor?", "Kumo kimseye güvenmez. Neden seninle birleşelim?", "Sis köyü yalnızlığa alışkındır. Teklifin ne?", "Yaşlı bir adam olarak çok savaş gördüm. Bu sefer farklı olacak mı?"][i % 4]
		var ka = TAU * (i + 1) / 5.0
		steps.append({"kind": "talk", "at": [hall[0] + sin(ka) * 9.5, hall[1] - cos(ka) * 9.5], "npc": k, "text": "%s ile görüş." % nm,
			"say": say + ("  (İlişki: %d)" % rel),
			"choices": [{"label": "Birleşik bir ordu kuralım; komutayı paylaşalım", "ok": true, "vote": 1, "reply": "...Makul. Destekliyorum."},
				{"label": "Önce eski anlaşmazlıklarımızı çözelim", "ok": true, "vote": 1 if rel > 0 else 0, "reply": "Geçmişi konuşmak cesaret ister."},
				{"label": "Kendi köyümü korurum, siz de kendinizinkini", "ok": false, "vote": 0, "reply": "O halde neden geldin?"}]})
		i += 1
	var lead = Orgs.AKATSUKI[0]
	steps.append({"kind": "kill", "at": [hall[0], hall[1] - 26], "enemy": "rogue", "n": 2, "boss": {"name": "%s «%s»" % [lead["name"], lead["alias"]], "hp": 3600.0, "level": maxi(45, int(p()["level"])), "power": 3.0, "look": Orgs.akatsuki_look(lead)},
		"text": "Zirveye sızan Akatsuki üyesini durdur!"})
	steps.append({"kind": "talk", "npc_id": "general", "text": "Zirveyi sonuçlandır.", "say": "Saldırı her şeyi netleştirdi. Kage'ler ne karar verdi?"})
	Missions.accept({"title": "Beş Kage Zirvesi", "rank": "S", "village": home, "hook": "Kage.summit_done", "giver": "Samuray Generali", "brief": "Demir Ülkesi'nde dört Kage ile buluş. Akatsuki'ye karşı birleşik bir ordu kur — ya da köyünü yalnız bırak.", "steps": steps})


## Eski sürümde kabul edilen zirve görevi: adımlar kalenin merkezini (içi dolu kaide, tepede görünür) gösteriyordu —
## hepsini kalenin önündeki salona kaydır (bir kez)
func fix_summit_steps(m: Dictionary) -> void:
	if m.get("summit_v2", false):
		return
	m["summit_v2"] = true
	var t = Game.village("tetsu")
	if t.is_empty():
		return
	var cx = float(t["x"])
	var cy = float(t["y"])
	var hall = [cx, cy - 101.0]
	var i = 0
	for st in m.get("steps", []):
		if not st.has("at"):
			continue
		var a: Array = st["at"]
		if Vector2(float(a[0]), float(a[1])).distance_to(Vector2(cx, cy)) > 60.0:
			continue   # zaten yeni yerinde ya da başka yer
		match String(st.get("kind", "")):
			"goto":
				st["at"] = hall
				st["r"] = 22.0
			"talk":
				if st.get("npc", {}).get("id", "") == "general":
					st["at"] = [hall[0], hall[1] - 10.0]
				else:
					var ka = TAU * (i + 1) / 5.0
					st["at"] = [hall[0] + sin(ka) * 9.5, hall[1] - cos(ka) * 9.5]
					i += 1
			"kill":
				st["at"] = [hall[0], hall[1] - 26.0]
	Missions.target_marker = Missions._w(hall)


func summit_done(m: Dictionary, ok: bool) -> void:
	if not ok:
		st()["summit"] = "none"
		return
	var votes = int(m.get("flags", {}).get("votes", 0))
	st()["summit"] = "done"
	Orgs.state()["summit"] = true
	var gain = 30 if votes >= 3 else (15 if votes >= 2 else 5)
	for v in GREAT:
		change_relation(v, gain)
	add_log("Beş Kage Zirvesi: %s (ilişkiler +%d)" % ["Müttefik Shinobi Kuvvetleri kuruldu" if votes >= 3 else "kısmi uzlaşı", gain])
	Hud.banner("BEŞ KAGE ZİRVESİ", "Müttefik Shinobi Kuvvetleri kuruldu!" if votes >= 3 else "Kısmi bir uzlaşı sağlandı.", Color(1, 0.8, 0.4))
	if not Orgs.is_hunting():
		Orgs.start_beast_hunt()


# ================================================================== köyde görünür değişiklikler
func decorate() -> void:
	if Game.profile.is_empty() or not is_kage():
		return
	var k = st()
	var sig = str(k["upg"])
	if sig == _decor_sig and is_instance_valid(_decor):
		return
	_decor_sig = sig
	if is_instance_valid(_decor):
		_decor.queue_free()
	_decor = Node3D.new()
	_decor.name = "KageDecor"
	get_tree().current_scene.add_child(_decor)
	var vid = Progress.home()
	var v = Game.village(vid)
	var c = Vector2(float(v["x"]), float(v["y"]))
	var r = float(v["r"])
	var band: Color = Progress.home_info()["band"]
	var tower = Exams.find_point(["mission_board"])
	var mb = MB.new()
	# savunma: surda gözcü kuleleri
	var nt = int(k["upg"].get("savunma", 0)) * 6
	for i in nt:
		var a = TAU * i / maxf(1, nt)
		var q = Game.from_map(c + Vector2(cos(a), sin(a)) * r * 0.93)
		var g = Game.ground_height(q.x, q.z)
		var base = Vector3(q.x, g, q.z)
		mb.add("box", base + Vector3(0, 9, 0), Vector3(5, 18, 5), Color(0.5, 0.42, 0.32))
		mb.add("box", base + Vector3(0, 19, 0), Vector3(7, 3, 7), Color(0.4, 0.33, 0.26))
		mb.add("cone", base + Vector3(0, 22.5, 0), Vector3(9, 4, 9), band.darkened(0.2), Vector3.ZERO, 4)
	# akademi: avluda köy sancakları
	var acad = Exams.find_point(["academy"])
	for i in int(k["upg"].get("akademi", 0)) * 3:
		var q = acad + Vector3(-12 + i * 4, 0, 14)
		q.y = Game.ground_height(q.x, q.z)
		mb.add("cyl", q + Vector3(0, 4, 0), Vector3(0.3, 8, 0.3), Color(0.35, 0.25, 0.18), Vector3.ZERO, 6)
		mb.add("box", q + Vector3(0.9, 6.5, 0), Vector3(1.6, 3.0, 0.08), band)
	# hastane: yeni kanat
	var hosp = Exams.find_point(["hospital"])
	for i in int(k["upg"].get("hastane", 0)):
		var q = hosp + Vector3(22 + i * 14, 0, -6)
		q.y = Game.ground_height(q.x, q.z)
		mb.add("box", q + Vector3(0, 5, 0), Vector3(12, 10, 10), Color(0.92, 0.92, 0.9))
		mb.add("box", q + Vector3(0, 10.4, 0), Vector3(13, 0.8, 11), Color(0.7, 0.2, 0.2))
	# pazar: kulenin önünde yeni tezgâhlar
	for i in int(k["upg"].get("pazar", 0)) * 4:
		var a = PI + (i - 6) * 0.18
		var q = tower + Vector3(cos(a), 0, sin(a)) * 40.0
		q.y = Game.ground_height(q.x, q.z)
		mb.add("box", q + Vector3(0, 0.6, 0), Vector3(3, 1.2, 1.6), Color(0.55, 0.38, 0.22))
		mb.add("box", q + Vector3(0, 2.4, 0), Vector3(3.4, 0.15, 2.2), [Color(0.8, 0.25, 0.2), Color(0.25, 0.5, 0.75), Color(0.85, 0.7, 0.3)][i % 3])
	# istihbarat: kulenin tepesinde anten-bayrak
	if int(k["upg"].get("istihbarat", 0)) > 0:
		mb.add("cyl", tower + Vector3(0, 40, 0), Vector3(0.4, 14, 0.4), Color(0.3, 0.3, 0.32), Vector3.ZERO, 6)
		mb.add("box", tower + Vector3(1.5, 45, 0), Vector3(3, 2, 0.1), band)
	var mi = MeshInstance3D.new()
	mi.mesh = mb.build(LazyFx.g("Props").toon())
	_decor.add_child(mi)


# ================================================================== güncelleme
func _process(dt: float) -> void:
	if Game.player == null or Game.profile.is_empty() or Game.paused:
		return
	var __k0 := Time.get_ticks_usec()  # HPROF
	_reign_tick(dt)
	if Time.get_ticks_usec() - __k0 > 20000: print("HP _reign_tick(dt) %.0f" % ((Time.get_ticks_usec() - __k0) / 1000.0))  # HPROF
	var __k1 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("ClanPolitics").tick(dt)   # klan bağlılığı, darbe (dünyanın tüm büyük köyleri)
	if Time.get_ticks_usec() - __k1 > 20000: print("HP LazyFx.g('ClanPolitics').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k1) / 1000.0))  # HPROF
	var __k2 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("ClanFolk").tick(dt)       # klan nüfusu: evlilik, doğum, terfi, yaşlılık
	if Time.get_ticks_usec() - __k2 > 20000: print("HP LazyFx.g('ClanFolk').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k2) / 1000.0))  # HPROF
	var __k3 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("KageSummit").tick(dt)     # dönen Kage Zirvesi (köyler sırayla ev sahibi)
	if Time.get_ticks_usec() - __k3 > 20000: print("HP LazyFx.g('KageSummit').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k3) / 1000.0))  # HPROF
	var __k4 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("KageGuard").tick(dt)      # Kage'nin iki koruması (yanından ayrılmaz)
	if Time.get_ticks_usec() - __k4 > 20000: print("HP LazyFx.g('KageGuard').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k4) / 1000.0))  # HPROF
	var __k5 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("KageInvest").tick(dt)     # köy yatırımlarının yapıları (yüklü köyde)
	if Time.get_ticks_usec() - __k5 > 20000: print("HP LazyFx.g('KageInvest').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k5) / 1000.0))  # HPROF
	var __k6 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("ClanScene").tick(dt)      # klan kararlarının dünyadaki sahneleri (tören, takım, devriye...)
	if Time.get_ticks_usec() - __k6 > 20000: print("HP LazyFx.g('ClanScene').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k6) / 1000.0))  # HPROF
	var __k7 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("Epithet").tick(dt)        # dünyanın sana taktığı lakap
	if Time.get_ticks_usec() - __k7 > 20000: print("HP LazyFx.g('Epithet').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k7) / 1000.0))  # HPROF
	var __k8 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("Kidnap").tick(dt)         # rehine peşinden yürür, fidye cevapları
	if Time.get_ticks_usec() - __k8 > 20000: print("HP LazyFx.g('Kidnap').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k8) / 1000.0))  # HPROF
	var __k9 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("AkatsukiPanel").tick(dt)  # Akatsuki ortağın takımdaysa yanında yürür
	if Time.get_ticks_usec() - __k9 > 20000: print("HP LazyFx.g('AkatsukiPanel').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k9) / 1000.0))  # HPROF
	var __k10 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("Capture").tick(dt)  # kaçak yakalanma / taşıma / hücre
	if Time.get_ticks_usec() - __k10 > 20000: print("HP LazyFx.g('Capture').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k10) / 1000.0))  # HPROF
	var __k11 := Time.get_ticks_usec()  # HPROF
	WorldAkatsuki.heir_tick(dt)  # Amegakure'nin Rinnegan'lı yetimi (gerçek kişi: tanış, arkadaş ol ya da kehaneti durdur)
	if Time.get_ticks_usec() - __k11 > 20000: print("HP WorldAkatsuki.heir_tick(dt) %.0f" % ((Time.get_ticks_usec() - __k11) / 1000.0))  # HPROF
	var __k12 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("AkaRecruit").tick(dt)  # Akatsuki lideri: Gedō Mazō'nun bulduğu aday (izci, süreli dövüş, takım gönderme)
	if Time.get_ticks_usec() - __k12 > 20000: print("HP LazyFx.g('AkaRecruit').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k12) / 1000.0))  # HPROF
	var __k13 := Time.get_ticks_usec()  # HPROF
	Orgs.anbu_call(dt)                  # oyuncu ANBU iken Kage'den özel emir
	if Time.get_ticks_usec() - __k13 > 20000: print("HP Orgs.anbu_call(dt) %.0f" % ((Time.get_ticks_usec() - __k13) / 1000.0))  # HPROF
	var __k14 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("PlayerOrg").tick(dt)      # kendi örgütün (amacına göre iş, gelir)
	if Game.profile.get("orphan_start", false):
		LazyFx.g("OrphanPath").tick(dt)  # Ame yetiminin çocukluğu: barınak, hayatta kalma işleri, gezgin sennin
	if Time.get_ticks_usec() - __k14 > 20000: print("HP LazyFx.g('PlayerOrg').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k14) / 1000.0))  # HPROF
	var __k15 := Time.get_ticks_usec()  # HPROF
	LazyFx.g("Renown").tick(dt)         # ün: yolda katılmak isteyen / öldürmeye gelen
	if Time.get_ticks_usec() - __k15 > 20000: print("HP LazyFx.g('Renown').tick(dt) %.0f" % ((Time.get_ticks_usec() - __k15) / 1000.0))  # HPROF
	var __k16 := Time.get_ticks_usec()  # HPROF
	_raid_tick(dt)
	if Time.get_ticks_usec() - __k16 > 20000: print("HP _raid_tick(dt) %.0f" % ((Time.get_ticks_usec() - __k16) / 1000.0))  # HPROF
	var __k17 := Time.get_ticks_usec()  # HPROF
	_assist_tick(dt)
	if Time.get_ticks_usec() - __k17 > 20000: print("HP _assist_tick(dt) %.0f" % ((Time.get_ticks_usec() - __k17) / 1000.0))  # HPROF
	if not is_kage():
		if Exams.flags().get("kage_elect", false) and int(p().get("level", 1)) >= 200:
			Exams.flags().erase("kage_elect")
			inaugurate()
		return
	var k = st()
	_ensure_squads()
	if not is_instance_valid(_decor):
		decorate()
	k["t"] = float(k["t"]) + dt
	for sq in k["squads"]:
		if sq["status"] == "hazır":
			continue
		sq["busy"] = float(sq["busy"]) - dt
		if float(sq["busy"]) > 0.0:
			continue
		if sq["status"] == "görevde":
			_finish_job(sq)
		else:
			sq["status"] = "hazır"
	if float(k["t"]) >= DAY_LEN:
		k["t"] = 0.0
		k["day"] = int(k["day"]) + 1
		k["funds"] = int(k["funds"]) + daily_income()
		if int(k["funds"]) < 0:   # maaşlar ödenemedi: takımların morali düşer, köy söylenir (hazine eksiye düşüyor ama bedeli yoktu)
			k["funds"] = 0
			for sq in k["squads"]:
				sq["morale"] = maxi(10, int(sq["morale"]) - 8)
			Missions._rep(Progress.home(), -2)
			add_log(LazyFx.g("Lang").t("Hazine boş: ninjaların maaşı ödenemedi. Takımların morali düştü."))
			Hud.msg(LazyFx.g("Lang").t("Hazine boş: maaşlar ödenemedi, takımların morali düşüyor."), Color(1, 0.5, 0.4), 6.0)
		LazyFx.g("KageInvest").day()   # inşaatlar ilerler
		_gen_requests()
		# makamda bekleyen (olay habercisi + klan sözcüsü) en çok 3 kişi, yeni olay en erken 3 günde bir (2026-11-30 kullanıcı:
		# "dışarı adım atıyorum, içeri giriyorum 10 kişi var; tek tek ya da en çok 3, her an gelmesin")
		var waiting: int = (k["events"] as Array).size() + LazyFx.g("ClanIssues").open_count(Progress.home())
		if randf() < 0.45 and waiting < 3 and int(k["day"]) - int(k.get("ev_day", -99)) >= 3:
			k["ev_day"] = int(k["day"])
			_gen_event()
		if summit_ready():
			Hud.msg("Demir Ülkesi'nden davet: Beş Kage Zirvesi! (Kage masası > Olaylar)", Color(1, 0.8, 0.4))

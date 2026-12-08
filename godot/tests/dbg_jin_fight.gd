extends Node
## Jinchūriki dövüş denemesi (BID canavar, TAMED=1 evcil): bot kombo + canavar teknikleri; pelerinin can düştükçe açılışı.
## Eski: Tuş ezme denemesi: Güç PLV oyuncu yalnız düz vuruşa basarak Güç ELV kaçağa karşı ne yapıyor (düşmanın durumu saniye saniye)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12),
		"bottom": Color(0.9, 0.45, 0.12), "skin": Color(1.0, 0.86, 0.72), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	Hud.show_game_hud(false)
	var pl = main.player
	await get_tree().create_timer(6.0).timeout
	while main.loading != null:
		await get_tree().create_timer(0.5).timeout
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await get_tree().create_timer(1.5).timeout
	await get_tree().create_timer(2.0).timeout
	WorldDay.auto = false
	var plv = float(OS.get_environment("PLV")) if OS.get_environment("PLV") != "" else 30.0
	var elv = int(OS.get_environment("ELV")) if OS.get_environment("ELV") != "" else 90
	var avg = 100.0 * pow(plv / 100.0, 1.0 / 0.7)
	if not Game.profile.has("mastery"):
		Game.profile["mastery"] = {}
	for k in Mastery.KEYS:
		Game.profile["mastery"][k] = avg
	var save_slots: Array = []
	if OS.get_environment("KAYIT") != "":   # oyuncunun gerçek kaydı (yalnız okunur): ustalıklar + yuvalardaki jutsular
		var sv = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("KAYIT")))
		Game.profile["mastery"] = (sv["mastery"] as Dictionary).duplicate(true)
		for sl in sv.get("slots", []):
			if String(sl) != "" and Data.jutsu.has(String(sl)) and not String(sl) in save_slots and String(sl) != "kuchiyose":
				save_slots.append(String(sl))
	Mastery.refresh_level(Game.profile)
	pl.max_hp = Stats.max_hp(Game.profile)
	pl.max_chakra = Stats.max_chakra(Game.profile)
	pl.chakra = pl.max_chakra
	pl.hp = pl.max_hp
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, 700.0), 60.0)
	at.y = Game.ground_height(at.x, at.z) + 0.3
	pl.global_position = at
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	await get_tree().create_timer(1.5).timeout
	# dünyadan gerçek biri: Güç'ü istenen değere en yakın kişi (jutsu listesi o Güç'e göre yeniden öğrenilir)
	var cands = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["rank"]) >= 1)
	cands.sort_custom(func(x, y): return absi(int(x["level"]) - elv) < absi(int(y["level"]) - elv))
	var wp: Dictionary = cands[int(OS.get_environment("KISI")) if OS.get_environment("KISI") != "" else 0]
	print("MASH kisi: %s gercek Guc %d rutbe %s goz %s el %s" % [String(wp["name"]), int(wp["level"]), str(wp["rank"]), str(wp["eye"]), str(wp["els"])])
	wp["level"] = elv
	WorldPeople._learn(wp)
	var e: Enemy
	if OS.get_environment("RIVAL") != "":   # «Rakip» (seni yenen biri geri döner): RIVAL = seni yenenin Güç'ü, ELV kullanılmaz
		Game.profile["rival"] = {"name": "Kaçak Ninja", "kind": "rogue", "element": "raiton", "level": int(OS.get_environment("RIVAL")), "wins": 1, "t": 9999.0}
		var far = Missions.open_ground(pl.global_position + Vector3(0, 0, 2500.0), 60.0)
		far.y = Game.ground_height(far.x, far.z) + 0.3
		pl.global_position = far
		Game.ui_open = false
		print("MASH rakip sart: gorev=%s sinav=%s exams=%s" % [str(Missions.active()), str(ChuninExam.stage), str(Exams.cur)])
		for k in 2000:
			Journal._rival_tick(2.0)
			if Game.profile["rival"].get("active", false):
				break
		for n in get_tree().current_scene.get_children():
			if n is Enemy and n.has_meta("rival"):
				e = n
		print("MASH rakip dogdu=%s" % str(e != null))
		elv = int(e.level)
		e.global_position = Missions.open_ground(pl.global_position + pl.face_dir() * 6.0, 10.0)
	elif OS.get_environment("EXAM") != "":   # Chūnin sınavı rakibi (EXAM = ölçek: orman 0.75, ön eleme 1.0, final 1.25; CLV = adayın Güç'ü)
		var ppl = ChuninExam._new_team()["people"]
		var person: Dictionary = ppl[0]
		if OS.get_environment("CLV") != "":
			person["exam"]["lv"] = int(OS.get_environment("CLV"))
		var r = ChuninExam._cand_of("pool", 0, 0, person)
		e = ChuninExam._rival_enemy(r, float(OS.get_environment("EXAM")))
		elv = int(r["lv"])
	else:
		var a = WorldPeople.arch_of(wp)
		a["respawn"] = false
		e = Enemy.new()
		e.setup(a)
		get_tree().current_scene.add_child(e)
	e.global_position = Missions.open_ground(pl.global_position + pl.face_dir() * (float(OS.get_environment("START")) if OS.get_environment("START") != "" else 6.0), 10.0)
	e.home = e.global_position
	print("MASH oyuncu Guc %d can %.0f vurus carpani %.2f | dusman Guc %d can %.0f guc %.2f" % [Mastery.power(Game.profile), pl.hp, Stats.melee_mult(Game.profile), elv, e.max_hp, e.power])
	print("MASH dusman: %s jutsulari=%s" % [e.display_name, str(e.arch.get("jutsu", []))])
	var bid := OS.get_environment("BID") if OS.get_environment("BID") != "" else "kurama"
	TailedBeasts.make_jinchuriki(bid, true)
	if OS.get_environment("TAMED") == "1":
		TailedBeasts.beasts()[bid]["unbound"] = true
		TailedBeasts.beasts()[bid]["trust"] = 100.0
	await get_tree().create_timer(0.5).timeout
	Hud.close_dialog()
	Game.ui_open = false
	print("JF ayni oyuncu=%s" % str(pl == main.player and pl == Game.player))
	pl = main.player
	var cl = pl.combat.modes.cloak
	print("JF konum oyuncu=%s dusman=%s tore=%s ic=%s" % [str(pl.global_position), str(e.global_position), str(is_instance_valid(Ceremony.cur)), Interiors.inst.inside])
	e.global_position = Missions.open_ground(pl.global_position + pl.face_dir() * 6.0, 10.0)
	e.home = e.global_position
	await get_tree().create_timer(0.5).timeout
	if OS.get_environment("TAMED") == "1":
		cl.set_level(cl.max_level())
	var t := 0.0
	var last := 0.0
	var lv_at := {}
	var tech_i := 0
	var tech_t := 0.0
	var php: float = pl.hp
	var taken := 0.0
	var ehp0: float = e.hp
	var errs0 := 0
	while t < 120.0 and is_instance_valid(e) and not e.dead and not pl.is_dead() and not (Game.ui_open and t > 3.0):
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		var dir = e.global_position - pl.global_position
		dir.y = 0
		pl.facing = atan2(-dir.x, -dir.z)
		pl.yaw = rad_to_deg(atan2(-dir.x, -dir.z))
		if dir.length() > 2.2:
			pl.global_position += dir.normalized() * minf(dir.length() - 1.8, 0.9)
			pl.reset_physics_interpolation()
		if cl.level > 0 and t - tech_t > 3.0:
			tech_t = t
			cl._tech(tech_i % 6)
			tech_i += 1
		else:
			pl.combat.attack()
		if cl.level > 0 and not lv_at.has(cl.level):
			lv_at[cl.level] = [snappedf(t, 0.1), int(100.0 * pl.hp / pl.max_hp)]
			print("JF t=%.1f pelerin seviye %d acildi (oyuncu can %%%d)" % [t, cl.level, int(100.0 * pl.hp / pl.max_hp)])
		if t < 6.0 and int(t * 10) % 5 == 0:
			print("JFP t=%.1f oyuncu=%s eylem=%s zihin=%s ic=%s" % [t, str(pl.global_position), str(pl.combat.action), str(TailedBeasts.mind), Interiors.inst.inside])
		if pl.hp < php - 0.5:
			taken += php - pl.hp
		php = pl.hp
		if t - last >= 5.0:
			last = t
			print("JF t=%.0f dusman can %%%d | oyuncu can %%%d chakra %.0f pelerin %d uzaklik %.1f eylem=%s dusman_durum=%s ui=%s" % [t, int(100.0 * e.hp / e.max_hp), int(100.0 * pl.hp / pl.max_hp), pl.chakra, cl.level, dir.length(), str(pl.combat.action), str(e.state), str(Game.ui_open)])
	print("JF SONUC %s: sure=%.1f dusman_oldu_ya_da_teslim=%s oyuncu_oldu=%s dusman can %%%d oyuncu can %%%d alinan=%.0f pelerin_acilis=%s" % [bid, t, str(not is_instance_valid(e) or e.dead or Game.ui_open), str(pl.is_dead()), int(100.0 * e.hp / e.max_hp) if is_instance_valid(e) else 0, int(100.0 * pl.hp / pl.max_hp), taken, str(lv_at)])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()

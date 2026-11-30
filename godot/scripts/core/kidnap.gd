extends RefCounted
## Kaçırma (2026-11-30 Discord isteği: "insan kaçırabilelim"). Kanon: köyler birbirinin ninjasını kaçırır (Kumo'nun Hinata'yı
## kaçırma girişimi), kaçaklar fidye için insan kaçırır, Akatsuki jinchūriki'yi kaçırır.
## Akış: köylüyle / köyün ninjasıyla konuşurken "Kaçır" → sivil bayılır; ninja önce dövüşür (Crime.attack), canı tükenince ölmez,
## bayılır. Bağlı rehine peşinden yürür (kaçarsan / ışınlanırsan yanında). Gören olursa köy alarma geçer (Crime: saldırı suçu).
## Sığınağına (kaçak sığınağı ya da evin) girince rehine içeri alınır; örgüt masasından: fidye iste (köyü öder ya da kurtarma
## takımı gönderir), sorgula (bilgi → para / iz), ikna et (ninja yanına geçer), serbest bırak. Kaçırılanın köyü bunu unutmaz.
const RANSOM_WAIT := 300.0   # fidye cevabı (gerçek sn)

static var node: Villager = null
static var _t := 0.0


static func L():
	return LazyFx.g("Lang")


static func D() -> Dictionary:
	if not Game.profile.has("kidnap"):
		Game.profile["kidnap"] = {"carry": {}, "held": []}
	return Game.profile["kidnap"]


## Konuşma seçeneği (Crime.attack_option ekler)
static func option(v: Node) -> Array:
	if Game.profile.is_empty() or v == null or not is_instance_valid(v) or not v is Node3D:
		return []
	if not (D()["carry"] as Dictionary).is_empty():
		return []   # bir kerede tek rehine
	var lk = v.get("look")
	if lk is Dictionary and String((lk as Dictionary).get("age", "adult")) == "child" or String(v.get("role") if v.get("role") != null else "") in ["kid", "child", "student"]:
		return []   # çocuk kaçırılmaz
	return [{"label": L().t("Kaçır"), "cb": func(): start(v)}]


static func _vid_of(v: Node) -> String:
	var vid: String = LazyFx.g("VillageFall").vid_at((v as Node3D).global_position, 1.2)
	if vid == "":
		vid = LazyFx.g("VillageFall").vid_at((v as Node3D).global_position, 1.8)   # köyün kıyısındaki tarla / yol
	if vid == "" and v.get("vid") != null:
		vid = String(v.get("vid"))
	return vid


static func start(v: Node) -> void:
	if not is_instance_valid(v):
		return
	var ninja: bool = LazyFx.g("Friends").is_ninja(v) or v is ClanResident
	var rec := {"name": String(v.get("display")), "look": (v.get("look") as Dictionary).duplicate() if v.get("look") is Dictionary else {}, "vid": _vid_of(v),
		"ninja": ninja, "wp": String(v.get_meta("world_person", "")), "rank": 2 if ninja else 0}
	if ninja:
		# ninja direnir: dövüş (köyün saldırı suçuyla aynı akış); canı tükenince bayılır, ölmez (Enemy.die → on_down)
		var c = LazyFx.g("Crime").inst()
		if c == null:
			return
		# işaret doğrudan dövüşe dönen kişiye (eskiden "yeni dövüşenlerin ilki" alınıyordu: yanındaki arkadaşı da dövüşe girince
		# işaret ona gidiyor, asıl kişi normal ölüyordu — 2026-11-30 kullanıcı: "kaçırdığım adam karşı koydu, öldü")
		var e: Enemy = c.attack(v)
		if e == null:
			return
		e.set_meta("kidnap", rec)
		Hud.msg(L().t("%s direniyor! Öldürmeden yere sermelisin.") % rec["name"], Color(1, 0.7, 0.4), 5.0)
		return
	# sivil: bayılır
	var at: Vector3 = (v as Node3D).global_position
	LazyFx.g("Crime").commit(LazyFx.g("Crime").ATTACK, L().t("%s kişisini kaçırdın") % rec["name"], at)
	(v as Node).queue_free()
	_take(rec, at)


## Kaçırılmak istenen ninja yere düştü (Enemy.die bunu çağırır): ölmez, bağlanır
static func on_down(e: Node) -> void:
	var rec: Dictionary = e.get_meta("kidnap")
	rec["look"] = (e.arch.get("look", rec["look"]) as Dictionary).duplicate() if e.get("arch") is Dictionary else rec["look"]
	rec["level"] = int(e.get("level")) if e.get("level") != null else 30
	var at: Vector3 = (e as Node3D).global_position
	(e as Node).queue_free()
	_take(rec, at)


static func _take(rec: Dictionary, at: Vector3) -> void:
	D()["carry"] = rec
	# kaçırılanın köyü iz sürücü gönderir (köy yoksa / yabandaysa kimse fark etmez); ninja ise daha çabuk ve kalabalık
	if String(rec["vid"]) != "":
		rec["chase"] = randf_range(35.0, 70.0) if bool(rec["ninja"]) else randf_range(60.0, 110.0)
	Sfx.play("seal", at, 1.2, 0.6)
	Hud.banner(L().t("REHİNE"), L().t("%s bağlandı. Sığınağına ya da evine götür.") % String(rec["name"]), Color(0.9, 0.45, 0.3))
	_spawn(at)
	_mark_home()


static func _mark_home() -> void:
	var h = Orgs.flags().get("hideout")
	var p: Vector3
	if h is Array and Orgs.is_rogue():
		p = Game.from_map(Vector2(float(h[0]), float(h[1])))
	else:
		var dp = HomeLife.door_pos()
		if dp == Vector3.INF:
			return
		p = dp
	Game.profile["waypoint"] = [p.x, Game.ground_height(p.x, p.z), p.z, L().t("Rehineyi götür")]
	Game.profile["track"] = "waypoint"


static func _spawn(at: Vector3) -> void:
	var rec: Dictionary = D()["carry"]
	if rec.is_empty() or Game.player == null:
		return
	var v := Villager.new()
	v.role = "walker"
	v.display_override = L().t("%s (rehine)") % String(rec["name"])
	var lk: Dictionary = (rec["look"] as Dictionary).duplicate()
	lk["whole"] = true
	v.look_extra = lk
	v.lines_override = [L().t("Bırak beni! Köyüm bunu yanına bırakmaz!"), L().t("...(iplerin arasından sana bakıyor)")]
	v.set_meta("captive", true)
	Game.get_tree().current_scene.add_child(v)
	at.y = Game.ground_height(at.x, at.z)
	v.global_position = at
	v.home = at
	v.speed = 5.5
	node = v


## Kage._process: rehine peşinden yürür; ev / sığınak içine girince içeri alınır
static func tick(dt: float) -> void:
	if Game.profile.is_empty() or Game.player == null or not Game.profile.has("kidnap"):
		return
	_ransoms(dt)
	var rec: Dictionary = D()["carry"]
	if rec.is_empty():
		return
	var pl = Game.player
	var II = Interiors.inst
	_team_tick()
	if II != null and II.inside != "":
		if II.inside in ["rogue_hideout", "home_player"]:
			_store()
		elif is_instance_valid(node):
			node.visible = false
		return
	if not is_instance_valid(node):
		_spawn(pl.global_position - pl.face_dir() * 2.5)
		return
	node.visible = true
	var back: Vector3 = pl.global_position - pl.face_dir() * 2.2
	if node.global_position.distance_to(pl.global_position) > 30.0:
		back.y = Game.ground_height(back.x, back.z)
		node.global_position = back   # ışınlanma / hızlı seyahat: rehine de gelir
		node.reset_physics_interpolation()
	node.goal = back
	node.wait = 0.0
	var gap: float = node.global_position.distance_to(back)
	node.speed = clampf(maxf(pl.velocity.length(), gap * 1.6), 2.0, 9.0)   # geride kalınca hızlanır
	if rec.has("chase") and team.is_empty():
		rec["chase"] = float(rec["chase"]) - dt
		if float(rec["chase"]) <= 0.0:
			rec.erase("chase")
			_trackers(rec)


static func _store() -> void:
	var rec: Dictionary = D()["carry"]
	rec["since"] = Time.get_unix_time_from_system()
	rec.erase("chase")
	var II = Interiors.inst
	var op: Vector3 = II.door.get("out", II.door.get("pos", Game.player.global_position)) if II != null else Game.player.global_position
	rec["at"] = [op.x, op.y, op.z]
	rec["kind"] = String(II.inside) if II != null else ""
	if String(rec["vid"]) != "":
		rec["raid"] = Time.get_unix_time_from_system() + randf_range(240.0, 540.0) * (0.7 if bool(rec["ninja"]) else 1.0)
	for e in team:
		if is_instance_valid(e) and not e.is_dead():
			e.queue_free()   # sığınağa ulaştın: iz sürücüler izi kaybetti
	team.clear()
	(D()["held"] as Array).append(rec)
	D()["carry"] = {}
	if is_instance_valid(node):
		node.queue_free()
	node = null
	var wp = Game.profile.get("waypoint")
	if wp is Array and wp.size() > 3 and String(wp[3]) == L().t("Rehineyi götür"):
		Game.profile.erase("waypoint")
	Hud.msg(L().t("%s içeride, bağlı. Örgüt masasından ne yapacağına karar ver.") % String(rec["name"]), Color(0.9, 0.6, 0.4), 6.0)
	Game.save_game()


# ------------------------------------------------------------------ sığınaktaki rehineler (örgüt masası)
static func menu_options() -> Array:
	var out := []
	for i in (D()["held"] as Array).size():
		var r: Dictionary = D()["held"][i]
		var idx := i
		out.append({"label": L().t("Rehine: %s") % String(r["name"]), "cb": func(): _captive(idx)})
	return out


static func _vn(vid: String) -> String:
	return LazyFx.g("WorldRelations").vn(vid) if vid != "" else L().t("yaban")


static func _captive(i: int) -> void:
	var held: Array = D()["held"]
	if i >= held.size():
		return
	var r: Dictionary = held[i]
	var nm := String(r["name"])
	var opts := []
	if not r.has("ransom"):
		opts.append({"label": L().t("Fidye iste (%s köyünden)") % _vn(String(r["vid"])), "cb": func(): _ransom(r)})
	if not r.get("asked", false):
		opts.append({"label": L().t("Sorgula"), "cb": func(): _interrogate(r)})
	if bool(r["ninja"]):
		opts.append({"label": L().t("Yanına geçmeye ikna et"), "cb": func(): _persuade(r)})
	opts.append({"label": L().t("Serbest bırak"), "cb": func(): _release(r, true)})
	var st: String = L().t("Fidye mektubu yolda; köyünün cevabı bekleniyor.") if r.has("ransom") else L().t("İplerle bağlı, sana öfkeyle bakıyor.")
	Hud.dialog(L().t("%s (rehine)") % nm, st, opts)


static func _price(r: Dictionary) -> int:
	return 4000 if not bool(r["ninja"]) else 10000 + int(r.get("level", 40)) * 120


static func _ransom(r: Dictionary) -> void:
	r["ransom"] = Time.get_unix_time_from_system() + RANSOM_WAIT
	Orgs.add_infamy(40)
	var vid := String(r["vid"])
	if vid != "" and vid != Progress.home() and not Orgs.is_rogue():
		LazyFx.g("WorldRelations").change(Progress.home(), vid, -10)
	Hud.dialog(L().t("%s (rehine)") % String(r["name"]), L().t("Fidye mektubu %s köyüne gönderildi: %d Ryō. Ya parayı öderler ya da onu almaya gelirler.") % [_vn(vid), _price(r)], [])


## Fidye cevapları: öderler ya da kurtarma takımı gönderirler (sığınağındaysan dövüş; değilsen rehine kurtarılır)
static func _ransoms(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 5.0
	var now := Time.get_unix_time_from_system()
	for r in (D()["held"] as Array).duplicate():
		if r.has("raid") and now >= float(r["raid"]) and team.is_empty():
			r.erase("raid")
			_rescue(r)
			continue
		if not r.has("ransom") or now < float(r["ransom"]):
			continue
		r.erase("ransom")
		var vid := String(r["vid"])
		if randf() < (0.6 if not bool(r["ninja"]) else 0.45):
			Progress.add_ryo(_price(r))
			Hud.banner(L().t("FİDYE ÖDENDİ"), L().t("%s köyü %d Ryō ödedi; %s serbest bırakıldı.") % [_vn(vid), _price(r), String(r["name"])], Color(1, 0.85, 0.4))
			_release(r, false)
		else:
			r["raid"] = now   # ödemediler: hemen kurtarma takımı yola çıkar
			Hud.msg(L().t("%s köyü fidyeyi reddetti; bir takım yola çıktı.") % _vn(vid), Color(1, 0.5, 0.4), 6.0)


## Kurtarma: sığınağın başındaysan takım kapıya dayanır (dövüş); içeride oyalanırsan ya da uzaktaysan kapıyı kırıp rehineyi alırlar
static func _rescue(r: Dictionary) -> void:
	var vid := String(r["vid"])
	var at: Vector3 = Vector3(float(r["at"][0]), float(r["at"][1]), float(r["at"][2])) if r.has("at") else Vector3.INF
	var pl = Game.player
	var II = Interiors.inst
	var inside_here: bool = II != null and II.inside == String(r.get("kind", "")) and II.inside != ""
	var near: bool = inside_here or (at != Vector3.INF and pl != null and pl.global_position.distance_to(at) < 150.0)
	if not near:
		_freed(r, L().t("%s köyünün takımı sığınağına baskın yaptı; %s kurtarıldı.") % [_vn(vid), String(r["name"])])
		return
	Hud.banner(L().t("KURTARMA TAKIMI"), L().t("%s köyü rehineyi (%s) almaya geldi! Kapının önündeler.") % [_vn(vid), String(r["name"])], Color(1, 0.4, 0.35))
	Sfx.play("roar", null, 0.6, 0.5)
	_spawn_team(r, at, 4 if bool(r["ninja"]) else 3, "rescue")
	r["siege"] = Time.get_unix_time_from_system() + 90.0   # içeride kalırsan 90 sn sonra kapıyı kırarlar


static var team: Array = []
static var team_kind := ""
static var team_rec: Dictionary = {}


## Takım: kaçırılanın köyünün ninjaları (klanlıysa klanından), gerçek dövüşçüler
static func _spawn_team(r: Dictionary, near: Vector3, n: int, kind: String) -> void:
	var vid := String(r["vid"]) if String(r["vid"]) != "" else "konoha"
	var pl = Game.player
	var from: Vector3 = near
	var vc: Dictionary = Game.village(vid)
	var dir := Vector3.FORWARD
	if not vc.is_empty():
		dir = Game.from_map(Vector2(float(vc["x"]), float(vc["y"]))) - near
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 1.0 else Vector3.FORWARD
	team.clear()
	team_kind = kind
	team_rec = r
	for k in n:
		var a: Dictionary = Orgs._village_arch(vid, k, "jonin" if k == 0 else "chunin")
		LazyFx.g("Stats").npc_ninja(a, clampi(int(r.get("level", 45)) + randi_range(-5, 12) + (10 if k == 0 else 0), 25, 150))
		a["respawn"] = false
		a["name"] = (L().t("İz Sürücü (%s)") if kind == "chase" else L().t("Kurtarma Takımı (%s)")) % _vn(vid)
		var e := Enemy.new()
		e.setup(a)
		Game.get_tree().current_scene.add_child(e)
		var q: Vector3 = Missions.open_ground(from + dir * (45.0 if kind == "chase" else 30.0) + dir.cross(Vector3.UP) * (k - n * 0.5) * 3.0, 12.0)
		e.global_position = q
		e.home = q
		e.team = "enemy"
		e.set_meta("faction", vid)
		e.set_meta("rescuer", true)
		e.target = pl
		e.state = "chase"
		team.append(e)


## İz sürücüler: geldiğin köyün yönünden yetişirler
static func _trackers(rec: Dictionary) -> void:
	var pl = Game.player
	if pl == null:
		return
	Hud.banner(L().t("İZ SÜRÜCÜLER"), L().t("%s köyünün iz sürücüleri peşinde! Rehineyi (%s) geri almak istiyorlar.") % [_vn(String(rec["vid"])), String(rec["name"])], Color(1, 0.5, 0.35))
	_spawn_team(rec, pl.global_position, 3 if bool(rec["ninja"]) else 2, "chase")


## Takımın durumu: yenildiler mi, rehineyi kaptılar mı, kapıyı kırdılar mı
static func _team_tick() -> void:
	if team.is_empty():
		return
	var alive: Array = team.filter(func(e): return is_instance_valid(e) and not e.is_dead())
	if alive.is_empty():
		team.clear()
		Hud.msg(L().t("Takımı durdurdun; %s hâlâ elinde.") % String(team_rec.get("name", "")), Color(0.9, 0.7, 0.4), 5.0)
		team_rec.erase("siege")
		return
	var pl = Game.player
	if team_kind == "chase" and is_instance_valid(node) and pl != null:
		# rehineye yetişen kurtarıcı onu kapıp kaçar (sen uzaktaysan)
		for e in alive:
			if e.global_position.distance_to(node.global_position) < 2.5 and pl.global_position.distance_to(node.global_position) > 7.0:
				var rec: Dictionary = D()["carry"]
				D()["carry"] = {}
				node.queue_free()
				node = null
				for x in alive:
					x.target = null
					x.state = "idle"
					x.home = x.global_position + (x.global_position - pl.global_position).normalized() * 80.0
				team.clear()
				_freed(rec, L().t("İz sürücüler rehineyi (%s) kaptı ve köyüne götürdü.") % String(rec["name"]))
				return
	if team_kind == "rescue" and team_rec.has("siege"):
		var II = Interiors.inst
		var inside: bool = II != null and II.inside == String(team_rec.get("kind", ""))
		if inside and Time.get_unix_time_from_system() > float(team_rec["siege"]):
			for e in alive:
				e.queue_free()
			team.clear()
			_freed(team_rec, L().t("Kurtarma takımı kapıyı kırdı; sen içerideyken rehineyi (%s) alıp gittiler.") % String(team_rec["name"]))
			return
		if not inside and pl != null and team_rec.has("at"):
			var at := Vector3(float(team_rec["at"][0]), float(team_rec["at"][1]), float(team_rec["at"][2]))
			if pl.global_position.distance_to(at) > 200.0:
				for e in alive:
					e.queue_free()
				team.clear()
				_freed(team_rec, L().t("Sığınağını bırakıp gittin; kurtarma takımı rehineyi (%s) aldı.") % String(team_rec["name"]))


## Rehine kurtuldu: köyüne döner (haber, günlük, köy rahatlar)
static func _freed(r: Dictionary, why: String) -> void:
	(D()["held"] as Array).erase(r)
	r.erase("siege")
	var vid := String(r["vid"])
	Hud.banner(L().t("REHİNE KURTARILDI"), why, Color(1, 0.5, 0.4))
	LazyFx.g("Journal").add(why, "event")
	LazyFx.g("WorldNews").headline(L().t("%s kurtarıldı ve %s köyüne döndü.") % [String(r["name"]), _vn(vid)], Color(0.7, 0.9, 1.0))
	Game.save_game()


static func _interrogate(r: Dictionary) -> void:
	r["asked"] = true
	var nm := String(r["name"])
	var vid := String(r["vid"])
	if not bool(r["ninja"]):
		var g := randi_range(300, 1200)
		Progress.add_ryo(g)
		Hud.dialog(nm, L().t("(titreyerek) Evimin altında bir sandık var... Al, yeter ki beni bırak! (+%d Ryō)") % g, [])
		return
	var g2 := randi_range(2000, 6000)
	Progress.add_ryo(g2)
	if vid != "":
		Missions._rep(vid, -3)
	Hud.dialog(nm, L().t("...Konuşmayacağım. (Saatler sonra) %s köyünün devriye saatlerini ve gizli bir ikmal deposunu anlattı. Depodan %d Ryō değerinde mal aldın.") % [_vn(vid), g2], [])
	LazyFx.g("Journal").add(L().t("Rehineyi (%s) sorguladın; %s köyünün sırlarını öğrendin.") % [nm, _vn(vid)], "event")


static func _persuade(r: Dictionary) -> void:
	var nm := String(r["name"])
	var ch := 0.25 + float(Game.profile.get("level", 1)) / 600.0
	var p: Dictionary = WorldPeople.get_p(String(r.get("wp", "")))
	if not p.is_empty() and int(p.get("loyalty", 50)) < 45:
		ch += 0.35
	if randf() > clampf(ch, 0.05, 0.85):
		Hud.dialog(nm, L().t("Köyüme ihanet edeceğimi mi sandın? Asla."), [])
		return
	(D()["held"] as Array).erase(r)
	var vid := String(r["vid"])
	if not p.is_empty():
		if not WorldPeople.is_rogue(p):
			WorldPeople.defect(p, "rehineyken kendisini kaçıranın yanına geçti")
		if LazyFx.g("PlayerOrg").exists():
			p["porg"] = true
			(LazyFx.g("PlayerOrg").D()["members"] as Array).append(String(p["id"]))
	else:
		var lk: Dictionary = r["look"]
		var id: String = LazyFx.g("Friends").add_person(nm, lk, int(r.get("rank", 2)), "patrol", vid, Game.player.global_position, L().t("Eski rehinen"))
		LazyFx.g("Friends").all()[id]["bond"] = 30
	Hud.dialog(nm, L().t("...Köyüm beni kurtarmaya bile gelmedi. Peki. Seninleyim."), [])


static func _release(r: Dictionary, by_hand: bool) -> void:
	(D()["held"] as Array).erase(r)
	if by_hand:
		var vid := String(r["vid"])
		if vid != "" and vid != Progress.home() and not Orgs.is_rogue():
			LazyFx.g("WorldRelations").change(Progress.home(), vid, 3)
		Hud.dialog(String(r["name"]), L().t("Beni... bırakıyor musun? Bunu unutmayacağım."), [])

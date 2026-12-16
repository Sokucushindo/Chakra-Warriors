extends RefCounted
## AKATSUKI ÇIKARMA SAHNESİ (2026-12-02 kullanıcı: "oyuncu jinchūriki iken Akatsuki'ye ölünce bijūsunu kaybetmeli; bir animasyonla
## bijūyu içinden çıkarken görelim Akatsuki mağarasında"). Kanon (Fūinjutsu: Genryū Kyū Fūjin, Narutopedia): jinchūriki Gedō Mazō'nun
## önünde havada tutulur, üyeler heykelin parmak uçlarında durur, heykelin ağzından dokuz ejder çıkıp jinchūriki'yi sarar ve
## canavarın chakrasını kendi biçiminde bedenden söküp heykelin ağzına çeker; heykelin bir gözü açılır, jinchūriki yere yığılır.
## Oyunda: Akatsuki avcılarına yenilen jinchūriki oyuncu ölmek yerine mağaraya sürüklenir; sahne biter, canavar heykelde
## (WorldAkatsuki mühür sırası, NPC jinchūriki'lerle aynı kural), sonra ölüm akışı (Progress.on_player_died) normal sürer.

const STAY := 15.0   # sahne süresi (sn)
static var running := false   # sahne şu an oynuyor (kayıttaki "extracting" işareti yarıda kalmış olabilir)


static func L(): return LazyFx.g("Lang")


## Oyuncu bu yenilgide Akatsuki'ye mi düştü: canavar taşıyor ve yakınında (120 m) yaşayan Akatsuki avcısı var
static func ready_id() -> Array:
	var id: String = TailedBeasts.player_jinchuriki()
	if id == "" or not WorldAkatsuki.exists() or Game.player == null:
		return []
	var ids := []
	for e in WorldAkatsuki.hunters:
		if is_instance_valid(e) and not e.is_dead() and e.global_position.distance_to(Game.player.global_position) < 120.0:
			ids.append(String(e.get_meta("world_person", "")))
	if ids.is_empty():
		return []
	return [id, ids]


## DeathScene karanlığında çağrılır: mağaraya taşı, sahneyi oynat, bitince fin
static func begin(id: String, ids: Array, fin: Callable) -> void:
	var pl = Game.player
	var d: Dictionary = WorldAkatsuki.D()
	d["extracting"] = id
	running = true
	var gp: Vector3 = AkatsukiCave.gate_pos()
	pl.respawn(gp + Vector3(0, 0, 9.0))
	pl.hp = pl.max_hp * 0.15
	pl.chakra = 0.0
	pl.input_locked = 9999.0
	for e in WorldAkatsuki.hunters:   # avcılar seni taşıyıp götürdü: dünyadan çekilir
		if is_instance_valid(e):
			e.queue_free()
	WorldAkatsuki.hunters = []
	# canavar artık örgütün: oyuncudan sökülür, mühür sırasına girer (NPC jinchūriki'yle aynı kayıt)
	var bn: String = TailedBeasts._bname(id)
	TailedBeasts.extract_from_player()
	var b: Dictionary = TailedBeasts.beasts()[id]
	b.erase("host")
	b.erase("ctrl_by")
	b["state"] = "aka_seal"
	b["seal_end"] = Aging.clock() + WorldAkatsuki.SEAL_T
	b["seal_by"] = ids.filter(func(x): return String(x) != "")
	if Interiors.inst == null:
		_end(id, fin)
		return
	await Interiors.inst.enter({"pos": gp, "out": gp + Vector3(0, 0, 7.0), "room": "akatsuki_cave", "kind": "enter"})
	await Game.get_tree().create_timer(0.5).timeout   # parmak uçları + gölgeler + ejderler (AkatsukiCave._dress) kurulsun
	while is_instance_valid(DeathScene.cur):   # ölüm sahnesinin uyanışı bitsin (kamerayı / arayüzü geri alıyordu)
		await Game.get_tree().process_frame
	var I: Interiors = Interiors.inst
	if I == null or I.inside != "akatsuki_cave" or not is_instance_valid(AkatsukiCave.statue):
		_end(id, fin)
		return
	await _play(I, id, bn)
	_end(id, fin)


static func _play(I: Interiors, id: String, bn: String) -> void:
	var pl = Game.player
	var st: GedoMazo = AkatsukiCave.statue
	AkatsukiCave.gather(I)   # dokuz ejder + bütün üyelerin gölgeleri parmak uçlarında
	if is_instance_valid(AkatsukiCave.dragons) and AkatsukiCave.dragons.get_child_count() > 1:
		(AkatsukiCave.dragons.get_child(1) as Node3D).visible = false   # tutsak yerindeki ışık küresi bedeni yutuyordu: tutsak görünsün
	var spot: Vector3 = I.L(0, 2.0, AkatsukiCave.STATUE_D - 44.0)
	var mouth: Vector3 = st.mouth_pos()
	var info: Dictionary = LazyFx.g("BeastModels").INFO.get(id, {})
	var ccol: Color = info.get("chakra", Color(1.0, 0.5, 0.2))
	# tutsak: ejderlerin ucunda, yerden yukarıda asılı; baş öne düşük
	pl.set_physics_process(false)
	pl.velocity = Vector3.ZERO
	pl.global_position = spot + Vector3(0, 0.6, 0)
	pl.reset_physics_interpolation()
	pl.facing = 0.0
	pl.model.transform = Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * pl.model.age_scale), Vector3.ZERO)
	pl.model.play("hit_heavy", 0.1, 0.1)
	Hud.show_game_hud(false)
	# sinematik kamera
	var cam := Camera3D.new()
	I.room.add_child(cam)
	cam.fov = 62.0
	cam.current = true
	var shots := [
		[I.L(30.0, 10.0, 30.0), I.L(0, 16.0, AkatsukiCave.STATUE_D - 22.0), 4.5],     # geniş: heykel, parmaklar, ejderler, tutsak
		[I.L(9.0, 3.2, AkatsukiCave.STATUE_D - 62.0), spot + Vector3(0, 2.5, 0), 5.0],  # önden yakın: bedenden çıkan chakra, arkada heykel
		[I.L(-4.0, 4.0, AkatsukiCave.STATUE_D - 58.0), mouth, 5.5],                     # arkadan: chakra ağza akar, göz açılır
	]
	Hud.banner(L().t("GENRYŪ KYŪ FŪJIN"), L().t("Gedō Mazō'nun ağzından dokuz ejder çıkıyor. %s bedeninden sökülüyor...") % bn, Color(0.5, 0.7, 1.0))
	Sfx.play("seal", spot, 0.5)
	# canavarın chakrası kendi biçiminde (gerçek canavar modeli, saydam chakra rengi): önce bedenden kabarır, sonra ağza çekilir
	var rig: Node3D = LazyFx.g("BeastModels").build(id, 9.0)
	I.room.add_child(rig)
	rig.global_position = spot + Vector3(0, -0.5, 0)
	rig.rotation.y = PI
	rig.scale = Vector3.ONE * 0.05
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(ccol.r, ccol.g, ccol.b, 0.0)
	mat.no_depth_test = false
	_tint(rig, mat)
	# bedenden ağza chakra şeridi (canavar renginde, kalınlaşıp incelir)
	var stream := MeshInstance3D.new()
	I.room.add_child(stream)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	smat.vertex_color_use_as_albedo = true
	smat.albedo_color = Color(1, 1, 1, 0.0)
	stream.material_override = smat
	var glow := OmniLight3D.new()
	glow.light_color = ccol
	glow.light_energy = 0.0
	glow.omni_range = 30.0
	I.room.add_child(glow)
	glow.global_position = spot + Vector3(0, 2.0, 0)
	var t0 := Time.get_ticks_msec() / 1000.0
	var shot_i := -1
	var shot_end := 0.0
	var eye_done := false
	while true:
		await Game.get_tree().process_frame
		if not is_instance_valid(I) or I.inside != "akatsuki_cave" or not is_instance_valid(cam):
			break
		var t: float = Time.get_ticks_msec() / 1000.0 - t0
		cam.current = true
		pl.input_locked = 9999.0
		if t >= STAY:
			break
		if t >= shot_end and shot_i < shots.size() - 1:
			shot_i += 1
			shot_end += float(shots[shot_i][2])
		var sh: Array = shots[shot_i]
		var k: float = clampf((t - (shot_end - float(sh[2]))) / float(sh[2]), 0.0, 1.0)
		cam.global_position = (sh[0] as Vector3) + Vector3(sin(t * 0.3) * 0.6, k * 0.8, 0)   # yavaş kayma
		cam.look_at(sh[1], Vector3.UP)
		# 0-4.5 sn: chakra bedenden kabarır (pelerin gibi sarar); 4.5-12: biçimini alıp ağza çekilir; 12-15: tutsak yığılır
		var rise: float = clampf(t / 4.5, 0.0, 1.0)
		var pull: float = clampf((t - 4.5) / 7.5, 0.0, 1.0)
		var ps: float = pull * pull * (3.0 - 2.0 * pull)
		if is_instance_valid(rig):
			rig.scale = Vector3.ONE * lerpf(lerpf(0.05, 1.0, rise), 0.08, ps)
			rig.global_position = (spot + Vector3(0, -0.5 + rise * 1.5, 0)).lerp(mouth, ps)
			mat.albedo_color.a = (0.42 + 0.12 * sin(t * 9.0)) * rise * (1.0 - smoothstep(0.85, 1.0, pull))
			if pull >= 1.0:
				rig.queue_free()
		# şerit: tutsağın göğsünden ağza, dalgalı, canavar renginde
		var chest: Vector3 = pl.global_position + Vector3(0, 1.25, 0)
		var pts := []
		var rad := []
		var cols := []
		for i in 25:
			var u := i / 24.0
			var c: Vector3 = chest.lerp(mouth, u) + Vector3(0, sin(u * PI) * 9.0, 0)
			c += Vector3(sin(u * 17.0 - t * 7.0), cos(u * 13.0 - t * 6.0), 0) * sin(u * PI) * 1.4
			pts.append(c)
			rad.append(lerpf(0.5, 1.6, sin(u * PI)) * (0.4 + 0.6 * rise) * (1.0 - 0.6 * smoothstep(0.7, 1.0, pull)))
			cols.append(ccol.lightened(0.25 + 0.25 * sin(u * 20.0 - t * 10.0)))
		var mb := MB.new()
		LazyFx.g("Loft").tube(mb, pts, rad, cols, 8, 1, true, true)
		stream.mesh = mb.build(null)
		smat.albedo_color.a = 0.55 * rise * (1.0 - smoothstep(0.9, 1.0, pull))
		glow.light_energy = 3.0 * rise * (1.0 - pull * 0.7)
		glow.global_position = chest.lerp(mouth, ps * 0.5) + Vector3(0, 2.0, 0)
		# tutsak titrer; çekiş bitince yere iner
		if pull < 1.0:
			pl.model.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.03 * rise
		else:
			pl.model.position = Vector3.ZERO
			pl.global_position = pl.global_position.lerp(spot + Vector3(0, -1.9, 0), 0.04)
		if pull >= 1.0 and not eye_done:
			eye_done = true
			st.eyes_open = mini(9, st.eyes_open + 1)
			st.shake = 1.5
			if Game.world:
				Game.world.env.add_shake(0.8)
			Sfx.play("seal", mouth, 0.4)
			pl.model.play("death", 0.2, 0.8, true)
			Hud.banner(L().t("GEDŌ MAZŌ"), L().t("%s heykele çekildi; heykelin bir gözü daha açıldı. İçin bomboş...") % bn, Color(0.75, 0.6, 1.0))
	if is_instance_valid(stream):
		stream.queue_free()
	if is_instance_valid(glow):
		glow.queue_free()
	if is_instance_valid(rig):
		rig.queue_free()
	if is_instance_valid(cam):
		cam.queue_free()
	pl.model.position = Vector3.ZERO


static func _tint(n: Node, m: Material) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).material_override = m
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_tint(c, m)


## Sahne bitti: mühür tamam (canavar heykelde), sonra ölümün kendi akışı (Ironman: soy / son; değilse sığınak / hastane)
static func _end(id: String, fin: Callable) -> void:
	var d: Dictionary = WorldAkatsuki.D()
	d.erase("extracting")
	running = false
	var b: Dictionary = TailedBeasts.beasts().get(id, {})
	if String(b.get("state", "")) == "aka_seal":
		b["seal_end"] = Aging.clock()   # tören sahnede bitti: üç günlük mühür beklemez
		WorldAkatsuki._seals()
	AkatsukiCave.seal_fx_off()
	Hud.show_game_hud(true)
	var pl = Game.player
	if pl:
		pl.set_physics_process(true)
		pl.input_locked = 0.0
	LazyFx.g("Journal").add(L().t("Akatsuki beni Gedō Mazō'nun önüne sürükledi. %s içimden söküldü.") % TailedBeasts._bname(id), "milestone")
	fin.call()

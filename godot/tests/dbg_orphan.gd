extends Node
## Yetim Yolu uçtan uca: barınak -> çalma -> savaş alanı -> baskın -> 4. iş -> sennin -> 3 ders -> ayrılık
var main: Node
var OP
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
var _cam: Camera3D
func _shot(n: String, from = null, to = null) -> void:
	var old = get_viewport().get_camera_3d()
	if from != null:
		if _cam == null:
			_cam = Camera3D.new()
			get_tree().current_scene.add_child(_cam)
		_cam.global_position = from
		_cam.look_at(to)
		_cam.make_current()
		await _w(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://../_tmp/orph_%s.png" % n)
	if from != null and old:
		old.make_current()
func _go(p: Vector3) -> void:
	main.player.respawn(Vector3(p.x, Game.ground_height(p.x, p.z) + 0.3, p.z))
	await _w(2.5)
func _opt(i: int) -> void:
	var o: Array = Hud.last_options
	print("OR secenekler=", o.map(func(x): return x.get("label", "")))
	if i < o.size():
		var cb: Callable = o[i]["cb"]
		Hud.close_dialog()
		cb.call()
	await _w(0.5)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "suiton", "village": "ame", "origin": "orphan", "hair_style": "uzun", "hair": Color(0.7, 0.1, 0.1), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "child"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	OP = LazyFx.g("OrphanPath")
	var pl = main.player
	print("OR aktif=", OP.active(), " hedef=", Progress.objective_text())
	var sp: Vector3 = OP.shelter_pos()
	await _go(sp + Vector3(4, 0, 6))
	await _w(1.0)
	print("OR barinak_dugum=", is_instance_valid(OP._shelter), " yakin=", Interact.nearest(sp + Vector3(0.6, 0.4, 1.4)).get("kind", ""))
	var cam = get_viewport().get_camera_3d()
	await _shot("barinak", sp + Vector3(9, 4.5, 9), sp + Vector3(0, 1, 0))
	await _shot("barinak2", sp + Vector3(-3, 3.0, 10), sp + Vector3(-1, 0.8, 0))
	# 1) çalma
	OP.shelter_talk()
	await _opt(0)
	var job: Dictionary = OP.D()["job"]
	var at := Vector3(job["at"][0], job["at"][1], job["at"][2])
	await _go(at)
	await _shot("pazar")
	OP.force_seen = true
	OP.steal()
	await _w(1.0)
	print("OR calma gorulen=", OP.D().get("job", {}).get("seen", false), " is_sayisi=", OP.D().get("jobs", 0))
	if OP.D().get("job", {}).get("seen", false):
		await _w(3.0)
		await _shot("kovalama")
		await _go(at + Vector3(80, 0, 0))
		await _w(1.0)
	print("OR calma_sonu is_sayisi=", OP.D().get("jobs", 0), " hedef=", Progress.objective_text())
	# 2) savaş alanı
	await _go(sp + Vector3(4, 0, 6))
	OP.shelter_talk()
	await _opt(1)
	job = OP.D()["job"]
	at = Vector3(job["at"][0], job["at"][1], job["at"][2])
	await _go(at)
	await _w(1.0)
	print("OR savas_alani sahne=", is_instance_valid(OP._scene), " asker=", OP._nodes.size())
	await _shot("savas_alani", at + Vector3(14, 6, 14), at)
	for n in OP._nodes:
		if is_instance_valid(n):
			n.queue_free()
	OP._nodes.clear()
	for it in Interact.items.duplicate():
		if String(it.get("kind", "")) == "orphan_loot":
			OP.loot(it)
	await _w(0.5)
	print("OR toplama_sonu is_sayisi=", OP.D().get("jobs", 0), " baskin=", OP.D().get("job", {}).get("kind", ""), " haydut=", OP._nodes.size())
	# 3) baskın (2. işten sonra kendiliğinden)
	await _go(sp + Vector3(4, 0, 6))
	await _w(2.0)
	await _shot("baskin")
	for n in OP._nodes:
		if is_instance_valid(n):
			n.hp = 0.0
			n.die({"attacker": pl})
	await _w(2.0)
	print("OR baskin_sonu is_sayisi=", OP.D().get("jobs", 0), " is=", OP.D().get("job", {}))
	# 4) bir iş daha (çalma, gece) -> sennin
	OP.D()["jobs"] = 3
	OP._job_end(true, "test")
	await _w(1.5)
	print("OR asama=", OP.D().get("stage"), " sennin=", is_instance_valid(OP._sennin), " hedef=", Progress.objective_text())
	if is_instance_valid(OP._sennin):
		await _shot("sennin")
	OP._sennin_talk()
	await _w(0.5)
	print("OR sennin_metni=", Hud.last_dialog.substr(0, 90))
	await _opt(0)
	await _w(0.5)
	Hud.close_dialog()
	await _shot("ders1", sp + Vector3(0, 3.5, 2), sp + Vector3(-4, 0.8, 13))
	for c in OP._scene.get_children():
		c.take_hit({"dmg": 5.0, "tool": "kunai", "attacker": pl})
	await _w(1.0)
	print("OR ders=", OP.D().get("lesson"), " is=", OP.D().get("job", {}))
	OP.D()["next_lesson"] = 0.0
	OP._sennin_talk()
	await _opt(0)
	print("OR ders2 dogalar=", Game.profile.get("natures", []), " ogrenilen=", Array(Game.profile.get("learned", [])).filter(func(j): return j in ["katon_goukakyuu", "mizudeppo_no_jutsu", "fuuton_shinkuu", "doton_doro_hane", "raiton_nagashi"]))
	Hud.close_dialog()
	OP.D()["next_lesson"] = 0.0
	OP._sennin_talk()
	await _opt(0)
	Hud.close_dialog()
	await _w(3.0)
	await _shot("ders3")
	var s = OP._sennin
	print("OR ders3 sennin_takim=", s.team, " hedef_oyuncu=", s.target == pl)
	for k in 6:
		await _w(3.0)
		print("OR ders3 t=%d oyuncu_can=%.0f%% hoca_can=%.0f%% suruyor=%s" % [(k + 1) * 3, pl.hp / pl.max_hp * 100.0, s.hp / s.max_hp * 100.0, str(not OP.D().get("job", {}).is_empty())])
	s.hp = s.max_hp * 0.2
	await _w(1.0)
	print("OR ders=", OP.D().get("lesson"))
	OP.D()["next_lesson"] = 0.0
	OP._sennin_talk()
	await _w(0.5)
	print("OR veda=", Hud.last_dialog.substr(0, 80))
	await _opt(0)
	print("OR son asama=", OP.D().get("stage"), " aktif=", OP.active(), " hedef=", Progress.objective_text())
	get_tree().quit()

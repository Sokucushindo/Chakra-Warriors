extends Node
## 2026-12-06 köy saldırısı derinleştirme + kamp: saldıran merkeze yürür (MARCH satırları), Kage düşer, meydanda kalınca köy düşer;
## oyuncunun köyü → kamp (çadır, halk, enkaz), seçim (env CHOICE=camp|refuge|rogue), enkaz kaldırma, yeniden kurulma. VC satırları.
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.2), "skin": Color(0.95, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	while is_instance_valid(main.loading):
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	pl.max_hp = 999999.0
	pl.hp = 999999.0
	var WA = LazyFx.g("WorldAssault")
	var VF = LazyFx.g("VillageFall")
	var VC = LazyFx.g("VillageCamp")
	var vid := "konoha"
	# en güçlü yaşayan dünya ninjası saldırır (sebep zorunlu değil: plan elle)
	var best: Dictionary = {}
	for q in WorldPeople.all().values():
		if WorldPeople.alive(q) and String(q["village"]) != vid and (best.is_empty() or int(q["level"]) > int(best["level"])):
			best = q
	best["level"] = 260
	WA.D()["plan"] = {"who": String(best["id"]), "vid": vid, "why": "Test.", "kind": "grudge", "ref": "", "at": Aging.clock() - 1.0}
	await get_tree().create_timer(2.0).timeout
	print("VC canlı sahne=%s" % str(not WA.live.is_empty()))
	if WA.live.is_empty():
		get_tree().quit()
		return
	var at: Vector3 = WA.live["at"]
	pl.respawn(at + Vector3(0, 1, 0) + (WA.live["in"] as Vector3) * 10.0)
	var t := 0.0
	while not bool(WA.live.get("on", false)) and t < 20.0:
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	var e = WA.live["e"]
	e.max_hp = 9e7
	e.hp = 9e7
	# savunanları çek: yürüyüşü ölç
	for d in WA.live["allies"]:
		if is_instance_valid(d) and d != WA.live.get("kage"):
			d.queue_free()
	var kg = WA.live.get("kage")
	if is_instance_valid(kg):
		kg.global_position = VF.center(vid) + Vector3(0, 400, 0)
		kg.set_physics_process(false)
	var c: Vector3 = VF.center(vid)
	var d0: float = e.global_position.distance_to(c)
	for k in 6:
		var sd: Vector3 = (c - e.global_position).cross(Vector3.UP).normalized()
		pl.respawn(Missions.open_ground(e.global_position + sd * 160.0, 20.0) + Vector3.UP)   # oyuncu uzakta (saldıran oyalanmasın)
		await get_tree().create_timer(10.0).timeout
		if WA.live.is_empty():
			break
		print("MARCH t=%d merkeze=%.0f m iz=%d" % [(k + 1) * 10, e.global_position.distance_to(c), (WA.live.get("trail", []) as Array).size()])
	print("VC yürüyüş: %.0f -> %.0f m" % [d0, e.global_position.distance_to(c) if is_instance_valid(e) else -1.0])
	# Kage düşer, saldıran meydana
	if is_instance_valid(kg):
		kg.hp = 0.0
		kg.queue_free()
	e.global_position = c + Vector3(6, 1, 6)
	e.home = e.global_position
	var t2 := 0.0
	while not VF.down(vid) and t2 < 60.0:
		pl.global_position = c + Vector3(0, 60, 0)
		await get_tree().create_timer(1.0).timeout
		t2 += 1.0
		if int(t2) % 5 == 0:
			print("VC meydan t=%d live=%s ct=%.1f kage_dead=%s e-merkez=%.0f r=%.0f" % [t2, str(not WA.live.is_empty()), float(WA.live.get("center_t", -1.0)), str(WA.live.get("kage_dead", false)), e.global_position.distance_to(c) if is_instance_valid(e) else -1.0, float(Game.village(vid)["r"])])
	print("VC köy düştü=%s %.0f sn  kamp kaydı=%s kaçak=%s yeni Kage=%s" % [str(VF.down(vid)), t2, str(not VC.fh().is_empty()), str(Orgs.is_rogue()), Kage.kage_name(vid)])
	if VC.fh().is_empty():
		get_tree().quit()
		return
	var ch := OS.get_environment("CHOICE") if OS.get_environment("CHOICE") != "" else "camp"
	Hud.close_dialog()
	if ch == "refuge":
		var rv: String = VC.refuge_for(vid)
		VC._refuge(vid, rv)
		await get_tree().create_timer(2.0).timeout
		print("VC sığınma: yeni köy=%s (beklenen %s) kaçak=%s" % [Progress.home(), rv, str(Orgs.is_rogue())])
		get_tree().quit()
		return
	VC._choose("camp")
	var cp: Vector3 = VC.camp_pos(vid)
	pl.respawn(cp + Vector3(12, 1, 12))
	await get_tree().create_timer(8.0).timeout
	var piles := []
	var bed = null
	for n in get_tree().get_nodes_in_group("catchables"):
		if n.get("kind") == "pile":
			piles.append(n)
		elif n.get("kind") == "bed":
			bed = n
	var folk := 0
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and v.global_position.distance_to(cp) < 15.0:
			folk += 1
	print("VC kamp: enkaz=%d yatak=%s kamptaki halk=%d köy merkezine uzaklık=%.0f" % [piles.size(), str(bed != null), folk, cp.distance_to(c)])
	Hud.visible = false
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.global_position = cp + Vector3(9, 5, 9)
	cam.look_at(cp + Vector3(0, 1, 0))
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/camp_1.png")
	if not piles.is_empty():
		var pp: Vector3 = piles[0].global_position
		cam.global_position = pp + Vector3(5, 3, 5)
		cam.look_at(pp)
		cam.current = false
		pl.respawn(pp + Vector3(1.8, 1, 0))
		await get_tree().create_timer(1.5).timeout
		cam.global_position = pp + Vector3(0, 9, 6)
		cam.look_at(pp)
		cam.current = true
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/camp_3.png")
		cam.current = false
		var hq := PhysicsRayQueryParameters3D.create(pp + Vector3.UP * 25.0, pp + Vector3.DOWN * 0.5)
		var hh = pl.get_world_3d().direct_space_state.intersect_ray(hq)
		print("VC enkaz yığını merkeze=%.0f r=%.0f yıkıntıda=%s üstü=%s" % [pp.distance_to(c), float(Game.village(vid)["r"]), str(VF.dead_at(pp)), "açık" if hh.is_empty() or float(hh["position"].y) < pp.y + 1.2 else "kapalı %.1f" % (float(hh["position"].y) - pp.y)])
		var h0: float = float(VC.fh().get("help", 0.0))
		if not is_instance_valid(piles[0]):
			print("VC yığın silinmiş")
			get_tree().quit()
			return
		piles[0].catch()
		await get_tree().create_timer(1.6).timeout
		cam.global_position = pl.global_position + Vector3(0, 6.0, 4.5)
		cam.look_at(pl.global_position + Vector3.UP * 0.6)
		cam.current = true
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/camp_2.png")
		await get_tree().create_timer(3.0).timeout
		print("VC enkaz kaldırma: yardım %.0f -> %.0f, kaldırılan=%d" % [h0, float(VC.fh().get("help", 0.0)), int(VC.fh().get("cleared", 0))])
	# yeniden kurulma: süreyi doldur
	VC.fh()["t"] = Aging.clock() - VC.CAMP_REGROW
	await get_tree().create_timer(3.0).timeout
	print("VC yeniden kurma: köy yıkık=%s kamp kaydı=%s kaçak=%s Kage=%s" % [str(VF.down(vid)), str(not VC.fh().is_empty()), str(Orgs.is_rogue()), Kage.kage_name(vid)])
	get_tree().quit()

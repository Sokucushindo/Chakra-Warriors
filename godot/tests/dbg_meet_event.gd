extends Node
## Tanışma olayı: köydeki dünya ninjası yanına yürür, konuşma açılır, kabul edince tanıdık olur (MEET satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	var pl = main.player
	var v = Game.village("konoha")
	pl.respawn(Game.from_map(Vector2(v["x"], v["y"])))
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
	await get_tree().create_timer(12.0).timeout
	var nt = get_tree().get_nodes_in_group("talkers").filter(func(n): return n.get("role") != "roof" and String(n.get_meta("friend_id", "")) == "")
	var anchor = nt[0]
	var best = nt[1]
	print("MEET anchor=%s same=%s phys=%s" % [str(anchor.global_position), str(pl == Game.player), str(pl.is_physics_processing())])
	pl.respawn(anchor.global_position + Vector3(0, 0.3, 0))
	pl.velocity = Vector3.ZERO
	await get_tree().create_timer(1.0).timeout
	var pid = ""
	for id in WorldPeople.all():
		var wp = WorldPeople.all()[id]
		if String(wp.get("village", "")) == "konoha" and WorldPeople.alive(wp) and not WorldPeople.is_rogue(wp):
			pid = String(id)
			break
	best.set_meta("world_person", pid)
	best.global_position = pl.global_position + Vector3(12, 0.3, 0)
	best.home = best.global_position
	await get_tree().create_timer(1.0).timeout
	print("MEET kimlik=%s pl=%s v=%s" % [pid, str(pl.global_position), str(best.global_position)])
	Game.set_meta("train_t", Time.get_ticks_msec())
	var n0 = Friends.all().size()
	Friends.inst()._approach(best)
	var t0 = Time.get_ticks_msec()
	while not Hud.dialog_open() and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().create_timer(1.0).timeout
		print("MEET iz pl=%s v=%s appr=%s role=%s phys=%s" % [str(pl.global_position), str(best.global_position), str(best.approach), str(best.role), str(best.is_physics_processing())])
	print("MEET diyalog=%s sure=%.1f mesafe=%.1f" % [Hud.dialog_open(), (Time.get_ticks_msec() - t0) / 1000.0, best.global_position.distance_to(pl.global_position)])
	var cam = get_viewport().get_camera_3d()
	await get_tree().create_timer(0.5).timeout
	await main.shot("meet_event")
	Hud.close_dialog()
	WorldDay.meet(best, true)
	print("MEET tanidik %d -> %d" % [n0, Friends.all().size()])
	get_tree().quit()

extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/sm_%s.png" % n)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	Game.profile["rank"] = 6
	Game.profile["level"] = 400
	var WR = LazyFx.g("WorldRelations")
	var KS = LazyFx.g("KageSummit")
	(WR.D()["war"] as Dictionary).clear()
	for k in 6:
		KS.D()["cur"] = {}
		KS.D()["next"] = 0.0
		KS.D()["rot"] = k
		KS._call()
		if String(KS.cur().get("host", "")) == "konoha":
			break
	Hud.close_dialog()
	var c: Dictionary = KS.cur()
	c["items"] = [{"t": "sinav", "a": "kiri", "b": ""}]
	for v in c["arr"]:
		c["arr"][v] = Aging.clock() - 1.0
	print("SM önerilebilir=", KS.motions(c).map(func(m): return KS.title(m)))
	print("SM sınav ev sahibi önce=", ChuninExam.current_host())
	var dr: Dictionary = {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["hokage", "kage"]:
			dr = it
	main.player.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(4.0)
	KS.enter_room("konoha")
	await _w(6.0)
	print("SM baskın şansı=", KS.raid_chance(), " saldırgan=", KS._raider().get("name", "-"), " oda=", Interiors.inst.inside)
	KS.open_meeting(Interiors.inst.room)
	var t := 0.0
	var shots := 0
	var motion_done := false
	while t < 200.0 and (not KS.live.is_empty() or t < 1.0):
		await _w(0.5)
		t += 0.5
		var raiders: Array = []
		for e in get_tree().current_scene.find_children("*", "", true, false):
			if e is Enemy and e.has_meta("summit_raid") and not e.dead:
				raiders.append(e)
		if int(t * 2) % 10 == 0:
			print("SM t=%.0f canlı=%s diyalog=%s" % [t, not KS.live.is_empty(), Hud.last_dialog.replace("
", " ").substr(0, 60)])
		if not raiders.is_empty():
			var e = raiders[0]
			if shots < 2:
				var to: Vector3 = e.global_position - main.player.global_position
				main.player.yaw = rad_to_deg(atan2(-to.x, -to.z))
				await _w(2.0)
				await _shot("baskin")
				shots = 2
				print("SM baskın: saldırgan=", e.display if "display" in e else e.name)
			print("SM öldürülüyor, hp=", e.hp)
			e.die({"attacker": main.player})
			continue
		if Hud.dialog_open() and not Hud.last_options.is_empty():
			var labels: Array = Hud.last_options.map(func(o): return String(o["label"]))
			print("SM diyalog: ", Hud.last_dialog.replace("\n", " ").substr(0, 110), " | ", labels)
			var pick := 0
			if not motion_done:
				for i in labels.size():
					if "Chūnin" in String(labels[i]):
						pick = i
				if shots == 0:
					await _shot("onerge")
					shots = 1
				motion_done = true
			elif "madde" in Hud.last_dialog or "motion" in Hud.last_dialog:
				pick = labels.size() - 1
			Hud.last_options[pick]["cb"].call()
		elif Hud.dialog_open() and ("Kabul" in Hud.last_dialog or "Reddedildi" in Hud.last_dialog):
			print("SM sonuç: ", Hud.last_dialog.replace("\n", " "))
			await _shot("sonuc")
			await _w(3.0)
	print("SM kayıt=", (Kage.st().get("log", []) as Array).slice(-4))
	print("SM sınav ev sahibi sonra=", ChuninExam.current_host(), " bayrak=", Exams.flags().get("chunin_host"))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

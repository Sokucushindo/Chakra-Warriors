extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/of_%s.png" % name)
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
	var k = Kage.st()
	k["funds"] = 80000
	Kage._ensure_squads()
	Kage._gen_requests()
	print("OF takımlar=", (k["squads"] as Array).map(func(s): return "%s [%s] %s" % [s["name"], s["status"], (s["members"] as Array).map(func(m): return "%s%s" % [m["name"], "*" if m.has("pid") else ""])]))
	Kage._gen_event()
	Kage._gen_event()
	await _w(1.0)
	Hud.close_dialog()
	var dr: Dictionary = LazyFx.g("KageSummit").host_door("konoha")
	main.player.respawn(dr["pos"])
	await _w(1.5)
	Interiors.inst.enter(dr)
	await _w(6.0)
	var acts = Interact.items.filter(func(it): return String(it.get("kind", "")) in ["squad_talk", "dept_talk", "event_talk", "petition"])
	print("OF makam noktaları=", acts.map(func(it): return String(it["kind"])))
	var org: Vector3 = Interiors.inst.origin
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 62
	Hud.show_game_hud(false)
	cam.global_position = org + Vector3(0, 3.6, -1.0)
	cam.look_at(org + Vector3(0, 1.0, -9.0))
	await _w(1.0)
	await _shot("genel")
	cam.queue_free()
	main.player.cam.current = true
	Hud.show_game_hud(true)
	LazyFx.g("KageOffice").squad_talk(LazyFx.g("KageOffice").ready_squads()[0])
	await _w(0.3)
	print("OF lider: ", Hud.last_dialog.replace("\n", " ").substr(0, 160), " | ", Hud.last_options.slice(0, 2).map(func(o): return String(o["label"])))
	Hud.last_options[0]["cb"].call()
	await _w(0.3)
	print("OF atandı: ", Hud.last_dialog, " durum=", (k["squads"] as Array).map(func(s): return s["status"]))
	var f0: int = int(k["funds"])
	LazyFx.g("KageOffice").dept_talk("hastane")
	await _w(0.3)
	print("OF başhekim: ", Hud.last_dialog.replace("\n", " ").substr(0, 170))
	Hud.last_options[0]["cb"].call()
	await _w(0.3)
	print("OF onay: ", Hud.last_dialog, " hastane seviye=", k["upg"]["hastane"], " hazine ", f0, "→", k["funds"])
	var ev: Dictionary = k["events"][0]
	LazyFx.g("KageOffice").event_talk(int(ev["id"]))
	await _w(0.3)
	print("OF olay: ", Hud.last_dialog.replace("\n", " ").substr(0, 150), " | ", Hud.last_options.map(func(o): return String(o["label"])))
	Hud.last_options[Hud.last_options.size() - 1]["cb"].call()
	await _w(0.3)
	print("OF olay sonucu: ", Hud.last_dialog, " kalan olay=", (k["events"] as Array).size())
	Hud.close_dialog()
	for tb in ["gorev", "koy", "klan", "olay"]:
		LazyFx.g("KageDesk").tab = tb
		LazyFx.g("KageDesk").open()
		await _w(0.6)
		await _shot("defter_" + tb)
		ExamUI._resume()
		await _w(0.3)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

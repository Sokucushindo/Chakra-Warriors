extends Node
## Kaçak oyuncu -> köy jinchūriki'si (2026-12-09) sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
## tabuta dön -> kurbansız yeniden çağır -> yok et. OUT=klasör (görüntüler).
var main: Node
var out := ""


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(nm: String) -> void:
	await _w(0.3)
	await RenderingServer.frame_post_draw
	var im = get_viewport().get_texture().get_image()
	im.resize(960, int(960.0 * im.get_height() / im.get_width()))
	im.save_jpg(out + "/" + nm + ".jpg", 0.85)


func _ready() -> void:
	out = OS.get_environment("OUT")
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	Cheats.set_on("god", true)
	Game.profile.erase("active_mission")
	var pl = main.player
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	var TB = TailedBeasts
	var id := ""
	for b in TB.LAIRS:
		var h: Dictionary = TB.host_of(b)
		if not h.is_empty() and not h.get("rogue", false) and String(h.get("village", "")) != "":
			id = b
			break
	var h2: Dictionary = TB.host_of(id)
	print("JR canavar=%s koy=%s" % [id, str(h2.get("village", ""))])
	Orgs._defect_apply()
	await _w(1.0)
	Hud.close_dialog()
	print("JR kacak=%s" % str(Orgs.is_rogue()))
	var v: Dictionary = Game.village(String(h2["village"]))
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	pl.respawn(c + Vector3.UP * 3.0)
	var npc = null
	for k in 20:
		await _w(1.0)
		npc = TB.host_npcs.get(id)
		if npc != null and is_instance_valid(npc):
			break
	print("JR npc=%s" % str(npc != null))
	if npc == null:
		get_tree().quit()
		return
	pl.respawn(npc.global_position + Vector3(4.0, 1.0, 0))
	var en = null
	for k in 12:
		await _w(0.5)
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Enemy and String(f.arch.get("beast", "")) == id:
				en = f
		if en != null or not is_instance_valid(npc):
			break
	if en == null and is_instance_valid(npc):
		npc.talk()
		await _w(0.5)
		print("JR pencere=%s secenek=%s" % [str(Hud.dialog_open()), str(Hud.last_options.map(func(o): return o["label"]))])
		Hud.close_dialog()
		Hud.last_options[0]["cb"].call()
		await _w(1.0)
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Enemy and String(f.arch.get("beast", "")) == id:
				en = f
	print("JR jinchuriki_dusman=%s ad=%s canavar_meta=%s" % [str(en != null), str(en.display_name) if en else "", str(en.get_meta("host_beast", "")) if en else ""])
	get_tree().quit()

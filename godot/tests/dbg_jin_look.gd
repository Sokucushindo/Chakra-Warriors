extends Node
## Jinchūriki görünüşü sabit mi (2026-12-09) sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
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
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "ame", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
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
	var jid := ""
	for id in TB.LAIRS:
		var h: Dictionary = TB.host_of(id)
		if not h.is_empty() and not h.get("rogue", false) and String(h.get("village", "")) != "":
			jid = id
			break
	var hv := String(TB.host_of(jid)["village"])
	print("JN canavar=%s koy=%s ad=%s" % [jid, hv, TB.host_of(jid)["name"]])
	pl.respawn(Exams.find_point(["training"], hv) + Vector3(0, 1, 0))
	var sig = func(lk: Dictionary) -> String:
		return "top=%s set=%s hair=%s/%s" % [str(lk.get("top")), str(lk.get("set_id")), str(lk.get("hair_style")), str(lk.get("hair"))]
	var npc = null
	for k in 40:
		await _w(1.0)
		npc = TB.host_npcs.get(jid)
		if npc != null and is_instance_valid(npc) and npc.model:
			break
	print("JN 1. dogus %s" % sig.call(npc.look))
	var l1: String = sig.call(npc.look)
	npc.queue_free()
	TB.host_npcs.erase(jid)
	await _w(3.0)
	npc = TB.host_npcs.get(jid)
	print("JN 2. dogus ayni=%s %s" % [str(sig.call(npc.look) == l1), sig.call(npc.look)])
	Friends._meet(npc, "", true)
	var fid := String(npc.get_meta("friend_id", ""))
	var fr: Dictionary = Friends.all()[fid]
	fr["bond"] = 60
	var me = LazyFx.g("Friends")

	var lk3: Dictionary = Friends.inst()._npc_look(fid)
	print("JN yemek gorunusu ayni=%s %s" % [str(sig.call(lk3) == l1), sig.call(lk3)])
	npc.queue_free()
	TB.host_npcs.erase(jid)
	await _w(3.0)
	npc = TB.host_npcs.get(jid)
	print("JN tanisinca dogus ayni=%s %s" % [str(sig.call(npc.look) == l1), sig.call(npc.look)])
	get_tree().quit()

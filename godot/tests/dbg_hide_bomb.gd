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
	for d in WA.live["allies"]:
		if is_instance_valid(d):
			d.queue_free()
	var door := {}
	var bd := 1e9
	for it in Interact.items:
		if it is Dictionary and it.has("room") and String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == "hospital":
			var dd = (it["pos"] as Vector3).distance_to(e.global_position)
			if dd < bd and VF.vid_at(it["pos"], 1.0) == vid:
				bd = dd
				door = it
	print("HB kapi=%s oda=%s" % [str(not door.is_empty()), door.get("room", "-")])
	if door.is_empty():
		get_tree().quit()
		return
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 3000.0
	var dp: Vector3 = door.get("out", door["pos"])
	pl.global_position = dp
	await get_tree().create_timer(2.0).timeout
	cam.global_position = dp + Vector3(28, 16, 22)
	cam.look_at(dp + Vector3(0, 4, 0))
	cam.current = true
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/hide_bomb_once.jpg", 0.85)
	cam.current = false
	pl.max_hp = 5000.0
	pl.hp = 5000.0
	e.global_position = Missions.open_ground(dp + Vector3(120, 0, 0), 20.0)
	await Interiors.inst.enter(door)
	await get_tree().create_timer(1.5).timeout
	var t2 := 0.0
	while Interiors.inst.inside != "" and t2 < 120.0:
		await get_tree().create_timer(0.5).timeout
		t2 += 0.5
	await get_tree().create_timer(4.0).timeout
	print("HB %.1f sn sonra disarida=%s can=%.0f/5000" % [t2, str(Interiors.inst.inside == ""), pl.hp])
	for k in 2:
		var off := Vector3(28, 16, 22) if k == 0 else Vector3(-26, 22, -20)
		cam.global_position = dp + off
		cam.look_at(dp + Vector3(0, 4, 0))
		cam.current = true
		await get_tree().create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("../_tmp/hide_bomb_%d.jpg" % k, 0.85)
	get_tree().quit()

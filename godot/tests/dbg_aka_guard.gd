extends Node
## Akatsuki mağarası önünde nöbet + kamp (2026-12-08)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("D:/Naruto 3D Game/_tmp/akg_%s.jpg" % n, 0.85)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for k in 3:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.0)
	Game.profile["level"] = 300
	var cs = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["level"]) >= 60)
	cs.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = String(cs[0]["id"])
	d["slots"] = [String(cs[0]["id"]), "player", String(cs[1]["id"]), String(cs[2]["id"]), String(cs[3]["id"]), String(cs[4]["id"]), "", "", "", ""]
	d["assign"] = {"2": "x"}
	d["cave"] = WorldAkatsuki._pick_cave()
	d["me"] = {"ring": 1}
	Exams.flags()["akatsuki_member"] = true
	var gp: Vector3 = AkatsukiCave.gate_pos()
	main.player.respawn(Missions.open_ground(gp + Vector3(0, 0, 26.0), 8.0))
	await _w(8.0)
	var gs: Array = get_tree().get_nodes_in_group("fighters").filter(func(e): return e.has_meta("aka_guard"))
	var all_g: Array = []
	if is_instance_valid(AkatsukiCave.ext):
		all_g = AkatsukiCave.ext.find_children("*", "Enemy", true, false)
	print("AKG nöbetçi=%d (dış kurulu=%s)" % [all_g.size(), str(is_instance_valid(AkatsukiCave.ext))])
	for e in all_g:
		print("AKG  evinden uzaklık=%.1f m" % e.global_position.distance_to(e.home))
	for e in all_g:
		print("AKG  %s takım=%s kapıya=%.1f m düşman mı=%s yer farkı=%.2f" % [e.display_name if e.get("display_name") else e.name, e.team, e.global_position.distance_to(gp), str(Combat.hostile(main.player, e)), e.global_position.y - Game.ground_height(e.global_position.x, e.global_position.z)])
	var to: Vector3 = WorldAkatsuki.cave_pos() - main.player.global_position
	main.player.yaw = rad_to_deg(atan2(-to.x, -to.z))
	await _w(2.0)
	await _shot("on")
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.current = true
	var k := 0
	for e in all_g:
		var ep: Vector3 = e.global_position
		var dir: Vector3 = (main.player.global_position - ep)
		dir.y = 0
		dir = dir.normalized()
		cam.global_position = ep + dir * 7.0 + Vector3(2.0, 2.6, 0)
		cam.look_at(ep + Vector3(0, 1.1, 0))
		await _w(1.0)
		await _shot("g%d" % k)
		k += 1
	get_tree().quit()

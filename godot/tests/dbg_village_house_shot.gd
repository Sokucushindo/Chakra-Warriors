extends Node
## Sürüm 2 pelerininde dört ayak koşu: yandan / önden görüntüler, el yere yakın mı (el kemiği yüksekliği)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/quad_%s%s.jpg" % [OS.get_environment("SPRINT"), n], 0.85)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	Hud.show_game_hud(false)
	await _w(2.0)
	var WD = get_node("/root/WorldDamage")
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	for vid in ["nami", "tetsu"]:
		var v: Dictionary = {}
		for vv in Game.world_info["villages"]:
			if String(vv["id"]) == vid:
				v = vv
		var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
		c.y = Game.ground_height(c.x, c.z)
		pl.respawn(c + Vector3.UP * 3.0)
		for k in 8:
			await _w(2.0)
			WD._drain()
		var recs: Array = []
		for k in WD.hgrid:
			for rec in WD.hgrid[k]:
				if (rec["pos"] as Vector3).distance_to(c) < float(v.get("r", 200)):
					recs.append(rec)
		recs.sort_custom(func(a, b): return (a["pos"] as Vector3).distance_to(c) < (b["pos"] as Vector3).distance_to(c))
		for j in 3:
			var rec: Dictionary = recs[mini(j * 7, recs.size() - 1)]
			var hp: Vector3 = rec["pos"]
			var fwd: Vector3 = (rec["basis"] as Basis).orthonormalized() * Vector3(0, 0, -1)
			var a: float = [0.0, 0.7, -0.9][j]
			var off: Vector3 = fwd.rotated(Vector3.UP, a) * 16.0
			pl.respawn(hp + off * 1.4 + Vector3.UP * 2.0)
			await _w(2.5)
			cam.global_position = hp + off + Vector3(0, 6.5, 0)
			cam.look_at(hp + Vector3(0, 3.5, 0), Vector3.UP)
			cam.current = true
			await _w(0.6)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("D:/Naruto 3D Game/_tmp/vh_%s_%d.jpg" % [vid, j], 0.85)
	Game.delete_slot(95)
	get_tree().quit()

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
	var only := OS.get_environment("VIL")
	for v in Game.world_info["villages"]:
		var vid := String(v["id"])
		if vid == "konoha" or (only != "" and not vid in only.split(",")):
			continue
		var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
		c.y = Game.ground_height(c.x, c.z)
		pl.respawn(c + Vector3.UP * 3.0)
		var best = null
		var bd := 1e9
		var near := 0
		var waited := 0
		while waited < 40:
			await _w(2.0)
			waited += 2
			WD._drain()
			var cnt := 0
			for k in WD.hgrid:
				for rec in WD.hgrid[k]:
					if (rec["pos"] as Vector3).distance_to(c) < float(v.get("r", 200)) * 1.1:
						cnt += 1
			if cnt > 0 and waited >= 6:
				break
		for k in WD.hgrid:
			for rec in WD.hgrid[k]:
				var d: float = (rec["pos"] as Vector3).distance_to(c)
				if d < float(v.get("r", 200)) * 1.1:
					near += 1
					if d < bd and String(rec.get("state", "")) != "down" and not WD._protected(rec):
						bd = d
						best = rec
		var gmin := 1e9
		var gtot := 0
		for k in WD.hgrid:
			for rec in WD.hgrid[k]:
				gtot += 1
				gmin = minf(gmin, (rec["pos"] as Vector3).distance_to(c))
		print("WV %s toplam_kayit=%d en_yakin_kayit=%.0f r=%.0f" % [vid, gtot, gmin, float(v.get("r", 200))])
		if best == null:
			print("WV %-12s kayitli_ev=%d YIKILACAK EV YOK (bekleme %d sn)" % [vid, near, waited])
			continue
		var hp: Vector3 = best["pos"]
		var side: Vector3 = (best["basis"] as Basis) * Vector3(0, 0, -1)
		pl.respawn(hp + side * 9.0 + Vector3.UP * 2.0)
		await _w(1.5)
		LazyFx.g("BeastFX").mode_erupt_hit(pl, 18.0, Color(1, 0.5, 0.15))
		await _w(1.5)
		var downs := 0
		for rec in WD._houses_near(pl.global_position, 40.0):
			if String(rec.get("state", "")) == "down":
				downs += 1
		print("WV %-12s kayitli_ev=%d yikilan=%d" % [vid, near, downs])
	Game.delete_slot(95)
	get_tree().quit()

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
	WD._drain()
	var tot := 0
	var near := 0
	var best = null
	var bd := 1e9
	for k in WD.hgrid:
		for rec in WD.hgrid[k]:
			tot += 1
			var d: float = (rec["pos"] as Vector3).distance_to(pl.global_position)
			if d < 800.0:
				near += 1
				if d < bd and d > 30.0 and not WD._protected(rec):
					bd = d
					best = rec
	print("WK kayitli=%d konoha_800m=%d en_yakin=%.0f mm=%d sekil=%d" % [tot, near, bd, (best["mm"] as Array).size() if best else -1, (best["shapes"] as Array).size() if best else -1])
	if best == null:
		get_tree().quit()
		return
	var hp: Vector3 = best["pos"]
	var side: Vector3 = (best["basis"] as Basis) * Vector3(0, 0, -1)
	pl.respawn(hp + side * 9.0 + Vector3.UP * 2.0)
	await _w(2.0)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.global_position = hp + side * 26.0 + Vector3(8, 12, 0)
	cam.look_at(hp + Vector3.UP * 3.0, Vector3.UP)
	cam.current = true
	await _w(0.5)
	await _shot("wk_once")
	LazyFx.g("BeastFX").mode_erupt_hit(pl, 18.0, Color(1, 0.5, 0.15))
	await _w(2.5)
	await _shot("wk_sonra")
	print("WK durum=%s" % String(best.get("state", "")))
	var downs := 0
	for rec in WD._houses_near(pl.global_position, 40.0):
		if String(rec.get("state", "")) == "down":
			downs += 1
	print("WK yikilan=%d" % downs)
	await _w(6.0)
	await _shot("wk_sonra2")
	Game.delete_slot(95)
	get_tree().quit()

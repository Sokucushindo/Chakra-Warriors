extends Node
## Kuyruklu chakra modları: Modlar sekmesinden aç (1 / 2 / 3), vuruş mekaniği, Baryon sonu canavar ölür; NPC açar
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String, pl) -> void:
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 45
	var fw: Vector3 = pl.face_dir()
	cam.global_position = pl.global_position + fw.rotated(Vector3.UP, 2.6) * 4.6 + Vector3.UP * 1.6
	cam.look_at(pl.global_position + Vector3.UP * 1.0, Vector3.UP)
	cam.current = true
	await _w(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/bm_%s.jpg" % n, 0.85)
	cam.queue_free()
	pl.cam.current = true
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
	pl.yaw += 180.0
	var bid := OS.get_environment("BID") if OS.get_environment("BID") != "" else "gyuki"
	TailedBeasts.make_jinchuriki(bid, true)
	await _w(0.5)
	var M = LazyFx.g("Modes")
	var BM = LazyFx.g("BijuModes")
	print("BM lock1(unbound)='%s'" % M.lock_reason("biju_chakra"))
	TailedBeasts.beasts()[bid]["unbound"] = true
	TailedBeasts.beasts()[bid]["trust"] = 60.0
	print("BM lock1='%s' lock2='%s'" % [M.lock_reason("biju_chakra"), M.lock_reason("biju_link")])
	TailedBeasts.beasts()[bid]["trust"] = 100.0
	pl.max_chakra = 600.0
	pl.chakra = 600.0
	M.select("biju_chakra")
	M.tap()
	await _w(1.5)
	print("BM t1 on=%s name=%s tier=%d style=%s" % [M.is_on("biju_chakra"), M.name_of("biju_chakra"), BM.tier, M.player_style()])
	await _shot("t1", pl)
	var e: Enemy = ClanWorld.spawn_enemy("none", 20, pl.global_position + pl.face_dir() * 1.6)
	e.set_physics_process(false)
	await _w(0.6)
	Combat.hit_sphere(pl, e.global_position + Vector3.UP, 1.0, {"dmg": 1.0, "kind": "light", "melee": true})
	print("BM melee slow=%s" % e.has_status("slow"))
	M.select("biju_link")
	M.tap()
	await _w(1.5)
	print("BM t2 on=%s tier=%d" % [M.is_on("biju_link"), BM.tier])
	await _shot("t2", pl)
	var c0: float = pl.chakra
	await _w(2.0)
	print("BM drain 2s=%.1f" % (c0 - pl.chakra))
	M.select("biju_baryon")
	M.tap()
	await _w(0.5)
	for o in Hud.last_options:
		if String(o.get("label", "")).begins_with("Baryon"):
			o["cb"].call()
	Hud.close_dialog()
	await _w(1.5)
	print("BM t3 on=%s tier=%d" % [M.is_on("biju_baryon"), BM.tier])
	await _shot("t3", pl)
	await _w(20.0)
	print("BM mid baryon tier=%d hp=%.0f/%.0f" % [BM.tier, pl.hp, pl.max_hp])
	await _w(22.0)
	print("BM after baryon tier=%d jin='%s' state=%s lock1='%s' lock3='%s'" % [BM.tier, TailedBeasts.player_jinchuriki(), TailedBeasts.beasts()[bid].get("state"), M.lock_reason("biju_chakra"), M.lock_reason("biju_baryon")])
	print("BM done")
	get_tree().quit()

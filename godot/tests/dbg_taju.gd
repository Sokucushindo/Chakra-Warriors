extends Node
## Klon aç/dağıt (2026-12-09) sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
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
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.85, 0.35, 0.1), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	Cheats.set_on("god", true)
	Game.profile.erase("active_mission")
	Game.profile["learned"].append("taju_kage_bunshin_no_jutsu")
	var pl = main.player
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	Game.set_meta("sandbox", true)
	pl.chakra = pl.max_chakra
	pl.respawn(Vector3(550, 12, 208))
	await get_tree().create_timer(3.0).timeout
	pl.combat.begin_cast("taju_kage_bunshin_no_jutsu")
	await get_tree().create_timer(1.6).timeout
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var fd: Vector3 = pl.face_dir()
	for k in 2:
		var off: Vector3 = (fd * 9.0 + Vector3(0, 4.0, 0)) if k == 0 else (fd.rotated(Vector3.UP, 2.0) * 22.0 + Vector3(0, 10.0, 0))
		cam.global_position = pl.global_position + off
		cam.look_at(pl.global_position + Vector3.UP * 1.0, Vector3.UP)
		cam.current = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("D:/Naruto 3D Game/_tmp/taju_%d.jpg" % k, 0.85)
	cam.current = false
	await get_tree().create_timer(0.4).timeout
	var c0: float = pl.chakra
	print("TJ max=%.0f sonra=%.0f klon=%d" % [pl.max_chakra, pl.chakra, ShadowClone.live_of(pl).size()])
	for k in 5:
		await get_tree().create_timer(2.0).timeout
		print("TJ t=%d chakra=%.0f klon=%d" % [2 + (k + 1) * 2, pl.chakra, ShadowClone.live_of(pl).size()])
	print("TJ sn basina tuketim=%.1f" % ((c0 - pl.chakra) / 10.0))
	get_tree().quit()

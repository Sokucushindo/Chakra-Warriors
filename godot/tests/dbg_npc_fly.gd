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
	pl.respawn(pl.global_position + Vector3(160, 30, 0))
	await _w(2.0)
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + Vector3(30, 2.0, 0)
	await _w(1.0)
	var pj = LazyFx.g("PathJutsu").get_pinst()
	LazyFx.g("SenjutsuFXA").rikudo_sennin_modo(pj, e, null)
	await _w(2.0)
	e.global_position = pl.global_position + Vector3(5, 3, 0)
	e.target = pl
	e.state = "chase"
	for k in 8:
		await _w(0.25)
		e.target = pl
		var gy := Game.ground_height(e.global_position.x, e.global_position.z)
		print("NF yakin yerden=%.1f mesafe=%.1f state=%s" % [e.global_position.y - gy, e.global_position.distance_to(pl.global_position), e.state])
	LazyFx.g("Modes").close_all("") if false else null
	e.remove_meta("fly_h")
	await _w(1.0)
	print("NF bitis yerden=%.1f" % (e.global_position.y - Game.ground_height(e.global_position.x, e.global_position.z)))
	Game.delete_slot(95)
	get_tree().quit()

extends Node
## Kaptaki canavar -> Mangekyō -> çağırma (2026-12-09) sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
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
	Cheats.give_eye(3, 0, 0)
	await _w(1.0)
	Hud.close_dialog()
	var TB = TailedBeasts
	TB.beasts()["isobu"] = {"state": "sealed_jar", "trust": 0.0}
	print("MK once kap=%s havuz=%s" % [str(TB.jarred()), str(TB.ms_pool())])
	var ok: bool = TB.jar_to_ms("isobu")
	print("MK aktarildi=%s durum=%s kap=%s bagli=%s havuz=%s" % [str(ok), TB.beast_state("isobu"), str(TB.jarred()), str(Game.profile.get("beast_ms", [])), str(TB.ms_pool())])
	print("MK yuva_jutsu=%s" % str(Data.jutsu.has("ms_bijuu_kuchiyose")))
	var got: bool = TB.summon_ms_beast(pl)
	await _w(2.5)
	var ally = null
	for n in get_tree().get_nodes_in_group("fighters"):
		if n is TailedBeast and n.ally_owner == pl:
			ally = n
	print("MK cagrildi=%s muttefik=%s" % [str(got), str(ally != null)])
	if ally:
		var cam := Camera3D.new()
		get_tree().current_scene.add_child(cam)
		cam.global_position = pl.global_position + (pl.global_position - ally.global_position).normalized() * 6.0 + Vector3(0, 5, 0)
		cam.look_at(ally.global_position + Vector3.UP * ally.height * 0.5, Vector3.UP)
		cam.current = true
		await _w(0.6)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("D:/Naruto 3D Game/_tmp/mk_cagri.jpg", 0.85)
	get_tree().quit()

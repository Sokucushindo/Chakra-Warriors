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
	var ey = pl.combat.modes.eyes
	ey.open_ms()
	await _w(1.0)
	pl.chakra = pl.max_chakra
	pl.max_chakra = 999.0
	pl.chakra = 999.0
	SpecialSlots.cast(pl, "ms_bijuu_kuchiyose")
	await _w(2.0)
	var cnt = func():
		var n := 0
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is TailedBeast and f.ally_owner == pl and not f.dead:
				n += 1
		return n
	print("MK 1. basis canavar=%d" % cnt.call())
	SpecialSlots.cast(pl, "ms_bijuu_kuchiyose")
	await _w(1.5)
	print("MK 2. basis canavar=%d" % cnt.call())
	get_tree().quit()

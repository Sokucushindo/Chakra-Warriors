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
	Game.profile["learned"].append("bunshin")
	var pl = main.player
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	Game.set_meta("sandbox", true)
	pl.chakra = pl.max_chakra
	print("BS once action=%s" % pl.combat.action)
	pl.combat.begin_cast("bunshin")
	await _w(0.1)
	print("BS sonra action=%s" % pl.combat.action)
	await _w(2.4)
	print("BS 1. basis klon=%d toplam=%d action=%s" % [ShadowClone.live_of(pl).size(), get_tree().get_nodes_in_group("fighters").filter(func(f): return f is ShadowClone).size(), pl.combat.action])
	await _w(1.0)
	pl.combat.cooldowns.clear()
	var ch0: float = pl.chakra
	pl.combat.begin_cast("bunshin")
	await _w(1.5)
	print("BS 2. basis klon=%d chakra farki=%.1f" % [ShadowClone.live_of(pl).size(), pl.chakra - ch0])
	pl.combat.cooldowns.clear()
	pl.combat.begin_cast("bunshin")
	await _w(2.5)
	print("BS 3. basis klon=%d" % ShadowClone.live_of(pl).size())
	var e := Enemy.new()
	var a := {"name": "T", "kind": "ninja", "hp": 500, "level": 40, "jutsu": ["bunshin"], "respawn": false, "no_world": true}
	print("BS bitti")
	get_tree().quit()

extends Node
## Sürüm 2 pelerininde dört ayak koşu: yandan / önden görüntüler, el yere yakın mı (el kemiği yüksekliği)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/%s.jpg" % n, 0.85)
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
	Hud.show_game_hud(true)
	await _w(1.0)
	LazyFx.g("KinjutsuFXA")._gate_buff(pl, 3, 60.0)
	Buffs.add("mode_tired", 60.0, LazyFx.g("Modes").TIRED_MODS)
	Buffs.add("kyubi_pay", 60.0, {"melee": 1.15, "speed": 1.1, "_name": "Kyūbi chakrası", "_desc": "dostun Kyūbi chakrasını paylaştı"})
	Buffs.add("gyojin_su", 60.0, {"speed": 1.6, "melee": 1.2, "_name": "Köpekbalığı hızı", "_desc": "suda çok hızlı"})
	Buffs.add("raiton_chakura_modo", 60.0, {"speed": 1.3, "melee": 1.25, "armor": 0.9, "_desc": "refleks şimşek kaçışı, sana vuranı çarpar"})
	await _w(1.5)
	for l in Buffs.lines():
		print("BUF %s | %s | %.0f" % [l[0], l[1], l[2]])
	await _shot("buff")
	get_tree().quit()

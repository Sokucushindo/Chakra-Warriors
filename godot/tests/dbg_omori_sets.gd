extends Node
## Lee / Gai kıyafetlerinin hepsinde P ile ağırlık atma (OS satırları)
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	var pl = main.player
	var O = preload("res://scripts/combat/omori.gd")
	for sid in ["set_goken", "ss_yesil_canavar", "ss_yesil_canavar2", "ss_metal_canavar"]:
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await get_tree().create_timer(1.5).timeout
		var a = O.has_set(pl)
		O.toggle(pl)
		await get_tree().create_timer(1.5).timeout
		var off1 = O.is_off(pl)
		var drops = get_tree().get_nodes_in_group("omori_drop").size()
		O.toggle(pl)
		await get_tree().create_timer(1.5).timeout
		print("OS %s: agirlikli=%s P->cikti=%s yerde_levha=%d P->takildi=%s" % [sid, a, off1, drops, not O.is_off(pl)])
	get_tree().quit()

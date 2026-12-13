extends Node
var main: Node

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.4), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var V = preload("res://scripts/core/vessel.gd")
	Game.profile["level"] = 30
	var mk = func(lv: int) -> Node:
		var e = ClanWorld.spawn_enemy("uchiha", lv, pl.global_position + Vector3(1.5, 0.5, 0), {"outfit": "chunin", "village": "konoha", "female": true})
		await get_tree().create_timer(1.0).timeout
		e.team = "neutral"
		return e
	# 1) güçlü irade: kap çok güçlü
	var e1 = await mk.call(60)
	e1.hp = e1.max_hp * 0.2
	var hp0 = pl.hp
	print("VS strong ok=%s hp %.0f->%.0f" % [str(V.try_transfer(pl, e1)), hp0, pl.hp])
	e1.queue_free()
	# 2) sağlıklı kap: olmaz
	var e2 = await mk.call(20)
	print("VS healthy ok=", V.try_transfer(pl, e2))
	# 3) zayıf kap: geçiş
	e2.hp = e2.max_hp * 0.2
	print("VS before gender=%s clan=%s years=%.1f" % [Game.profile["gender"], Game.profile["clan"], Aging.player_years()])
	print("VS weak ok=", V.try_transfer(pl, e2))
	await get_tree().create_timer(2.0).timeout
	print("VS after gender=%s clan=%s years=%.1f blood=%s e_dead=%s" % [Game.profile["gender"], Game.profile["clan"], Aging.player_years(), str(Game.profile.get("blood_clans")), str(not is_instance_valid(e2) or e2.dead)])
	# 4) ret: 3 yıl ileri
	Game.profile["clock"] = float(Game.profile["clock"]) + Aging.YEAR * 3.1
	var h1 = pl.hp
	V.tick(pl)
	print("VS reject hp %.0f->%.0f warn=%s" % [h1, pl.hp, str(Game.profile.get("vessel_warn"))])
	Hud.show_game_hud(false)
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/vessel.png"))
	get_tree().quit()

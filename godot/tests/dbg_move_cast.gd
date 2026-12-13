extends Node
## Hareketli mühür: ninjutsu ustalığı NIN (30/80/130/210) ile ileri basılıyken Gōkakyū; mühür süresince alınan yol + görüntü
var main: Node

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.4), "pants": Color(0.1, 0.1, 0.12), "skin": Color(1.0, 0.86, 0.72), "eye": Color(0.1, 0.1, 0.1)}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	WorldDay.auto = false
	Game.world.env.time_of_day = 0.42
	var pl = main.player
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	pl.max_chakra = 99999.0
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, 700.0), 80.0)
	at.y = Game.ground_height(at.x, at.z) + 0.3
	pl.respawn(at)
	await get_tree().create_timer(1.0).timeout
	var jid = "katon_goukakyuu"
	Game.profile["learned"] = Game.profile.get("learned", []) + [jid]
	for nin in [30.0, 80.0, 130.0]:
		Game.profile["mastery"] = {"ninjutsu": nin}
		pl.chakra = 99999.0
		pl.combat.cooldowns.clear()
		pl.combat.jutsu_gcd = 0.0
		pl.yaw = 0.0
		Input.action_press("forward")
		await get_tree().create_timer(0.8).timeout
		var p0: Vector3 = pl.global_position
		pl.combat.begin_cast(jid)
		var t0 := Time.get_ticks_msec()
		var shot := false
		while pl.combat.action == "cast" and Time.get_ticks_msec() - t0 < 4000:
			await get_tree().physics_frame
			if not shot and Time.get_ticks_msec() - t0 > 350:
				shot = true
				get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/mc_%d.png" % int(nin)))
		var d = Vector2(pl.global_position.x - p0.x, pl.global_position.z - p0.z).length()
		print("MC nin=%d sure=%.2f yol=%.2f m hiz=%.1f" % [nin, (Time.get_ticks_msec() - t0) / 1000.0, d, d / maxf(0.01, (Time.get_ticks_msec() - t0) / 1000.0)])
		Input.action_release("forward")
		await get_tree().create_timer(1.5).timeout
	get_tree().quit()

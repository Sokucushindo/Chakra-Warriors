extends Node
## Blender Rasengan / Rasenshuriken / Gōkakyū: kuklaya, her biri 5 anda görüntü + hasar
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.15, 0.3, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	Game.world.env.time_of_day = 0.45
	var c0: Vector3 = Exams.find_point(["training"], "konoha")
	var off := Vector3(float(OS.get_environment("OX")) if OS.get_environment("OX") != "" else 70.0, 0, float(OS.get_environment("OZ")) if OS.get_environment("OZ") != "" else 40.0)
	pl.respawn(c0 + off + Vector3(0, 1, 0))
	await _w(6.0)
	Hud.close_dialog()
	print("BJ klan %s" % Game.profile.get("clan", ""))
	Game.profile["level"] = 90
	if not Game.profile.has("mastery"):
		Game.profile["mastery"] = {}
	for k in ["ninjutsu", "chakra", "speed", "taijutsu"]:
		Game.profile["mastery"][k] = 200.0
	var ids := ["rasengan", "fuuton_rasenshuriken", "katon_goukakyuu"]
	if OS.get_environment("IDS") != "":
		ids = Array(OS.get_environment("IDS").split(","))
	for id in ids:
		if not id in Game.profile["learned"]:
			Game.profile["learned"].append(id)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	for id in ids:
		Hud.close_dialog()
		var p0: Vector3 = pl.global_position
		var fw := Vector3(0, 0, -1)
		var d = LazyFx.g("TrainingDummy").new()
		d.max_hp = 1e9
		d.hp = 1e9
		get_tree().current_scene.add_child(d)
		var dd := 5.0 if id == "rasengan" else 10.0
		d.global_position = Game.ground_height(p0.x, p0.z - dd) * Vector3.UP + Vector3(p0.x, 0, p0.z - dd)
		pl.face_to(d.global_position) if pl.has_method("face_to") else null
		await _w(0.4)
		cam.global_position = p0 + fw * 5.0 + Vector3(9.0, 4.0, 0)
		cam.look_at(p0 + fw * 5.0 + Vector3.UP * 1.2)
		pl.max_chakra = 900.0
		pl.chakra = 900.0
		pl.hp = pl.max_hp * 0.5
		pl.statuses["slow"] = 10.0
		pl.combat.lock_target = d
		var hp0: float = d.hp
		var cd0 = pl.combat.get("cds")
		print("BJ once action=%s" % str(pl.combat.action))
		var r = pl.combat.begin_cast(id)
		print("BJ sonra action=%s msg=%s" % [str(pl.combat.action), Hud.msg_lbl.text])
		var shooter = null
		if id == "suien_shugo_izumi":
			shooter = Enemy.new()
			get_tree().current_scene.add_child(shooter)
			shooter.global_position = p0 + Vector3(0, 0, -14)
		var TIMES := {"rasengan": [0.4, 0.7, 0.85, 1.0, 1.2], "fuuton_rasenshuriken": [0.5, 0.9, 1.3, 1.6, 2.2], "katon_goukakyuu": [2.0, 2.12, 2.3, 2.55, 2.9], "suien_ryuso": [0.3, 0.45, 0.7], "suien_mikazuki_suijin": [0.4, 0.55, 0.75], "suien_suihonryu": [0.6, 0.85, 1.15], "suien_kiyome_no_ike": [1.0, 2.5, 4.0],
			"suien_midori_uzu": [1.0, 2.2, 3.4], "suien_wakimizu_hashira": [1.05, 1.3, 1.6], "suien_shugo_izumi": [0.8, 1.6, 2.6], "suien_ryokuu": [1.5, 3.5, 5.5],
			"suien_chakra_junkan": [1.0, 2.0, 3.0], "suien_eiyu_no_hana": [1.5, 1.95, 2.3], "seisui_ryujin_no_taki": [2.6, 3.6, 4.4]}
		var times: Array = TIMES.get(id, [0.5, 1.0, 1.7])
		var t0 := Time.get_ticks_msec()
		var blocked := 0
		var fired: Array = []
		for i in times.size():
			while (Time.get_ticks_msec() - t0) / 1000.0 < times[i]:
				await get_tree().process_frame
			if shooter != null and is_instance_valid(shooter):
				for k in 3:
					var pr := Projectile.new()
					pr.shooter = shooter
					pr.vel = (pl.global_position + Vector3.UP - (shooter.global_position + Vector3.UP)).normalized() * 30.0
					pr.radius = 0.2
					pr.life = 2.0
					pr.info = {"dmg": 10.0}
					get_tree().current_scene.add_child(pr)
					pr.global_position = shooter.global_position + Vector3(k - 1, 1.2, 0)
					fired.append(pr)
			var mid: Vector3 = p0 + fw * 5.0 + Vector3.UP * 1.2
			var cd := float(OS.get_environment("CAMD")) if OS.get_environment("CAMD") != "" else 1.0
			mid = p0 + fw * 5.0 * cd + Vector3.UP * 1.2 * cd
			var cams := [mid + Vector3(7.5, 2.5, 0) * cd, p0 + Vector3(2.5, 3.2, 5.5) * cd, mid + Vector3(-5.0, 9.0, 6.0) * cd, mid + Vector3(9.0, 3.0, 3.0) * cd, mid + Vector3(-9.0, 4.0, -2.0) * cd]
			cam.global_position = cams[i]
			cam.look_at(mid)
			await main.shot("%s_%d" % [id, i])
		await _w(1.6)
		var hp_pl: float = pl.hp / pl.max_hp
		print("BJ %s cast %s hasar %.0f oyuncu_can %.2f yavas %s chakra %.0f" % [id, str(r), hp0 - d.hp, hp_pl, str(pl.statuses.has("slow")), pl.chakra])
		if shooter != null:
			print("BJ kunai %d atildi, kalan canli %d" % [fired.size(), fired.filter(func(x): return is_instance_valid(x) and not x.dead).size()])
			shooter.queue_free()
		d.queue_free()
		pl.statuses.erase("slow")
		await _w(1.5)
	print("BJ bitti")
	get_tree().quit()

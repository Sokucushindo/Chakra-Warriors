extends Node
## Hōzuki bekçi köpeği görünüş: yan / ön / çapraz duruş, koşu (dörtnala), ısırma, ateş
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	Combat.quiet = true
	var pl = main.player
	Cheats.set_on("god", true)
	pl.max_chakra = 99999.0; pl.chakra = 99999.0
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, -600.0), 60.0)
	pl.respawn(at)
	Game.world.env.time_of_day = 0.45
	await _w(1.0)
	pl.facing = 0.0
	Jutsu.execute(pl, "kuchiyose_sototo_kaenken", null)
	await _w(2.5)
	var hd = null
	for s in get_tree().get_nodes_in_group("summons"):
		if String(s.def.get("model", "")) == "hozuki_hound":
			hd = s
	if hd == null:
		print("HV kopek yok")
		get_tree().quit()
		return

	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 50
	cam.current = true
	var shot = func(nm: String, off: Vector3, look_y: float) -> void:
		var c: Vector3 = hd.global_position
		var fw := Vector3(-sin(hd.facing), 0, -cos(hd.facing))
		var rt := fw.cross(Vector3.UP)
		cam.global_position = c + rt * off.x + Vector3.UP * off.y + fw * off.z
		cam.look_at(c + Vector3.UP * look_y)
		await RenderingServer.frame_post_draw
		await main.shot("hv_" + nm)
	await shot.call("yan", Vector3(13, 3.5, -1.5), 3.0)
	await shot.call("on", Vector3(1.5, 3.8, 11), 3.5)
	await shot.call("capraz", Vector3(8, 4.5, 8), 3.2)
	await shot.call("bas", Vector3(3.5, 5.0, 11.0), 4.4)
	# ısırma
	hd.attack_anim_t = 0.7
	await _w(0.32)
	await shot.call("isir", Vector3(8, 4.5, 8), 3.2)
	# ateş
	var a: Dictionary = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = hd.global_position + Vector3(-sin(hd.facing), 0, -cos(hd.facing)) * 12.0
	e.attack_cd = 999.0
	hd.skill_anim_t = 1.0
	await _w(0.3)
	LazyFx.g("TenroClanFX").hound_breath(hd, e, 1.0)
	await _w(0.3)
	await shot.call("ates", Vector3(10, 5, 4), 3.2)
	# koşu: uzağa hedef -> dörtnala
	e.global_position = hd.global_position + Vector3(-sin(hd.facing), 0, -cos(hd.facing)) * 60.0
	hd.tgt = e
	for k in 3:
		await _w(0.45 + k * 0.07)
		await shot.call("kos%d" % k, Vector3(14, 3.5, 0), 3.0)
	get_tree().quit()

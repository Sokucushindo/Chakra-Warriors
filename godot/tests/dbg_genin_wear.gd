extends Node
## Genin kıyafet çeşitliliği + çocuk rolü yaşı: dünyadaki genin kişilerin look_of seti dağılımı, sokakta kid rolünün yaşı,
## sırada 8 genin görüntüsü. Satırlar "GW".
var main: Node


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33),
		"bottom": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _wait(3.0)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	await _wait(1.0)
	# 1) dağılım
	var cnt := {}
	var gen := []
	for p in WorldPeople.all().values():
		if not WorldPeople.alive(p) or int(p.get("rank", 0)) != 0 or WorldPeople.is_rogue(p):
			continue
		var lk = WorldPeople.look_of(p)
		var sid = String(lk.get("set_id", ""))
		cnt[sid] = int(cnt.get(sid, 0)) + 1
		gen.append(p)
	print("GW genin=%d setler=%s" % [gen.size(), cnt])
	# 2) sokak: kid rolü yaşı
	pl.respawn(Vector3(-500, 9, 760))
	await _wait(25.0)
	var kids := {}
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and v.role in ["kid", "ball"]:
			var a = String(v.look.get("age", ""))
			kids[a] = int(kids.get(a, 0)) + 1
	print("GW cocuk_rolu_yaslari=", kids)
	# 3) görüntü: 8 genin yan yana
	WorldDay.auto = false
	Game.world.env.time_of_day = 0.42
	var base: Vector3 = pl.global_position + Vector3(0, 0, -6)
	var shown := 0
	for p in gen:
		if shown >= 8:
			break
		var e = Enemy.new()
		var a = WorldPeople.arch_of(p)
		a["respawn"] = false
		a["jutsu"] = []
		e.setup(a)
		get_tree().current_scene.add_child(e)
		e.global_position = base + Vector3((shown - 3.5) * 1.6, 0.2, 0)
		e.set_physics_process(false)
		e.rotation.y = 0.0
		shown += 1
	await _wait(4.0)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.global_position = base + Vector3(0, 1.6, 9.0)
	cam.look_at(base + Vector3(0, 1.0, 0), Vector3.UP)
	cam.current = true
	await _wait(1.0)
	await main.shot("gw_geninler")
	print("GW BITTI")
	get_tree().quit()

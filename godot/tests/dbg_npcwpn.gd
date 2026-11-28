extends Node
## Dünya ninjaları silah taşıyor mu: dağılım + silahlı birini sahneye koy, silahı elinde mi, vuruyor mu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	Hud.show_game_hud(false)
	var v = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(v["x"], v["y"] + float(v["r"]) + 500)))
	await _w(2.0)
	var cnt := {}
	var armed := 0
	var tot := 0
	var pick := {}
	for p in WorldPeople.all().values():
		if not bool(p.get("alive", true)):
			continue
		tot += 1
		var w = WorldPeople.weapon_of(p)
		if w != "":
			armed += 1
			cnt[w] = int(cnt.get(w, 0)) + 1
			if not pick.has(w) and w in ["flail", "kusari_fubo", "cift_tirpan", "katoringu", "kanabo", "sansetsukon"]:
				pick[w] = p
	print("NW kişi=", tot, " silahlı=", armed, " çeşit=", cnt.size(), " dağılım=", cnt)
	pl.max_hp = 99999.0; pl.hp = 99999.0
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 45
	var i := 0
	for w in pick.keys().slice(0, 3):
		var a = WorldPeople.arch_of(pick[w])
		var e = Enemy.new()
		e.setup(a)
		main.add_child(e)
		e.global_position = pl.global_position + pl.face_dir() * 5.0
		await _w(6.0)
		var hits0 = pl.hp
		cam.current = true
		cam.global_position = e.global_position + Vector3(2.5, 1.6, 2.5)
		cam.look_at(e.global_position + Vector3.UP)
		await _w(0.3)
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/nw_%d.png" % i)
		await _w(5.0)
		print("NW ", w, ": elinde silah=", e.model.has_weapon() if e.model is CharacterModel else "-", " çekili=", e.model.get("drawn"), " model silahı=", e.model.weapons[0]["id"] if not e.model.weapons.is_empty() else "-", " oyuncuya verdiği hasar=", int(99999.0 - pl.hp))
		pl.hp = 99999.0
		e.queue_free()
		i += 1
		await _w(0.5)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

extends Node
## Mugen Tsukuyomi: On Kuyruk jinchūrikisi + Rinnegan; çevredeki düşmanlar rüyada (bağlı), koza + kızıl ay görüntüsü
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var vv = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(vv["x"], vv["y"] + float(vv["r"]) + 500)))
	await _w(2.0)
	Gear.grant(Game.profile, "goz_rinnegan", "sag_goz", null, null, {"lvl": 3, "origin": "uyanis"})
	Game.profile["jubi_jinchuriki"] = true
	Game.profile["level"] = 90
	pl.max_chakra = 999.0; pl.chakra = 999.0
	await _w(1.0)
	print("MT öğrenildi mi=", "mugen_tsukuyomi" in Game.profile["learned"])
	var foes := []
	for i in 3:
		var e := Enemy.new()
		e.setup(Enemy.archetype("rogue", 1))
		main.actors.add_child(e)
		e.global_position = pl.global_position + Vector3(-3 + i * 3, 0, -8)
		foes.append(e)
	await _w(1.0)
	print("MT önce chakra=", pl.chakra, " rinnegan=", Progress.has_eye("rinnegan"), " jin=", Game.profile.get("jubi_jinchuriki"))
	Jutsu.execute(pl, "mugen_tsukuyomi", foes[1])
	var r = 0
	print("MT execute=", r, " chakra=", pl.chakra, " düşman mi=", Combat.hostile(pl, foes[1]))
	await _w(4.0)
	for e in foes:
		print("MT düşman rüyada (bağlı)=", e.has_status("bind"))
	pl.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.far = 4000
	cam.current = true
	cam.global_position = foes[1].global_position + Vector3(4, 2.5, 5)
	cam.look_at(foes[1].global_position + Vector3(0, 1.0, 0))
	await _w(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/mugen_0.png")
	cam.global_position = pl.global_position + Vector3(0, 2, 12)
	cam.look_at(pl.global_position + Vector3(0, 520, -900))
	await _w(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/mugen_1.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

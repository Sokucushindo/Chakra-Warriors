extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _st(tag: String) -> void:
	var o: Vector3 = Interiors.inst.origin
	print("RS ", tag, ": oda=", Interiors.inst.inside, " oyuncu-oda yük=", snappedf(Game.player.global_position.y - o.y, 0.01), " kapılar=", Interact.items.filter(func(it): return String(it.get("kind", "")) in ["council_door", "summit_door", "office_back"]).map(func(it): return String(it["kind"])))
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 6
	var KS = LazyFx.g("KageSummit")
	KS.D()["cur"] = {"host": "konoha", "items": [], "until": Aging.clock() + 999.0, "at": Aging.clock()}
	var dr: Dictionary = KS.host_door("konoha")
	main.player.respawn(dr["pos"])
	await _w(1.5)
	Interiors.inst.enter(dr)
	await _w(5.0)
	_st("makam")
	var cam := Camera3D.new()
	main.add_child(cam)
	Hud.show_game_hud(false)
	var i := 0
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and String(n.display) in ["Senior Advisor", "Kıdemli Danışman", "Diplomatic Envoy", "Diplomasi Elçisi"]:
			var p: Vector3 = n.global_position
			var fw: Vector3 = -n.model.global_transform.basis.z
			fw.y = 0
			cam.current = true
			cam.fov = 40
			cam.global_position = p + fw.normalized() * 2.6 + Vector3.UP * 1.3
			cam.look_at(p + Vector3.UP * 1.0)
			await _w(0.8)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ad_%d.png" % i)
			print("RS kıyafet ", n.display, " set=", n.model.look.get("set_id", ""))
			i += 1
	cam.queue_free()
	Hud.show_game_hud(true)
	main.player.cam.current = true
	Progress.interact({"kind": "council_door", "vid": "konoha"})
	await _w(5.0)
	_st("konsey")
	Progress.interact({"kind": "office_back", "vid": "konoha"})
	await _w(5.0)
	_st("makama dönüş")
	Progress.interact({"kind": "summit_door", "vid": "konoha"})
	await _w(5.0)
	_st("zirve")
	Progress.interact({"kind": "office_back", "vid": "konoha"})
	await _w(5.0)
	_st("makama dönüş 2")
	Interiors.inst.exit()
	await _w(3.0)
	print("RS dışarı: oda='", Interiors.inst.inside, "' kapıya uzaklık=", snappedf(Game.player.global_position.distance_to(dr.get("out", dr["pos"])), 0.1))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

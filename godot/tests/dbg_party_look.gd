extends Node
## Takıma alınan chūnin/jōnin dost: takımdaki görünüşü sokaktakiyle aynı mı, her çağrıda değişiyor mu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _diff(a: Dictionary, b: Dictionary) -> Array:
	var out = []
	for k in a.keys() + b.keys():
		if k in ["keep_hair", "band", "band_style", "village"] or k in out:
			continue
		if str(a.get(k)) != str(b.get(k)):
			out.append(k)
	return out
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var SQ = load("res://scripts/core/squad.gd")
	SQ.ensure_formed()
	SQ.register_friends()
	var F = LazyFx.g("Friends")
	var ids = ["sq_sensei"]
	# köyden rastgele kurulmuş bir chūnin + jōnin dost (kendi kıyafet setiyle)
	for rk in [1, 2]:
		var lk = Outfits.roll("chunin" if rk == 1 else "jonin", "konoha")
		ids.append(F.add_person("Deneme%d" % rk, lk, rk, "spar", "konoha", Vector3.ZERO))
	for id in ids:
		var f: Dictionary = F.all()[id]
		var looks = []
		for i in 3:
			looks.append(F.arch(f)["look"])
		var street = F.look_of(f)
		print("PL ", id, " rütbe=", f.get("rank", 0), " set=", looks[0].get("set_id"), " çağrılar arası fark=", _diff(looks[0], looks[1]), _diff(looks[0], looks[2]), " sokakla fark=", _diff(looks[0], street))
	# görüntü: hocayı iki kez takıma al / çıkar
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 40
	for i in 2:
		var a = F.arch(F.all()["sq_sensei"])
		var e = Enemy.new()
		e.setup(a)
		e.team = "player"
		get_tree().current_scene.add_child(e)
		var q = pl.global_position + Vector3(3, 0, 0)
		q.y = Game.jutsu_floor_at(q).y
		e.global_position = q
		e.home = q
		e.process_mode = Node.PROCESS_MODE_DISABLED
		await _w(1.0)
		cam.global_position = q + Vector3(0, 1.4, 3.6)
		cam.look_at(q + Vector3.UP * 1.0)
		await _w(0.3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/party_look_%d.png" % i)
		e.queue_free()
		await _w(0.3)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

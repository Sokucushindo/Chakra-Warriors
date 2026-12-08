extends Node
## Kuyruklu chakra modları: Modlar sekmesinden aç (1 / 2 / 3), vuruş mekaniği, Baryon sonu canavar ölür; NPC açar
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String, pl) -> void:
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 45
	var fw: Vector3 = pl.face_dir()
	cam.global_position = pl.global_position + fw.rotated(Vector3.UP, 2.6) * 4.6 + Vector3.UP * 1.6
	cam.look_at(pl.global_position + Vector3.UP * 1.0, Vector3.UP)
	cam.current = true
	await _w(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/bm_%s.jpg" % n, 0.85)
	cam.queue_free()
	pl.cam.current = true
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	pl.yaw += 180.0
	var bid := OS.get_environment("BID") if OS.get_environment("BID") != "" else "gyuki"
	TailedBeasts.make_jinchuriki(bid, true)
	await _w(0.5)
	var FS = LazyFx.g("FightingStyles")
	Game.profile["fight_style"] = "jin_" + bid
	print("ST avail=%s key='%s'" % [str(FS.available(Game.profile)), FS.player_key(Game.profile)])
	TailedBeasts.beasts()[bid]["unbound"] = true
	TailedBeasts.beasts()[bid]["trust"] = 100.0
	pl.combat.modes.cloak.set_level(1)
	await _w(1.0)
	print("ST cloak style=%s" % LazyFx.g("Modes").player_style())
	var e: Enemy = ClanWorld.spawn_enemy("none", 20, pl.global_position + pl.face_dir() * 5.0)
	e.set_physics_process(false)
	await _w(0.5)
	LazyFx.g("BijuuArts")._bijudama_rasengan(pl, {"s": 0.3, "from": pl.global_position + Vector3.UP * 1.3, "aim": e.global_position + Vector3.UP, "dmg": 20.0, "col": Color(1, 0.5, 0.12), "ring": false})
	await _w(1.5)
	print("ST bijudama hp=%.0f/%.0f" % [e.hp, e.max_hp])
	get_tree().quit()

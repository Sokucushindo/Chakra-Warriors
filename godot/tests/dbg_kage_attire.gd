extends Node
## Kage cübbesi köyün kendi seti mi (Kazekage): eski kayıt (ortak cübbe) onarımı + görüntü _tmp/kage_attire.png
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "suna", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	Game.profile["rank"] = 6
	Gear.grant(Game.profile, "set_kage", "set")
	Gear.grant(Game.profile, "kage_sapkasi", "kafa", Color(0.5, 0.8, 0.5))
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	await _w(1.0)
	print("KAT önce set=", Gear.equipped(Game.profile, "set").get("id"), " şapka=", Gear.equipped(Game.profile, "kafa").get("id"))
	Kage._attire_fix()
	await _w(2.0)
	print("KAT sonra set=", Gear.equipped(Game.profile, "set").get("id"), " şapka=", Gear.equipped(Game.profile, "kafa").get("id"))
	pl.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 35
	cam.current = true
	var f: Vector3 = pl.face_dir()
	cam.global_position = pl.global_position + f * 3.2 + Vector3.UP * 1.3
	cam.look_at(pl.global_position + Vector3.UP * 1.0)
	await _w(0.4)
	await RenderingServer.frame_post_draw
	var im: Image = get_viewport().get_texture().get_image()
	var w = im.get_width(); var h = im.get_height()
	im.get_region(Rect2i(w / 2 - h / 3, 0, h * 2 / 3, h)).save_png("D:/Naruto 3D Game/_tmp/kage_attire.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

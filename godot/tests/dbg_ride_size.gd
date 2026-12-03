extends Node
## SUS=1: Susanoo açıkken bin (Susanoo kapanmalı, karakter kafada). Discord: binince canavar küçülüyor. Yabani Son Gokū ve binilen Son Gokū aynı kameradan (_tmp/ride_size/*.png, RS satırları)
var main: Node
var cam: Camera3D
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _process(_dt: float) -> void:
	if cam and is_instance_valid(cam) and not cam.current:
		cam.current = true
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/ride_size/%s.png" % n))
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../_tmp/ride_size"))
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.4, 0.1), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	main.world.env.time_of_day = 0.45
	var pl = main.player
	var v = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(float(v["x"]) + float(v["r"]) + 700.0, float(v["y"]))) + Vector3(0, 1, 0))
	await _w(5.0)
	pl.max_hp = 1e9; pl.hp = 1e9
	var at: Vector3 = pl.global_position
	cam = Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.global_position = at + Vector3(0, 30, 140)
	cam.look_at(at + Vector3(0, 28, 0))
	var b = TailedBeast.new()
	b.setup("son_goku")
	get_tree().current_scene.add_child(b)
	b.global_position = at
	b.home = at
	b.make_ally(pl, 60.0)
	pl.global_position = at + Vector3(-60, 0, 0)
	await _w(3.0)
	b.global_position = at
	print("RS yabani boy %.1f" % float(b.height))
	await _shot("1_yabani")
	pl.global_position = at
	var bc
	for ch in pl.find_children("*", "", true, false):
		if ch is BeastCloak:
			bc = ch
	if OS.get_environment("SUS") != "":
		Gear.grant(Game.profile, "goz_ems", "sag_goz", null, null, {"lvl": 3})
		Gear.grant(Game.profile, "goz_ems", "sol_goz", null, null, {"lvl": 3})
		Game.profile["mastery"] = {"ninjutsu": 100.0, "chakra": 100.0, "dojutsu": 100.0}
		pl.combat.modes.eyes._start_susanoo()
		await _w(2.0)
		print("RS once susanoo=%s" % pl.combat.modes.eyes.susanoo)
	bc.ride_start(b)
	await _w(3.0)
	print("RS binilen boy %.1f susanoo=%s govde_kafa_mesafe=%.1f" % [float(bc.rig.height_m), pl.combat.modes.eyes.susanoo, pl.model.global_position.distance_to(bc.rig.head.global_position) if bc.rig.head else -1.0])
	cam.global_position = pl.model.global_position + Vector3(0, 6, 22)
	cam.look_at(pl.model.global_position)
	await _w(0.5)
	await _shot("3_kafa")
	await _shot("2_binilen")
	get_tree().quit()

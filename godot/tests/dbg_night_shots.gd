extends Node
## Gece / akşam görüntüsü (ChatGPT ışık yaması önce-sonra): köy sokağında 3 saat x 2 açı -> _tmp/night/<TAG>_*.png
var main: Node

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.4), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	Hud.show_game_hud(false)
	WorldDay.auto = false
	Game.settings["dark_night"] = OS.get_environment("DN") != ""
	if OS.get_environment("ATM") != "":
		Game.settings["atmosphere_quality"] = int(OS.get_environment("ATM"))
	var tag = OS.get_environment("TAG")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../_tmp/night"))
	for tod in (Array(OS.get_environment("TODS").split(",")).map(func(x): return float(x)) if OS.get_environment("TODS") != "" else [0.5, 0.8, 0.0]):
		Game.world.env.time_of_day = tod
		await get_tree().create_timer(2.0).timeout
		for a in 2:
			pl.yaw = a * 150.0
			await get_tree().create_timer(1.0).timeout
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/night/%s_%02d_%d.png" % [tag, int(tod * 100), a]))
	get_tree().quit()

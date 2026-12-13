extends Node
## Yanan zemin ışığı: gece, oyuncunun önünde KatonLib.burn_patch; ışık sayısı + görüntü
var main: Node

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.4), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.5).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	Hud.show_game_hud(false)
	WorldDay.auto = false
	Game.world.env.time_of_day = 0.0
	await get_tree().create_timer(2.0).timeout
	var pl = main.player
	var fw = -pl.global_transform.basis.z
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/burn_0.png"))
	KatonLib.burn_patch(get_tree().current_scene, pl.global_position + Vector3(0, 0, 0) - Vector3(sin(deg_to_rad(pl.yaw)), 0, cos(deg_to_rad(pl.yaw))) * -4.0, 2.0, 6.0)
	await get_tree().create_timer(1.2).timeout
	print("BL lights=", get_tree().get_nodes_in_group("burn_patch_light").size())
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/burn_1.png"))
	get_tree().quit()

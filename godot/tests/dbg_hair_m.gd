extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	print("HM erkek listesi ilk 6=", CharacterModel.hair_styles_for("m").slice(0, 6), " kase var mı=", "kase" in CharacterModel.hair_styles_for("m"), " uzun var mı=", "uzun" in CharacterModel.hair_styles_for("m"), " kadın listesinde=", "uzun" in CharacterModel.hair_styles_for("f"))
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "uzun", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var lk := {"gender": "m", "hair_style": "kase"}
	CharacterModel.settle_hair(lk)
	var lk2 := {"gender": "m", "hair_style": "uzun", "own_hair": true}
	CharacterModel.settle_hair(lk2)
	var lk3 := {"gender": "f", "hair_style": "uzun", "own_hair": true}
	CharacterModel.settle_hair(lk3)
	print("HM kase(e)->", lk["hair_style"], " uzun(e oyuncu)->", lk2["hair_style"], " uzun(k)->", lk3["hair_style"], " oyuncu modeli saçı=", main.player.model.look.get("hair_style") if main.player.model else "-")
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	main.add_child(cam)
	var p: Vector3 = main.player.global_position
	var f: Vector3 = main.player.face_dir()
	cam.global_position = p + f * 2.0 + Vector3.UP * 1.7
	cam.look_at(p + Vector3.UP * 1.45)
	cam.current = true
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/hm.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

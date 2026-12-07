extends Node
## Kurama chakra kolu (Kage zirvesi yolu sarı el şüphesi): oyuncu kolu uzatır; yarı yolda görüntü, 3 sn sonra sahnede kaldı mı. "KS ..."
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	var pl = main.player
	var c = ChuninExam.stadium_pos("konoha")
	pl.respawn(Vector3(c.x, Game.ground_height(c.x, c.z) + 0.5, c.z))
	await get_tree().create_timer(2.0).timeout
	var aim: Vector3 = pl.global_position + pl.face_dir() * 10.0 + Vector3.UP
	LazyFx.g("BijuuArts")._chakra_kaina(pl, {"s": 0.38, "aim": aim, "dmg": 10.0, "tgt": null, "col": Color(1.0, 0.5, 0.12)})
	await get_tree().create_timer(0.35).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	await get_tree().create_timer(3.0).timeout
	var left := 0
	for n in get_tree().current_scene.get_children():
		if n.get_script() == null and n.get_class() == "Node3D" and String(n.name).contains("Reach"):
			left += 1
		if n.has_method("_goal"):
			left += 1
	print("KS 3 sn sonra sahnede kalan kol: ", left)
	get_tree().quit()

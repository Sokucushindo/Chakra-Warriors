extends Node
## Discord 2026-12-14: Konoha'lı Kurama klanı oyuncu Kazekage ofisine giremiyor
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "kurama", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	var v: Dictionary = Game.village("suna")
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	c.y = Game.terrain_height(c.x, c.z) + 1.0
	main.player.respawn(c)
	await get_tree().create_timer(20.0).timeout
	var door := {}
	for it in Interact.items:
		if String(it.get("room", "")) == "kage" and String(it.get("vid", "")) == "suna":
			door = it
	print("SO kapi=%s" % str(door.get("pos", "YOK")))
	if door.is_empty():
		get_tree().quit()
		return
	var dp: Vector3 = door["pos"]
	main.player.respawn(dp + Vector3(0, 0.3, 0))
	await get_tree().create_timer(4.0).timeout
	print("SO oyuncu=%s zemin=%.2f kapi_y=%.2f" % [str(main.player.global_position), Game.ground_height(dp.x, dp.z), dp.y])
	var best: Dictionary = Interact.nearest(main.player.global_position)
	print("SO en_yakin=%s" % str(best.get("kind", "?")) + " " + str(best.get("room", "")) + " " + str(best.get("label", "")))
	main.shot("suna_office_door")
	Progress.interact(best if not best.is_empty() else door)
	await get_tree().create_timer(4.0).timeout
	print("SO iceride=%s" % (Interiors.inst.inside if Interiors.inst else "?"))
	main.shot("suna_office_in")
	get_tree().quit()

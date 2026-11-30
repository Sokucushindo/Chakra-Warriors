extends Node
## Klan başını mahallesinde ziyaret: evinin önünde mi, konuşma seçenekleri, konseye davet
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.5
	WorldDay.auto = false
	Game.profile["rank"] = 6
	var vid := "konoha"
	var c := OS.get_environment("CLAN") if OS.get_environment("CLAN") != "" else "nara"
	var CF = LazyFx.g("ClanFolk")
	var hd: Dictionary = CF.head(vid, c)
	var door = CF.house_pos(vid, c, int(hd["h"]))
	var at: Vector3 = door + Vector3(4, 1, 4)
	main.player.global_position = at
	await _w(16.0)
	var heads: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n is ClanResident and n.has_meta("clan_folk") and String(n.get_meta("clan_folk")[2]) == String(hd["id"]))
	print("CH klan başı ", CF.pname(hd, c), " sahnede=", not heads.is_empty(), " evine uzaklık=", snappedf(heads[0].global_position.distance_to(door), 0.1) if not heads.is_empty() else -1.0)
	if not heads.is_empty():
		var r = heads[0]
		main.player.global_position = r.global_position + Vector3(1.6, 0.5, 1.6)
		await _w(0.5)
		r.talk()
		await _w(0.3)
		print("CH konuşma: ", Hud.last_dialog.substr(0, 100), " | ", Hud.last_options.map(func(o): return String(o["label"])))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ch_head.png")
		for o in Hud.last_options:
			if String(o["label"]) in ["Konseye davet et", "Invite to the council"]:
				o["cb"].call()
				break
		await _w(0.3)
		print("CH davet: ", Hud.last_dialog.substr(0, 120), " | konseyde=", LazyFx.g("ClanPolitics").rec(vid, c).get("seat", false))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

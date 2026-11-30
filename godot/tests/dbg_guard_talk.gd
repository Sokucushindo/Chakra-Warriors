extends Node
## Kage korumaları: her doğuşta aynı kıyafet; bakınca "Konuş", F ile yanından ayrılır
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
	Game.profile["rank"] = 6
	var KG = LazyFx.g("KageGuard")
	var looks := []
	for k in 3:
		await _w(3.0)
		var sig := []
		for m in KG.nodes:
			var n = m["node"]
			var lk: Dictionary = n.arch.get("look", {})
			sig.append("%s:%s/%s/%s/bant=%s" % [n.display_name, str(lk.get("set", lk.get("outfit", ""))), str(lk.get("top")), str(lk.get("hair_style")), str(lk.get("band_style"))])
		looks.append(sig)
		KG.despawn()
	await _w(3.0)
	var g0 = KG.nodes[0]["node"]
	var g1 = KG.nodes[1]["node"]
	var mid: Vector3 = (g0.global_position + g1.global_position) * 0.5
	var cam := Camera3D.new()
	main.add_child(cam)
	var fw: Vector3 = -main.player.face_dir()
	cam.global_position = mid + fw * 4.5 + Vector3.UP * 1.6
	cam.look_at(mid + Vector3.UP * 1.0)
	cam.current = true
	Hud.show_game_hud(false)
	await _w(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/guards.png")
	Hud.show_game_hud(true)
	cam.queue_free()
	print("GT görünüşler aynı mı=", looks[0] == looks[1] and looks[1] == looks[2], " ", looks[0])
	await _w(3.0)
	var g = KG.nodes[0]["node"]
	var pl = main.player
	print("GT bakmadan konuşulan=", Hud._near_talker(pl))
	# korumaya dön
	var to: Vector3 = g.global_position - pl.global_position
	pl.yaw = rad_to_deg(atan2(-to.x, -to.z))
	await _w(0.6)
	var tk = Hud._near_talker(pl)
	print("GT bakınca konuşulan=", tk.display if tk else "yok")
	if tk:
		tk.talk()
		await _w(0.5)
		print("GT diyalog=", Hud.last_dialog.substr(0, 60), " seçenekler=", Hud.last_options.map(func(o): return String(o["label"])))
		Hud.last_options[0]["cb"].call()
		await _w(2.0)
		print("GT ayrıldıktan sonra koruma sayısı=", KG.nodes.size(), " açık=", KG.D()["on"])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

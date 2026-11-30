extends Node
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
	var KI = LazyFx.g("KageInvest")
	var k = Kage.st()
	Kage._ensure_squads()
	print("TR takım=", (k["squads"] as Array).size(), " günlük net (yatırımsız)=", Kage.daily_income())
	k["funds"] = 500000
	main.player.respawn(Kage.desk_pos() if Kage.has_method("desk_pos") else main.player.global_position)
	KI.order("konoha", "ichiba", "test")
	Hud.close_dialog()
	KI.order("konoha", "ryokan", "test")
	Hud.close_dialog()
	for i in 4:
		KI.day()
	Hud.close_dialog()
	print("TR iki yatırım sonrası net=", Kage.daily_income(), " gelir=", KI.income("konoha"), " bakım=", KI.upkeep("konoha"))
	KI.upgrade("konoha", "ichiba", "test")
	print("TR geliştirme: ", Hud.last_dialog.substr(0, 90))
	Hud.close_dialog()
	for i in 4:
		KI.day()
	Hud.close_dialog()
	print("TR ichiba kademe=", KI.lvl("konoha", "ichiba"), " net=", Kage.daily_income())
	KI.upgrade("konoha", "ichiba", "test")
	Hud.close_dialog()
	for i in 5:
		KI.day()
	Hud.close_dialog()
	print("TR ichiba kademe=", KI.lvl("konoha", "ichiba"), " net=", Kage.daily_income())
	# görev payı
	var sq: Dictionary = k["squads"][0]
	sq["job"] = {"rank": "S", "title": "test", "pay": 160000, "diff": 1, "days": 1}
	var f0 := int(k["funds"])
	Kage._finish_job(sq)
	print("TR S görevi hazineye=", int(k["funds"]) - f0)
	# yatırım görüntüsü
	var wp: Vector3 = KI.world_pos("konoha", "ichiba")
	main.player.respawn(wp + Vector3(0, 2, 0))
	await _w(5.0)
	KI.refresh("konoha")
	await _w(3.0)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.global_position = wp + Vector3(18, 12, 18)
	cam.look_at(wp + Vector3(0, 2, 0))
	cam.current = true
	Hud.show_game_hud(false)
	await _w(2.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/tr_ichiba3.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

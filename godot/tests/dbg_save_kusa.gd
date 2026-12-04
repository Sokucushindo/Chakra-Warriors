extends Node
## Discord: Kusa'da kaydedip menüye dönünce kayıt kayboluyor (SK satırları). VID ile köy seçilir.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	var vid = OS.get_environment("VID") if OS.get_environment("VID") != "" else "kusa"
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": vid, "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	for w in 40:
		await get_tree().create_timer(0.5).timeout
		if Interiors.inst.inside != "" and not Interiors.inst.busy and w > 6:
			break
	Hud.close_dialog()
	Interiors.inst.exit()
	await get_tree().create_timer(10.0).timeout
	Game.save_game()
	var txt = FileAccess.get_file_as_string(Game.save_path(98))
	var d = JSON.parse_string(txt)
	print("SK %s: boyut=%d ayrıştı=%s" % [vid, txt.length(), d != null])
	if d == null:
		var js = JSON.new()
		var e = js.parse(txt)
		var ln = js.get_error_line()
		var lines = txt.split("\n")
		print("SK hata=%s satır=%d: %s" % [js.get_error_message(), ln, lines[maxi(0, ln - 1)].substr(0, 200)])
		for k in [-3, -2, -1, 1]:
			if ln - 1 + k >= 0 and ln - 1 + k < lines.size():
				print("SK   %s" % lines[ln - 1 + k].substr(0, 200))
	Game.profile["ryo"] = 77777
	Game.profile["name"] = "Kalici"
	Game.profile["dbg_nan"] = NAN
	Game.profile["dbg_inf"] = [INF, -INF, 1.5]
	print("SK ham json: %s" % JSON.stringify({"a": NAN, "b": [INF, -INF]}))
	var pos0 = Game.player.global_position
	main.to_main_menu()
	await get_tree().create_timer(3.0).timeout
	main.load_slot(98)
	await get_tree().create_timer(15.0).timeout
	print("SK bak=%s nan=%s inf=%s" % [FileAccess.file_exists(Game.save_path(98) + ".bak"), Game.profile.get("dbg_nan"), Game.profile.get("dbg_inf")])
	print("SK yükleme sonrası: ad=%s ryo=%s köy=%s | konum farkı=%.1f m" % [Game.profile.get("name"), Game.profile.get("ryo"), Progress.home(), Game.player.global_position.distance_to(pos0) if Game.player else -1.0])
	get_tree().quit()

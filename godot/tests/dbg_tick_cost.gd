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
	await _w(3.0)
	var subs := {"ClanPolitics": func(): LazyFx.g("ClanPolitics").tick(0.016), "ClanFolk": func(): LazyFx.g("ClanFolk").tick(0.016), "KageSummit": func(): LazyFx.g("KageSummit").tick(0.016),
		"KageGuard": func(): LazyFx.g("KageGuard").tick(0.016), "PlayerOrg": func(): LazyFx.g("PlayerOrg").tick(0.016), "Renown": func(): LazyFx.g("Renown").tick(0.016)}
	for k in subs:
		var t0 := Time.get_ticks_usec()
		for i in 600:
			subs[k].call()
		print("TC ", k, " kare başı µs=", snappedf(float(Time.get_ticks_usec() - t0) / 600.0, 0.1))
	# ClanPolitics köy turu (en ağır olası): tek çağrı
	var t1 := Time.get_ticks_usec()
	LazyFx.g("ClanPolitics")._village_tick("konoha")
	print("TC ClanPolitics köy turu µs=", Time.get_ticks_usec() - t1)
	var t2 := Time.get_ticks_usec()
	pass
	print("TC ClanFolk yıl µs=", Time.get_ticks_usec() - t2)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

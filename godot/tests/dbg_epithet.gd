extends Node
## Lakap: farklı yapılar -> farklı lakap; köylü söyler; TR + EN metin
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Uzumaki Kenta", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var E = LazyFx.g("Epithet")
	var pr = Game.profile
	pr["rank"] = 3
	pr["level"] = 120
	print("EP ün=", LazyFx.g("Renown").fame(), " başta aday=", E.candidates().map(func(c): return c[1]))
	var builds := {
		"taijutsu": func(): pr["mastery"]["taijutsu"] = 95.0,
		"katon": func(): pr["el_mastery"] = {"katon": 110.0},
		"teknik": func(): pr["jcast"] = {"katon_goukakyuu": 300, "kawarimi": 50},
		"hyuga": func(): pr["clan"] = "hyuga"; pr["mastery"]["taijutsu"] = 95.0,
	}
	for name in builds:
		pr["mastery"] = {}
		pr["el_mastery"] = {}
		pr["jcast"] = {}
		pr["clan"] = "none"
		pr.erase("epithet")
		builds[name].call()
		E._t = 0.0
		E.tick(0.1)
		var tr_txt: String = E.text()
		Lang.apply("en")
		var en_txt: String = E.text()
		var g: String = E.greet(1.0)
		Lang.apply("tr")
		print("EP %s: TR «%s» | EN «%s» | duyuru bekliyor=%s | selam(EN)=%s" % [name, tr_txt, en_txt, str(E.D().get("pending")), g])
	# duyuru: yanında köylü varken
	Lang.apply("tr")
	var vv: Array = get_tree().get_nodes_in_group("talkers").filter(func(v): return v is Villager and v.visible)
	if not vv.is_empty():
		main.player.global_position = vv[0].global_position + Vector3(2, 0.3, 0)
		await _w(0.5)
		E.D()["pending"] = true
		E._announce()
		await _w(0.3)
		var bl := []
		for l in Hud.banner_box.find_children("*", "Label", true, false):
			bl.append(String(l.text))
		print("EP duyuru: bekliyor=", E.D().get("pending"), " afiş=", bl)
	# köylüyle konuş: lakap sözü gelir mi
	var hit := 0
	var vs: Array = get_tree().get_nodes_in_group("talkers").filter(func(v): return v is Villager and v.role == "walker")
	for k in 40:
		if vs.is_empty():
			break
		var v = vs[k % vs.size()]
		v.talk()
		if "«" in Hud.last_dialog:
			hit += 1
			if hit == 1:
				print("EP köylü: ", Hud.last_dialog)
		Hud.close_dialog()
		await _w(0.05)
	print("EP 40 konuşmada lakap anan=", hit)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

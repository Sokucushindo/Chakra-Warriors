extends Node
## Yoldaki takımın jōnin'iyle konuş + Kendini tanıt: aynı adla ikinci beden çıkıyor mu (Discord: Amegakure yakını)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _named(nm: String) -> Array:
	var o := []
	for n in get_tree().current_scene.find_children("*", "", true, false):
		var d = n.get("display") if "display" in n else null
		if d == null and "display_override" in n:
			d = n.get("display_override")
		if d is String and nm != "" and nm in String(d):
			o.append("%s %s %s" % [n.get_class(), str(n.get_script().resource_path.get_file() if n.get_script() else ""), str(n.global_position) if n is Node3D else ""])
	return o
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "ame", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	var at = main.find_child("AmbientTeams", true, false)
	print("TC ekip dugumu=%s" % str(at != null))
	for k in 6:
		if not at.teams.is_empty():
			break
		await at._spawn(pl.global_position)
		await _w(1.0)
	if at.teams.is_empty():
		print("TC ekip cikmadi"); get_tree().quit(); return
	var jn = at.teams[0]["nodes"][0]
	var nm: String = String(jn.display).split(" (")[0]
	print("TC jonin=%s once=%s" % [jn.display, str(_named(nm))])
	pl.global_position = jn.global_position + Vector3(2, 0.5, 0)
	await _w(0.5)
	if jn.has_method("interact"):
		jn.interact()
	else:
		at._talk(jn)
	await _w(0.8)
	print("TC secenekler=%s" % str(Hud.last_options.map(func(o): return o["label"])))
	for o in Hud.last_options:
		if (OS.get_environment("OPT") if OS.get_environment("OPT") != "" else "tanıt") in String(o["label"]):
			Hud.close_dialog()
			o["cb"].call()
	await _w(0.5)
	Hud.close_dialog()
	for k in 12:
		await _w(2.0)
		if OS.get_environment("OPT") == "düello" and k < 8:
			pl.hp = pl.max_hp
		print("TC %ds sonra ayni adli=%s" % [k * 2 + 2, str(_named(nm))])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()

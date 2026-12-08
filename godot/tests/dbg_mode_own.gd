extends Node
## Rikudō güçlendirme (2026-12-08): uçuş (havada Space), düşmanlık algısı (marked), toplar sırtta modelle döner, Altı Yol teknik kilidi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/rp_%s.jpg" % n, 0.85)
func _key(act: String) -> void:
	var ev := InputEventAction.new()
	ev.action = act
	ev.pressed = true
	Input.parse_input_event(ev)
	await _w(0.05)
	var ev2 := InputEventAction.new()
	ev2.action = act
	ev2.pressed = false
	Input.parse_input_event(ev2)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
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
	var P = get_node("/root/Progress") if has_node("/root/Progress") else LazyFx.g("Progress")
	var M = LazyFx.g("Modes")
	print("MO owned_bos=%s" % str(M.owned_ids()))
	for cl in ["akimichi", "jugo", "hoshigaki", "uchiha", "none"]:
		Game.profile["clan"] = cl
		var out := []
		for jid in M.MODE_JUTSU:
			if Data.jutsu.has(jid):
				var r: String = P.can_learn(jid)
				out.append("%s=%s" % [jid, "OK" if r == "" else r.substr(0, 28)])
		print("MO %s: %s" % [cl, ", ".join(out)])
	Game.profile["clan"] = "akimichi"
	Game.profile["learned"].append("cho_modo")
	Game.profile["learned"].append("sennin_modo")
	print("MO owned_akimichi=%s sel=%s" % [str(M.owned_ids()), M.selected()])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()

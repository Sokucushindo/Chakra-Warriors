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
	var pl = main.player
	if not "shousen" in Game.profile["learned"]:
		Game.profile["learned"].append("shousen")
	var sl: Array = Game.profile.get("slots", [])
	sl[0] = "shousen"
	Game.profile["slots"] = sl
	pl.combat.cooldowns.erase("shousen")
	LazyFx.g("Mastery").gain(Game.profile, "iryo", 50.0)
	pl.hp = pl.max_hp * 0.3
	pl.chakra = pl.max_chakra
	await _w(0.5)
	print("SH basla hp=%.0f/%.0f ch=%.0f" % [pl.hp, pl.max_hp, pl.chakra])
	Input.action_press("slot1")
	print("SH pre action=%s wall=%s busy=%s" % [pl.combat.action, str(pl.wall_n), str(pl.combat.busy())])
	pl.combat.begin_cast("shousen")
	await _w(0.1)
	print("SH post action=%s msg=%s" % [pl.combat.action, Hud.msg_lbl.text])
	for k in 10:
		await _w(0.5)
		print("SH t=%.1f hp=%.0f ch=%.0f kanal=%d poz=%s" % [0.5 * (k + 1), pl.hp, pl.chakra, get_tree().get_nodes_in_group("heal_channel").size(), str(pl.get_node_or_null("CastAnim") != null)])
	Input.action_release("slot1")
	await _w(1.0)
	print("SH birakti hp=%.0f kanal=%d cd=%.1f" % [pl.hp, get_tree().get_nodes_in_group("heal_channel").size(), float(pl.combat.cooldowns.get("shousen", -1.0))])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()

extends Node
## Kusursuz jinchūriki: savaşta B basılı -> doğrudan Tam Dönüşüm; Sürüm 2'de kısmi dönüşümle tam dönüşüm tekniği; can düşükken canavarın chakrası
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _key(act: String, hold: float) -> void:
	var ev := InputEventAction.new()
	ev.action = act
	ev.pressed = true
	Input.parse_input_event(ev)
	await _w(hold)
	var ev2 := InputEventAction.new()
	ev2.action = act
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _w(0.3)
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
	var bid := OS.get_environment("BID") if OS.get_environment("BID") != "" else "gyuki"
	TailedBeasts.make_jinchuriki(bid, true)
	await _w(0.5)
	TailedBeasts.beasts()[bid]["unbound"] = true
	TailedBeasts.beasts()[bid]["trust"] = 89.0
	TailedBeasts.add_trust(2.0, bid)
	pl.max_chakra = 600.0
	pl.chakra = 600.0
	var bc = pl.combat.modes.cloak
	print("PF perfect=%s trust=%.0f" % [bc.perfect(), TailedBeasts.trust()])
	var e: Enemy = ClanWorld.spawn_enemy("none", 20, pl.global_position + pl.face_dir() * 12.0)
	e.set_physics_process(false)
	await _w(1.0)
	print("PF enemy near=%s" % (Combat.nearest_enemy(pl, 40.0) != null))
	bc.held = 0.0   # B basılı (Modlar sistemi B'yi kendi işliyor olabilir: sayaç doğrudan)
	await _w(1.4)
	bc.held = -1.0
	await _w(3.0)
	print("PF hold -> level=%d rig=%s" % [bc.level, is_instance_valid(bc.rig)])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/pf_full.jpg", 0.85)
	bc.set_level(0)
	await _w(1.5)
	bc.set_level(5)
	await _w(1.5)
	var l = LazyFx.g("BijuuArts").techs(bid)
	var idx := -1
	for i in l.size():
		if BeastCloak.tech_need(i, BeastCloak.beast_tails(bid)) == 6 and String(l[i]["key"]) != "byoen_hoka":
			idx = i
			break
	print("PF vis model=%s inside=%s pos=%s bodyvis=%s" % [pl.model.visible, pl.model.is_visible_in_tree(), pl.global_position, pl.model.body_mesh.visible])
	var c0: float = pl.chakra
	bc._tech(idx)
	await _w(0.35)
	print("PF partial tech=%s spent=%.0f cd=%s hint=%s" % [l[idx]["key"], c0 - pl.chakra, str(bc.tech_cd.has(String(l[idx]["key"]))), bc.tech_hint()])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/pf_partial.jpg", 0.85)
	await _w(2.5)
	pl.hp = pl.max_hp * 0.2
	var h0: float = pl.hp
	await _w(0.5)
	print("PF aid hp %.0f -> %.0f / %.0f" % [h0, pl.hp, pl.max_hp])
	# NPC: kontrollü taşıyıcı (oyuncu yerine canavar NPC'de olsaydı) — EnemyJin yolu derleme + mantık
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 45
	var fw: Vector3 = pl.face_dir()
	cam.global_position = pl.global_position + fw.rotated(Vector3.UP, 2.4) * 4.8 + Vector3.UP * 1.6
	cam.look_at(pl.global_position + Vector3.UP * 1.0, Vector3.UP)
	cam.current = true
	await _w(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/pf_v2.jpg", 0.85)
	bc.partial_t = 0.0
	LazyFx.g("CloakLook").partial(bc.look_st, 1.6)
	await _w(0.45)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/pf_v2_part.jpg", 0.85)
	print("PF done")
	get_tree().quit()

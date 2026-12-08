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
	var fl := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 2, 400)
	cs.shape = bx
	fl.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	fl.add_child(mi)
	get_tree().current_scene.add_child(fl)
	fl.global_position = pl.global_position + Vector3(0, 400, 0)
	pl.respawn(fl.global_position + Vector3(0, 1.5, 0))
	await _w(1.0)
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + Vector3(30, 0.5, 0)
	e.set_meta("no_ai", true)
	var e2 = Enemy.new()
	e2.setup(a)
	get_tree().current_scene.add_child(e2)
	e2.global_position = e.global_position + Vector3(3, 0, 0)
	e2.set_meta("no_ai", true)
	await _w(0.5)
	e2.chakra = 10.0
	print("KC dost=%s" % str(not Combat.hostile(e, e2)))
	var pj = LazyFx.g("PathJutsu").get_pinst()
	LazyFx.g("NinjutsuFXC").kyubi_chakura_modo(pj, e, null)
	await _w(5.5)
	print("KC npc hiz=%.2f erim=%.2f dost_chakra=%.0f dost_guc=%.2f oyuncu_isaretli=%s" % [e.buff_mod("speed"), e.buff_mod("reach"), e2.chakra, e2.buff_mod("melee"), str(pl.has_status("marked"))])
	LazyFx.g("FinalFX2").hakuja_sennin_modo(pj, pl, null)
	await _w(1.0)
	pl.hp = pl.max_hp * 0.2
	await _w(0.6)
	print("HK oyuncu_can=%.0f/%.0f" % [pl.hp, pl.max_hp])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()

extends Node
## Sürüm 2 pelerininde dört ayak koşu: yandan / önden görüntüler, el yere yakın mı (el kemiği yüksekliği)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/quad_%s%s.jpg" % [OS.get_environment("SPRINT"), n], 0.85)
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
	var bid := OS.get_environment("BEAST") if OS.get_environment("BEAST") != "" else "kurama"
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
	TailedBeasts.make_jinchuriki(bid, true)
	await _w(0.5)
	var cl = pl.combat.modes.cloak
	cl.set_level(3)
	await _w(0.5)
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var al = Enemy.new()
	al.setup(a.duplicate(true))
	get_tree().current_scene.add_child(al)
	al.global_position = pl.global_position + Vector3(6, 0.5, 0)
	al.team = pl.team
	var en = Enemy.new()
	en.setup(a.duplicate(true))
	get_tree().current_scene.add_child(en)
	en.global_position = pl.global_position + Vector3(-25, 0.5, 0)
	await _w(0.5)
	print("RG dost_dusman_mi=%s ally_hp=%.0f" % [str(Combat.hostile(pl, al)), al.hp])
	var p0: Vector3 = pl.global_position
	cl._rampage()
	print("RG kriz sure=%.1f kilit=%.1f berserk=%s dost_dusman_mi=%s" % [cl.rampage_t, pl.input_locked, str(pl.has_meta("berserk")), str(Combat.hostile(pl, al))])
	for k in 8:
		await _w(1.0)
		print("RG t=%d mesafe_dost=%.1f ally_hp=%.0f yurudu=%.1f action=%s" % [k + 1, pl.global_position.distance_to(al.global_position), al.hp, pl.global_position.distance_to(p0), pl.combat.action])
	await _w(4.0)
	print("RG bitti kriz=%.1f berserk=%s dost_dusman_mi=%s kilit=%.1f" % [cl.rampage_t, str(pl.has_meta("berserk")), str(Combat.hostile(pl, al)), pl.input_locked])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()

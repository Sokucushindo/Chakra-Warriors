extends Node
## Mod süreleri (2026-12-08): her mod tekniği açılır → 4 sn sonra buff kalan süresi + görünüş düğüm sayısı + ss; sonra mod kapatılır
## (Modes._close) → 2 sn sonra görünüş geri sayıya indi mi. IDS env ile liste. MD satırları.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/md_%s.jpg" % n, 0.8)
func _count(pl) -> int:
	var n: int = pl.get_child_count() + pl.model.get_child_count()
	if pl.model.skel:
		n += pl.model.skel.get_child_count()
	return n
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
	await _w(1.5)
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var M = LazyFx.g("Modes")
	var pj = LazyFx.g("PathJutsu").get_pinst()
	var ids := "sennin_modo,hakuja_sennin_modo,rikudo_sennin_modo,rikudo_senjutsu,kyubi_chakura_modo,tenseigan_chakura_modo,yoton_chakura_modo,raiton_armor,raiton_chakura_modo,cho_modo,hoshigaki_gyojin,ten_no_juin,juin_ni_no_dankai,senninka,jugo_ofke,barion_modo"
	if OS.get_environment("IDS") != "":
		ids = OS.get_environment("IDS")
	for id in ids.split(","):
		pl.hp = pl.max_hp
		pl.chakra = pl.max_chakra
		var base := _count(pl)
		pj.call("p_" + id, pl, null)
		await _w(4.0)
		var bn: String = M.buff_of(id) if M.buff_of(id) != "" else id
		if id == "ten_no_juin":
			bn = "juin1"
		var left := -1.0
		if Buffs.active.has(bn):
			left = float(Buffs.active[bn]["t"])
		var on := _count(pl)
		var p: Vector3 = pl.global_position
		cam.global_position = p + pl.face_dir() * 2.6 + Vector3.UP * 1.2
		cam.look_at(p + Vector3.UP * 1.0, Vector3.UP)
		cam.current = true
		await _shot(id)
		Buffs.remove(bn)
		if id == "juin_ni_no_dankai":
			Buffs.remove("juin2")
		await _w(2.5)
		var off := _count(pl)
		print("MD3 nunoboko_envanterde=%s" % str((Game.profile.get("gear", []) as Array).any(func(g): return String(g.get("id", "")) == "nunoboko")))
		print("MD2 %s yeniden_acma=%.0f sn" % [id, M.reopen_left(id)])
		print("MD %s buff=%s kalan=%.0f sn  dugum taban=%d acik=%d kapaninca=%d hp=%.0f%%" % [id, bn, left, base, on, off, pl.hp / pl.max_hp * 100.0])
		Buffs.clear_modes()
		await _w(1.0)
	await _w(0.5)
	get_tree().quit()

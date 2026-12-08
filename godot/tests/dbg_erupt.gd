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
	pl.respawn(pl.global_position + Vector3(160, 30, 0))
	await _w(1.5)
	TailedBeasts.make_jinchuriki(bid, true)
	await _w(0.5)
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.global_position = pl.global_position + Vector3(0, 9, 24)
	cam.look_at(pl.global_position + Vector3.UP * 2.0, Vector3.UP)
	cam.current = true
	var cl = pl.combat.modes.cloak
	var WD = get_node("/root/WorldDamage")
	WD._drain()
	var best = null
	var bd := 1e9
	var tot := 0
	for k in WD.hgrid:
		for rec in WD.hgrid[k]:
			tot += 1
			var d: float = (rec["pos"] as Vector3).distance_to(pl.global_position)
			if d < bd:
				bd = d
				best = rec
	print("WD kayitli_ev=%d en_yakin=%.0f m" % [tot, bd])
	if best != null:
		pl.respawn((best["pos"] as Vector3) + Vector3(9, 2, 0))
		await _w(1.5)
		cam.global_position = pl.global_position + Vector3(0, 9, 24)
		cam.look_at(pl.global_position + Vector3.UP * 2.0, Vector3.UP)
	var near: Array = WD._houses_near(pl.global_position, 40.0)
	for rec in near:
		WD._resolve(rec)
		print("WD ev uzak=%.1f durum=%s korunan=%s" % [WD._house_dist(rec, pl.global_position), String(rec.get("state", "")), str(WD._protected(rec))])
	for lv in [1, 4, 5]:
		cl.set_level(lv)
		await _w(0.12)
		await _shot("er_%d" % lv)
		await _w(0.4)
		await _shot("er_%db" % lv)
		await _w(0.9)
		await _shot("er_%dc" % lv)
		await _w(2.5)
	for rec in near:
		print("WD sonra uzak=%.1f durum=%s" % [WD._house_dist(rec, pl.global_position), String(rec.get("state", ""))])
	cl.set_level(0)
	await _w(1.0)
	TailedBeasts.beasts()[bid]["unbound"] = true
	TailedBeasts.beasts()[bid]["trust"] = 100.0
	LazyFx.g("BijuModes").start(3)
	await _w(0.15)
	await _shot("er_baryon")
	await _w(0.4)
	await _shot("er_baryonb")
	await _w(1.5)
	await _shot("er_baryonc")
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()

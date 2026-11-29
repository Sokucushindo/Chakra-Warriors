extends Node
## Madde 26: Hokage Kayası — oyuncu Konoha Kage'si olunca 6. yüz (onun yüzü), köy yok olunca çatlak + düşmüş kaya parçaları
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(cam: Camera3D, P: Dictionary, x: float, dist: float, tag: String) -> void:
	cam.global_position = HokageMonument._wpos(P, x, float(P["fy"]) * 0.8, float(P["cliff_n"]) - dist)
	cam.look_at(HokageMonument._wpos(P, x, float(P["fy"]), float(P["cliff_n"])))
	await _w(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/kf_%s.png" % tag)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test Kagerou", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var P := HokageMonument._params()
	Game.profile["kage_face"] = {"konoha": {"name": "Test Kagerou", "gender": "m", "hair_style": "diken", "age_years": 34.0}}
	var pl = main.player
	pl.global_position = HokageMonument._wpos(P, 140.0, 0.0, float(P["cliff_n"]) - 300.0)
	pl.global_position.y = Game.ground_height(pl.global_position.x, pl.global_position.z) + 1.0
	await _w(4.0)
	var fr = HokageMonument._rt.get("face")
	print("KF yüz oyuldu=", fr != null and fr.get_ref() != null)
	if fr != null and fr.get_ref() != null:
		var n: Node = fr.get_ref()
		var mis = n.find_children("*", "MeshInstance3D", true, false)
		var css = n.find_children("*", "CollisionShape3D", true, false)
		var ab: AABB = mis[0].global_transform * mis[0].get_aabb() if mis.size() > 0 else AABB()
		print("KF yüz ağ=", mis.size(), " çarpışma=", css.size(), " boy=", snappedf(ab.size.y, 1), " en=", snappedf(ab.size.x, 1))
		# yüzün üstüne bırak: düşmeden durmalı
		var top_p := HokageMonument._wpos(P, 3.0 * float(P["gap"]), float(P["fy"]) + 0.2 * float(P["H"]), float(P["cliff_n"]) - 150.0)
		var q := PhysicsRayQueryParameters3D.create(top_p, top_p + Vector3(0, 0, -400.0), 1)
		var hit: Dictionary = pl.get_world_3d().direct_space_state.intersect_ray(q)
		print("KF yüze ışın çarptı=", not hit.is_empty(), " çarpan=", String(hit["collider"].name) if not hit.is_empty() else "")
	pl.set_physics_process(false)
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.far = 4000
	cam.fov = 50
	cam.current = true
	await _shot(cam, P, 90.0, 620.0, "0_tum")
	await _shot(cam, P, 276.0, 260.0, "1_oyuncu")
	LazyFx.g("VillageFall").destroy("konoha")
	await _w(26.0)
	var dr = HokageMonument._rt.get("dmg")
	print("KF hasar=", dr != null and dr.get_ref() != null, " çatlak ışınları (isabet/deneme)=", HokageMonument._rt.get("dmg_hits"))
	await _shot(cam, P, 90.0, 620.0, "2_hasar")
	await _shot(cam, P, 0.0, 240.0, "3_hasar_yakin")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

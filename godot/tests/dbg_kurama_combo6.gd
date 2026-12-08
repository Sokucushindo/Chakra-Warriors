extends Node
## Kyūbi kombosu 6. vuruş: elde Rasengan olmamalı (2026-12-08). Her vuruşta yakın çekim; KC satırı: sağ elde küre düğümü var mı
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/kc_%s.jpg" % n, 0.85)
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
	TailedBeasts.make_jinchuriki("kurama", true)
	await _w(0.5)
	pl.combat.modes.cloak.set_level(2)
	await _w(1.0)
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var sk: Skeleton3D = pl.model.skel
	var rh := sk.find_bone("RightHand")
	var maxn := 0
	for k in 6:
		var ev := InputEventAction.new()
		ev.action = "attack"
		ev.pressed = true
		Input.parse_input_event(ev)
		await _w(0.06)
		var ev2 := InputEventAction.new()
		ev2.action = "attack"
		ev2.pressed = false
		Input.parse_input_event(ev2)
		for q in 5:
			await _w(0.06)
			var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(rh).origin
			var n := 0
			for c in get_tree().current_scene.find_children("*", "MeshInstance3D", true, false):
				if c.is_inside_tree() and (c as Node3D).global_position.distance_to(hp) < 0.35 and not pl.model.is_ancestor_of(c):
					n += 1
			maxn = maxi(maxn, n)
		var p: Vector3 = pl.global_position
		cam.global_position = p + pl.face_dir() * 2.2 + pl.face_dir().cross(Vector3.UP) * 1.0 + Vector3.UP * 1.3
		cam.look_at(p + Vector3.UP * 1.1, Vector3.UP)
		cam.current = true
		await _shot(str(k))
		print("KC vurus=%d combo=%s el_yaninda_yabanci_mesh=%d" % [k, str(pl.combat.get("combo_i")), maxn])
		maxn = 0
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()

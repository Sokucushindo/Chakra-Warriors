extends Node
## Blender Gōkakyū topu tek başına: malzeme bilgisi + yakın görüntü (top döngüsü, patlama, akış)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.15, 0.3, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	Game.world.env.time_of_day = 0.45
	var c0: Vector3 = Exams.find_point(["training"], "konoha") + Vector3(70, 0, 40)
	main.player.respawn(c0 + Vector3.UP)
	await _w(5.0)
	Hud.close_dialog()
	var BlFx = load("res://scripts/combat/fx/bl_fx.gd")
	var at := c0 + Vector3(0, Game.ground_height(c0.x, c0.z - 12) - c0.y + 1.7, -12)
	var ball = BlFx.make("gokakyu", 1.6 / 1.75, ["GK_stream", "GK_explosion"])
	ball.drop_track("GK_fireball")
	get_tree().current_scene.add_child(ball)
	ball.global_position = at
	ball.part("GK_fireball").position = Vector3.ZERO
	ball.seg(21, 50).then(51, 110, true)
	for mi in ball.find_children("*", "MeshInstance3D", true, false):
		var m = mi.get_active_material(0)
		if m is BaseMaterial3D:
			print("BB %s vis=%s mat=%s shade=%d vcol=%s alpha=%d col=%s em=%s" % [mi.name, str(mi.is_visible_in_tree()), m.resource_name, m.shading_mode, str(m.vertex_color_use_as_albedo), m.transparency, str(m.albedo_color), str(m.emission_enabled)])
			break
	var n := 0
	for mi in ball.part("GK_fireball").find_children("*", "MeshInstance3D", true, false):
		var m = mi.get_active_material(0)
		n += 1
		if n < 6:
			print("BB fb %s mat=%s scl=%s" % [mi.name, m.resource_name if m else "-", str(mi.global_transform.basis.get_scale())])
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.global_position = at + Vector3(5.5, 1.0, 5.5)
	cam.look_at(at)
	await _w(1.3)
	for nm in ["GK_sphere", "GK_sphere_rim"]:
		var s = ball.find_child(nm, true, false)
		var m = s.get_active_material(0)
		print("BB2 %s gscl=%s gpos=%s vis=%s aabb=%s cull=%d alpha=%d shade=%d vcol=%s col=%s" % [nm, str(s.global_transform.basis.get_scale()), str(s.global_position - at), str(s.is_visible_in_tree()), str(s.get_aabb()), m.cull_mode, m.transparency, m.shading_mode, str(m.vertex_color_use_as_albedo), str(m.albedo_color)])
	var an: Animation = ball.ap.get_animation(ball.clip)
	for i in an.get_track_count():
		var tp := String(an.track_get_path(i))
		if tp.ends_with("GK_roll"):
			var kc := an.track_get_key_count(i)
			print("BB3 %s type=%d keys=%d k0=%s kmid=%s t0=%.3f tlast=%.3f" % [tp, an.track_get_type(i), kc, str(an.track_get_key_value(i, 0)), str(an.track_get_key_value(i, kc / 2)), an.track_get_key_time(i, 0), an.track_get_key_time(i, kc - 1)])
	print("BB3 cur=%s pos=%.3f playing=%s" % [ball.ap.current_animation, ball.ap.current_animation_position, str(ball.ap.is_playing())])
	var rl = ball.part("GK_roll")
	print("BB4 roll basis=%s q=%s" % [str(rl.basis), str(rl.quaternion)])
	var fbn = ball.part("GK_fireball")
	print("BB2 fb pos=%s scl=%s" % [str(fbn.position), str(fbn.scale)])
	await main.shot("bb_ball")
	cam.global_position = at + Vector3(-6.0, 2.5, 2.0)
	cam.look_at(at)
	await _w(0.4)
	await main.shot("bb_ball2")
	get_tree().quit()

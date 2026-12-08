extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 94, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var pl = main.player
	pl.respawn(Vector3(-500, 9, 160))
	await _w(4.0)
	var sp := get_viewport().get_world_3d().direct_space_state
	for pt in [Vector2(-34, -75), Vector2(-12, -46), Vector2(30, -62), Vector2(0, -60)]:
		var p := Vector3(-500 + pt.x, 0, 228 + pt.y)
		p.y = Game.terrain_height(p.x, p.z) + 0.6
		var q := PhysicsShapeQueryParameters3D.new()
		var sh := SphereShape3D.new(); sh.radius = 0.5
		q.shape = sh
		q.transform = Transform3D(Basis(), p)
		q.exclude = [pl.get_rid()]
		for r in sp.intersect_shape(q, 8):
			var co = r.collider
			var own = co.shape_owner_get_owner(co.shape_find_owner(r.shape))
			var s = own.shape if own is CollisionShape3D else co.shape_owner_get_shape(co.shape_find_owner(r.shape), 0)
			var info := ""
			if s is ConvexPolygonShape3D:
				var a := AABB(s.points[0], Vector3.ZERO)
				for v in s.points:
					a = a.expand(v)
				var gx: Transform3D = co.global_transform * (own.transform if own is Node3D else Transform3D())
				info = "pts=%d aabb_yerel=%s dunya_merkez=%s" % [s.points.size(), a, gx * a.get_center()]
			print("PP %s -> %s / %s / %s %s meta=%s" % [pt, co.get_path(), own, s.get_class(), info, co.get_meta_list()])
	Game.delete_slot(94); Game.profile = {}
	get_tree().quit()

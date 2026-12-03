extends Node
## Elle modellenmiş bina çarpışma denetimi (konoha_b): BLDS="ichiraku,academy,..." her biri gökte ayrı plakada kurulur;
## görünen mesh (MeshInstance3D -> trimesh, katman 2) ile gerçek çarpışma (katman 1) ışınla karşılaştırılır.
## GEC = görünüyor ama içinden geçiliyor (gövde yüksekliğinde yandan), GOR = görünmez duvar / görünmez zemin.
## Yandan ışınlar oyuncu gövde yüksekliklerinde (0.4 / 1.0 / 1.7 m) 8 yönden; üstten 1 m ızgara. Çıktı "BC" satırları.
var main: Node


func _ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask)
	q.hit_back_faces = true
	return get_viewport().world_3d.direct_space_state.intersect_ray(q)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	main.player.visible = false
	var names := OS.get_environment("BLDS").split(",", false)
	var base: Vector3 = main.player.global_position + Vector3(0, 1200, 0)
	var holders := {}
	var k := 0
	for nm in names:
		var p := base + Vector3(k * 200.0, 0, 0)
		k += 1
		var holder := Node3D.new()
		get_tree().current_scene.add_child(holder)
		var b := Builder.new(holder, p.x, -p.z, p.y, "Denetim_" + nm)
		b.yoff = 0.0
		load("res://scripts/world/konoha_b/%s.gd" % nm).build(b, 0.0, 0.0, -1.0)
		b.finish()
		holders[nm] = [holder, p]
	await get_tree().create_timer(1.5).timeout
	for nm in holders:
		var holder: Node3D = holders[nm][0]
		var p: Vector3 = holders[nm][1]
		var vis := StaticBody3D.new()
		vis.collision_layer = 2
		vis.collision_mask = 0
		get_tree().current_scene.add_child(vis)
		var bb := AABB()
		var first := true
		for mi in holder.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			# uzak kademe (az segmentli) kopyalar yakın olanla üst üste: yalnız görünürlük başlangıcı 0 olanlar
			if mi.visibility_range_begin > 0.0:
				continue
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			cs.transform = mi.global_transform
			vis.add_child(cs)
			var a: AABB = mi.global_transform * mi.get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		for _i in 4:
			await get_tree().physics_frame
		var hx := maxf(absf(bb.position.x - p.x), absf(bb.end.x - p.x)) + 2.0
		var hz := maxf(absf(bb.position.z - p.z), absf(bb.end.z - p.z)) + 2.0
		var top := bb.end.y + 3.0
		var gec := 0; var gor := 0; var n := 0
		var ex_g := []; var ex_o := []
		var cl := {}   # öbek: "TÜR kaynak x n" (2 m hücre) -> [sayı, en büyük fark, yükseklikler]
		var addc := func(kind: String, src: String, q: Vector3, gap: float, hh: float) -> void:
			var key := "%s %s (%d,%d)" % [kind, src, int(round(q.x / 2.0)) * 2, int(round(-q.z / 2.0)) * 2]
			if not cl.has(key):
				cl[key] = [0, 0.0, {}]
			cl[key][0] += 1
			cl[key][1] = maxf(cl[key][1], gap)
			cl[key][2][snappedf(hh, 0.1)] = true
		# yandan: 8 yön, gövde yükseklikleri; ışın dışarıdan merkeze
		for hgt in [0.4, 1.0, 1.7]:
			for d in 8:
				var ang := TAU * d / 8.0
				var dirv := Vector3(sin(ang), 0, cos(ang))
				var lat := Vector3(dirv.z, 0, -dirv.x)
				var far := maxf(hx, hz) * 1.5
				var u := -far
				while u <= far:
					var a := p + Vector3(0, hgt, 0) + lat * u + dirv * far
					var e := p + Vector3(0, hgt, 0) + lat * u
					var hp := _ray(a, e, 1); var hv := _ray(a, e, 2)
					if hp or hv:
						n += 1
						var dp := a.distance_to(hp.position) if hp else far
						var dv := a.distance_to(hv.position) if hv else far
						if dp - dv > 0.7:
							gec += 1
							addc.call("GEC", "yan", hv.position - p, dp - dv, hgt)
						elif dv - dp > 0.7:
							gor += 1
							addc.call("GOR", "yan", hp.position - p, dv - dp, hgt)
					u += 0.5
		# üstten: ızgara (çatı / zemin)
		var ug := 0; var uo := 0
		var x := -hx
		while x <= hx:
			var z := -hz
			while z <= hz:
				var a := p + Vector3(x, top, z)
				var e := p + Vector3(x, -0.5, z)
				var hp := _ray(a, e, 1); var hv := _ray(a, e, 2)
				var yp: float = hp.position.y - p.y if hp else -0.5
				var yv: float = hv.position.y - p.y if hv else -0.5
				if hp or hv:
					n += 1
					if yv - yp > 0.7:
						ug += 1
						addc.call("GEC", "ust", Vector3(x, 0, z), yv - yp, yv)
					elif yp - yv > 0.7:
						uo += 1
						addc.call("GOR", "ust", Vector3(x, 0, z), yp - yv, yp)
				z += 1.0
			x += 1.0
		print("BC %s isin %d | yan GEC %d GOR %d | ust GEC %d GOR %d" % [nm, n, gec, gor, ug, uo])
		var keys := cl.keys()
		keys.sort_custom(func(a, b2): return cl[a][0] > cl[b2][0])
		for key in keys.slice(0, 40):
			var hs: Array = cl[key][2].keys()
			hs.sort()
			print("BC   %s  x%d  en cok %.1f m  y %s" % [key, cl[key][0], cl[key][1], str(hs.slice(0, 6))])
		vis.queue_free()
	print("BC bitti")
	get_tree().quit()

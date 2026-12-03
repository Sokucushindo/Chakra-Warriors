extends Node
## Kusa yapı alanları boş mu: her alanın üstünden kuşbakışı görüntü + alan çemberinde yere dik ışınla yüksek (çatı) isabet sayısı
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	var v: Dictionary = Game.village("kusa")
	var BVS = LazyFx.g("BuildVillageStory")
	var sites: Dictionary = BVS._sites(v)
	var cam = Camera3D.new()
	main.add_child(cam)
	sites["council"] = Vector2(float(v["x"]), float(v["y"]) + 2.0)
	var RAD := {"council": 48.0}
	for k in ["council", "hospital", "academy", "training", "lookout", "anbu"]:
		var p: Vector3 = Game.from_map(sites[k])
		pl.global_position = Vector3(p.x, Game.ground_height(p.x, p.z) + 1.0, p.z + 6.0)
		await _w(4.0)
		# alan çemberinin dış halkası (yapının kendisi dışında, CLEAR*0.75..1.0): yerden 6 m yüksek isabet = yabancı yapı
		var R: float = float(RAD.get(k, BVS.CLEAR.get(k, 40.0)))
		var hits := 0
		var tot := 0
		var sp = get_viewport().world_3d.direct_space_state
		for i in 48:
			for rr in [0.78, 0.9, 0.98]:
				var a := TAU * i / 48.0
				var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * R * float(rr)
				var g: float = Game.ground_height(q.x, q.z)
				var hit: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, g + 80.0, q.z), Vector3(q.x, g - 1.0, q.z)))
				tot += 1
				if not hit.is_empty() and float(hit["position"].y) > g + 6.0:
					hits += 1
		print("KSS %s yaricap=%.0f dis_halka_yuksek_isabet=%d/%d" % [k, R, hits, tot])
		cam.current = true
		cam.fov = 60
		cam.global_position = p + Vector3(0, R * 1.9 + 20.0, R * 0.9)
		cam.look_at(p)
		await _w(0.6)
		await main.shot("kss_" + k)
	get_tree().quit()

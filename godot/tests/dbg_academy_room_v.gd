extends Node
## Konoha akademi sınıfı: giriş konumu + sıralar + hocalar (görüntü)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": (OS.get_environment("VILL") if OS.get_environment("VILL") != "" else "konoha"), "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(6.0)
	Hud.close_dialog()
	var pl = main.player
	print("AR baslangic icerde=%s" % Interiors.inst.inside)
	if Interiors.inst.inside != "":
		await _w(2.0)
		Interiors.inst.exit()
		while Interiors.inst.busy or Interiors.inst.inside != "":
			await _w(0.3)
		await _w(1.0)
	var doors = Interact.items.filter(func(it): return String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == "academy")
	print("AR akademi kapisi=", doors.size(), " ", doors.map(func(d): return [d.get("vid"), d["pos"]]))
	if doors.is_empty():
		get_tree().quit()
		return
	var best = doors[0]
	for d in doors:
		if String(d.get("vid", "")) == (OS.get_environment("VILL") if OS.get_environment("VILL") != "" else "konoha"):
			best = d
	pl.global_position = best["pos"] + Vector3.UP * 0.3
	await _w(0.5)
	Interiors.inst.enter(best)
	await _w(1.0)
	while Interiors.inst.busy:
		await _w(0.3)
	print("AR icerde=%s" % Interiors.inst.inside)
	await _w(1.5)
	var o: Vector3 = Interiors.inst.origin
	print("AR oyuncu yerel=%s" % [pl.global_position - o])
	var space = pl.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.35
	q.shape = sh
	q.transform = Transform3D(Basis.IDENTITY, pl.global_position + Vector3.UP * 0.6)
	q.exclude = [pl.get_rid()]
	print("AR oyuncunun icinde carpisan=%d" % space.intersect_shape(q, 8).size())
	await _w(1.0)
	await main.shot("ar_giris")
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 70
	cam.current = true
	cam.global_position = o + Vector3(0, 3.4, -0.8)
	cam.look_at(o + Vector3(0, 0.8, -9.0))
	await _w(4.0)
	await main.shot("ar_sinif")
	cam.global_position = o + Vector3(0, 2.2, -9.0)
	cam.look_at(o + Vector3(0, 1.0, -14.5))
	await _w(0.5)
	await main.shot("ar_hocalar")
	for row in [4, 2]:
		var ry: float = float(4 - row) * 0.4
		var dz: float = 3.2 + row * 2.1
		cam.fov = 50
		cam.global_position = o + Vector3(0.0, ry + 1.1, -(dz + 0.2))
		cam.look_at(o + Vector3(-3.0, ry + 0.6, -(dz + 0.2)))
		await _w(0.5)
		await main.shot("ar_yan_%d" % row)
	get_tree().quit()

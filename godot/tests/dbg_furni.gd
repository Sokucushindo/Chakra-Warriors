extends Node
## Eşya model sayfası: her model gökyüzünde boş bir zeminde, üç açıdan yakın çekim (kıyafet sayfası yöntemi)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var F = LazyFx.g("Furni")
	var O: Vector3 = main.player.global_position + Vector3(0, 900, 0)
	main.player.global_position = O + Vector3(0, 0.2, 30)
	var root := Node3D.new()
	get_tree().current_scene.add_child(root)
	var items := ["bookcase", "desk", "chair", "stairs", "leafy", "fern"]
	var only := OS.get_environment("ITEMS")
	if only != "":
		items = Array(only.split(","))
	var mb := MB.new()
	var floor_mb := MB.new()
	floor_mb.add("box", O + Vector3(0, -0.05, 0), Vector3(40, 0.1, 40), Color(0.55, 0.42, 0.3))
	var spots := {}
	for i in items.size():
		var p: Vector3 = O + Vector3(-12.0 + i * 5.0, 0, 0)
		spots[items[i]] = p
		var xf := Transform3D(Basis.IDENTITY, p)
		var v0: int = mb.verts.size()
		match items[i]:
			"bookcase": F.bookcase(mb, xf)
			"desk": F.desk(mb, xf)
			"chair": F.chair(mb, xf, Color(0.42, 0.27, 0.16), Color(0.5, 0.16, 0.14), true)
			"stairs": F.stairs(mb, xf, 1.6, 3.4, 2.2)
			"leafy": F.potted(mb, xf, 1.4, Color(0.62, 0.34, 0.22), "leafy")
			"fern": F.potted(mb, xf, 1.2, Color(0.4, 0.46, 0.54), "fern")
			"aloe": F.potted(mb, xf, 1.2, Color(0.66, 0.62, 0.56), "aloe")
			"sofa": F.sofa(mb, xf)
			"table": F.table(mb, xf)
			"cabinet": F.cabinet(mb, xf)
			"bench": F.bench(mb, xf)
			"board": F.board(mb, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.5, 0)))
			"andon": F.andon(mb, mb, xf)
			"chochin": F.chochin(mb, mb, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.6, 0)))
			"rug": F.rug(mb, xf)
			"column": F.column(mb, xf)
			"lowtable": F.low_table(mb, xf)
			"kakejiku": F.kakejiku(mb, xf)
			"arch": F.arch(mb, xf)
			"jar": F.jar(mb, xf, 1.6)
			"cactus": F.cactus(mb, xf, 1.4)
			"wallrug": F.wall_rug(mb, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.4, 0)))
			"puppet": F.puppet(mb, xf)
			"dome": F.dome_in(mb, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.0, 0)), 1.8, 1.4, Color(0.84, 0.72, 0.54), 0.4)
		print("FV %s %d" % [items[i], mb.verts.size() - v0])
	if OS.has_environment("COUNT"):
		get_tree().quit()
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mb.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	var fm := MeshInstance3D.new()
	fm.mesh = floor_mb.build(LazyFx.g("Props").toon())
	root.add_child(fm)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 45
	cam.current = true
	Game.world.env.time_of_day = 0.45
	await _w(1.0)
	for it in items:
		var p: Vector3 = spots[it]
		var hgt: float = {"arch": 2.4, "jar": 0.6, "cactus": 0.7, "wallrug": 1.4, "puppet": 1.2, "dome": 1.5, "sofa": 0.5, "table": 0.6, "cabinet": 0.7, "bench": 0.5, "board": 1.5, "andon": 0.6, "chochin": 1.3, "bookcase": 1.2, "desk": 0.6, "chair": 0.5, "stairs": 1.2, "leafy": 0.6, "fern": 0.5, "aloe": 0.5}.get(it, 0.6)
		var dist: float = {"arch": 7.0, "jar": 1.8, "cactus": 2.0, "wallrug": 2.6, "puppet": 2.6, "dome": 4.5, "sofa": 2.8, "table": 3.6, "cabinet": 2.0, "bench": 2.4, "board": 3.0, "andon": 1.5, "chochin": 1.4, "bookcase": 3.6, "desk": 2.8, "chair": 1.6, "stairs": 4.4, "leafy": 1.8, "fern": 1.7, "aloe": 1.6}.get(it, 2.5)
		var k := 0
		for ang in [20.0, -35.0, 150.0]:
			var a := deg_to_rad(ang)
			cam.global_position = p + Vector3(sin(a) * dist, hgt + dist * 0.35, cos(a) * dist) + (Vector3(0, 0, 1.7) if it == "stairs" else Vector3.ZERO)
			cam.look_at(p + Vector3(0, hgt, 1.7 if it == "stairs" else 0.0))
			await _w(0.4)
			await main.shot("fu_%s_%d" % [it, k])
			k += 1
	get_tree().quit()

extends Node
## İç mekânda zıpla + atıl: geri ışınlanma olmamalı (Akatsuki mağarası + Kage makamı); duvarı delen yine durdurulmalı
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _run(tag: String) -> void:
	var pl = main.player
	var II = Interiors.inst
	await _w(1.5)
	print("IJ %s: oda sınırı=%s" % [tag, str(II.bounds.size)])
	for k in 4:
		var p0: Vector3 = pl.global_position
		var dir := Vector3(sin(k * 1.3), 0, -cos(k * 1.3))
		pl.velocity = dir * 22.0 + Vector3.UP * 14.0   # süper zıplama + atılış
		var t := 0.0
		var maxd := 0.0
		var back := false
		var prevd := 0.0
		while t < 1.6:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if t < 0.5:
				pl.velocity.x = dir.x * 22.0
				pl.velocity.z = dir.z * 22.0
			var d: float = Vector2(pl.global_position.x - p0.x, pl.global_position.z - p0.z).length()
			if d < prevd - 3.0:
				back = true
			prevd = d
			maxd = maxf(maxd, d)
		print("IJ %s atılış %d: en uzak %.1f m, geri ışınlandı=%s, son uzaklık %.1f" % [tag, k, maxd, str(back), prevd])
		await _w(0.6)
	# duvar delme: bir karede duvarın ötesine ittir
	var o: Vector3 = II.origin
	pl.global_position = o + Vector3(0, 0.1, -3.0)
	await _w(0.5)
	pl.global_position = o + Vector3(0, 0.1, 6.0)   # kapı duvarının arkası (oda dışı)
	await get_tree().physics_frame
	await get_tree().physics_frame
	print("IJ %s duvar delme: oyuncu odada mı=%s (z farkı %.1f)" % [tag, str(II._in_room(pl.global_position, 1.5)), pl.global_position.z - o.z])
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	Interiors.inst.enter({"pos": pl.global_position, "out": pl.global_position, "room": "akatsuki_cave", "kind": "enter"})
	await _w(4.0)
	pl.global_position = Interiors.inst.L(0, 0.1, 30.0)
	await _run("mağara")
	Interiors.inst.exit()
	await _w(3.0)
	var dr: Dictionary = {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["hokage", "kage"]:
			dr = it
	pl.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(4.0)
	pl.global_position = Interiors.inst.L(0, 0.1, 5.0)
	await _run("makam")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

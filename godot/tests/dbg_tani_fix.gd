extends Node
## Tani düzeltmeleri (2026-12-05): akademi önü ev, hastane elle, eczane tentesi, meclis kapısı, sözleşme salonu yeri, tezgâh satıcısı
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(cam: Camera3D, p: Vector3, t: Vector3, nm: String) -> void:
	cam.global_position = p
	cam.look_at(t)
	await _w(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/tf_%s.png" % nm)
func _door(room: String, txt := "") -> Dictionary:
	for it in Interact.items:
		if String(it.get("vid", it.get("village", ""))) != "tani":
			continue
		if String(it.get("room", "")) == room or (txt != "" and String(it.get("label", it.get("text", ""))).contains(txt)):
			return it
	return {}
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(3.0)
	var v = Game.village("tani")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	var pl = main.player
	pl.respawn(Vector3(c.x, Game.terrain_height(c.x, c.z) + 1.0, c.z))
	await _w(40.0)
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	cam.fov = 60
	main.add_child(cam)
	cam.current = true
	for room in ["academy", "hospital", "pharmacy", "contract_hall"]:
		var it := _door(room)
		if it.is_empty():
			print("TF %s YOK" % room)
			continue
		var p: Vector3 = it["pos"]
		var o: Vector3 = it.get("out", p)
		var fw := (o - p)
		fw.y = 0
		if fw.length() < 0.3:
			fw = Vector3(0, 0, -1)
		fw = fw.normalized()
		print("TF %s pos=%s zemin=%.1f merkezden=%s" % [room, p, Game.ground_height(p.x, p.z), Vector2(p.x - c.x, -(p.z - c.z))])
		var sd := fw.cross(Vector3.UP)
		await _shot(cam, p + fw * 18.0 + Vector3.UP * 7.0, p + Vector3.UP * 2.0, room + "_on")
		await _shot(cam, p + fw * 12.0 + sd * 12.0 + Vector3.UP * 5.0, p + Vector3.UP * 2.0, room + "_yan")
		await _shot(cam, p + fw * 22.0 - sd * 14.0 + Vector3.UP * 14.0, p, room + "_ust")
	var hall := {}
	for it in Interact.items:
		if String(it.get("room", "")) == "kage" and String(it.get("vid", "")) == "tani":
			hall = it
	for it in Interact.items:
		if String(it.get("vid", "")) == "tani" and String(it.get("label", "")).contains("Meclis"):
			hall = it
	if not hall.is_empty():
		var hp: Vector3 = hall["pos"]
		await _shot(cam, hp + Vector3(20, 6, 0), hp + Vector3(0, 4, 0), "meclis")
	# tezgâh + satıcı
	for it in Interact.items:
		if String(it.get("kind", "")) == "street_food" and String(it.get("vid", "")) == "tani":
			var sp: Vector3 = it["pos"]
			pl.respawn(sp + Vector3(0, 1, 0))
			await _w(8.0)
			var vend = get_tree().get_nodes_in_group("talkers").filter(func(n): return n is Villager and n.role == "vendor" and n.global_position.distance_to(sp) < 6.0)
			print("TF tezgah %s satici=%d" % [sp, vend.size()])
			await _shot(cam, sp + Vector3(5, 3, 5), sp + Vector3(0, 1, 0), "tezgah")
			break
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

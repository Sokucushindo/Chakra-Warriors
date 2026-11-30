extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _foot(n) -> float:
	var sk: Skeleton3D = n.model.skel
	var b := sk.find_bone("LeftFoot")
	return (sk.global_transform * sk.get_bone_global_pose(b)).origin.y if b >= 0 else -9.0
func _dump(tag: String, org: Vector3) -> void:
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and n.interior and n.global_position.distance_to(org) < 30.0:
			var hp: Vector3 = n._hips_w()
			print("CP ", tag, " ", n.display, " rol=", n.role, " anim=", n.model.anim.current_animation, " pos-zemin=", snappedf(n.global_position.y - org.y, 0.01), " modelY=", snappedf(n.model.position.y, 0.01), " kalça=", snappedf(hp.y - org.y, 0.01), " ayak=", snappedf(_foot(n) - org.y, 0.01), " seat=", n._seat_y - org.y, " kalça-xz-fark=", snappedf(Vector2(hp.x - n.global_position.x, hp.z - n.global_position.z).length(), 0.01), " ölçek=", n.model.age_scale)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 6
	var vid := "konoha"
	var CP = LazyFx.g("ClanPolitics")
	var CI = LazyFx.g("ClanIssues")
	for c in ["nara", "akimichi"]:
		CP.rec(vid, c)["seat"] = true
	CI._open(vid, "hyuga", "muhur")
	CI._open(vid, "nara", "sehit", {"n": 2})
	Hud.close_dialog()
	var v: Dictionary = Game.village(vid)
	var door := {}
	for it in Interact.items:
		if it.get("kind", "") == "enter" and (String(it.get("room", "")).begins_with("kage") or String(it.get("room", "")) == "hokage"):
			if Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
				door = it
	main.player.respawn(door["pos"])
	await _w(1.0)
	Interiors.inst.enter(door)
	await _w(6.0)
	_dump("makam", Interiors.inst.origin)
	for n in get_tree().get_nodes_in_group("talkers"):
		if n is Villager and n.interior and String(n.display).begins_with("Hyū"):
			print("CP look set=", n.model.look.get("set", ""), " bottom_style=", n.model.look.get("bottom_style", ""), " age=", n.model.look.get("age", ""))
			await _w(3.0)
			var all: Array = n.find_children("*", "", true, false)
			print("CP  çocuk sayısı=", all.size(), " türler=", all.map(func(x): return x.get_class()).slice(0, 30))
			for m in n.find_children("*", "MeshInstance3D", true, false):
				var ab: AABB = m.global_transform * m.get_aabb()
				print("CP  mesh ", m.name, " vis=", m.is_visible_in_tree(), " y=", snappedf(ab.position.y - Interiors.inst.origin.y, 0.01), "..", snappedf(ab.end.y - Interiors.inst.origin.y, 0.01), " mat0=", m.get_active_material(0).resource_path if m.get_active_material(0) else "")
			break
	Interiors.inst.exit()
	await _w(3.0)
	var d2: Dictionary = door.duplicate()
	d2["room"] = "konsey"
	d2["vid"] = vid
	Interiors.inst.enter(d2)
	await _w(6.0)
	_dump("konsey", Interiors.inst.origin)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

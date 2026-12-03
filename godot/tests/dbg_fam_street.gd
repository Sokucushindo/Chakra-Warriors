extends Node
## Kusa sokaklarında aile sakinleri doğuyor mu: köyde 3 noktaya git, ClanWorld gruplarındaki canlı sakinleri say, görüntü al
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
	var groups: Array = ClanWorld._groups_of(Game.village("kusa"))
	var k := 0
	for g in groups:
		if String(g["clan"]).begins_with("fam_"):
			var sp: Vector3 = g["spots"][0]
			pl.global_position = sp + Vector3(2, 0.5, 2)
			await _w(5.0)
			k += 1
			if k >= 3:
				break
	var alive := {}
	for g in groups:
		for n in g.get("nodes", []):
			if is_instance_valid(n):
				alive[g["clan"]] = int(alive.get(g["clan"], 0)) + 1
	print("FST sakinler=", alive)
	var names := []
	for n in get_tree().get_nodes_in_group("npc"):
		if n is Node3D and n.global_position.distance_to(pl.global_position) < 40.0:
			names.append(String(n.get("display_override") if n.get("display_override") else n.name))
	print("FST yakin npc=", names.slice(0, 12))
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.global_position = pl.global_position + Vector3(-9, 5, 9)
	cam.look_at(pl.global_position + Vector3.UP)
	await _w(0.5)
	await main.shot("fst_sokak")
	get_tree().quit()

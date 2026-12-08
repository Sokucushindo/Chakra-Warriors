extends Node
## Hokage kulesi girişi: kapı önü zemin profili (ışınla) + oyuncu düz yürüyerek kapıya ulaşıyor mu (zıplamadan)
var main: Node
const TN = 600.0
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	var v = Game.village("konoha")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	var base = Game.terrain_height(c.x, c.z - TN)
	pl.respawn(Vector3(c.x, Game.terrain_height(c.x, c.z - 548.0) + 1.0, c.z - 548.0))
	await _w(2.0)
	var space = pl.get_world_3d().direct_space_state
	var prof := []
	var n := 556.0
	while n <= 566.5:
		var p := Vector3(c.x + 1.0, base + 3.0, c.z - n)
		var q := PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 20, 0), 1)
		var h = space.intersect_ray(q)
		prof.append("%.1f:%.2f" % [n, (h["position"].y - base) if not h.is_empty() else -99.0])
		n += 0.1
	print("HE profil (n:y) ", " ".join(prof))
	for run in [false, true]:
		pl.respawn(Vector3(c.x + 1.0, Game.terrain_height(c.x + 1.0, c.z - 550.0) + 1.0, c.z - 550.0))
		pl.facing = 0.0
		pl.yaw = 0.0
		await _w(1.0)
		Input.action_press("forward")
		if run:
			Input.action_press("dash")
		var best := 0.0
		for k in 24:
			await _w(0.25)
			var nn: float = c.z - pl.global_position.z
			best = maxf(best, nn)
			if nn >= 563.5:
				break
			if k % 4 == 3:
				print("HE %s t=%.1f n=%.2f y=%.2f ic=%s" % ["kosu" if run else "yuru", (k + 1) * 0.25, nn, pl.global_position.y - base, Interiors.inst.inside])
		Input.action_release("forward")
		Input.action_release("dash")
		await _w(0.4)
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
		await _w(0.1)
		var ev2 := InputEventAction.new()
		ev2.action = "interact"
		Input.parse_input_event(ev2)
		await _w(4.0)
		print("HE %s en ileri n=%.2f (kapi 565.3) ic=%s" % ["kosu" if run else "yuru", best, Interiors.inst.inside])
		if Interiors.inst.inside != "":
			Interiors.inst.exit()
			await _w(2.0)
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()

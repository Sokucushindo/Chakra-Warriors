extends Node
## Chibaku Tensei: düşman kara küreye çekilip içinde kalıyor mu (yükseklik / küre merkezine uzaklık zaman içinde)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	if OS.get_environment("STRONG") != "":
		Game.profile["mastery"] = {}
		for k in Mastery.KEYS:
			Game.profile["mastery"][k] = 100.0
		Mastery.refresh_level(Game.profile)
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var at0 = Missions.open_ground(pl.global_position + Vector3(0, 0, 700.0), 80.0)
	at0.y = Game.ground_height(at0.x, at0.z) + 0.3
	pl.respawn(at0)
	pl.facing = 0.0
	pl.yaw = 0.0
	await _w(1.0)
	var es = []
	for i in 2:
		var a = Enemy.archetype("genin_rival", i)
		a["hp"] = 1.0e6
		var e = Enemy.new()
		e.setup(a)
		get_tree().current_scene.add_child(e)
		var q = at0 + Vector3(i * 3.0, 0, -12.0)
		q.y = Game.ground_height(q.x, q.z) + 0.2
		e.global_position = q
		es.append(e)
	await _w(0.5)
	var g0 = es[0].global_position
	print("CB güç oyuncu=", Combat.power_of(pl), " düşman=", Combat.power_of(es[0]))
	print("CB yakın düşman=", PathJutsu.get_pinst().enemies_near(pl, g0, 24.0).size(), " tendo=", Jutsu.tendo_gate(pl))
	Jutsu.execute(pl, "chibaku_tensei", es[0])
	var at = Vector3(g0.x, Game.ground_height(g0.x, g0.z) + 32.0, g0.z)
	var t := 0.0
	for dt in [0.5, 0.5, 0.5, 0.5, 0.5, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.5]:
		await _w(dt)
		t += dt
		var line = "CB t=%.1f" % t
		for e in es:
			line += "  [yerden=%.1f küreye=%.1f bağlı=%s]" % [e.global_position.y - Game.ground_height(e.global_position.x, e.global_position.z), e.global_position.distance_to(at), e.has_status("bind")]
		print(line)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

extends Node
## Dostça dövüşler (klan sakini düellosu, sokak takımıyla düello, dostla idman): kimse araya girmemeli (Discord + kullanıcı:
## "friendly duel'da millet sürekli rakibe yardıma geliyor"). Oyuncu alan vuruşlarıyla dövüşür; rakip dışında oyuncuyu ya da
## rakibi hedefleyen herkes, köy yardımı, suç kaydı yazılır. RANK ortamı: oyuncu rütbesi.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = int(OS.get_environment("RANK")) if OS.get_environment("RANK") != "" else 2
	Game.profile["level"] = 60
	await _w(4.0)
	var pl = main.player
	for kind in ["klan", "takim", "idman", "gercek"]:
		var e: Enemy = null
		if kind == "klan":
			var best = null
			for n in get_tree().get_nodes_in_group("talkers"):
				if n is ClanResident and n.visible and (best == null or n.global_position.distance_to(pl.global_position) < best.global_position.distance_to(pl.global_position)):
					best = n
			if best == null:
				print("SP klan: sakin yok"); continue
			pl.respawn(best.global_position + Vector3(0, 0.5, 5))
			await _w(2.0)
			var before := _enemies()
			best._duel()
			await _w(0.5)
			for f in _enemies():
				if not f in before:
					e = f
		elif kind == "takim":
			var at = get_tree().current_scene.find_child("AmbientTeams", true, false)
			var t := 0.0
			while at != null and (at.teams as Array).is_empty() and t < 60.0:
				at.t = 0.0
				await _w(1.0)
				t += 1.0
			if at == null or (at.teams as Array).is_empty():
				print("SP takim: köy takımı yok"); continue
			var tm: Dictionary = at.teams[0]
			var n = tm["nodes"][mini(1, tm["nodes"].size() - 1)]
			var vt: Array = n.get_meta("vt")
			var person: Dictionary = at.roster(String(vt[0]))[int(vt[1])]["people"][int(vt[2])]
			pl.respawn(n.global_position + Vector3(0, 0.5, 5))
			await _w(1.0)
			var before := _enemies()
			at._spar(n, person, String(vt[0]))
			await _w(0.5)
			for f in _enemies():
				if not f in before:
					e = f
		else:
			var a: Dictionary = Orgs._village_arch("konoha", 0, "chunin")
			LazyFx.g("Stats").npc_ninja(a, 40, 1.0)
			a["respawn"] = false
			e = Enemy.new()
			e.setup(a)
			if kind == "idman":
				e.set_meta("spar", true)
				e.set_meta("faction", "duel")
			get_tree().current_scene.add_child(e)
			var q: Vector3 = pl.global_position + pl.face_dir() * 6.0
			q.y = Game.ground_height(q.x, q.z)
			e.global_position = q
			e.home = q
			e.team = "enemy"
			e.target = pl
			e.state = "chase"
		if e == null:
			print("SP %s: rakip doğmadı" % kind); continue
		var others := {}
		var crime0: int = Crime.heat()
		for k in 24:
			await _w(0.5)
			pl.hp = pl.max_hp
			if not is_instance_valid(e) or e.is_dead():
				break
			e.hp = maxf(e.hp, e.max_hp * 0.6)   # teslim olmasın, dövüş sürsün
			if k % 2 == 0:   # oyuncunun alan vuruşu rakibin üstüne (yandakilere de değer)
				Combat.hit_sphere(pl, e.global_position + Vector3.UP, 4.0, {"dmg": 3.0, "kind": "light"})
			for f in get_tree().get_nodes_in_group("fighters"):
				if f == e or f == pl or not is_instance_valid(f) or f.is_dead():
					continue
				var tg = f.get("target")
				if tg == pl or tg == e:
					others["%s [takım %s, taraf %s] → %s" % [String(f.get("display_name")), str(f.get("team")), String(f.get_meta("faction", "")), "OYUNCU" if tg == pl else "rakip"]] = true
		print("SP %s: köy yardımcısı=%d suç +%d araya giren=%s" % [kind, (Kage.assist.get("allies", []) as Array).size(), Crime.heat() - crime0, others.keys()])
		if is_instance_valid(e):
			e.queue_free()
		await _w(8.0)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()


func _enemies() -> Array:
	return get_tree().get_nodes_in_group("fighters").filter(func(f): return f is Enemy)

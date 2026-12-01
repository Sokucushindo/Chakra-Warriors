extends Node
## AI eşitliği: kaçak NPC yasanın adamına yenilince yakalanır; hapiste gün / kaçış / ölüm
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var C = LazyFx.g("Capture")
	var ps = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and not WorldPeople.is_rogue(q) and int(q["rank"]) >= 1)
	var jailed := 0
	var died := 0
	var trials := 20
	for i in trials:
		var p: Dictionary = ps[i]
		WorldPeople.defect(p, "test kaçışı")
		var e := Enemy.new()
		e.setup(Enemy.archetype("rogue", 0))
		e.set_meta("faction", "konoha")
		add_child(e)
		var fake = Enemy.new()
		fake.setup(Enemy.archetype("rogue", 0))
		fake.arch["world_person"] = String(p["id"])
		WorldPeople.on_enemy_died(fake, {"attacker": e})
		if p.has("jailed"):
			jailed += 1
		elif not WorldPeople.alive(p):
			died += 1
		fake.free()
		e.queue_free()
	print("NPCJAIL caught ", jailed, "/", trials, " died ", died)
	var inm = C.npc_inmates("konoha") + C.npc_inmates("hozuki") + C.npc_inmates("suna") + C.npc_inmates("kiri") + C.npc_inmates("kumo") + C.npc_inmates("iwa")
	print("INMATES ", inm.size(), " ", inm.map(func(q): return [q["name"], q["jailed"]["at"], q["missing"]]).slice(0, 4))
	# 9 gün öncesine al: ölmeli (kaçmayanlar)
	for q in inm:
		q["jailed"]["t0"] = Time.get_unix_time_from_system() - C.DAY_T * 9.0
	C.npc_tick()
	var still = inm.filter(func(q): return q.has("jailed")).size()
	var dead = inm.filter(func(q): return not WorldPeople.alive(q)).size()
	var free = inm.filter(func(q): return WorldPeople.alive(q) and not q.has("jailed")).size()
	print("AFTER9 still ", still, " dead ", dead, " escaped ", free, " log ", inm[0]["log"].slice(-2))
	get_tree().quit()

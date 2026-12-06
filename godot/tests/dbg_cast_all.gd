extends Node
## Ölü kod temizliği doğrulaması: verideki her jutsu sırayla atılır; günlükte "Nonexistent function" aranır.
var main: Node


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken",
		"hair": Color(0.25, 0.18, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	Hud.show_game_hud(false)
	var pl: Player = main.player
	Game.profile["level"] = 60
	var v := Game.village("konoha")
	var base := Game.from_map(Vector2(v["x"] + 300, v["y"] + 140))
	pl.respawn(base)
	await _wait(1.5)
	var e := Enemy.new()
	e.setup(Enemy.archetype("rogue", 1))
	main.actors.add_child(e)
	e.global_position = base + Vector3(0, 0, -9)
	e.home = e.global_position
	e.state = "idle"
	var ids: Array = Data.jutsu.keys().filter(func(x): return not String(x).begins_with("_"))
	var off := int(OS.get_environment("CA_OFF")) if OS.get_environment("CA_OFF") != "" else 0
	var cnt := int(OS.get_environment("CA_N")) if OS.get_environment("CA_N") != "" else ids.size()
	print("CAST_ALL total=", ids.size(), " off=", off, " n=", cnt)
	var k := 0
	for jid in ids.slice(off, off + cnt):
		pl.global_position = base
		pl.velocity = Vector3.ZERO
		pl.max_hp = 1e9; pl.hp = 1e9; pl.max_chakra = 1e9; pl.chakra = 1e9
		if pl.is_flying():
			pl.stop_flight()
		Buffs.active.clear()
		if not is_instance_valid(e) or e.hp <= 0:
			e = Enemy.new()
			e.setup(Enemy.archetype("rogue", 1))
			main.actors.add_child(e)
		e.max_hp = 1e9; e.hp = 1e9
		e.global_position = base + Vector3(0, 0, -9)
		print("CAST ", jid)
		Jutsu.execute(pl, jid, e)
		await _wait(0.3)
		k += 1
		if k % 25 == 0:
			for n in get_tree().current_scene.get_children():
				if n is Projectile:
					n.queue_free()
			for f in get_tree().get_nodes_in_group("fighters"):
				if f != pl and f != e and (f is ShadowClone or f is EdoWarrior or f is ClanConstruct):
					f.queue_free()
			print("CAST_PROGRESS ", k)
	print("CAST_ALL_DONE ", k)
	get_tree().quit()

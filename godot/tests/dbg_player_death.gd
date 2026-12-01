extends Node
## Oyuncunun ölümü: farklı anlarda (bekleme, koşu, kombo, jutsu) ölünce beden yere yığılıyor mu
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.6), "pants": Color(0.15, 0.15, 0.3), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, 200.0), 40.0)
	pl.respawn(at)
	await _w(1.0)
	var a: Dictionary = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = at + Vector3(0, 0.2, -3)
	e.attack_cd = 999.0
	var mode := OS.get_environment("PMODE") if OS.get_environment("PMODE") != "" else "attack"
	match mode:
		"attack":
			pl.combat.attack()
			await _w(0.15)
		"run":
			Input.action_press("forward")
			await _w(0.5)
		"idle":
			pass
	pl.take_hit({"dmg": 9999999.0, "attacker": e, "kind": "heavy", "sure": true})
	Input.action_release("forward")
	for t in [0.5, 1.5, 3.0, 5.0]:
		await _w(0.5 if t == 0.5 else 1.0 if t == 1.5 else 1.5 if t == 3.0 else 2.0)
		var m = pl.model
		var hb: int = m.skel.find_bone("Hips")
		var hipy: float = (m.skel.global_transform * m.skel.get_bone_global_pose(hb)).origin.y - pl.global_position.y
		var ow := []
		for pk in m.overlay.weights:
			if float(m.overlay.weights[pk]) > 0.01:
				ow.append("%s=%.2f" % [pk, float(m.overlay.weights[pk])])
		print("PD %s t=%.1f hp=%.0f klip=%s anim=%s oynuyor=%s kalca=%.2f dying=%s overlay=%s" % [mode, t, pl.hp, m.current, m.anim.current_animation, m.anim.is_playing(), hipy, pl.has_meta("dying"), str(ow)])
	await main.shot("pd_%s" % mode)
	get_tree().quit()

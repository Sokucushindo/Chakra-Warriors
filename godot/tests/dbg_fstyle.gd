extends Node
## Ustalık > Dövüş Tarzı: her tarz seçilince silahsız kombo gerçekten değişiyor mu (her adımın anahtarı / animasyonu)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	await _w(1.0)
	var pr = Game.profile
	pr["level"] = 80
	pr["paths"] = {"chidori": {"s": 4}, "toad": {"s": 4}}
	var FS = LazyFx.g("FightingStyles")
	var av: Array = FS.available(pr)
	print("FS tarzlar %s  secili '%s'  weapon_drawn %s" % [str(av), str(pr.get("fight_style", "")), str(pr.get("weapon_drawn", false))])
	var M = preload("res://scripts/ui/menus.gd")
	for sid in av:
		pr["fight_style"] = sid
		await _w(0.4)
		var seq = []
		for k in 4:
			pl.combat.attack()
			await _w(0.05)
			var cc = pl.combat._combo(pl.combat.step)
			seq.append("s%d %s/%s k%d" % [pl.combat.step, str(cc.get("keyed_id", "-")), str(cc.get("anim", "")), hash(str(cc.get("keys", {}))) % 1000])
			await _w(float(cc.get("dur", 0.5)) * 0.8)
		await _w(1.2)
		print("FS '%s' -> style_id '%s' key '%s' fstyle '%s' adimlar %s" % [sid, pl.combat.style_id, FS.player_key(pr), pl.model.fstyle, str(seq)])
	# ortasında tarz değiştirme: kombo sürerken ◀ ▶
	for r in 3:
		for sid in av:
			pl.combat.attack()
			await _w(0.12)
			pr["fight_style"] = sid
			pl.combat.attack()
			await _w(0.2)
	await _w(2.5)
	print("FS orta-degisim sonrasi action '%s' t %.2f step %d keys_aktif %s" % [pl.combat.action, pl.combat.t, pl.combat.step, str(pl.model.overlay.get("keys_on") if "keys_on" in pl.model.overlay else "?")])
	for sid in av:
		pr["fight_style"] = sid
		await _w(0.3)
		var seq = []
		for k in 3:
			pl.combat.attack()
			await _w(0.05)
			var cc = pl.combat._combo(pl.combat.step)
			seq.append("s%d %s" % [pl.combat.step, str(cc.get("keyed_id", "-"))])
			await _w(float(cc.get("dur", 0.5)) * 0.8)
		await _w(1.2)
		print("FS2 '%s' -> %s" % [sid, str(seq)])
	get_tree().quit()

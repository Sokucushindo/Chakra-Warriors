extends Node
## Lanetli mühür II (kaya biçimi) açıkken yeniden açılınca kemikler üst üste büyüyor mu
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	await _w(1.0)
	Game.profile["juin_form"] = "kaya"
	if not Game.profile.has("mastery"):
		Game.profile["mastery"] = {}
	Game.profile["learned"] = Game.profile.get("learned", []) + ["ten_no_juin", "juin_ni_no_dankai"]
	pl.max_chakra = 900.0
	pl.chakra = 900.0
	var ov = pl.model.overlay
	print("JS baslangic kol %.3f gogus %.3f" % [ov.b_arm, ov.b_chest])
	for i in 3:
		pl.combat.cooldowns.clear()
		pl.chakra = 900.0
		var r = LazyFx.g("PathJutsu").get_pinst().p_juin_ni_no_dankai(pl, null) if LazyFx.g("PathJutsu").get_pinst().has_method("p_juin_ni_no_dankai") else LazyFx.g("FinalFX1").juin_ni_no_dankai(LazyFx.g("PathJutsu").get_pinst(), pl, null)
		await _w(2.5)
		print("JS %d. acilis donus %s kol %.3f gogus %.3f juin2 %s" % [i + 1, str(r), ov.b_arm, ov.b_chest, str(Buffs.has("juin2"))])
	pl.combat.cooldowns.clear()
	LazyFx.g("FinalFX2").ten_no_juin(LazyFx.g("PathJutsu").get_pinst(), pl, null)
	await _w(1.5)
	print("JS ikinci asamadayken birinci: juin1 %s" % str(Buffs.has("juin1")))
	get_tree().quit()

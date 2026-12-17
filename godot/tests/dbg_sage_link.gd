extends Node
## 2026-12-17: Sennin modu + Kurama bağ modu birlikte açık kalmalı (kanon); öteki modlar birbirini kapatır
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uzumaki", "element": "fuuton", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.8, 0.2), "top": Color(0.9, 0.5, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	while Game.player == null or not Game.player.is_inside_tree():
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(5.0).timeout
	var pr = Game.profile
	pr["level"] = 120
	pr["rank"] = 3
	TailedBeasts.make_jinchuriki("kurama", true)
	var bs = TailedBeasts.beasts()
	bs["kurama"]["trust"] = 100.0
	bs["kurama"]["unbound"] = true
	if not pr.has("mastery"):
		pr["mastery"] = {}
	for k in ["taijutsu", "kenjutsu", "ninjutsu", "chakra", "dayaniklilik"]:
		pr["mastery"][k] = 300.0
	if not "sage" in pr.get("skills", []):
		pr["skills"] = pr.get("skills", []) + ["sage"]
	Game.player.chakra = Game.player.max_chakra
	await get_tree().create_timer(1.0).timeout
	print("SL kilit link=", LazyFx.g("Modes").lock_reason("kurama_link"), " sage=", LazyFx.g("Modes").lock_reason("sage"))
	LazyFx.g("Modes").select("biju_link")
	LazyFx.g("Modes").tap()
	await get_tree().create_timer(2.0).timeout
	print("SL link sonra link=", LazyFx.g("Modes").is_on("kurama_link"), " pelerin=", Game.player.combat.modes.cloak.level if Game.player.combat.modes.cloak else -1)
	LazyFx.g("Modes").select("sage")
	LazyFx.g("Modes").tap()
	for i in 6:
		await get_tree().create_timer(1.0).timeout
		print("SL t", i, " link=", LazyFx.g("Modes").is_on("kurama_link"), " sage=", LazyFx.g("Modes").is_on("sage"), " pelerin=", Game.player.combat.modes.cloak.level if Game.player.combat.modes.cloak else -1)
	print("SL acik link=", LazyFx.g("Modes").is_on("kurama_link"), " sage=", LazyFx.g("Modes").is_on("sage"))
	await main.shot("sage_link") if main.has_method("shot") else null
	get_tree().quit()

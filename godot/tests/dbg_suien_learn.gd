extends Node
## Yeni Suien karakteri: başta ve seviye atlayınca hangi Suien teknikleri kendiliğinden öğreniliyor
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "suien", "village": "taki", "element": "suiton", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.15, 0.3, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	print("SL veri var %s klan listesi %s" % [str(Data.jutsu.has("suien_ryuso")), str(ClanWorld.clan_jutsu_ids("suien"))])
	var f := func(): return Array(Game.profile["learned"]).filter(func(x): return String(x).begins_with("suien_"))
	print("SL klan %s koy %s seviye %d rutbe %d suien %s" % [Game.profile["clan"], Game.profile["village"], int(Game.profile["level"]), int(Game.profile.get("rank", 0)), str(f.call())])
	Game.profile["level"] = 30
	Game.profile["rank"] = 2
	Progress.clan_unlocks(false)
	print("SL seviye30 chunin suien %s" % str(f.call()))
	Game.profile["level"] = 80
	Game.profile["rank"] = 4
	Progress.clan_unlocks(false)
	print("SL seviye80 suien %s" % str(f.call()))
	get_tree().quit()

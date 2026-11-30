extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "uzumaki", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var BT = LazyFx.g("BeastTransfer")
	var bs = TailedBeasts.beasts()
	bs["shukaku"]["state"] = "sealed_jar"
	bs["matatabi"]["state"] = "sealed_jar"
	print("BT kap=", BT.jar(), " mühür bilgisi=", BT.knows_seal())
	var F = LazyFx.g("Friends")
	var fid: String = F.add_person("Kenta", CharacterModel.default_look(), 2, "friend", "konoha", main.player.global_position)
	F.all()[fid]["bond"] = 70
	var ops: Array = BT.friend_options(fid, F.all()[fid])
	print("BT dost seçenekleri=", ops.map(func(o): return String(o["label"])))
	BT.seal_into_friend(fid, "shukaku")
	print("BT dosta: durum=", bs["shukaku"]["state"], " taşıyıcı=", bs["shukaku"]["host"]["name"], " dost beast=", F.all()[fid].get("beast"), " arch beast=", F.arch(F.all()[fid]).get("beast"))
	Game.profile["rank"] = 6
	Kage.st()["funds"] = 50000
	var cs: Array = BT.candidates("konoha")
	print("BT adaylar=", cs.map(func(x): return "%s %s" % [x[0], x[1]["id"]]))
	BT.seal_into_folk("konoha", cs[0][0], cs[0][1], "matatabi")
	print("BT köye: taşıyıcı=", bs["matatabi"]["host"]["name"], " folk=", bs["matatabi"]["host"].get("folk"))
	WorldAkatsuki.capture("matatabi", "Test", [])
	print("BT Akatsuki söktü: kişi öldü=", cs[0][1].get("d", false), " canavar=", bs["matatabi"]["state"])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

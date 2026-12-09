extends Node
## Ironman: çocuğu olan ölünce çocuğa geçer; mirasçı kalmayınca kayıt silinir, ana menüye dönülür. Ayrıca tanışma rütbesi.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 94, "name": "Demir", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.4, 0.1), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult", "ironman": false}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pr = Game.profile
	print("IM mod=", pr.get("ironman"))
	await _w(10.0)
	Kin.ensure()
	# tanışma rütbesi: üniformaya göre
	var cnt = {}
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and String(v.oarch) in ["genin", "chunin", "jonin"]:
			var k = "%s>%d" % [v.oarch, Friends._rank_of(v, String(v.look.get("age", "adult")))]
			cnt[k] = int(cnt.get(k, 0)) + 1
	print("IM rütbe ", cnt)
	pr["kd_wait"] = 99999.0
	var now = Time.get_unix_time_from_system()
	pr["children"] = [{"name": "Demir Ren", "gender": "m", "clans": [], "born": now - 90000.0, "tr": {"shuriken": 6.0, "taijutsu": 5.0, "chakra": 4.0}}, {"name": "Demir Aya", "gender": "f", "clans": [], "born": now - 95000.0, "tr": {"shuriken": 4.0, "taijutsu": 3.0, "chakra": 6.0}}]
	for k in pr["children"]:
		KidLife.ensure(k)
	Friends.inst().graduation()
	Hud.close_dialog()
	print("IM çocuklar ", pr["children"].map(func(k): return [k.get("grad"), k.get("born")]))
	var all: Dictionary = Friends.all()
	var kids: Array = all.keys().filter(func(k): return all[k].get("child", false))
	print("HM cocuk sayisi=%d" % kids.size())
	if not kids.is_empty():
		var g: Dictionary = (all[kids[0]] as Dictionary).duplicate(true)
		g["child"] = false
		g["gen"] = 2
		g["parent_fid"] = kids[0]
		g["name"] = "Demir Kai"
		all["torun_test"] = g
	print("HM havuz=%s" % str(Legacy.heir_pool().map(func(k): return String(all[k]["name"]))))
	LazyFx.g("Capture")._die("hapishanede test için öldü")
	await _w(0.6)
	print("HM pencere=%s secenekler=%s" % [str(Hud.dialog_open()), str(Hud.last_options.map(func(o): return o["label"]))])
	var pick: int = Hud.last_options.size() - 1
	Hud.close_dialog()
	Hud.last_options[pick]["cb"].call()
	var t := 0.0
	await _w(1.0)
	while t < 25.0 and (DeathScene.cur != null and is_instance_valid(DeathScene.cur)):
		await _w(0.5)
		t += 0.5
	await _w(1.5)
	print("HM sonra ad=%s" % String(Game.profile.get("name", "-")))
	# çocuksuz: kayıt silinmemeli
	for k in Legacy.heir_pool():
		Friends.all()[k]["status"] = "öldü"
	Game.save_game()
	LazyFx.g("Capture")._die("hapishanede test için öldü")
	t = 0.0
	await _w(1.0)
	while t < 25.0 and (DeathScene.cur != null and is_instance_valid(DeathScene.cur)):
		await _w(0.5)
		t += 0.5
	await _w(1.5)
	print("HM cocuksuz: profil_bos=%s kayit=%s ad=%s hapiste=%s" % [str(Game.profile.is_empty()), str(FileAccess.file_exists(Game.save_path(94))), String(Game.profile.get("name", "-")), str(LazyFx.g("Capture").D().get("in", false)) if not Game.profile.is_empty() else "-"])
	Game.delete_slot(94)
	Game.profile = {}
	get_tree().quit()

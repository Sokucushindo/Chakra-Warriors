extends Node
## 2026-12-10 miras: para çocuklar arasında bölünür, çocuğa verilmiş silah mirasçıya döner, nesil ustalık bonusu yaşa göre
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
	pr["kd_wait"] = 99999.0
	var now = Time.get_unix_time_from_system()
	pr["children"] = [{"name": "Demir Ren", "gender": "m", "clans": [], "born": now - 90000.0, "tr": {"shuriken": 6.0}}, {"name": "Demir Aya", "gender": "f", "clans": [], "born": now - 95000.0, "tr": {"chakra": 6.0}}, {"name": "Demir Sora", "gender": "m", "clans": [], "born": now - 99000.0, "tr": {"chakra": 2.0}}]
	for k in pr["children"]:
		KidLife.ensure(k)
	Friends.inst().graduation()
	Hud.close_dialog()
	var all: Dictionary = Friends.all()
	var kids: Array = all.keys().filter(func(k): return all[k].get("child", false))
	print("HL cocuk dost=%d kucuk=%d" % [kids.size(), pr["children"].size()])
	var wid := ""
	for id in Gear.ITEMS:
		if Gear.item(String(id)).has("weapon"):
			wid = String(id)
			break
	if wid == "":
		wid = "kubikiribocho"
	Gear.grant(pr, wid)
	var gg: Dictionary = (pr["gear"] as Array).back()
	var heir: String = kids[0]
	var cf: Dictionary = all[heir]
	(pr["gear"] as Array).erase(gg)
	cf["given_wpn"] = gg
	cf["weapon"] = wid
	pr["ryo"] = 90000
	pr["rank"] = 2
	Aging.set_years(pr, 52.0)
	var m0 := Mastery.get_v(pr, "ninjutsu")
	print("HL once ryo=%d silah=%s canta_var=%s" % [pr["ryo"], wid, str(Gear.owned_ids(pr).has(wid))])
	cf["blood"] = ["uchiha", "senju"]
	print("HL senju once=", Eyes.has_senju_dna(pr))
	Legacy.inherit(heir)
	print("HL yari senju sonra=", Eyes.has_senju_dna(pr), " klan=", pr["clan"])
	await _w(0.5)
	print("HL sonra ryo=%d canta_silah=%s gen_bonus=%.2f ninjutsu=%.2f(once %.2f)" % [int(pr["ryo"]), str(Gear.owned_ids(pr).has(wid)), Mastery.gen_bonus(pr), Mastery.get_v(pr, "ninjutsu"), m0])
	print("HL yas16=%.1f yas30=%.1f yas60=%.1f" % [Mastery.gen_bonus_for(16), Mastery.gen_bonus_for(30), Mastery.gen_bonus_for(60)])
	Gear.grant(pr, "kohaku")
	Gear.ensure(pr)
	print("HL hazine: ", ["shichiseiken", "kokinjo", "benihisago", "kohaku"].map(func(x): return [x, Gear.owned_ids(pr).count(x)]))
	Game.delete_slot(94)
	Game.profile = {}
	get_tree().quit()

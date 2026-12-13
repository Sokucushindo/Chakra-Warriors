extends Node
## Mangekyō: yakınlığı 100 olan (kaçak) dostu "Saldır!" ile düşmana çevirip kendi elinle öldürmek (Discord 2026-12-13)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	var pl = main.player
	var pr = Game.profile
	pr["level"] = 60
	for s in ["sag_goz", "sol_goz"]:
		Gear.grant(pr, "goz_sharingan", s, null, null, {"lvl": 3, "origin": "dogustan", "xp": 0.0})
	Gear.apply_look(pr)
	print("MS once sag=", Gear.equipped(pr, "sag_goz"), " sol=", Gear.equipped(pr, "sol_goz"))
	var v = ClanResident.new()
	v.clan = "none" if OS.get_environment("UCH") == "" else "uchiha"
	v.vid = "konoha"
	v.given = "Zuka"
	v.display_override = v.given
	v.role = "nurse"
	v.look_extra = ClanWorld.clan_look("hyuga", "genin", "konoha", false, "teen")
	main.actors.add_child(v)
	v.global_position = pl.global_position + Vector3(3, 0, 0)
	await get_tree().create_timer(0.5).timeout
	Friends._meet(v)
	var fid := String(v.get_meta("friend_id"))
	Friends.add_bond(fid, 100, true)
	if OS.get_environment("ROGUE") != "":
		Friends.all()[fid]["status"] = "kaçak"
	print("MS fid=", fid, " closeness=", Friends.closeness(fid), " status=", Friends.all()[fid].get("status"))
	Menus.clear()
	var c: Crime = Crime.inst()
	var e = c.attack(v)
	await get_tree().create_timer(0.6).timeout
	print("MS enemy=", e, " slain_fid=", e.get_meta("slain_fid", "") if e else "", " friend_id=", e.get_meta("friend_id", "") if e else "")
	for k in 60:
		if not is_instance_valid(e) or e.is_dead():
			break
		e.take_hit({"dmg": 400.0, "knock": 0.0, "kind": "light", "dir": Vector3.FORWARD, "element": "", "attacker": pl})
		await get_tree().create_timer(0.15).timeout
	if is_instance_valid(e):
		print("MS durum team=", e.team, " state=", e.state, " max=", e.max_hp, " meta=", e.get_meta_list(), " arch=", e.arch.get("kind"), " grp=", e.is_in_group("fighters"))
	if is_instance_valid(e) and e.has_meta("yielded"):
		e.set_physics_process(true)
		e.add_to_group("fighters")
		e.team = "enemy"
		e.hp = 1.0
		e.sub_inv = 0.0
		e.take_hit({"dmg": 99999.0, "attacker": Game.player, "kind": "heavy", "dir": Game.player.face_dir(), "melee": true, "sure": true})
		await get_tree().create_timer(0.5).timeout
		print("MS oldur secildi")
	print("MS vurus sonu oldu=", (not is_instance_valid(e)) or e.is_dead(), " hp=", e.hp if is_instance_valid(e) else -1)
	await get_tree().create_timer(1.5).timeout
	print("MS sonra sag=", Gear.equipped(pr, "sag_goz").get("id"), " sol=", Gear.equipped(pr, "sol_goz").get("id"), " closeness=", Friends.closeness(fid), " status=", Friends.all()[fid].get("status"))
	get_tree().quit()

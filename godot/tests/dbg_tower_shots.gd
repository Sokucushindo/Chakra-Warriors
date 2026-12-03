extends Node
## Kage kulesi fotoğrafları (VID=suna|kiri|kumo|iwa|konoha): kapıdan girer, köye özel noktalardan çeker; ONLY=ad1,ad2; TOD saat
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout

const SHOTS := {
	"suna": [
		["giris", 0, 1.7, 1.2, 0, 3.0, 14], ["revak", -10, 1.7, 6.0, 2, 2.0, 18], ["kuyu_yukari", 5.0, 1.4, 11.0, 0, 13.0, 16],
		["merdiven", 6.0, 2.2, 13.0, 0, 2.5, 16], ["tezgah", -2.0, 1.7, 6.0, -9, 1.0, 8], ["bekleme", 3.0, 1.7, 5.0, 10, 0.7, 9],
		["gorev", 0, 1.9, 17.5, 0, 1.0, 26], ["kat1_galeri", -6.5, 6.3, 12.0, 6, 5.4, 18], ["kukla", -1.0, 6.6, 25.2, 5, 5.8, 27],
		["meclis", -12.5, 6.6, 15.5, -9, 5.2, 9], ["arsiv", 12.5, 6.6, 15.0, 9, 5.4, 9], ["kubbe", 2.0, 10.6, 13.0, 0, 15.5, 16],
		["kat2_on", -2, 10.9, 3.0, 8, 9.6, 5], ["makam_holu", 0, 10.9, 20.0, 0, 10.0, 31], ["makam", 0, 11.0, 33.5, 0, 10.0, 44],
		["pencere", -11.0, 2.0, 16.0, -20, 2.4, 15], ["otur_sekreter", -7.0, 1.6, 9.0, -8.7, 0.7, 7.3], ["otur_kukla", 0.4, 5.9, 20.8, 0.4, 5.2, 22.5],
		["otur_meclis", -8.0, 6.0, 13.0, -10, 5.2, 11], ["meclis_yan", -12.6, 5.9, 9.0, -10, 5.0, 11], ["kukla_yakin", 0.0, 6.4, 25.6, 0.0, 6.0, 28.5],
	],
	"konoha": [
		["arsiv_kapi", 3.2, 6.3, 25.0, 10, 5.6, 25.6], ["arsiv_ic", 10.6, 6.4, 23.4, 5, 5.4, 26.5],
	],
	"kiri": [
		["giris", 0, 1.7, 1.2, 0, 2.0, 14], ["havuz", -5.0, 2.2, 4.0, 1, 0.2, 11], ["tezgah", -5.0, 1.7, 6.0, -10, 1.0, 8],
		["kiliclar", 7.0, 1.8, 9.5, 12.3, 2.0, 9.5], ["merdiven", -4.5, 2.0, 12.0, -9, 2.5, 20], ["gorev", 0, 1.9, 19.5, 0, 1.0, 28],
		["kat1_avlu", -9.0, 6.6, 6.0, 2, 4.0, 10], ["oinin", -4.0, 6.8, 31.0, -10, 5.5, 26], ["danisman", 4.0, 6.8, 31.0, 10, 5.3, 27],
		["kat2_halka", -10.5, 11.2, 8.0, -14, 10.5, 20], ["bahce", -6.5, 11.4, 11.0, 1, 9.8, 18], ["pencere2", 0, 11.2, 4.5, 0, 11.0, 0],
		["makam_onu", 6.0, 11.2, 29.5, 0, 10.4, 34], ["makam", 0, 11.2, 36.5, 0, 10.0, 48], ["otur_sekreter", -9.0, 1.6, 6.6, -11.1, 0.7, 8.0],
		["otur_kilic", 8.0, 1.5, 7.6, 9.6, 0.7, 9.0], ["pencere", -12.0, 2.0, 17.0, -20, 2.4, 16],
	],
	"kumo": [
		["giris", 0, 1.7, 1.2, 0, 2.2, 14], ["kaya_salon", -6.0, 2.0, 3.0, 6, 1.5, 20], ["antrenman", 2.0, 1.8, 2.5, 9, 0.8, 7],
		["tezgah", -2.0, 1.7, 3.5, -8, 1.0, 6], ["sarmal", -4.0, 2.4, 10.0, 14, 2.6, 8], ["gorev", 0, 1.9, 16.0, 0, 1.0, 24],
		["dojo", -6.0, 7.2, 10.0, 0, 5.2, 16], ["silah", -5.0, 6.8, 19.0, -12, 6.2, 14], ["savas", 4.0, 7.0, 20.0, 10, 5.6, 15],
		["sarmal2", 6.0, 7.2, 22.0, -12, 7.5, 18], ["salon2", 0, 11.8, 4.5, 0, 10.8, 16], ["kubbe", 0, 11.6, 12.0, 0, 19.0, 16],
		["makam_onu", -5.0, 11.8, 21.0, 2, 10.6, 30], ["makam", 0, 11.8, 34.5, 0, 10.6, 46], ["pencere2", 0, 11.8, 9.0, -14, 12.2, 9],
		["otur_sekreter", -5.2, 1.6, 4.8, -8.9, 0.7, 5.5], ["otur_sofa", -1.0, 11.4, 8.0, -2.6, 10.6, 10.0],
	],
	"iwa": [
		["giris", 0, 1.7, 1.2, 0, 2.6, 16], ["sutunlar", -6.0, 1.8, 4.0, 3, 4.0, 20], ["bahce", 3.5, 2.2, 11.0, 0, 0.3, 17],
		["tezgah", 3.0, 1.7, 3.0, 8.5, 1.0, 6.5], ["merdiven", -9.0, 2.2, 6.0, -14, 2.6, 15], ["gorev", 0, 1.9, 19.0, 0, 1.0, 28],
		["teras", -6.5, 6.8, 5.0, 8, 5.4, 24], ["patlatma", -5.0, 6.8, 22.0, -10, 5.6, 29], ["danisman", 5.0, 6.8, 22.0, 10, 5.4, 28],
		["boslukdan", 0, 6.6, 7.4, 0, 0.5, 17], ["merdiven2", -6.0, 6.8, 22.5, 4, 8.0, 28], ["davul", 0, 11.8, 9.0, 0, 10.6, 28],
		["tavan", 0, 11.0, 17.0, 0, 20.0, 17.5], ["makam", 0, 11.8, 31.5, 0, 10.6, 44], ["otur_sekreter", 6.4, 1.6, 4.4, 9.2, 0.7, 7.3],
		["otur_patlatma", -6.0, 6.4, 24.0, -7.0, 5.7, 26.1], ["pencere2", 0, 11.8, 12.0, -10, 12.0, 12], ["otur_usta", -1.2, 6.4, 5.0, -3.9, 5.5, 6.3],
	],
}

func _ready() -> void:
	await get_tree().process_frame
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "suna"
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": vid, "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	var pl = main.player
	var door := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["kage", "hokage"] and LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == vid:
			door = it
	if door.is_empty():
		print("TS kapi yok")
		get_tree().quit()
		return
	if OS.get_environment("TOD") != "":
		Game.world.env.time_of_day = float(OS.get_environment("TOD"))
		await _w(1.0)
	pl.global_position = door["pos"] + Vector3(0, 0.3, 0)
	await _w(0.5)
	var t0 := Time.get_ticks_msec()
	await Interiors.inst.enter(door)
	print("TS giris %d ms" % (Time.get_ticks_msec() - t0))
	await _w(2.0)
	var IN = Interiors.inst
	print("TS kisi=%d" % IN.npcs.size())
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	IN.room.add_child(cam)
	cam.fov = 70
	pl.visible = false
	var only := OS.get_environment("ONLY")
	for s in SHOTS.get(vid, []):
		if only != "" and not String(s[0]) in only.split(","):
			continue
		cam.global_position = IN.L(s[1], s[2], s[3])
		cam.look_at(IN.L(s[4], s[5], s[6]))
		cam.current = true
		await _w(0.6)
		await main.shot("ts_%s_%s" % [vid, String(s[0])])
	get_tree().quit()

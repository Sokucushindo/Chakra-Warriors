extends Node
## Kuşatmada klan teslimi: baş + ninjaların yarısı düşünce klan dağılır; hepsi dağılınca köy düşer
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var CF = LazyFx.g("ClanFolk")
	var VF = LazyFx.g("VillageFall")
	var vid := "suna"
	main.player.global_position = VF.center(vid) + Vector3(0, 0, 3000)
	VF.on_kage_killed(vid, true)
	print("CS kuşatma=", VF.siege(vid), " direnen klan ninjası=", WorldPeople.clans_left(vid))
	var c := "shirogane"
	var hd: Dictionary = CF.head(vid, c)
	CF.kill_one(vid, c, hd, "deneme")
	print("CS baş öldü: dağıldı=", CF.dispersed(vid, c))
	var n0: int = CF.ninjas(vid, c).size() + CF.named(vid, c).size()
	var ns: Array = CF.ninjas(vid, c)
	for i in int(ceil(ns.size() * 0.6)):
		CF.kill_one(vid, c, ns[i], "deneme")
	for q in CF.named(vid, c):
		WorldPeople._die(q, "deneme")
	print("CS ninjaların %60'ı öldü (", n0, " -> ", CF.ninjas(vid, c).size(), "): dağıldı=", CF.dispersed(vid, c), " köy düştü=", VF.down(vid))
	for c2 in CF.clans(vid):
		if CF.dispersed(vid, c2):
			continue
		CF.kill_one(vid, c2, CF.head(vid, c2), "deneme")
		var ns2: Array = CF.ninjas(vid, c2)
		for i in int(ceil(ns2.size() * 0.6)):
			CF.kill_one(vid, c2, ns2[i], "deneme")
		for q in CF.named(vid, c2):
			WorldPeople._die(q, "deneme")
	await _w(0.5)
	print("CS tüm klanlar: dağılan=", CF.clans(vid).filter(func(x): return CF.dispersed(vid, x)), " kalan direnen=", WorldPeople.clans_left(vid), " köy düştü=", VF.down(vid))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

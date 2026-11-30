extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _labels(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Label and c.is_visible_in_tree():
			out.append(String(c.text))
		_labels(c, out)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	print("BB dil en=", Lang.is_en())
	var seen := {}
	for i in 40:
		Menus._bb_index = i
		Menus.bingo_book(main)
		await _w(0.4)
		var out := []
		_labels(get_tree().root, out)
		for t in out:
			var re := RegEx.new()
			re.compile("[ğüşıöçĞÜŞİÖÇ]")
			if re.search(t) and not seen.has(t):
				seen[t] = true
				print("BB TR: ", t.replace("\n", " / "))
		if i < 2:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/bb_%d.png" % i)
		await _w(0.2)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

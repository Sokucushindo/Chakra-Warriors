extends Node
## Hokage meydanı kenarı: döşeme çarpışma kutusunun üstü ile hemen dışındaki arazi yüksekliği (Discord konohaoh.png görünmez basamak)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _find(n: Node, out: Array) -> void:
	if n is CollisionShape3D and n.shape is BoxShape3D and absf(n.shape.size.x - 116.0) < 0.5 and absf(n.shape.size.z - 74.0) < 0.5:
		out.append(n)
	for c in n.get_children():
		_find(c, out)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 94, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var pl = main.player
	var got := []
	_find(get_tree().root, got)
	print("PE kutu sayısı ", got.size())
	if got.is_empty():
		get_tree().quit(); return
	var cs: CollisionShape3D = got[0]
	var xf: Transform3D = cs.global_transform
	var sz: Vector3 = cs.shape.size
	var top: float = (xf * Vector3(0, sz.y * 0.5, 0)).y
	print("PE merkez ", xf.origin, " üst y=%.2f" % top)
	pl.global_position = xf.origin + Vector3(0, 3, 0)
	await _w(3.0)
	var sp := get_viewport().get_world_3d().direct_space_state
	var worst := []
	for side in 4:
		for i in 41:
			var t := float(i) / 40.0 - 0.5
			var lo: Vector3
			var dir: Vector3
			match side:
				0: lo = Vector3(t * sz.x, 0, -sz.z * 0.5); dir = Vector3(0, 0, -1)
				1: lo = Vector3(t * sz.x, 0, sz.z * 0.5); dir = Vector3(0, 0, 1)
				2: lo = Vector3(-sz.x * 0.5, 0, t * sz.z); dir = Vector3(-1, 0, 0)
				_: lo = Vector3(sz.x * 0.5, 0, t * sz.z); dir = Vector3(1, 0, 0)
			var wpos: Vector3 = xf * lo
			var wd: Vector3 = (xf.basis * dir).normalized()
			var outp: Vector3 = wpos + wd * 0.6
			var q := PhysicsRayQueryParameters3D.create(outp + Vector3.UP * 30.0, outp + Vector3.DOWN * 30.0)
			q.exclude = [pl.get_rid()]
			var h := sp.intersect_ray(q)
			var ty: float = Game.terrain_height(outp.x, outp.z)
			var gy: float = maxf(ty, h.position.y if h else -999.0)
			var step: float = top - gy
			worst.append([step, side, snappedf(t, 0.01), gy, (h.collider.name if h else "-") + " arazi=%.2f" % ty])
	worst.sort_custom(func(a, b): return a[0] > b[0])
	for w in worst.slice(0, 15):
		print("PE basamak %.2f m  kenar=%d t=%.2f dış_y=%.2f çarpan=%s" % w)
	var cnt := 0
	for w in worst:
		if w[0] > 0.3:
			cnt += 1
	print("PE 0.3 m'den yüksek basamak noktası: %d / %d" % [cnt, worst.size()])
	Game.delete_slot(94); Game.profile = {}
	get_tree().quit()

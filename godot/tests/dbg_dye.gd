extends Node
## Tüm setler boyanınca: boyanan alan, boyanmadan kalan "aynı kumaş" alanı (leke), hiç boyanmayanlar. ESKI ve YENI kural yan yana.
var main: Node
var cam9: Camera3D = null
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
static func recol(vc: Color, s: Color, mode: int) -> bool:
	var ls = maxf((s.r + s.g + s.b) / 3.0, 0.002)
	var lv = maxf((vc.r + vc.g + vc.b) / 3.0, 0.002)
	var k = lv / ls
	if mode == 0:
		if s.s > 0.2:
			if k < 0.25 or k > 3.2:
				return false
			var dh0 = absf(vc.h - s.h)
			dh0 = minf(dh0, 1.0 - dh0)
			return dh0 <= 0.07 and vc.s >= s.s * 0.35
		if k < 0.35 or k > 1.8:
			return false
		return (Vector3(vc.r, vc.g, vc.b) / lv).distance_to(Vector3(s.r, s.g, s.b) / ls) <= 0.07
	if s.s > 0.2:
		if k > 6.0:
			return false
		if vc.v >= 0.09:
			var dh = absf(vc.h - s.h)
			dh = minf(dh, 1.0 - dh)
			if dh > 0.085 or vc.s < s.s * 0.2:
				return false
		return true
	var cv = maxf(vc.r, maxf(vc.g, vc.b)) - minf(vc.r, minf(vc.g, vc.b))
	var cs = maxf(s.r, maxf(s.g, s.b)) - minf(s.r, minf(s.g, s.b))
	var lo = 0.0 if ls < 0.3 else ls * 0.3
	if lv < lo or lv > ls * 1.8 + 0.12:
		return false
	if cv > cs * 2.0 + 0.07:
		return false
	if cs > 0.04 and cv > 0.05:
		var dh2 = absf(vc.h - s.h)
		dh2 = minf(dh2, 1.0 - dh2)
		if dh2 > 0.15:
			return false
	return true
static func kin(vc: Color, s: Color) -> bool:   # boyanmasa da aynı kumaş ailesi sayılır mı (leke adayı)
	if s.s > 0.2:
		var dh = absf(vc.h - s.h)
		dh = minf(dh, 1.0 - dh)
		return (dh < 0.11 and vc.s > 0.05) or vc.v < 0.08
	return vc.s < 0.22 and absf(vc.v - s.v) < 0.45
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var only = OS.get_environment("SETS")
	var ids: Array = (Gear.SETS.keys() + Gear.STRIKER.SETS.keys()) if only == "" else Array(only.split(","))
	var part = OS.get_environment("PART")
	if part != "":
		ids = ids.slice(int(part) * 60, int(part) * 60 + 60)
	var bad := 0
	for sid in ids:
		if Gear.REMOVED_SETS.has(sid) or Gear.MERGED_SETS.has(sid):
			continue
		Gear.grant(Game.profile, sid, "set", Color(0.85, 0.1, 0.75), Color(0.1, 0.8, 0.85), {"dyed_c1": true, "dyed_c2": true})
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await _w(1.4)
		if cam9 == null:
			Hud.show_game_hud(false)
			var vv = Game.village("suna")
			pl.respawn(Game.from_map(Vector2(vv["x"], vv["y"] + float(vv["r"]) + 500)))
			await _w(2.0)
			pl.set_process(false); pl.set_physics_process(false)
			cam9 = Camera3D.new()
			main.add_child(cam9)
			cam9.fov = 28
			cam9.current = true
		var f9: Vector3 = pl.face_dir()
		cam9.global_position = pl.global_position + Vector3.UP * 1.0 + f9 * 3.9 - f9.cross(Vector3.UP) * 1.3
		cam9.look_at(pl.global_position + Vector3.UP * 0.95)
		await _w(0.25)
		var im9: Image = get_viewport().get_texture().get_image()
		var w9 = im9.get_width(); var h9 = im9.get_height()
		im9 = im9.get_region(Rect2i(w9 / 2 - h9 / 3, 0, h9 * 2 / 3, h9))
		im9.resize(200, 300)
		im9.save_png("D:/Naruto 3D Game/_tmp/dye/%s.png" % sid)
		var smi: MeshInstance3D = null
		for mi in pl.model.skel.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null and mi.mesh.has_meta("skin0"):
				smi = mi
		if smi == null:
			print("DY ", sid, " SET AĞI YOK")
			bad += 1
			continue
		var mt = smi.material_override
		var srcs: Array = []
		for nm in ["dye_a", "dye_b"]:
			var v = mt.get_shader_parameter(nm) if mt is ShaderMaterial else null
			srcs.append(Color(v.x, v.y, v.z) if v is Vector4 and v.w > 0.5 else null)
		if OS.get_environment("UD") != "":
			print("DY ud ", sid, " ", load("res://scripts/actors/set_el.gd")._pal_ud(smi.mesh, smi.mesh.get_meta("skin0")), " boy=", smi.mesh.get_aabb())
		var arr: Array = smi.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var tot := 0.0
		var dy := [0.0, 0.0]      # eski kural
		var dn := [0.0, 0.0]      # yeni kural
		var lo := [0.0, 0.0]      # eski: leke
		var ln := [0.0, 0.0]      # yeni: leke
		var sk: Color = smi.mesh.get_meta("skin0")
		for t in idx.size() / 3:
			var i0 = idx[t * 3]
			var ar = (vs[idx[t * 3 + 1]] - vs[i0]).cross(vs[idx[t * 3 + 2]] - vs[i0]).length() * 0.5
			tot += ar
			var c: Color = cs[i0]
			if absf(c.h - sk.h) < 0.03 and absf(c.s - sk.s) < 0.15 and absf(c.v - sk.v) < 0.3:
				continue
			for q in 2:
				if srcs[q] == null:
					continue
				var o = recol(c, srcs[q], 0)
				var n = recol(c, srcs[q], 1)
				if o:
					dy[q] += ar
				elif kin(c, srcs[q]):
					lo[q] += ar
				if n:
					dn[q] += ar
				elif kin(c, srcs[q]):
					ln[q] += ar
				if o or n:
					break
		var p = func(x): return int(round(x / maxf(tot, 0.0001) * 100.0))
		var flag = ""
		if srcs[0] == null and srcs[1] == null:
			flag = " HİÇ BOYANMIYOR"
		elif p.call(ln[0]) + p.call(ln[1]) >= 4:
			flag = " LEKE"
		if flag != "":
			bad += 1
		print("DY ", sid, " kaynak=", [srcs[0].to_html(false) if srcs[0] != null else "-", srcs[1].to_html(false) if srcs[1] != null else "-"], " eski boyalı%=", [p.call(dy[0]), p.call(dy[1])], " eski leke%=", [p.call(lo[0]), p.call(lo[1])], " yeni boyalı%=", [p.call(dn[0]), p.call(dn[1])], " yeni leke%=", [p.call(ln[0]), p.call(ln[1])], flag)
	print("DY sorunlu set=", bad, " / ", ids.size())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()

extends Control
## Performans paneli (F3): anlık / ortalama / en düşük FPS, kare süresi dağılımı (orta / %95 / %99 / en kötü kare,
## 33 ve 50 ms'yi aşan kare sayısı), son 2 dakikanın ve tüm oturumun FPS grafiği, sahnedeki kişi / düğüm / bellek
## sayıları (açılıştan beri artışıyla: sızıntı buradan görülür) ve F4 ile "şunu kapatınca FPS kaç oluyor" denemesi.
## F5: kare sınırı (dikey eşitleme + FPS sınırı) yalnız bu deneme için kalkar / geri gelir; ayarlara kaydedilmez.
## Gizliyken de toplar (oturum grafiği baştan dolsun); duraklatmada toplamaz. Kare dağılımı yalnız panel açıkken.

const TESTS := ["normal", "gölge kapalı", "kişiler gizli", "kişiler durdu", "bitki örtüsü gizli", "dış çizgi kapalı", "yarı çözünürlük"]
const FT_N := 600            # kare süresi halkası (~10 sn)
const SCALE_MODES := ["çift doğrusal", "FSR 1", "FSR 2"]

var sec_fps: Array = []      # son 120 sn, saniyelik ortalama
var min_fps: Array = []      # oturum, dakikalık ortalama
var min_nodes: Array = []    # oturum, dakikalık düğüm sayısı
var _n := 0
var _t := 0.0
var _mn := 0
var _mt := 0.0
var _all_n := 0
var _all_t := 0.0
var cur := 0.0
var base_nodes := -1
var base_mem := 0.0
var people_near := 0
var people_all := 0
var people_anim := 0
var test_i := 0
var test_fps := {}           # deneme adı -> [FPS, en kötü kare ms] (bu senaryoda ölçülen)
var _test_wait := 0.0
var _test_n := 0
var _test_t := 0.0
var _test_worst := 0.0
var _hidden: Array = []
var _stopped: Array = []     # [düğüm, önceki işleme kipi]
var _saved := {}             # deneme öncesi gerçek değerler (çözünürlük ölçeği / kipi, gölge, çizgi, bitki)
var _world_id := 0
# kare süresi dağılımı (panel açılalı / deneme değişeli)
var _ft := PackedFloat32Array()
var _ft_i := 0
var _ft_cnt := 0
var _ft_worst := 0.0
var _ft_33 := 0
var _ft_50 := 0
var _ft_t := 0.0
var p50 := 0.0
var p95 := 0.0
var p99 := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_ft.resize(FT_N)


func toggle() -> void:
	visible = not visible
	test_i = 0
	_apply_test(0)
	test_fps.clear()   # yeni senaryo: önceki sahnenin denemeleri karışmasın
	_reset_frames()
	if not visible and Game.perf_uncap:
		Game.perf_uncap = false
		Game.apply_frame()   # dikey eşitleme + FPS sınırı ayardaki hâline


func next_test() -> void:
	if not visible:
		return
	test_i = (test_i + 1) % TESTS.size()
	if test_i == 0:
		test_fps.clear()   # tur başa döndü: yeni ölçüm turu
	_apply_test(test_i)
	_reset_frames()


func toggle_vsync() -> void:
	if not visible:
		return
	# yalnız deneme: kare sınırını (dikey eşitleme + FPS sınırı) kaldır / geri getir; ayarlara dokunmaz, kaydetmez
	Game.perf_uncap = not bool(Game.perf_uncap)
	Game.apply_frame()
	if Game.perf_uncap:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	test_fps.clear()
	_reset_frames()


## Kısmi sayaçları sıfırla (tuşa basınca / yeni senaryo): eski ölçüm yenisine karışmasın
func _reset_frames() -> void:
	_test_wait = 1.5
	_test_n = 0
	_test_t = 0.0
	_test_worst = 0.0
	_ft_i = 0
	_ft_cnt = 0
	_ft_worst = 0.0
	_ft_33 = 0
	_ft_50 = 0
	_ft_t = 0.0
	p50 = 0.0
	p95 = 0.0
	p99 = 0.0


func _people() -> Array:
	var out := []
	for grp in ["fighters", "talkers"]:   # köylüler dövüşçü grubundan çıkar, konuşanlar grubundadır
		for f in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(f) and f != Game.player and f is CharacterBody3D and not out.has(f):
				out.append(f)
	return out


func _vp() -> Viewport:
	var w = Game.world
	return w.get_viewport() if w != null and is_instance_valid(w) and w.is_inside_tree() else get_viewport()


## Denemeden önceki gerçek değerleri sakla (ayardan değil, o anki hâlinden)
func _snapshot() -> void:
	var vp := _vp()
	_saved = {"vp": vp, "scale": vp.scaling_3d_scale, "mode": vp.scaling_3d_mode}
	var w = Game.world
	if w == null or w.get("env") == null:
		return
	if w.env.sun:
		_saved["sun"] = w.env.sun
		_saved["shadow"] = w.env.sun.shadow_enabled
	if w.env.post:
		_saved["post"] = w.env.post
		_saved["post_vis"] = w.env.post.visible
	if w.get("vegetation"):
		_saved["veg"] = w.vegetation
		_saved["veg_vis"] = w.vegetation.visible


## Denemenin değiştirdiği her şeyi tam eski hâline getir
func _restore() -> void:
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()
	for pr in _stopped:
		if is_instance_valid(pr[0]):
			pr[0].process_mode = pr[1]
	_stopped.clear()
	if _saved.is_empty():
		return
	var vp = _saved["vp"]
	if is_instance_valid(vp):
		vp.scaling_3d_mode = _saved["mode"]
		vp.scaling_3d_scale = _saved["scale"]
	if _saved.has("sun") and is_instance_valid(_saved["sun"]):
		_saved["sun"].shadow_enabled = _saved["shadow"]
	if _saved.has("post") and is_instance_valid(_saved["post"]):
		_saved["post"].visible = _saved["post_vis"]
	if _saved.has("veg") and is_instance_valid(_saved["veg"]):
		_saved["veg"].visible = _saved["veg_vis"]
	_saved.clear()


func _apply_test(i: int) -> void:
	_restore()   # önce her şeyi eski hâline getir
	var w = Game.world
	if i == 0 or w == null or w.get("env") == null:
		return
	_snapshot()
	match TESTS[i]:
		"gölge kapalı":
			if w.env.sun:
				w.env.sun.shadow_enabled = false
		"kişiler gizli":
			for f in _people():
				if f.visible:
					f.visible = false
					_hidden.append(f)
		"kişiler durdu":
			for f in _people():
				if f.process_mode != Node.PROCESS_MODE_DISABLED:
					_stopped.append([f, f.process_mode])
					f.process_mode = Node.PROCESS_MODE_DISABLED
		"bitki örtüsü gizli":
			if w.get("vegetation"):
				w.vegetation.visible = false
		"dış çizgi kapalı":
			if w.env.post:
				w.env.post.visible = false
		"yarı çözünürlük":
			_vp().scaling_3d_scale = maxf(0.25, float(_saved["scale"]) * 0.5)   # o anki ölçeğin yarısı (yükseltme kipi aynen)


func _process(dt: float) -> void:
	# duraklatma / menü karesi ölçüme girmez (30 sınırı ortalamayı ve en düşüğü bozuyordu)
	if get_tree().paused or Game.paused:
		return
	# gerçek kare süresi (oyun yavaşlatılmış olsa da doğru)
	var rdt = dt / maxf(Engine.time_scale, 0.001)
	_n += 1
	_t += rdt
	_mn += 1
	_mt += rdt
	if Game.player != null:
		_all_n += 1
		_all_t += rdt
	if visible:
		if _test_wait > 0.0:
			_test_wait -= rdt
		else:
			var ms: float = rdt * 1000.0
			_ft[_ft_i] = ms
			_ft_i = (_ft_i + 1) % FT_N
			_ft_cnt = mini(_ft_cnt + 1, FT_N)
			_ft_t += rdt
			_ft_worst = maxf(_ft_worst, ms)
			if ms > 33.4:
				_ft_33 += 1
			if ms > 50.0:
				_ft_50 += 1
			_test_n += 1
			_test_t += rdt
			_test_worst = maxf(_test_worst, ms)
			if _test_t >= 1.0:
				test_fps[TESTS[test_i]] = [_test_n / _test_t, _test_worst]   # bu denemenin kendi toplamı (eskisiyle karışmaz)
	if _t >= 1.0:
		cur = _n / _t
		sec_fps.append(cur)
		if sec_fps.size() > 120:
			sec_fps.pop_front()
		_n = 0
		_t = 0.0
		if base_nodes < 0 and Game.player != null:
			base_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			base_mem = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		if visible:
			var wid: int = Game.world.get_instance_id() if Game.world != null and is_instance_valid(Game.world) else 0
			if wid != _world_id:
				# sahne değişti: denemeleri kapat, ölçümü baştan başlat
				_world_id = wid
				test_i = 0
				_apply_test(0)
				test_fps.clear()
				_reset_frames()
			_percentiles()
			_count_people()
			queue_redraw()
	if _mt >= 60.0:
		min_fps.append(_mn / _mt)
		min_nodes.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if min_fps.size() > 240:
			min_fps.pop_front()
			min_nodes.pop_front()
		_mn = 0
		_mt = 0.0


## Saniyede bir: halkadaki son kare sürelerinden orta / %95 / %99
func _percentiles() -> void:
	if _ft_cnt <= 0:
		return
	var a := _ft.slice(0, _ft_cnt)
	a.sort()
	p50 = a[int((_ft_cnt - 1) * 0.5)]
	p95 = a[int((_ft_cnt - 1) * 0.95)]
	p99 = a[int((_ft_cnt - 1) * 0.99)]


func _count_people() -> void:
	people_near = 0
	people_all = 0
	people_anim = 0
	if Game.player == null:
		return
	var pp = Game.player.global_position
	for f in _people():
		people_all += 1
		if f.global_position.distance_squared_to(pp) < 70.0 * 70.0:
			people_near += 1
		var m = f.get("model")
		if m != null and is_instance_valid(m) and m.get("anim") != null and m.anim.is_playing() and m.anim.process_mode != Node.PROCESS_MODE_DISABLED:
			people_anim += 1


func _col(f: float) -> Color:
	return LazyFx.g("UI").GOOD if f >= 50.0 else (Color(1.0, 0.85, 0.35) if f >= 35.0 else LazyFx.g("UI").BAD)


func _col_ms(ms: float) -> Color:
	return LazyFx.g("UI").GOOD if ms <= 20.0 else (Color(1.0, 0.85, 0.35) if ms <= 33.4 else LazyFx.g("UI").BAD)


func _txt(p: Vector2, s: String, size := 15, col = LazyFx.g("UI").TEXT, bold := false) -> void:
	draw_string(LazyFx.g("UI").font(bold), p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _graph(r: Rect2, data: Array, top: float, title: String, over: Array = []) -> void:
	draw_rect(r, Color(0, 0, 0, 0.35))
	for mark in [30.0, 60.0, 120.0]:
		if mark <= top:
			var y = r.end.y - r.size.y * mark / top
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(1, 1, 1, 0.16), 1.0)
			_txt(Vector2(r.end.x - 26, y - 3), "%d" % int(mark), 11, Color(1, 1, 1, 0.5))
	_txt(r.position + Vector2(6, 14), title, 12, Color(1, 1, 1, 0.6))
	if data.size() < 2:
		return
	# üstüne binen çizgi (düğüm sayısı): kendi en küçük-en büyüğüne göre, soluk mavi
	if over.size() == data.size():
		var lo = float(over.min())
		var hi = maxf(float(over.max()), lo + 1.0)
		var pts2 := PackedVector2Array()
		for i in over.size():
			pts2.append(Vector2(r.position.x + r.size.x * i / float(over.size() - 1), r.end.y - 4.0 - (r.size.y - 22.0) * (float(over[i]) - lo) / (hi - lo)))
		draw_polyline(pts2, Color(0.45, 0.7, 1.0, 0.75), 1.5, true)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in data.size():
		var f = float(data[i])
		pts.append(Vector2(r.position.x + r.size.x * i / float(data.size() - 1), r.end.y - r.size.y * clampf(f / top, 0.0, 1.0)))
		cols.append(_col(f))
	draw_polyline_colors(pts, cols, 2.0, true)


## Etkin kare sınırı: FPS sınırı ile (dikey eşitleme açıksa) ekran tazelemesinin küçüğü; 0 = sınırsız
func _eff_cap(vs: bool, hz: int) -> int:
	var cap := Engine.max_fps
	if vs and hz > 0:
		cap = hz if cap <= 0 else mini(cap, hz)
	return cap


func _draw() -> void:
	var w = 470.0
	var h = 740.0
	var x0 = 18.0
	var y0 = minf(176.0, get_viewport_rect().size.y - h - 8.0)
	draw_rect(Rect2(x0, y0, w, h), LazyFx.g("UI").PANEL)
	draw_rect(Rect2(x0, y0, w, h), Color(LazyFx.g("UI").ACCENT, 0.5), false, 1.5)
	var x = x0 + 16.0
	var y = y0 + 26.0
	_txt(Vector2(x, y), "PERFORMANS", 14, LazyFx.g("UI").ACCENT, true)
	_txt(Vector2(x0 + w - 186, y), "F3 kapat · F4 deneme · F5 sınır", 11, Color(1, 1, 1, 0.5))
	y += 50.0
	_txt(Vector2(x, y), "%d" % int(round(cur)), 46, _col(cur), true)
	_txt(Vector2(x + 96, y - 20), "FPS", 16, Color(1, 1, 1, 0.7), true)
	var lo = float(sec_fps.min()) if not sec_fps.is_empty() else 0.0
	var avg = 0.0
	for f in sec_fps:
		avg += float(f)
	avg = avg / maxf(sec_fps.size(), 1)
	_txt(Vector2(x + 150, y - 24), "son 2 dk ortalama  %d" % int(round(avg)), 14)
	_txt(Vector2(x + 150, y - 5), "son 2 dk en düşük saniye  %d" % int(round(lo)), 14, _col(lo))
	y += 18.0
	var vs = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	var hz := int(round(DisplayServer.screen_get_refresh_rate()))
	var cap := _eff_cap(vs, hz)
	_txt(Vector2(x, y), "oturum ortalaması %d FPS · süre %d dk (duraklatma hariç)" % [int(round(_all_n / maxf(_all_t, 0.001))), int(_all_t / 60.0)], 12, Color(1, 1, 1, 0.65))
	y += 16.0
	_txt(Vector2(x, y), "VSync %s · ekran %d Hz · FPS sınırı %s · fizik %d Hz%s" % ["açık" if vs else "kapalı", hz,
		("%d" % cap) if cap > 0 else "yok", Engine.physics_ticks_per_second, "  (F5 deneme)" if Game.perf_uncap else ""], 12, Color(1, 1, 1, 0.65))
	y += 18.0
	_txt(Vector2(x, y), "kare (son %d): orta %.1f · %%95 %.1f · %%99 %.1f ms" % [_ft_cnt, p50, p95, p99], 13, _col_ms(p99))
	y += 17.0
	_txt(Vector2(x, y), "en kötü kare %.0f ms · >33 ms: %d · >50 ms: %d  (%d sn)" % [_ft_worst, _ft_33, _ft_50, int(_ft_t)], 13, _col_ms(_ft_worst))
	y += 12.0
	var top = 75.0 if cap > 0 and cap <= 60 else (clampf(cap * 1.25, 90.0, 300.0) if cap > 0 else 150.0)
	_graph(Rect2(x, y, w - 32, 92), sec_fps, top, "son 2 dakika")
	y += 100.0
	_graph(Rect2(x, y, w - 32, 92), min_fps, top, "tüm oturum (dakikalık) · mavi: sahnedeki düğüm sayısı", min_nodes)
	y += 116.0
	_txt(Vector2(x, y), "SAHNE", 12, LazyFx.g("UI").ACCENT, true)
	y += 20.0
	var nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var mem = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var vp := _vp()
	var sm := int(vp.scaling_3d_mode)
	var rows = [
		["Kişi (70 m içinde / toplam)", "%d / %d" % [people_near, people_all], ""],
		["Animasyonu işleyen kişi", "%d" % people_anim, ""],
		["Düğüm", "%d" % nodes, "%+d" % (nodes - maxi(base_nodes, 0))],
		["Yetim düğüm", "%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), ""],
		["Bellek", "%d MB" % int(mem), "%+d MB" % int(mem - base_mem)],
		["Ekran belleği", "%d MB" % int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), ""],
		["Çizilen nesne", "%d" % int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)), ""],
		["Çizim çağrısı", "%d" % int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), ""],
		["Çizilen üçgen", "%.1f milyon" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6), ""],
		["3B çözünürlük ölçeği", "%.2f · %s" % [vp.scaling_3d_scale, SCALE_MODES[sm] if sm >= 0 and sm < SCALE_MODES.size() else str(sm)], ""],
	]
	for rw in rows:
		_txt(Vector2(x, y), rw[0], 13, Color(1, 1, 1, 0.75))
		_txt(Vector2(x + 220, y), rw[1], 13)
		if rw[2] != "":
			_txt(Vector2(x + 310, y), rw[2] + "  (açılıştan beri)", 11, Color(0.45, 0.7, 1.0))
		y += 18.0
	y += 12.0
	_txt(Vector2(x, y), "DENEME (F4): şunu kapatınca FPS kaç oluyor", 12, LazyFx.g("UI").ACCENT, true)
	y += 20.0
	var base = float(test_fps["normal"][0]) if test_fps.has("normal") else 0.0
	for i in TESTS.size():
		var name = TESTS[i]
		var on = i == test_i
		_txt(Vector2(x, y), ("▶ " if on else "   ") + name, 13, LazyFx.g("UI").TEXT if on else Color(1, 1, 1, 0.6), on)
		if test_fps.has(name):
			var f = float(test_fps[name][0])
			_txt(Vector2(x + 180, y), "%d FPS" % int(round(f)), 13, _col(f))
			_txt(Vector2(x + 250, y), "en kötü %d ms" % int(round(float(test_fps[name][1]))), 11, _col_ms(float(test_fps[name][1])))
			if i > 0 and base > 0.0:
				_txt(Vector2(x + 370, y), "%+d" % int(round(f - base)), 13, LazyFx.g("UI").GOOD if f - base >= 3.0 else Color(1, 1, 1, 0.5))
		y += 18.0

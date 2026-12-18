extends Node
## Global oyun durumu (autoload "Game"): dünya verisi, arazi sorguları, ayarlar, profil, kayıt.

const SAVE_DIR := "user://kayitlar"
const SETTINGS_PATH := "user://ayarlar.cfg"

var world_info: Dictionary = {}
var heights: PackedFloat32Array
var hw: int = 0
var hh: int = 0
var x0: float = 0.0
var y1: float = 0.0
var res: float = 4.0
var height_tex: ImageTexture
var albedo_tex: Texture2D
var biome_img: Image

var settings := {
	"sens": 1.0, "ui_scale": 1.0, "fov": 70.0, "music": 0.5, "sfx": 0.8, "view": 1.0, "fullscreen": false, "display": "", "win_mode": "", "resolution": "",
	"shadows": true, "outline": false, "dreamy": false, "dark_night": false, "atmosphere_quality": 1, "blood": true, "invert_y": false, "show_fps": false, "quality": 2,
	"vsync": true, "max_fps": 60, "frame_v": 1,   # dikey eşitleme, FPS sınırı (0: sınırsız; 2026-12-02 varsayılan 60: kart boşuna 144 çizip ısınıyordu)
	"master": 1.0,   # ana ses düzeyi (müzik ve efektlerin üstünde)
	"ui_vol": 1.0, "bg_mute": false,   # arayüz tık sesleri; pencere arka plandayken sessiz
	"save_dir": "",   # 2026-12-04: kayıt klasörü (boş = AppData; C dolu oyuncu için başka sürücü seçilebilir)
	"autosave": 10, "shake": 2,   # otomatik kayıt (dakika, 0: kapalı); kamera sarsıntısı (0 kapalı, 1 az, 2 normal)
	"lang": "",   # arayüz dili: "tr" / "en" ("": bilgisayarın diline göre)
	# ayrıntılı grafik (kalite ön ayarı bunları birlikte kurar; tek tek de değişir)
	"look": 2,   # görünüm sürümü: 2 = yumuşak filtre kapalı + hafif doygun renk (eski kayıtlarda bir kez uygulanır)
	"aa": 2, "ssao": true, "res_scale": 1.0, "upscale": 0, "up_mode": 2, "grass": 3, "crowd": 2, "potato": false,
	"render_thread": false,   # çok çekirdekli çizim (override.cfg); listede olmazsa açılışta okunmuyor, ilk kayıtta ayar kendini kapatıyordu
	"render_driver": "vulkan",   # Windows çizim sürücüsü: vulkan / d3d12 (override.cfg, yeniden başlatınca)
	"auto_q_616": false,         # ekran kartına göre kademe önerisi bir kez yapıldı mı
	"drv_fix_616": false,        # eski çökme korumasının DX12'ye attığı oyuncu bir kez Vulkan'a döndürüldü mü
}
var profile: Dictionary = {}
var paused := false
var ui_open := false
var player: Node3D = null
var world: Node3D = null
var hud: Node = null
var build_tag := "dev"
var version := "0.2.0"


## Oyun saati (sn): duraklatmada/menüde durur. Düşman bekleme süreleri gerçek saatle tutuluyordu: menüden dönünce
## düşmanın jutsuları hazır oluyordu (oyuncununki donarken). Bekleme süreleri bununla tutulur.
var clock := 0.0


func now() -> float:
	return clock


var _autosave_t := 0.0


## Kalabalık savaş (2026-11-27): 14+ dövüşçü uyanıkken kare hızı 45'in altına inerse oyun mantığı saniyede 60 yerine 30 adım
## işler (her adım iki katı süreyle: hızlar, bekleme süreleri, hasar aynı). Düşük kare hızında her çizilen kareye 3 mantık
## adımı düşüyordu; yükün üçte biri buydu. Kalabalık dağılınca ya da kare hızı 57'yi geçince 60'a döner.
## Modelin iş parçacığı grubunu ana iş parçacığında değiştirir (CharacterModel._thr_update çağırır)
func model_thread(m: Node, on: bool) -> void:
	if not is_instance_valid(m):
		return
	if on and model_thread_scan(m):
		return
	m._thr_apply(on)


## Modelin altında KENDİ betiğiyle işleyen bir düğüm varsa (betikli silah, bedene iliştirilen efekt...) o model iş parçacığına
## alınmaz, ana iş parçacığında kalır: böyle düğümler sahnedeki başka düğümlere dokunabilir, model de onlara dokunur.
## İskelet katmanları (duruş, silah tutuşu, sarkan parçalar) ve göz izi (kendini ana iş parçacığına alır) sayılmaz.
## true = model engellendi.
func model_thread_scan(m: Node) -> bool:
	if not is_instance_valid(m):
		return false
	for ch in m.find_children("*", "", true, false):
		if ch.get_script() != null and not (ch is SkeletonModifier3D) and not (ch is EyeTrail) and (ch.has_method("_process") or ch.has_method("_physics_process")):   # işlemesi o an kapalı olsa da sayılır (silah çekilince açılıyor)
			m._thr_block = true
			m._thr_on = false
			m._thr_apply(false)
			_thr_watch(ch, m)
			return true
	return false


## Engelleyen betikli düğüm modelden çıkınca model yeniden taranır: başka engelleyen yoksa engel kalkar (eskiden yalnız model
## yeniden kurulunca kalkıyordu; efekt bitse de model ana iş parçacığında kalıyordu). İş parçacığına geçişi yine _thr_update
## ister ve model_thread geçişten önce bir kez daha tarar: güvensiz model iş parçacığına alınmaz.
func _thr_watch(ch: Node, m: Node) -> void:
	if ch.has_meta("_thr_w"):
		return
	ch.set_meta("_thr_w", true)
	ch.tree_exited.connect(_thr_blocker_gone.bind(ch.get_instance_id(), weakref(m)), CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _thr_blocker_gone(cid: int, wm: WeakRef) -> void:
	var ch = instance_from_id(cid)   # silinmiş olabilir
	if ch != null and is_instance_valid(ch):
		ch.remove_meta("_thr_w")   # yeniden eklenirse yeniden izlenir
	var m = wm.get_ref()
	if m == null or not is_instance_valid(m) or not m._thr_block or not m.is_inside_tree():
		return
	m._thr_block = false
	model_thread_scan(m)   # başka engelleyen varsa engel geri gelir (ve o düğüm izlenir)


## İş parçacığındaki modellerin silah yerleştirmesi (görünürlük, kın-el geçişi, zincir / ip, efekt) her kare burada, ana iş
## parçacığında çalışır: motor bu işleri iş parçacığından yaptırmaz. Model grupları ana gruptan ÖNCE işlendiği için o an boştalar.
var thr_models: Array = []
func thr_tick(dt: float) -> void:
	var i := thr_models.size() - 1
	while i >= 0:
		var m = thr_models[i]
		if not is_instance_valid(m) or not m._thr_live:
			thr_models.remove_at(i)
		elif m.is_inside_tree() and m.can_process():
			m._weapon_thr(dt)   # uzak model kendi adım karesinde (ana iş parçacığındaki modelle aynı kademe)
		i -= 1


## Sahneye KENDİ betiğiyle işleyen bir düğüm girdiğinde: iş parçacığındaki bir modelin altına girdiyse o model hemen ana iş
## parçacığına alınır (betikli silah düzeneği ilk saldırıda iliştiriliyor; taramayı beklerse bir-iki saniye iş parçacığında işliyordu).
func _thr_node_added(n: Node) -> void:
	if thr_models.is_empty() or n.get_script() == null or n is SkeletonModifier3D or n is EyeTrail:
		return
	if not (n.has_method("_process") or n.has_method("_physics_process")):
		return
	var p := n.get_parent()
	var depth := 0
	while p != null and depth < 12:
		if p is CharacterModel:
			if p._thr_live or p._thr_on:
				p._thr_block = true
				p._thr_on = false
				p._thr_apply(false)
				_thr_watch(n, p)   # bu düğüm çıkınca engel yeniden değerlendirilir
			return
		p = p.get_parent()
		depth += 1


## Model iş parçacığından istenen işi ana iş parçacığında çalıştırır (yeni düğüm kurma, sahneye ekleme)
func run_main(c: Callable) -> void:
	if c.is_valid():
		c.call()


var _crowd_t := 0.0
func _crowd_rate(dt: float) -> void:
	_crowd_t -= dt
	if _crowd_t > 0.0:
		return
	_crowd_t = 0.5
	var fps := Engine.get_frames_per_second()
	var crowd: bool = Enemy._crowd_n >= 14 and Engine.get_physics_frames() - Enemy._crowd_pf < 30
	var cur := Engine.physics_ticks_per_second
	if cur == 60 and crowd and fps < 45.0:
		Engine.physics_ticks_per_second = 30
	elif cur == 30 and (not crowd or fps > 57.0):
		Engine.physics_ticks_per_second = 60
	# fizik ölüm sarmalı (2026-12-03, 60 kişi: kare başına 3-4 fizik adımı, fizik 73 ms/kare): kalabalıkta kare başına en çok 2 adım;
	# aşırı yükte oyun bir an yavaşlar ama donmaz. Kalabalık dağılınca motor varsayılanı (8)
	var steps := 2 if crowd else 8
	if Engine.max_physics_steps_per_frame != steps:
		Engine.max_physics_steps_per_frame = steps
	# efekt ışığı sınırı (2026-12-03, 60 kişi ölçümü: efekt ışıkları kapalıyken +%20 FPS — her hareketli model her ışıkla
	# eşleştiriliyor): kalabalıkta kameraya 15 m'den uzak efekt ışıkları aynı anda en çok FXL_MAX; yakındakiler ve oyuncununkiler hep yanar
	var cb := Callable(self, "_fxl_added")
	if crowd and not get_tree().node_added.is_connected(cb):
		get_tree().node_added.connect(cb)
	elif not crowd and get_tree().node_added.is_connected(cb):
		get_tree().node_added.disconnect(cb)
		_fxl.clear()
		_fxl_restore(FXL_MAX * 100)   # kalabalık dağıldı: bu sistemin kapattığı ışıklar geri yanar


const FXL_MAX := 8
var _fxl: Array = []   # açık uzak efekt ışıkları (weakref)
var _fxl_off: Array = []   # bu sistemin kapattığı ışıklar (weakref): yer açılınca / kalabalık bitince geri yanar


func _fxl_restore(n_free: int) -> void:
	for i in range(_fxl_off.size() - 1, -1, -1):
		if n_free <= 0:
			break
		var l = _fxl_off[i].get_ref()
		_fxl_off.remove_at(i)
		if l != null and is_instance_valid(l) and l.is_inside_tree():
			(l as Node3D).visible = true
			_fxl.append(weakref(l))
			n_free -= 1
func _fxl_added(n: Node) -> void:
	if not (n is OmniLight3D or n is SpotLight3D):
		return
	var cs := get_tree().current_scene
	var top: Node = n
	while top != null and top.get_parent() != cs:
		top = top.get_parent()
	if top == null or top == world or top == player:
		return   # dünya / köy / iç mekân ışığı ya da oyuncunun kendi efekti
	var sc = top.get_script()
	if sc != null and String(sc.resource_path).begins_with("res://scripts/world/"):
		return
	_fxl_check.call_deferred(weakref(n))   # konum ekledikten sonra veriliyor (put: önce add_child): kare sonunda bak


func _fxl_check(w: WeakRef) -> void:
	var n = w.get_ref()
	if n == null or not is_instance_valid(n) or not n.is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or not (n is Node3D) or cam.global_position.distance_squared_to((n as Node3D).global_position) < 225.0:
		return
	for i in range(_fxl.size() - 1, -1, -1):
		var l = _fxl[i].get_ref()
		if l == null or not is_instance_valid(l) or not l.is_inside_tree() or not l.visible:
			_fxl.remove_at(i)
	_fxl_restore(FXL_MAX - _fxl.size())   # sönen ışıklardan boşalan yere önce bekleyenler
	if _fxl.size() >= FXL_MAX:
		(n as Node3D).visible = false
		_fxl_off.append(weakref(n))
		return
	_fxl.append(weakref(n))


func _process(dt: float) -> void:
	_fps_tick()
	if not paused and not get_tree().paused:
		clock += dt
		thr_tick(dt)
		if player != null:
			LazyFx.warm_bg()
			HouseKit.warm_styles()
			if Engine.get_process_frames() % 10 == 0:
				CharacterModel.lod_rank_tick(get_tree())   # kalabalık savaşta yakın/orta/uzak sıra kademesi (kapalı: ölçülen kazanç yok)
			_crowd_rate(dt)
		# otomatik kayıt: yalnız oyun akarken (menüde / duraklatmada sayılmaz)
		var every := int(settings.get("autosave", 10))
		if every > 0 and player and not profile.is_empty():
			_autosave_t += dt
			if _autosave_t >= every * 60.0 and not _in_fight() and not _save_busy:   # dövüşte bekler, bitince kaydeder
				_autosave_t = 0.0
				var t0 := Time.get_ticks_usec()
				save_game_async(true)   # tek otomatik kayıt yolu: ayara bağlı, yazma iş parçacığında (ana akışta donma yok)
				last_save_ms = (Time.get_ticks_usec() - t0) / 1000.0


var last_save_ms := 0.0


## Oyuncunun dünyadaki yeri: Kamui boyutundayken (dünyanın 3000 m üstü) bıraktığı yer — uzaklık / bölge hesapları onu kullanır.
## Eskiden boyuta girip çıkınca baskındaki Kage ve köy ninjaları "600 m uzakta kaldı" diye siliniyordu.
func player_anchor() -> Vector3:
	if player == null:
		return Vector3.ZERO
	if has_meta("kamui_space"):
		var ks = load("res://scripts/world/kamui_space.gd").inst
		if ks != null and is_instance_valid(ks) and ks.player_in:
			return ks.ret_pos
	return player.global_position


## Son 15 saniyede hasar aldıysa dövüşte sayılır
func _in_fight() -> bool:
	for c in player.get_children():
		if c is PlayerCombat:
			return float(c.last_hit_t) < 15.0
	return false


## Görüş mesafesi değişince dünyadaki görünürlük sınırlarını yeniden ölçekle (dünya yeniden kurulmadan)
func rescale_view(old_v: float, new_v: float) -> void:
	if world == null or old_v <= 0.0:
		return
	var r := new_v / old_v
	# tek seferde tüm ağacı taramak Konoha'da ~75 ms takılmaydı: kare başına ~1.5 ms'lik dilimlerle tara.
	# Çocuk listesi düğüm ziyaret edilince alınır: tarama sürerken akışla eklenen parçalar (zaten yeni değerle kurulur) atlanır.
	var stack: Array = world.get_children()
	while not stack.is_empty():
		var t0 := Time.get_ticks_usec()
		while not stack.is_empty() and Time.get_ticks_usec() - t0 < 1500:
			var n = stack.pop_back()
			if not is_instance_valid(n):
				continue
			if n is GeometryInstance3D and n.visibility_range_end > 0.0:
				n.visibility_range_end *= r
				n.visibility_range_begin *= r
			stack.append_array(n.get_children())
		if not stack.is_empty():
			await get_tree().process_frame


## Pencere arka plana geçince sesi kapat (ayar açıksa), öne gelince geri aç
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and bool(settings.get("bg_mute", false)):
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		apply_audio()


func _exit_tree() -> void:
	_boot_ok()
	if world and is_instance_valid(world) and world.get("vegetation"):
		world.vegetation.finish_tasks()   # bitki iş parçacıkları oyun verisi silinmeden bitsin
	LazyFx.g("Lang").shutdown()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_thr_node_added)
	_load_build_info()
	load_settings()
	if _driver_guard():
		return
	if "--test=res://tests/test_gdcheck.gd" in OS.get_cmdline_user_args():
		return   # sözdizimi denetimi: dünya verisi gerekmez (~4 sn)
	_load_world()
	DirAccess.make_dir_recursive_absolute(save_dir())


## Eski sürücüde Vulkan çökmesi (2026-12-16 Discord: AMD Radeon tümleşik, Vulkan 1.2.196 — "Can't create buffer, VkResult -10",
## ekran kartı belleği 0 MB görünüyor, oyun açılışta kapanıyor). Açılış bir işaret bırakır; oyun 90 sn ayakta kalır ya da düzgün
## kapanırsa silinir. Önceki açılış Vulkan'da işaret silinmeden bittiyse VE önceki oturumun kaydında gerçek Vulkan hatası varsa
## exe'nin yanına DirectX 12 seçimi yazılır ve oyun kendini DirectX 12 ile yeniden başlatır. Yalnız bir kez. true: yeniden başlatılıyor.
## 0.612-0.615 koruması kaydı okumadan her erken kapanışı (yüklemede kapatma, Alt+F4) çökme sayıp oyuncuyu kalıcı DirectX 12'ye
## geçiriyordu; DirectX 12'de kaynak tablosu dolunca her çizim hata basıp oyun 1-5 FPS'e iniyordu. Bu oyuncular bir kez Vulkan'a döner.
const BOOT_GUARD := "user://boot_guard.cfg"
const DRV_FIX_KEY := "drv_fix_616"
func _driver_guard() -> bool:
	if not OS.has_feature("template") or OS.get_name() != "Windows":
		return false
	var drv := RenderingServer.get_current_rendering_driver_name()
	# seçici o an çalışan sürücüyü göstersin
	settings["render_driver"] = "d3d12" if drv == "d3d12" else "vulkan"
	var path := OS.get_executable_path().get_base_dir().path_join("override.cfg")
	if not bool(settings.get(DRV_FIX_KEY, false)):
		settings[DRV_FIX_KEY] = true
		if drv == "d3d12":
			return _restart_with_driver(path, "vulkan")
		_save_settings_now()
	var cf := ConfigFile.new()
	var crashed := cf.load(BOOT_GUARD) == OK and String(cf.get_value("boot", "driver", "")) == "vulkan" and drv == "vulkan" \
		and _prev_log_vulkan_crash()
	if crashed:
		var oc := ConfigFile.new()
		oc.load(path)
		if String(oc.get_value("rendering", "rendering_device/driver.windows", "")) != "d3d12":
			push_warning("Önceki açılış Vulkan'da çöktü: DirectX 12 ile yeniden başlatılıyor")
			return _restart_with_driver(path, "d3d12")
	cf = ConfigFile.new()
	cf.set_value("boot", "driver", drv)
	cf.save(BOOT_GUARD)
	get_tree().create_timer(90.0).timeout.connect(_boot_ok)
	return false


## exe'nin yanındaki override.cfg'ye sürücüyü yazar (vulkan = anahtarı siler), ayarları kaydeder, oyunu yeniden başlatır.
func _restart_with_driver(path: String, want: String) -> bool:
	var oc := ConfigFile.new()
	oc.load(path)
	if want == "d3d12":
		oc.set_value("rendering", "rendering_device/driver.windows", "d3d12")
	elif oc.has_section_key("rendering", "rendering_device/driver.windows"):
		oc.erase_section_key("rendering", "rendering_device/driver.windows")
	var ok: bool
	if oc.get_sections().is_empty() or (oc.get_sections().size() == 1 and oc.get_section_keys(oc.get_sections()[0]).is_empty()):
		ok = not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) == OK
	else:
		ok = oc.save(path) == OK
	if not ok:
		_save_settings_now()
		return false
	settings["render_driver"] = want
	_save_settings_now()
	if want == "vulkan":
		# Vulkan bu makinede gerçekten çöküyorsa koruma bir sonraki açılışta yakalasın
		var bc := ConfigFile.new()
		bc.set_value("boot", "driver", "vulkan")
		bc.save(BOOT_GUARD)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOT_GUARD))
	OS.create_process(OS.get_executable_path(), OS.get_cmdline_args())
	get_tree().quit()
	return true


func _save_settings_now() -> void:
	var sc := ConfigFile.new()
	for k in settings.keys():
		sc.set_value("ayarlar", k, settings[k])
	sc.save(SETTINGS_PATH)


## Önceki oturumun kaydı (logs/ içindeki en yeni yedek) gerçek bir Vulkan hatası içeriyor mu, ya da oyun daha açılmadan mı kesildi.
func _prev_log_vulkan_crash() -> bool:
	var dir := "user://logs"
	var best := ""
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("godot") and f.ends_with(".log") and f != "godot.log" and f > best:
			best = f
	if best == "":
		return false
	var t := FileAccess.get_file_as_string(dir.path_join(best))
	if t.find("Sürüm ") < 0:
		return true   # oyunun ilk satırına bile gelmeden kesildi
	for key in ["VkResult", "VK_ERROR", "vkCreate", "Vulkan device", "vulkan_context"]:
		if t.find(key) >= 0:
			return true
	return false


func _boot_ok() -> void:
	if FileAccess.file_exists(BOOT_GUARD):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOT_GUARD))


func _load_build_info() -> void:
	var f := FileAccess.open("res://data/build.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d:
			build_tag = d.get("build", "dev")
			version = d.get("version", version)


# ------------------------------------------------------------------ dünya verisi
## Dünya (v3, ~77 x 64 km): makro harita 32 m/piksel + deterministik ayrıntı gürültüsü + yüksek çözünürlüklü yamalar.
## terrain_height, shaders/world_height.gdshaderinc ile BİREBİR aynı formülü kullanır (çarpışma = görüntü).
const WORLD_VERSION := 3
var biome_bytes: PackedByteArray   # RGBA8 (R biyom, G kaba yol, B ıslak, A ayrıntı genliği)
var shape_bytes: PackedByteArray   # RGBA8 (R sırt, G mesa, B kum tepesi, A kaya çıkıntısı)
var biome_tex: ImageTexture
var shape_tex: ImageTexture
var detail_max := 26.0
var patches: Array = []            # {x0, z0, size, n, res, fade, data: PackedFloat32Array, tex}
var roads: Array = []              # {a, b, kind, pts: PackedVector2Array (harita x,y)}
var rivers: Array = []
var pois: Array = []
var _road_grid := {}               # Vector2i(256 m) -> [[yol idx, parça idx]]
const ROAD_CELL := 256.0
const ROAD_HALF := {"road": 5.0, "street": 6.0, "path": 2.0}


func _load_world() -> void:
	world_info = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/world.json"))
	# "Kızıl Bulut Sığınağı" kaldırıldı (2026-11-30 kullanıcı: "iki mağara yapmışsın, ışınlanıyorsun"): Akatsuki'nin tek yeri
	# mühürlü kayalı mağara (WorldAkatsuki.cave_pos, sınav orada); haritada, yer listesinde, dünyada ayrı taş kapı yok
	world_info["landmarks"] = (world_info["landmarks"] as Array).filter(func(l): return String(l.get("id", "")) != "hideout")
	var w: Dictionary = world_info["world"]
	hw = int(w["w"]); hh = int(w["h"])
	x0 = float(w["x0"]); y1 = float(w["y1"]); res = float(w["res"])
	detail_max = float(w.get("detail_max", 26.0))
	var bytes := FileAccess.get_file_as_bytes("res://data/world/height.bin")
	heights = bytes.to_float32_array()
	height_tex = ImageTexture.create_from_image(Image.create_from_data(hw, hh, false, Image.FORMAT_RF, bytes))
	albedo_tex = load("res://data/world/albedo.png")
	biome_img = (load("res://data/world/biome.png") as Texture2D).get_image()
	biome_img.convert(Image.FORMAT_RGBA8)
	biome_bytes = biome_img.get_data()
	biome_tex = ImageTexture.create_from_image(biome_img)
	var shape_img := (load("res://data/world/shape.png") as Texture2D).get_image()
	shape_img.convert(Image.FORMAT_RGBA8)
	shape_bytes = shape_img.get_data()
	shape_tex = ImageTexture.create_from_image(shape_img)
	for pd in world_info.get("patches", []):
		var pb := FileAccess.get_file_as_bytes("res://data/world/patch_%s.bin" % pd["id"])
		var n := int(pd["n"])
		patches.append({"id": pd["id"], "x0": float(pd["x0"]), "z0": -float(pd["y1"]), "size": float(pd["size"]), "n": n,
			"res": float(pd["res"]), "fade": float(pd["fade"]), "data": pb.to_float32_array(),
			"tex": ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, pb))})
	patches.append(_hozuki_patch())   # Hōzuki-jō gölü: arazi gerçekten göl yatağı gibi çöker (su ovanın altında, kıyı doğal)
	_default_gates()
	for rl in JSON.parse_string(FileAccess.get_file_as_string("res://data/world/roads.json")):
		var pts := PackedVector2Array()
		for q in rl["pts"]:
			pts.append(Vector2(q[0], q[1]))
		roads.append({"a": rl["a"], "b": rl["b"], "kind": rl["kind"], "pts": pts})
	_fix_village_roads()
	_hokage_stair_roads()
	_ravines_setup()   # Kannabi / Tenchi köprü yarıkları: arazi yaması + yol köprünün üstünden
	_hozuki_road()     # Kusa -> Hōzuki-jō (kaleyi Kusagakure yönetir)
	_extra_gate_streets()   # yolsuz ek kapılar (Suna güneybatı kanyonu): merkezden geçidin dışına cadde
	for ri in range(roads.size()):
		var pts: PackedVector2Array = roads[ri]["pts"]
		for si in range(pts.size() - 1):
			var a2 := pts[si]
			var b2 := pts[si + 1]
			var lo := Vector2(minf(a2.x, b2.x), minf(a2.y, b2.y)) - Vector2.ONE * 20.0
			var hi := Vector2(maxf(a2.x, b2.x), maxf(a2.y, b2.y)) + Vector2.ONE * 20.0
			for cx in range(floori(lo.x / ROAD_CELL), floori(hi.x / ROAD_CELL) + 1):
				for cy in range(floori(lo.y / ROAD_CELL), floori(hi.y / ROAD_CELL) + 1):
					var k := Vector2i(cx, cy)
					if not _road_grid.has(k):
						_road_grid[k] = []
					_road_grid[k].append([ri, si])
	rivers = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/rivers.json"))
	pois = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/pois.json"))
	patches.append(_taki_patch())   # Takigakure: dev ağacın kök adasını saran göl (yollar alçak set üstünden adaya geçer)
	patches.append(_tani_patch())   # Tanigakure: vadinin tabanı boyunca akan nehir yatağı (Nehirler Ülkesi)
	_nterr_sync()


## Godot dünya koordinatı -> harita (x doğu, y kuzey)
func to_map(p: Vector3) -> Vector2:
	return Vector2(p.x, -p.z)


## TANIGAKURE NEHRİ (Narutopedia: Nehirler Ülkesi'nin vadi köyü): vadinin ekseni (yerel n) boyunca, ana caddenin doğusunda (yerel
## x = TANI_RIVER_X) akan 14 m genişliğinde nehir yatağı; yol geçişlerinde set (köprü BuildSites.tani'de).
const TANI_RIVER_X := 16.0
const TANI_RIVER_HW := 7.0
var tani_water := 0.0
func _tani_patch() -> Dictionary:
	var v: Dictionary = village("tani")
	var c := from_map(Vector2(float(v["x"]), float(v["y"])))
	var L := float(v["r"]) * 1.6
	var size := L + 60.0
	var pres := 2.0
	var n := int(size / pres) + 2
	var px0 := c.x - size * 0.5
	var pz0 := c.z - size * 0.5
	var base := terrain_height(c.x, c.z)
	tani_water = base - 1.2
	var data := PackedFloat32Array()
	data.resize(n * n)
	for iz in n:
		for ix in n:
			var x := px0 + (ix + 0.5) * pres
			var z := pz0 + (iz + 0.5) * pres
			var h := terrain_height(x, z)
			var lx := x - c.x
			var ln := c.z - z
			var dx := absf(lx - TANI_RIVER_X)
			var along := 1.0 - smoothstep(L * 0.46, L * 0.5, absf(ln))
			if dx < TANI_RIVER_HW + 3.0 and along > 0.0:
				var bed := tani_water - lerpf(2.4, 0.6, smoothstep(TANI_RIVER_HW - 3.0, TANI_RIVER_HW, dx))
				if dx > TANI_RIVER_HW:
					bed = lerpf(tani_water + 0.2, h, smoothstep(TANI_RIVER_HW, TANI_RIVER_HW + 3.0, dx))
				h = lerpf(h, minf(h, bed), along)
				if road_dist(x, z) < 6.0:
					h = maxf(h, tani_water + 0.4)
			data[iz * n + ix] = h
	return {"id": "tani", "x0": px0, "z0": pz0, "size": size, "n": n, "res": pres, "fade": 8.0, "data": data,
		"tex": ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, data.to_byte_array()))}


## TAKIGAKURE GÖLÜ (ref refs/taki/Takigakure.png — anime: köy dev bir ağacın çevresine kurulu, ağaç gölün ortasındaki kök
## adasında; Narutopedia: "şelale mağaralarının çıkışı köyün ortasındaki büyük göle açılır"). Ada (TAKI_ISLAND) köy zemininde
## kalır; TAKI_ISLAND..TAKI_LAKE arası göl; köy yolları gölü alçak set üstünden geçer (üstüne ahşap güverte BuildSites.taki kurar).
const TAKI_LAKE := 205.0
const TAKI_ISLAND := 78.0
var taki_water := 0.0
func _taki_patch() -> Dictionary:
	var v: Dictionary = village("taki")
	var c := from_map(Vector2(float(v["x"]), float(v["y"])))
	var R := TAKI_LAKE
	var size := (R + 50.0) * 2.0
	var pres := 2.0
	var n := int(size / pres) + 2
	var px0 := c.x - size * 0.5
	var pz0 := c.z - size * 0.5
	var lo := 1e9
	for k in 48:
		var a := TAU * k / 48.0
		lo = minf(lo, terrain_height(c.x + cos(a) * (R + 6.0), c.z + sin(a) * (R + 6.0)))
	taki_water = lo - 1.0
	var data := PackedFloat32Array()
	data.resize(n * n)
	for iz in n:
		for ix in n:
			var x := px0 + (ix + 0.5) * pres
			var z := pz0 + (iz + 0.5) * pres
			var r := Vector2(x - c.x, z - c.z).length()
			var base := terrain_height(x, z)
			var h := base
			if r < TAKI_ISLAND:   # kök adası: kenara doğru suya iner
				h = lerpf(base, taki_water + 0.6, smoothstep(TAKI_ISLAND - 26.0, TAKI_ISLAND, r))
			elif r < R - 2.0:
				h = taki_water - lerpf(1.0, 5.0, minf(smoothstep(TAKI_ISLAND, TAKI_ISLAND + 30.0, r), smoothstep(R - 2.0, R - 32.0, r)))
			elif r < R + 2.0:
				h = lerpf(taki_water - 1.0, taki_water + 0.5, smoothstep(R - 2.0, R + 2.0, r))
			elif r < R + 30.0:
				h = lerpf(taki_water + 0.5, maxf(base, taki_water + 0.5), smoothstep(R + 2.0, R + 30.0, r))
			if r >= TAKI_ISLAND - 4.0 and r < R + 4.0 and road_dist(x, z) < 7.0:
				h = maxf(h, taki_water + 0.45)   # yol seti (güverte altında)
			data[iz * n + ix] = h
	return {"id": "taki", "x0": px0, "z0": pz0, "size": size, "n": n, "res": pres, "fade": 16.0, "data": data,
		"tex": ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, data.to_byte_array()))}


## Hōzuki-jō göl yatağı (4. arazi yaması, açılışta hesaplanır): gölün içi kıyıdan yumuşakça iner, ortası derin. Su yüzeyi
## kıyı halkasının en alçak zemininin 1.2 m altında (eskiden halkanın en YÜKSEK zemininin üstündeydi: su ovanın üstünde havada
## bir levha gibi duruyor, kıyı kayaları ve göl dibi havada kalıyordu — 2026-12-01 kullanıcı).
var hozuki_water := 0.0
## ÇİMEN ÜLKESİ KÖPRÜLERİ (2026-12-02 kullanıcı: "Kannabi Köprüsü, Tenchi Köprüsü bu bölgede, animedeki gibi getir"; ref
## refs/kusa/Kannabi_Bridge.PNG, Tenchi_Bridge.png): ana yolu dik kesen derin yarık (arazi yaması, dik duvar) + üstünde köprü
## (BuildSites -> KusaBridges). Yol noktaları köprü boyunca güverte yüksekliğinde ("ys"), yarık kısmı boyanmaz ("nopaint").
const RAVINE_DEF := [
	{"id": "kannabi_bridge", "name": "Kannabi Köprüsü", "road": ["kusa", "taki"], "f": 0.25, "hw": 26.0, "depth": 40.0, "len": 520.0, "arch": 0.0},
	{"id": "tenchi_bridge", "name": "Tenchi Köprüsü", "road": ["ame", "kusa"], "f": 0.5, "hw": 58.0, "depth": 60.0, "len": 700.0, "arch": 0.0},   # ep 39-41: çok geniş, düz tabanlı yarık, uzun düz ahşap köprü
]
var ravines: Array = []   # {id, name, c (harita), dir (yol yönü), hw, depth, len, y (güverte ucu), arch, seed}


func _ravines_setup() -> void:
	for d in RAVINE_DEF:
		var rd: Dictionary = {}
		for r0 in roads:
			if r0["kind"] == "road" and ((r0["a"] == d["road"][0] and r0["b"] == d["road"][1]) or (r0["a"] == d["road"][1] and r0["b"] == d["road"][0])):
				rd = r0
				break
		if rd.is_empty():
			continue
		var pts: PackedVector2Array = rd["pts"]
		var tot := 0.0
		for k in pts.size() - 1:
			tot += pts[k].distance_to(pts[k + 1])
		var want: float = tot * float(d["f"])
		var acc := 0.0
		var c := pts[0]
		var dir := Vector2.UP
		for k in pts.size() - 1:
			var sl := pts[k].distance_to(pts[k + 1])
			if acc + sl >= want:
				c = pts[k].lerp(pts[k + 1], (want - acc) / sl)
				dir = (pts[k + 1] - pts[k]).normalized()
				break
			acc += sl
		var hw: float = d["hw"]
		# güverte: iki kenarın yüksekliğinin büyüğü (alçak taraf köprü başı rampasıyla çıkar)
		var ha := terrain_height(c.x - dir.x * (hw + 14.0), -(c.y - dir.y * (hw + 14.0)))
		var hb := terrain_height(c.x + dir.x * (hw + 14.0), -(c.y + dir.y * (hw + 14.0)))
		var rv := {"id": d["id"], "name": d["name"], "c": c, "dir": dir, "hw": hw, "depth": float(d["depth"]), "len": float(d["len"]),
			"y": maxf(ha, hb) + 0.3, "ya": ha, "yb": hb, "arch": float(d["arch"]), "seed": float(absi(hash(String(d["id"]))) % 100) * 0.37}
		patches.append(_ravine_patch(rv))
		ravines.append(rv)
		_ravine_road(rd, rv)
		world_info["landmarks"].append({"id": d["id"], "name": d["name"], "x": c.x, "y": c.y, "r": float(d["len"]) * 0.5, "base": float(rv["y"])})


## Yarığın yüksekliği (harita noktası, taban yükseklik): yol yönünde (s) dik duvarlı, boyunca (t) dalgalı kenarlı, uçlarda sığlaşır
## Hōzuki-jō (Narutopedia: "Kusagakure'nin kontrolündeki büyük kale, suçlu hapishanesi"; Kusa kutuyu saklamak için yaptı):
## Kusa'dan kalenin köprüsünün kara ayağına yol + haritada / bölge adında "Hōzuki-jō"
func _hozuki_road() -> void:
	var H = load("res://scripts/world/hozuki_castle.gd")
	var v: Dictionary = village("kusa")
	if v.is_empty():
		return
	var c := Vector2(float(v["x"]), float(v["y"]))
	var s := Vector2(H.MAP.x, H.MAP.y - (H.LAKE_R + 30.0))   # köprünün kara ayağının önü (kalenin güneyi)
	var dir := (s - c).normalized()
	var rr := float(v["r"])
	# 2026-12-03: yol kalenin yönünde suru kapısız deliyordu -> köyün en yakın kapısından çıkar, surun 250 m dışından yay çizip kaleye iner
	var ang_t := rad_to_deg(atan2(dir.x, dir.y))
	var ga := ang_t
	var bd := 1e9
	for g in v.get("gates", []):
		var dd := absf(fposmod(ang_t - float(g) + 180.0, 360.0) - 180.0)
		if dd < bd:
			bd = dd
			ga = float(g)
	var pol = func(ang: float, rad: float) -> Vector2:
		return c + Vector2(sin(deg_to_rad(ang)), cos(deg_to_rad(ang))) * rad
	var pts := PackedVector2Array([pol.call(ga, rr * 0.3), pol.call(ga, rr), pol.call(ga, rr + 250.0)])
	var dang := fposmod(ang_t - ga + 180.0, 360.0) - 180.0
	var steps := int(absf(dang) / 12.0)
	for st in range(1, steps + 1):
		pts.append(pol.call(ga + dang * st / float(steps + 1), rr + 250.0))
	var a0: Vector2 = pts[pts.size() - 1]
	var side := Vector2(-dir.y, dir.x)
	for k in range(1, 9):
		var t := float(k) / 8.0
		pts.append(a0.lerp(s, t) + side * sin(t * PI) * 90.0 * (0.0 if steps > 0 else 1.0))   # hafif kıvrım (dümdüz cetvel yol olmasın)
	roads.append({"a": "kusa", "b": "hozuki", "kind": "road", "pts": pts})
	world_info["landmarks"].append({"id": "hozuki", "name": "Hōzuki-jō", "x": H.MAP.x, "y": H.MAP.y, "r": float(H.LAKE_R) + 40.0, "base": terrain_height(H.MAP.x, -H.MAP.y)})


func ravine_h(rv: Dictionary, m: Vector2, base: float) -> float:
	var rel: Vector2 = m - (rv["c"] as Vector2)
	var dir: Vector2 = rv["dir"]
	var s := absf(rel.dot(dir))
	var t := rel.dot(Vector2(-dir.y, dir.x))
	var L: float = float(rv["len"]) * 0.5
	if absf(t) > L:
		return base
	var sd: float = rv["seed"]
	var edge: float = float(rv["hw"]) * (1.0 + 0.16 * sin(t * 0.031 + sd) + 0.08 * sin(t * 0.087 + sd * 2.0))
	if s > edge + 3.0:
		return base
	var taper := 1.0 - smoothstep(L - 110.0, L, absf(t))
	var wall := smoothstep(edge + 3.0, edge - 6.0, s)
	var inner := smoothstep(edge * 0.8, 0.0, s)
	var floor_h: float = minf(float(rv["ya"]), float(rv["yb"])) - float(rv["depth"]) + 3.0 * sin(t * 0.05 + sd) + 2.0 * sin(t * 0.13) - inner * 5.0
	floor_h = maxf(floor_h, 2.5)   # deniz seviyesinin altına inmesin (deniz yüzeyi yarığın dibinde su gibi görünüyordu)
	return lerpf(base, minf(base, floor_h), wall * taper)


func _ravine_patch(rv: Dictionary) -> Dictionary:
	var c: Vector2 = rv["c"]
	var size: float = float(rv["len"]) + 60.0
	var pres := 2.5
	var n := int(size / pres) + 2
	var px0: float = c.x - size * 0.5
	var pz0: float = -c.y - size * 0.5
	var data := PackedFloat32Array()
	data.resize(n * n)
	for iz in n:
		for ix in n:
			var x := px0 + (ix + 0.5) * pres
			var z := pz0 + (iz + 0.5) * pres
			data[iz * n + ix] = ravine_h(rv, Vector2(x, -z), terrain_height(x, z))
	return {"id": rv["id"], "x0": px0, "z0": pz0, "size": size, "n": n, "res": pres, "fade": 12.0, "data": data,
		"tex": ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, data.to_byte_array()))}


## Yol köprüden geçer: yarığı kesen parçaya köprü noktaları eklenir (güverte yüksekliği "ys"; yarık kısmı "nopaint")
func _ravine_road(rd: Dictionary, rv: Dictionary) -> void:
	var p: PackedVector2Array = rd["pts"]
	var c: Vector2 = rv["c"]
	var dir: Vector2 = rv["dir"]
	var span: float = float(rv["hw"]) + 16.0
	var best := -1
	var bd := 1e9
	for si in p.size() - 1:
		var ab := p[si + 1] - p[si]
		var tq := clampf((c - p[si]).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var dq := (p[si] + ab * tq).distance_to(c)
		if dq < bd:
			bd = dq
			best = si
	if best < 0:
		return
	var fwd: Vector2 = (p[best + 1] - p[best]).normalized()
	var sg := 1.0 if fwd.dot(dir) >= 0.0 else -1.0
	var ins := PackedVector2Array()
	var ys := []
	var N := 12
	for k in N + 1:
		var u := -span + 2.0 * span * k / N
		ins.append(c + dir * u * sg)
		var tt := float(k) / N
		ys.append(float(rv["y"]) + float(rv["arch"]) * sin(PI * tt))
	var np := PackedVector2Array()
	var nys := []
	var old_ys: Array = rd.get("ys", [])
	var old_nop: Dictionary = rd.get("nopaint", {})
	var nop := {}
	# köprüye en yakın parçanın ucunda önceki / sonraki noktalar köprü boyunun dışında kalmalı
	for k in best + 1:
		if p[k].distance_to(c) < span:
			continue
		if old_nop.has(k):
			nop[np.size()] = true
		np.append(p[k]); nys.append(old_ys[k] if k < old_ys.size() else NAN)
	var s0 := np.size()
	np.append_array(ins); nys.append_array(ys)
	for k in range(best + 1, p.size()):
		if p[k].distance_to(c) < span:
			continue
		if old_nop.has(k):
			nop[np.size()] = true
		np.append(p[k]); nys.append(old_ys[k] if k < old_ys.size() else NAN)
	for k in range(s0, s0 + ins.size() - 1):
		nop[k] = true   # köprü: arazide yol boyanmaz (yarık duvarına / güverte altına toprak yol çizilmesin)
	rd["pts"] = np
	rd["ys"] = nys
	rd["nopaint"] = nop


func _hozuki_patch() -> Dictionary:
	var H = load("res://scripts/world/hozuki_castle.gd")
	var c := from_map(H.MAP)
	var R: float = H.LAKE_R
	var size := (R + 60.0) * 2.0
	var pres := 2.0
	var n := int(size / pres) + 2
	var px0 := c.x - size * 0.5
	var pz0 := c.z - size * 0.5
	var lo := 1e9
	for k in 48:
		var a := TAU * k / 48.0
		lo = minf(lo, terrain_height(c.x + cos(a) * (R + 6.0), c.z + sin(a) * (R + 6.0)))
	hozuki_water = lo - 1.2
	var data := PackedFloat32Array()
	data.resize(n * n)
	for iz in n:
		for ix in n:
			var x := px0 + (ix + 0.5) * pres
			var z := pz0 + (iz + 0.5) * pres
			var r := Vector2(x - c.x, z - c.z).length()
			var base := terrain_height(x, z)
			var h := base
			if r < R - 2.0:
				h = hozuki_water - lerpf(1.2, 6.0, smoothstep(R - 2.0, R - 32.0, r))
			elif r < R + 2.0:   # kıyı seti: suyun kenarı zeminle kesişir (su levhasının kenarı havada görünmesin)
				h = lerpf(hozuki_water - 1.2, hozuki_water + 0.5, smoothstep(R - 2.0, R + 2.0, r))
			elif r < R + 26.0:
				h = lerpf(hozuki_water + 0.5, maxf(base, hozuki_water + 0.5), smoothstep(R + 2.0, R + 26.0, r))
			data[iz * n + ix] = h
	return {"id": "hozuki", "x0": px0, "z0": pz0, "size": size, "n": n, "res": pres, "fade": 16.0, "data": data,
		"tex": ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, data.to_byte_array()))}


func from_map(m: Vector2, h: float = NAN) -> Vector3:
	var y := terrain_height(m.x, -m.y) if is_nan(h) else h
	return Vector3(m.x, y, -m.y)


# --- shader ile aynı deterministik gürültü (32 bit tamsayı hash)
static func _wh_hash(px: int, pz: int, seed: int) -> int:
	var h := ((px & 0xFFFFFFFF) * 374761393 + (pz & 0xFFFFFFFF) * 668265263 + seed * 2246822519) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return h ^ (h >> 16)


static func _wh_lat(px: int, pz: int, seed: int) -> float:
	return float(_wh_hash(px, pz, seed) & 16777215) / 16777215.0


static func _wh_vn(x: float, z: float, seed: int) -> float:
	var ix := floori(x)
	var iz := floori(z)
	var fx := x - ix
	var fz := z - iz
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uz := fz * fz * (3.0 - 2.0 * fz)
	var a := lerpf(_wh_lat(ix, iz, seed), _wh_lat(ix + 1, iz, seed), ux)
	var b := lerpf(_wh_lat(ix, iz + 1, seed), _wh_lat(ix + 1, iz + 1, seed), ux)
	return lerpf(a, b, uz)


static func _terrace(h: float, step_h: float, edge: float) -> float:
	var k := h / step_h
	var f := clampf((k - floor(k) - edge) / (1.0 - edge), 0.0, 1.0)
	f = f * f * (3.0 - 2.0 * f)
	return (floor(k) + f) * step_h


## Makro bilinear hücresi: [i00, tx, tz] (shader wh_bilin ile aynı: kenarda kenetlenir)
func _macro_cell(x: float, z: float) -> Array:
	var fx := (x - x0) / res - 0.5
	var fz := (z + y1) / res - 0.5
	var fix := floori(fx)
	var fiz := floori(fz)
	var ix := clampi(fix, 0, hw - 2)
	var iz := clampi(fiz, 0, hh - 2)
	return [iz * hw + ix, clampf(fx - fix, 0.0, 1.0), clampf(fz - fiz, 0.0, 1.0)]


func _bytes_bilin(b: PackedByteArray, i: int, ch: int, tx: float, tz: float) -> float:
	var a := lerpf(b[i * 4 + ch], b[(i + 1) * 4 + ch], tx)
	var c := lerpf(b[(i + hw) * 4 + ch], b[(i + hw + 1) * 4 + ch], tx)
	return lerpf(a, c, tz) / 255.0


## C++ arazi (native/ CwTerrain, terrain_height ile birebir; eşdeğerlik tests/dbg_terrain_cmp.gd). Yoksa (Android) betik yolu.
var _nterr: RefCounted = null
var _nterr_pc := -1
func _nterr_sync() -> void:
	if not ClassDB.class_exists("CwTerrain") or OS.get_environment("CW_NONATIVE") != "" or hw < 2:
		_nterr = null
		return
	var t: RefCounted = ClassDB.instantiate("CwTerrain")
	t.setup(heights, hw, hh, x0, y1, res, biome_bytes, shape_bytes, detail_max)
	t.set_patches(patches)
	_nterr_pc = patches.size()
	_nterr = t


## Arazi yüksekliği (x, z Godot dünya koordinatı)
func terrain_height(x: float, z: float) -> float:
	if _nterr != null and _nterr_pc == patches.size():
		return _nterr.height(x, z)
	return terrain_height_gd(x, z)


func terrain_height_gd(x: float, z: float) -> float:
	var c := _macro_cell(x, z)
	var i: int = c[0]
	var tx: float = c[1]
	var tz: float = c[2]
	var h := lerpf(lerpf(heights[i], heights[i + 1], tx), lerpf(heights[i + hw], heights[i + hw + 1], tx), tz)
	var amp := _bytes_bilin(biome_bytes, i, 3, tx, tz)
	if amp > 0.002:
		var sr := _bytes_bilin(shape_bytes, i, 0, tx, tz)
		var f := _wh_vn(x / 300.0, z / 300.0, 1) * 0.5 + _wh_vn(x / 150.0, z / 150.0, 2) * 0.3 + _wh_vn(x / 70.0, z / 70.0, 3) * 0.2
		var r1 := 1.0 - absf(_wh_vn(x / 520.0, z / 520.0, 4) * 2.0 - 1.0)
		var r2 := 1.0 - absf(_wh_vn(x / 230.0, z / 230.0, 5) * 2.0 - 1.0)
		var fine := _wh_vn(x / 24.0, z / 24.0, 6)
		var d := (f - 0.5) + sr * ((r1 * r1 * 0.7 + r2 * r2 * 0.3) - 0.45) * 1.6 + (fine - 0.5) * 0.08
		h += d * amp * detail_max
		var gate := clampf(amp * 5.0, 0.0, 1.0)
		var mesa := _bytes_bilin(shape_bytes, i, 1, tx, tz) * gate
		if mesa > 0.004:
			h = lerpf(h, _terrace(h + 6.0, 22.0, 0.8), mesa)
		var outc := _bytes_bilin(shape_bytes, i, 3, tx, tz) * gate
		if outc > 0.004:
			h = lerpf(h, _terrace(h, 14.0, 0.75) + 10.0, outc)
		var dune := _bytes_bilin(shape_bytes, i, 2, tx, tz) * gate
		if dune > 0.004:
			h += dune * pow(absf(sin((x * 0.9 - z * 0.4) / 38.0 + _wh_vn(x / 300.0, z / 300.0, 7) * 6.0)), 1.5) * 12.0
	for pt in patches:
		var lx: float = x - pt["x0"]
		var lz: float = z - pt["z0"]
		var sz: float = pt["size"]
		if lx < 0.0 or lz < 0.0 or lx > sz or lz > sz:
			continue
		var n: int = pt["n"]
		var pr: float = pt["res"]
		var pfx := lx / pr - 0.5
		var pfz := lz / pr - 0.5
		var pix := clampi(floori(pfx), 0, n - 2)
		var piz := clampi(floori(pfz), 0, n - 2)
		var ptx := clampf(pfx - floori(pfx), 0.0, 1.0)
		var ptz := clampf(pfz - floori(pfz), 0.0, 1.0)
		var dat: PackedFloat32Array = pt["data"]
		var j := piz * n + pix
		var v := lerpf(lerpf(dat[j], dat[j + 1], ptx), lerpf(dat[j + n], dat[j + n + 1], ptx), ptz)
		var e := minf(minf(lx, lz), minf(sz - lx, sz - lz))
		var wgt := clampf(e / float(pt["fade"]), 0.0, 1.0)
		wgt = wgt * wgt * (3.0 - 2.0 * wgt)
		h = lerpf(h, v, wgt)
	return h


func terrain_normal(x: float, z: float) -> Vector3:
	var e := 1.5
	var hx := terrain_height(x + e, z) - terrain_height(x - e, z)
	var hz := terrain_height(x, z + e) - terrain_height(x, z - e)
	return Vector3(-hx, 2.0 * e, -hz).normalized()


## Yürünebilir zemin: deniz/nehir yüzeyi (y=0) ve kayıtlı su yüzeyleri (gölet, kanal, Sonun Vadisi) ninja için zemindir.
func ground_height(x: float, z: float, on_water := true) -> float:
	var h := terrain_height(x, z)
	if not on_water:
		return h
	return maxf(h, water_level(x, z, h))


# ------------------------------------------------------------------ su yüzeyleri
## Arazinin üstüne/altına konan su meshleri (köy göleti, kanal, şelale havuzu) burada kayıtlıdır; deniz/nehir y=0.
## Kayıt mesh'e bağlı: mesh silinince (yapı boşaltılınca) kayıt da düşer.
const WATER_CELL := 32.0
var _water_grid := {}   # Vector2i -> [[mesh, merkez(Vector2), yarı boyut(Vector2), yaw, y, oval]]
var water_list: Array = []   # aynı kayıtlar sırayla (köy pişirme önbelleği dilimler: VillageBake)


## Düz su yüzeyi kaydı: c dünya xz merkezi, size tam boyut, yaw (radyan, mesh rotation.y), y yüzey yüksekliği
func add_water(owner: Node, c: Vector2, size: Vector2, yaw: float, y: float, oval := false) -> void:
	var e = [owner, c, size * 0.5, yaw, y, oval]
	water_list.append(e)
	var r = size.length() * 0.5
	for i in range(floori((c.x - r) / WATER_CELL), floori((c.x + r) / WATER_CELL) + 1):
		for j in range(floori((c.y - r) / WATER_CELL), floori((c.y + r) / WATER_CELL) + 1):
			var k = Vector2i(i, j)
			if not _water_grid.has(k):
				_water_grid[k] = []
			_water_grid[k].append(e)


## PlaneMesh/QuadMesh-yatay mesh: global dönüşümünden kaydet (ölçek dahil)
func add_water_mesh(mi: MeshInstance3D, size: Vector2, oval := false) -> void:
	if not mi.is_inside_tree():
		mi.tree_entered.connect(add_water_mesh.bind(mi, size, oval), CONNECT_ONE_SHOT)
		return
	var t = mi.global_transform
	var sc = Vector2(t.basis.x.length(), t.basis.z.length())
	add_water(mi, Vector2(t.origin.x, t.origin.z), size * sc, mi.global_rotation.y, t.origin.y, oval)


## Bu noktadaki su yüzeyi: kayıtlı yüzey varsa onun y'si; yoksa arazi suyun altındaysa deniz (0); değilse -INF
func water_level(x: float, z: float, terr := NAN) -> float:
	var k = Vector2i(floori(x / WATER_CELL), floori(z / WATER_CELL))
	var best := -INF
	var lst = _water_grid.get(k)
	if lst:
		var i := 0
		while i < lst.size():
			var e = lst[i]
			if not is_instance_valid(e[0]):
				if OS.get_thread_caller_id() == OS.get_main_thread_id():
					lst.remove_at(i)   # ölü kayıt yalnız ana iş parçacığında ayıklanır (model iş parçacıkları da buradan zemin sorar)
				else:
					i += 1
				continue
			i += 1
			var d = Vector2(x, z) - e[1]
			d = d.rotated(e[3])
			var hs: Vector2 = e[2]
			var inside = (d.x / hs.x) * (d.x / hs.x) + (d.y / hs.y) * (d.y / hs.y) <= 1.0 if e[5] else absf(d.x) <= hs.x and absf(d.y) <= hs.y
			if inside:
				best = maxf(best, e[4])
	if is_nan(terr):
		terr = terrain_height(x, z)
	return maxf(best, 0.0) if terr < 0.0 else best   # deniz düzlemi (y=0) arazi suyun altındaysa her yeri kaplar


## Jutsu/efekt zemini: iç mekândayken (mağara, dükkân — dünyanın 1500 m üstünde) oda zemini, yoksa arazi.
## (Yer jutsuları mağarada 1500 m aşağıda patlıyordu.) Yalnız savaş/efekt kodu kullanır; NPC yürüyüşü ground_height ile kalır.
func jutsu_floor(x: float, z: float) -> float:
	var it = Interiors.inst
	if it and it.inside != "" and Vector2(x - it.origin.x, z - it.origin.z).length() < 160.0:   # Chūnin salonu 50 m'den büyük: uzak uçta araziye (1500 m aşağı) düşülüyordu
		return it.origin.y
	return ground_height(x, z)


## Noktanın ALTINDAKİ gerçek zemin (çatı, köprü, balkon, kaya dahil): nokta arazinin 0.6 m'den yukarısındaysa kendi yüksekliğinin
## biraz üstünden aşağı ışın atılır, ilk sağlam yüzey alınır. Eskiden jutsular yalnız arazi yüksekliğine oturuyordu: çatıdan atılan
## teknik çatının altındaki toprağa iniyordu. Yerdeki noktalarda eski hızlı hesap aynen kullanılır.
func jutsu_floor_at(p: Vector3) -> Vector3:
	var base := jutsu_floor(p.x, p.z)
	if not (p.y > base + 0.6) or world == null or not is_instance_valid(world):
		return Vector3(p.x, base, p.z)
	var space = world.get_world_3d().direct_space_state if world.is_inside_tree() else null
	if space == null:
		return Vector3(p.x, base, p.z)
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 2.0, p.z), Vector3(p.x, base - 0.5, p.z), 1)
	q.collide_with_areas = false
	for _i in 3:
		var h = space.intersect_ray(q)
		if h.is_empty():
			break
		var hc = h["collider"]
		var body_hit: bool = hc is CharacterBody3D   # karakterin kendi kapsülü zemin sayılmaz
		var up = hc
		for _k in 3:   # antrenman kuklası gibi dövüşçülerin gövdesi de zemin değil (yanık izi kuklanın tepesinde havada kalıyordu)
			if up == null or body_hit:
				break
			if up is Node and (up as Node).is_in_group("fighters"):
				body_hit = true
			up = (up as Node).get_parent() if up is Node else null
		if body_hit:
			q.exclude = q.exclude + [h["rid"]]
			continue
		return Vector3(p.x, maxf(float(h["position"].y), base), p.z)
	return Vector3(p.x, base, p.z)


## Adım sesi: zeminin ekranda boyandığı malzemeyle aynı (terrain.gdshader):
## yol / sokak her yerde toprak boyanır (taş köy 14 ve karlı köy 15 sokağı gri taş, kum köy/çöl kumlu);
## yol dışı: Konoha (11) ve yeşil biyomlar çimen, kar, kaya, kum, su kendi sesi. İç mekân tahta, in taş.
func step_sound(p: Vector3) -> String:
	var v = randi() % 3
	var it = Interiors.inst
	if it and it.inside != "":
		if it.inside in ["rogue_hideout", "akatsuki_cave", "lair_cave"]:
			return "step_cave"   # mağara: kayalık zemin + kısa yankı (eskiden sığınakta tahta sesi çalıyordu)
		return "step_stone%d" % v if it.inside.begins_with("lair_") or it.inside in ["snake_lab", "naka_shrine"] else "step_wood%d" % v
	if has_meta("kamui_space") and p.y > terrain_height(p.x, p.z) + 800.0:
		return "step_stone%d" % v   # Kamui boyutu: beton kütleler
	var b = biome_at(p.x, p.z)   # 1 kumsal, 3 çöl, 13 Suna | 2 orman, 4 yağmur, 6 pirinç, 7 çimen, 10 bataklık, 11 Konoha | 5 kaya, 9 dağ, 14 taş köy | 8 kar, 15 karlı köy
	var th = terrain_height(p.x, p.z)
	if p.y > th + 1.3 and p.y > water_level(p.x, p.z, th) + 0.8:   # çatı, köprü, balkon, dal: altındaki toprağın sesi değil
		if b in [5, 9, 13, 14, 15]:
			return "step_stone%d" % v
		# köy içinde yerden bir kat yukarısı = kiremit çatı: kuru seramik tıkırtısı (tahta sesi çatıda bidona basıyor gibiydi)
		if p.y > th + 2.6:
			var m := Vector2(p.x, -p.z)
			for vl in world_info["villages"]:
				if m.distance_squared_to(Vector2(vl["x"], vl["y"])) < pow(float(vl["r"]), 2.0):
					return "step_tile"
		return "step_wood%d" % v
	var wlv = water_level(p.x, p.z, th)
	if wlv > th + 0.02 and p.y > wlv + 0.12:   # su üstündeki köprü / iskele tabliyesi: şıpırtı değil taş / tahta (2026-11-27)
		return ("step_stone%d" % v) if b in [5, 9, 11, 13, 14, 15] else ("step_wood%d" % v)
	if wlv > th + 0.02:
		return "step_water"   # suyun içinde/üstünde yürüme: şıpırtı
	if road_at(p.x, p.z) > 0.3:
		if b in [14, 15]:
			return "step_stone%d" % v   # taş döşeli köy sokağı
		if b in [1, 3, 13]:
			return "step_sand"
		return "step_dirt%d" % v      # toprak yol / sokak (Konoha dahil)
	if b in [1, 3, 13]:
		return "step_sand"
	if b in [8, 15]:
		return "step_snow"
	if b in [5, 9, 14]:
		return "step_stone%d" % v
	if b in [2, 4, 6, 7, 10, 11]:
		return "step_grass%d" % v
	return "step_dirt%d" % v


var _foot_alt := false


## Islak zemin payı 0..1: yağmur (açıkta), bataklık, nehir kıyısı çamuru
func step_wetness(p: Vector3) -> float:
	var it = Interiors.inst
	if it and it.inside != "":
		return 0.0
	var b = biome_at(p.x, p.z)
	if b in [1, 3, 13, 8, 15]:
		return 0.0   # kum / kar kendi sesiyle
	var w = 0.0
	if world and world.env and world.env.weather == "yağmur" and world.env.overcast > 0.4:
		w = 0.55
	if b == 10:
		w = maxf(w, 0.7)   # bataklık
	if b in [5, 9, 14] or road_at(p.x, p.z, "street") > 0.3:
		return w   # taş / sokak: yalnız yağmurla ıslanır (nehir kıyısı çamuru burada çalmaz)
	if p.y > terrain_height(p.x, p.z) + 0.5:
		return w   # köprü / iskele / çatı: altındaki nehir kıyısının çamuru burada çalmaz (köprüden geçerken suda yürüme sesi geliyordu)
	return maxf(w, clampf((wet_at(p.x, p.z) - 0.55) * 1.6, 0.0, 0.6))


## Ayak sesi (oyuncu ve düşman ortak): zemin sesi + ıslak zeminde şıpırtı.
## Sol/sağ ayak hafif farklı tonda: aynı "tak tak" tekrarı kırılır.
func play_step(p: Vector3, pitch: float, vol: float) -> void:
	var n = step_sound(p)
	_foot_alt = not _foot_alt
	pitch *= 0.97 if _foot_alt else 1.03
	if n == "step_sand":
		vol *= 0.42   # kum dosyaları toprak/çimden ~5-8 dB yüksek (Suna'da aşırı gürdü)
	Sfx.play(n, p, pitch, vol)   # toprak / çim / taş / tahta: sıfırdan sentezlenmiş tek vuruşlu sesler (tools/sfx_steps.py)
	var wet = step_wetness(p)
	if wet > 0.05 and n != "step_water":
		Sfx.play("step_water", p, pitch * 1.1, vol * wet * 0.6)


func biome_at(x: float, z: float) -> int:
	var m := Vector2(x, -z)
	for v in world_info["villages"]:
		if m.distance_squared_to(Vector2(v["x"], v["y"])) < pow(float(v["r"]) * 0.95, 2.0):
			return int(v.get("ground", 11))
	var px := clampi(int((x - x0) / res), 0, hw - 1)
	var pz := clampi(int((z + y1) / res), 0, hh - 1)
	return int(biome_bytes[(pz * hw + px) * 4])


## Islaklık 0..1 (nehir kıyısı)
func wet_at(x: float, z: float) -> float:
	var c := _macro_cell(x, z)
	return _bytes_bilin(biome_bytes, c[0], 2, c[1], c[2])


## Yol: 1 = yolun ortası, 0 = yol dışı. kind: "" hepsi, "road" ya da "street"
func road_at(x: float, z: float, kind := "") -> float:
	var m := Vector2(x, -z)
	var lst = _road_grid.get(Vector2i(floori(m.x / ROAD_CELL), floori(m.y / ROAD_CELL)))
	if lst == null:
		return 0.0
	var best := 0.0
	for e in lst:
		var rl: Dictionary = roads[e[0]]
		if kind != "" and rl["kind"] != kind:
			continue
		var pts: PackedVector2Array = rl["pts"]
		var q := Geometry2D.get_closest_point_to_segment(m, pts[e[1]], pts[e[1] + 1])
		var half: float = ROAD_HALF.get(rl["kind"], 5.0)
		best = maxf(best, 1.0 - smoothstep(half * 0.7, half + 3.0, q.distance_to(m)))
	return best


## En yakın yol/cadde orta çizgisine uzaklık (m); yakında yol yoksa 1e9
func road_dist(x: float, z: float) -> float:
	var m := Vector2(x, -z)
	var lst = _road_grid.get(Vector2i(floori(m.x / ROAD_CELL), floori(m.y / ROAD_CELL)))
	if lst == null:
		return 1e9
	var best := 1e9
	for e in lst:
		var pts: PackedVector2Array = roads[e[0]]["pts"]
		best = minf(best, Geometry2D.get_closest_point_to_segment(m, pts[e[1]], pts[e[1] + 1]).distance_to(m))
	return best


## Yolun GÖRÜNEN kenarına uzaklık (negatif = yolun içinde). RoadMap şerit yarı genişliği (road 8, street 9, path 2.6)
## x 0.9: arazi gölgelendiricisinde toprak yolun görünen kenarı (kenar gürültüsü dahil)
func road_edge_dist(x: float, z: float) -> float:
	var m := Vector2(x, -z)
	var lst = _road_grid.get(Vector2i(floori(m.x / ROAD_CELL), floori(m.y / ROAD_CELL)))
	if lst == null:
		return 1e9
	var best := 1e9
	for e in lst:
		var rl: Dictionary = roads[e[0]]
		var pts: PackedVector2Array = rl["pts"]
		var half = {"road": 8.0, "street": 9.0, "path": 2.6}.get(rl["kind"], 8.0) * 0.9
		best = minf(best, Geometry2D.get_closest_point_to_segment(m, pts[e[1]], pts[e[1] + 1]).distance_to(m) - half)
	return best


## Merkez çevresindeki yol parçaları: [Vector2i(yol idx, parça idx)]
func road_segments_near(m: Vector2, radius: float) -> Array:
	var out := {}
	for cx in range(floori((m.x - radius) / ROAD_CELL), floori((m.x + radius) / ROAD_CELL) + 1):
		for cy in range(floori((m.y - radius) / ROAD_CELL), floori((m.y + radius) / ROAD_CELL) + 1):
			for e in _road_grid.get(Vector2i(cx, cy), []):
				out[Vector2i(e[0], e[1])] = true
	return out.keys()


## En yakın yola çıkıp yol çizgisi boyunca yürüme rotası: [yola çıkış noktası, yol noktaları...] (toplam ~length m).
## Yön: away noktasından uzaklaşan taraf. max_d içinde yol yoksa boş dizi.
func road_walk(from: Vector3, away: Vector3, max_d := 140.0, length := 320.0) -> Array:
	var m = Vector2(from.x, -from.z)
	var am = Vector2(away.x, -away.z)
	var best_d := max_d
	var best: Array = []
	for e in road_segments_near(m, max_d):
		var rl: Dictionary = roads[e.x]
		if rl["kind"] != "road":
			continue
		var pts: PackedVector2Array = rl["pts"]
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(m, pts[e.y], pts[e.y + 1])
		if q.distance_to(m) < best_d:
			best_d = q.distance_to(m)
			best = [e, q]
	if best.is_empty():
		return []
	var pts2: PackedVector2Array = roads[best[0].x]["pts"]
	var i0: int = best[0].y
	var dir = 1 if ((pts2[i0 + 1] as Vector2) - (pts2[i0] as Vector2)).dot((best[1] as Vector2) - am) >= 0.0 else -1
	var out: Array = []
	var prev: Vector2 = best[1]
	var w0 = from_map(prev)
	w0.y = ground_height(w0.x, w0.z)
	out.append(w0)
	var i = i0 + 1 if dir > 0 else i0
	var left := length
	while i >= 0 and i < pts2.size() and left > 0.0:
		var c: Vector2 = pts2[i]
		var sl = prev.distance_to(c)
		if sl > left:
			c = prev.lerp(c, left / sl)
		left -= sl
		if sl > 0.5:
			var w = from_map(c)
			w.y = ground_height(w.x, w.z)
			out.append(w)
		prev = c
		i += dir
	return out


## Arazi shader'larına ortak yükseklik parametrelerini verir (terrain, grass)
func setup_height_material(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("heightmap", height_tex)
	mat.set_shader_parameter("biome_map", biome_tex)
	mat.set_shader_parameter("shape_map", shape_tex)
	mat.set_shader_parameter("world_rect", world_rect())
	mat.set_shader_parameter("macro_size", Vector2(hw, hh))
	mat.set_shader_parameter("macro_res", res)
	mat.set_shader_parameter("detail_max", detail_max)
	var rects := []
	var infos := []
	for k in 8:
		if k < patches.size():
			var pt: Dictionary = patches[k]
			mat.set_shader_parameter("patch%d" % k, pt["tex"])
			rects.append(Vector4(pt["x0"], pt["z0"], pt["size"], pt["fade"]))
			infos.append(Vector3(pt["n"], pt["res"], 0))
		else:
			rects.append(Vector4.ZERO)
			infos.append(Vector3(2, 1, 0))
	mat.set_shader_parameter("patch_rect", rects)
	mat.set_shader_parameter("patch_info", infos)


func world_rect() -> Vector4:
	# x0, z_min, genişlik, derinlik
	return Vector4(x0, -y1, hw * res, hh * res)


## Bir noktanın hangi bölgede olduğunu döndürür (köy > yer > ülke)
func region_name(p: Vector3) -> String:
	if has_meta("kamui_space") and p.y > terrain_height(p.x, p.z) + 800.0:
		return "Kamui Kūkan"   # Kamui boyutu (dünyanın üstünde kurulur): dünya bölgesi değil
	var m := to_map(p)
	for v in world_info["villages"]:
		if m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
			return LazyFx.g("VillageFall").place_name(String(v["id"]), String(v["name"]))   # yok edilmiş köy: "…'dan Kalanlar"
	for l in world_info["landmarks"]:
		if m.distance_to(Vector2(l["x"], l["y"])) < float(l["r"]):
			return l["name"]
	var best := "Açık Deniz"
	var bd := 1e9
	if terrain_height(p.x, p.z) < -1.0:
		return best
	for c in world_info["countries"]:
		var d := m.distance_to(Vector2(c["x"], c["y"])) / float(c["r"])
		if d < bd:
			bd = d; best = c["name"]
	return best


## Yol bağlantısı olmayan surlu köy (Kiri adası) hiç kapısız kalıyordu: rehineler/takipçiler giremiyordu.
## Dışı kara olan, güneye en yakın açıya bir kapı aç.
## Köy uçlarında yol kapıdan çıkıp yeniden köyün içine dönüyor, sonra surdan kapısız geçiyordu (ör. Konoha -> Son Vadisi):
## kapının dışındaki köy içi noktalar atılır, gerekirse yol surun dışından yay çizerek dolanır; yakın başka kapı varsa ona oturur.
## Sonunda yolun sur çizgisini kestiği her açı köyün kapı listesinde olur (kapı + sur boşluğu kurulsun).
## Hokage Kayası'nı aşan yol (Konoha -> Son Vadisi) uçurum yüzünden dümdüz çıkıyordu: yolcular yüzden aşağı "uçuyor", yol kenarı
## ağaçları yüze diziliyor, yol beşinci yüzün içinden geçiyordu (2026-11-27). Yol uçurum dibinde kayaya oyulmuş merdivenin
## (BuildKonoha._cliff_stairs ile aynı hesap) başına gider, kolları izleyerek tepeye çıkar. Merdiven noktalarının yüksekliği
## "ys"te (trafik basamakta yürür), o parçalar "nopaint" (uçurum yüzüne toprak yol boyanmaz).
func _hokage_stair_roads() -> void:
	var v = village("konoha")
	var rock: Dictionary = v.get("hokage_rock", {})
	if rock.is_empty():
		return
	var vx = float(v["x"]); var vy = float(v["y"]); var base = float(v["base"])
	var cliff_n = float(rock["y"]) - vy
	var top = float(rock.get("top", base + 165.0)) - base
	var gy = func(x: float, n: float) -> float: return terrain_height(vx + x, -(vy + n)) - base
	var surf = func(x: float, y: float) -> float:   # BuildKonoha._cliff_surface
		var nn = cliff_n - 140.0
		while nn < cliff_n + 220.0:
			if gy.call(x, nn + 8.0) > y:
				var lo = nn
				var hi = nn + 8.0
				for k in 4:
					var mid = (lo + hi) * 0.5
					if gy.call(x, mid) > y:
						hi = mid
					else:
						lo = mid
				return hi
			nn += 8.0
		return cliff_n
	# merdiven kolları (BuildKonoha._cliff_stairs ile aynı adımlar): her kolun başı / sonu + sahanlık
	var gap = 92.0
	var xs = -2.0 * gap - gap * 1.1
	var y = gy.call(xs, cliff_n - 150.0)
	var x = xs - 14.0
	var dir = 1.0
	var spts: Array = []   # [yerel x, n, y]
	var guard = 0
	while y < top + 1.0 and guard < 600:
		guard += 1
		var lane = 0.0 if dir > 0.0 else 5.8
		var first = true
		for k in 20:
			if y >= top + 1.0:
				break
			y += 0.6
			x += 1.4 * dir
			if first or k == 19 or y >= top + 1.0:
				spts.append([x, surf.call(x, y + 1.0) - 3.2 - lane, y])
				first = false
		x += dir * 2.5
		spts.append([x, surf.call(x, y + 1.0) - 6.1, y])   # sahanlık
		dir = -dir
		x += dir * 2.5
	if spts.size() < 2:
		return
	var rx0 = float(rock.get("x0", vx - 825.0)) - vx
	var rx1 = float(rock.get("x1", vx + 825.0)) - vx
	for rd in roads:
		if rd["kind"] != "road":
			continue
		var p: PackedVector2Array = rd["pts"]
		for si in range(p.size() - 1):
			var a = p[si] - Vector2(vx, vy)
			var bq = p[si + 1] - Vector2(vx, vy)
			var lo_n = minf(a.y, bq.y); var hi_n = maxf(a.y, bq.y)
			if lo_n > cliff_n + 10.0 or hi_n < cliff_n + 200.0 or maxf(a.x, bq.x) < rx0 or minf(a.x, bq.x) > rx1:
				continue
			var up = a.y < bq.y   # yol yukarı (kuzeye) mi gidiyor
			var chain: Array = spts.duplicate()
			if not up:
				chain.reverse()
			var ins := PackedVector2Array()
			var ys := []
			var foot = Vector2(xs - 14.0, cliff_n - 20.0)       # merdiven dibinin önü (köy tarafı)
			var crest = Vector2(chain[chain.size() - 1][0] if up else chain[0][0], 0.0)
			var top_pt: Array = spts[spts.size() - 1]
			crest = Vector2(top_pt[0], top_pt[1] + 25.0)       # tepede kenardan içeri
			if up:
				ins.append(foot + Vector2(vx, vy)); ys.append(NAN)
			else:
				ins.append(crest + Vector2(vx, vy)); ys.append(NAN)
			for q in chain:
				ins.append(Vector2(q[0] + vx, q[1] + vy))
				ys.append(float(q[2]) + base)
			if up:
				ins.append(crest + Vector2(vx, vy)); ys.append(NAN)
			else:
				ins.append(foot + Vector2(vx, vy)); ys.append(NAN)
			var np := PackedVector2Array()
			var nys := []
			for k in si + 1:
				np.append(p[k]); nys.append(NAN)
			var s0 = np.size()
			np.append_array(ins); nys.append_array(ys)
			for k in range(si + 1, p.size()):
				np.append(p[k]); nys.append(NAN)
			rd["pts"] = np
			rd["ys"] = nys
			var nop := {}
			for k in range(s0, s0 + ins.size() - 1):
				nop[k] = true    # merdiven kolları: haritaya / araziye yol boyanmaz
			rd["nopaint"] = nop
			print("Hokage merdiveni yolu: %s->%s, %d merdiven noktası" % [rd["a"], rd["b"], spts.size()])
			break


func _fix_village_roads() -> void:
	var vmap := {}
	for v in world_info["villages"]:
		vmap[v["id"]] = v
	var comp = func(d: Vector2) -> float:
		return fposmod(rad_to_deg(atan2(d.x, d.y)), 360.0)
	var polar = func(c: Vector2, ang: float, rad: float) -> Vector2:
		return c + Vector2(sin(deg_to_rad(ang)), cos(deg_to_rad(ang))) * rad
	for rd in roads:
		if rd["kind"] != "road":
			continue
		var p: PackedVector2Array = rd["pts"]
		for end in [0, 1]:
			var vid = String(rd["a"] if end == 0 else rd["b"])
			if not vmap.has(vid):
				continue
			var v: Dictionary = vmap[vid]
			var c = Vector2(v["x"], v["y"])
			var r = float(v["r"])
			var q: Array = Array(p)
			if end == 1:
				q.reverse()
			if q.size() < 5 or (q[0] as Vector2).distance_to(c) > 1.0:
				continue
			# yakındaki mevcut kapıya otur (bake ayrı kapı açmadan yolu 12° yanından sokuyordu)
			var ga: float = comp.call((q[2] as Vector2) - c)
			var best = ga
			var bd = 1e9
			for g in v.get("gates", []):
				var dd = absf(fposmod(ga - float(g) + 180.0, 360.0) - 180.0)
				if dd < bd:
					bd = dd
					best = float(g)
			if bd > 0.5 and bd < 14.0:
				ga = best
				q[1] = polar.call(c, ga, r * 0.3)
				q[2] = polar.call(c, ga, r)
				q[3] = polar.call(c, ga, r + 260.0)
			# kapının dışından sonra köye geri dönen noktaları at
			var k = 4
			while k < q.size() - 1 and (q[k] as Vector2).distance_to(c) < r + 200.0:
				k += 1
			q = q.slice(0, 4) + q.slice(k)
			# kapı dışından sonraki noktaya düz gidiş köyü kesiyorsa surun dışından yay çiz
			var o: Vector2 = q[3]
			var nx: Vector2 = q[4]
			if Geometry2D.get_closest_point_to_segment(c, o, nx).distance_to(c) < r + 120.0:
				var a0: float = comp.call(o - c)
				var da = fposmod(float(comp.call(nx - c)) - a0 + 180.0, 360.0) - 180.0
				var steps = maxi(1, int(absf(da) / 12.0))
				var arc = []
				for st in range(1, steps + 1):
					arc.append(polar.call(c, a0 + da * st / steps, r + 320.0))
				q = q.slice(0, 4) + arc + q.slice(4)
			# 2026-12-03 (kullanıcı: "bazı yollar şehrin dışına gidiyor ama kapı yok"): kapıdan çıktıktan sonra yol surun dibine yapışıp
			# suru kapısız yeniden kesiyordu (ve güvenlik adımı yanlış açıda fazladan kapı açıyordu). Kapı dışındaki noktalar surdan en az
			# 150 m uzakta tutulur (60 m aralıkla sıklaştırılıp dışa itilir); hedefin kendisi ve dibindeki noktalar oynamaz
			var dq: Array = q.slice(0, 4)
			var fin: Vector2 = q[q.size() - 1]
			var oprev: Vector2 = q[3]
			for i in range(4, q.size()):
				var cur: Vector2 = q[i]
				var nseg := maxi(1, int(oprev.distance_to(cur) / 60.0))
				for si in range(1, nseg + 1):
					var pp: Vector2 = oprev.lerp(cur, float(si) / nseg)
					if pp.distance_to(fin) > 150.0 and pp.distance_to(c) < r + 150.0:
						pp = c + (pp - c).normalized() * (r + 150.0)
					dq.append(pp)
				oprev = cur
			q = dq
			if end == 1:
				q.reverse()
			p = PackedVector2Array(q)
		rd["pts"] = p
	# 2026-12-03: köyün içinden kapıdan çıkan yol, kapıdan sonra surun 150 m içine bir daha girmez; köye hiç girmeyen yol da suru
	# teğet sıyırmaz. (Uç noktası tam köy merkezinde olmayan veri yolları yukarıdaki düzeltmeden geçmiyordu: Konoha'da Sonun Vadisi
	# yolu doğu kapısından çıkıp kuzeyde suru iki kez kapısız kesiyordu.)
	for v in world_info["villages"]:
		if (v.get("gates", []) as Array).is_empty():
			continue
		var c = Vector2(v["x"], v["y"])
		var r = float(v["r"])
		for rd in roads:
			if rd["kind"] != "road":
				continue
			var p: PackedVector2Array = rd["pts"]
			if p.size() < 2:
				continue
			var q: Array = Array(p)
			var rev := false
			if (q[q.size() - 1] as Vector2).distance_to(c) < r and (q[0] as Vector2).distance_to(c) >= r:
				q.reverse()
				rev = true
			var start := 0
			if (q[0] as Vector2).distance_to(c) < r:   # köyün içinden başlıyor: ilk sur geçişinden (kapı) sonrası korunur
				while start < q.size() and (q[start] as Vector2).distance_to(c) < r + 150.0:
					start += 1
				if start >= q.size():
					continue
			var e0: Vector2 = q[0]
			var e1: Vector2 = q[q.size() - 1]
			var out: Array = q.slice(0, start + 1)
			var moved := false
			for i in range(start + 1, q.size()):
				var a2: Vector2 = q[i - 1]
				var b2: Vector2 = q[i]
				var ns := maxi(1, int(a2.distance_to(b2) / 60.0))
				for si in range(1, ns + 1):
					var pp: Vector2 = a2.lerp(b2, float(si) / ns)
					if pp.distance_to(e1) > 150.0 and pp.distance_to(e0) > 150.0 and pp.distance_to(c) < r + 150.0:
						pp = c + (pp - c).normalized() * (r + 150.0)
						moved = true
					out.append(pp)
			if moved:
				if rev:
					out.reverse()
				rd["pts"] = PackedVector2Array(out)
	# güvenlik: yolun sur çizgisini kestiği her açıda kapı
	for v in world_info["villages"]:
		if (v.get("gates", []) as Array).is_empty() and not CRAG_WALLS.has(v["id"]):
			continue
		var c = Vector2(v["x"], v["y"])
		var rg = float(v["r"]) * 0.95
		var gl: Array = v.get("gates", [])
		for rd in roads:
			if rd["kind"] != "road":
				continue
			var p: PackedVector2Array = rd["pts"]
			for i in p.size() - 1:
				var da = p[i].distance_to(c) - rg
				var db = p[i + 1].distance_to(c) - rg
				if da * db >= 0.0:
					continue
				var hit = p[i].lerp(p[i + 1], da / (da - db))
				var ang = snappedf(comp.call(hit - c), 0.1)
				var near = false
				for g in gl:
					if absf(fposmod(ang - float(g) + 180.0, 360.0) - 180.0) < 6.0:
						near = true
				if not near:
					gl.append(ang)
		v["gates"] = gl


## Ek kapıya (EXTRA_GATES) köy merkezinden geçidin dışına uzanan cadde: evler kapıyı tıkamasın, yürünür yol olsun
func _extra_gate_streets() -> void:
	for v in world_info["villages"]:
		for eg in EXTRA_GATES.get(v["id"], []):
			var c := Vector2(float(v["x"]), float(v["y"]))
			var d := Vector2(sin(deg_to_rad(float(eg))), cos(deg_to_rad(float(eg))))
			var pts := PackedVector2Array()
			for f in [0.0, 0.3, 0.6, 0.85, 1.0, 1.15, 1.3, 1.45]:
				pts.append(c + d * float(v["r"]) * f)
			roads.append({"a": v["id"], "b": v["id"], "kind": "street", "pts": pts})


func _default_gates() -> void:
	for v in world_info["villages"]:
		for eg in EXTRA_GATES.get(v["id"], []):
			if not float(eg) in (v.get("gates", []) as Array):
				v["gates"] = (v.get("gates", []) as Array) + [float(eg)]
		if not CRAG_WALLS.has(v["id"]) or not (v.get("gates", []) as Array).is_empty():
			continue
		var best := 180.0
		var bd := 1e9
		var r: float = float(v["r"])
		for k in 36:
			var a := 10.0 * k
			var ok := true
			for f in [1.12, 1.3]:
				var q: Vector2 = Vector2(v["x"], v["y"]) + Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a))) * r * f
				if terrain_height(q.x, -q.y) < 0.8:
					ok = false
			var d := absf(fmod(a - 180.0 + 540.0, 360.0) - 180.0)
			if ok and d < bd:
				bd = d
				best = a
		v["gates"] = [best]


## Kayalık surlu köyler (Suna, Kiri): sur halkası yarıçap oranı ve yarı kalınlığı (m). Bu bantta hiçbir şey doğmaz
const CRAG_WALLS := {"suna": [0.995, 100.0], "kiri": [0.97, 75.0]}
## Yolu olmayan ek kapılar (kanyon geçidi): Suna üç geçitli (kullanıcı 2026-12-05)
const EXTRA_GATES := {"suna": [215.0]}


## Bu nokta bir köyün kayalık surunun içinde mi (görev/olay/NPC yerleşimi için)
func in_village_wall(x: float, z: float) -> bool:
	var m := Vector2(x, -z)
	for v in world_info["villages"]:
		var cw = CRAG_WALLS.get(v["id"])
		if cw == null:
			continue
		var d: float = m.distance_to(Vector2(v["x"], v["y"]))
		if absf(d - float(v["r"]) * float(cw[0])) < float(cw[1]):
			return true
	return false


## a'dan b'ye giden rota bir kayalık surun (Suna, Kiri) bir yanından öbürüne geçiyorsa, en kısa yolu veren geçidin iç ve dış
## ağız noktaları (sırayla). Geçmiyorsa boş. Geçit açısı: merkez + (sin, cos) * r harita koordinatında (_default_gates ile aynı).
func wall_waypoints(a: Vector3, b: Vector3) -> Array:
	var ma := Vector2(a.x, -a.z)
	var mb := Vector2(b.x, -b.z)
	for v in world_info["villages"]:
		var cw = CRAG_WALLS.get(v["id"])
		if cw == null:
			continue
		var c := Vector2(v["x"], v["y"])
		var rr: float = float(v["r"]) * float(cw[0])
		var hw: float = float(cw[1])
		var ina: bool = ma.distance_to(c) < rr
		var inb: bool = mb.distance_to(c) < rr
		if ina == inb:
			continue
		var best := []
		var bl := 1e18
		for g in (v.get("gates", []) as Array):
			var dir := Vector2(sin(deg_to_rad(float(g))), cos(deg_to_rad(float(g))))
			var gi: Vector2 = c + dir * (rr - hw - 14.0)
			var go: Vector2 = c + dir * (rr + hw + 14.0)
			var p0: Vector2 = gi if ina else go
			var p1: Vector2 = go if ina else gi
			var l: float = ma.distance_to(p0) + p0.distance_to(p1) + p1.distance_to(mb)
			if l < bl:
				bl = l
				best = [p0, p1]
		var out := []
		for q in best:
			out.append(Vector3(q.x, ground_height(q.x, -q.y), -q.y))
		return out
	return []


## Kayalık sur bandındaki noktayı en yakın kenara (köy içi ya da dışı) taşır; bant dışındaysa aynen döner
func out_of_wall(p: Vector3) -> Vector3:
	var m := Vector2(p.x, -p.z)
	for v in world_info["villages"]:
		var cw = CRAG_WALLS.get(v["id"])
		if cw == null:
			continue
		var c: Vector2 = Vector2(v["x"], v["y"])
		var d: float = m.distance_to(c)
		var rr: float = float(v["r"]) * float(cw[0])
		if absf(d - rr) < float(cw[1]):
			var nd: float = (rr - float(cw[1]) - 12.0) if d < rr else (rr + float(cw[1]) + 12.0)
			var q: Vector2 = c + (m - c).normalized() * nd
			return Vector3(q.x, ground_height(q.x, -q.y), -q.y)
	return p


## Dünya haritası: bake görseli yalnız kaba yüksekliği biliyordu (ayrıntı gürültüsü kıyıları değiştiriyordu) — haritada kara görünen yer
## suyun altında, su görünen yer kara çıkıyordu. Gerçek arazi yüksekliğiyle bir kez düzeltilir, user:// içinde saklanır.
var map_texture: Texture2D
signal map_ready
const MAP_FIX := "user://map_fixed_v2.png"   # yalnız kara görünen su: nehir çizgileri korunur


func world_map_tex() -> Texture2D:
	if map_texture == null:
		if FileAccess.file_exists(MAP_FIX):
			var im := Image.load_from_file(MAP_FIX)
			if im:
				map_texture = ImageTexture.create_from_image(im)
		if map_texture == null:
			map_texture = load("res://data/world/map.png")
			WorkerThreadPool.add_task(_fix_map)
	return map_texture


func _fix_map() -> void:
	var src: Image = (load("res://data/world/map.png") as Texture2D).get_image()
	src.convert(Image.FORMAT_RGB8)
	var w := src.get_width()
	var h := src.get_height()
	var sx := float(hw) / w
	var sy := float(hh) / h
	var paper := Color(240 / 255.0, 228 / 255.0, 200 / 255.0)
	for py in h:
		for px in w:
			var x := x0 + (px + 0.5) * sx * res
			var z := -(y1 - (py + 0.5) * sy * res)
			var th := terrain_height(x, z)
			var c := src.get_pixel(px, py)
			var is_water := c.b > c.r + 0.12 and c.b > c.g
			if th < -0.3 and not is_water:
				var dp := clampf(-th / 60.0, 0.0, 1.0)
				var wc := Color(70 / 255.0, 140 / 255.0, 190 / 255.0).lerp(Color(30 / 255.0, 70 / 255.0, 120 / 255.0), dp)
				src.set_pixel(px, py, wc.lerp(paper, 0.18))
	src.save_png(MAP_FIX)
	call_deferred("_map_done", src)


func _map_done(im: Image) -> void:
	map_texture = ImageTexture.create_from_image(im)
	map_ready.emit()


func village(id: String) -> Dictionary:
	for v in world_info["villages"]:
		if v["id"] == id:
			return v
	for l in world_info["landmarks"]:
		if l["id"] == id:
			return l
	return {}


# ------------------------------------------------------------------ ayarlar
var settings_defaults := {}   # ilk değerler ("Varsayılana Dön")


func load_settings() -> void:
	if settings_defaults.is_empty():
		settings_defaults = settings.duplicate(true)
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			settings[k] = cf.get_value("ayarlar", k, settings[k])
		if int(cf.get_value("ayarlar", "look", 0)) < 2:
			settings["dreamy"] = false   # yeni varsayılan görünüm bir kez uygulanır; sonra ayarlardan açılabilir
			settings["look"] = 2
		if int(cf.get_value("ayarlar", "frame_v", 0)) < 1:   # bir kez: "Sınırsız" kalmış FPS sınırı 60'a (isteyen ayardan açar)
			if int(settings["max_fps"]) == 0:
				settings["max_fps"] = 60
			settings["frame_v"] = 1
		if not cf.has_section_key("ayarlar", "aa"):   # ayrıntılı grafik öncesi kayıt: ayrıntılar kalite ön ayarından
			_quality_details(int(settings["quality"]))
	else:
		settings["lang"] = "en"   # ilk kurulum (ayar dosyası yok): oyun İngilizce açılır; Ayarlar > Dil'den değişir
	_auto_quality()
	apply_settings()


## 2026-12-17 düşük donanım ("oyun 3-5 FPS" şikâyetleri): herkes Yüksek kademeyle başlıyor, zayıf makinedeki oyuncu ayarı
## bulamıyordu. Bir kez (yeni kurulumda da, eski kayıtta da): ekran kartı / işlemciye göre önerilen kademe şu ankinden düşükse
## ona inilir ve menüde haber verilir. Yükseltmez; sonra oyuncu Ayarlar'dan istediği gibi değiştirir.
var auto_q_note := -1   # >= 0: menüde gösterilecek "ayar düşürüldü" haberi (kademe)
func _auto_quality() -> void:
	if bool(settings.get("auto_q_616", false)) or DisplayServer.get_name() == "headless" or OS.has_feature("editor") or OS.has_feature("mobile"):
		return
	settings["auto_q_616"] = true
	var tier := gpu_tier()
	if tier < quality4():
		set_quality4(tier)
		auto_q_note = tier
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("ayarlar", k, settings[k])
	cf.save(SETTINGS_PATH)


## Ekran kartı adı / türü + işlemci çekirdeğine göre önerilen kademe: 0 Patates, 1 Düşük, 2 Orta, 3 Yüksek
static func gpu_tier() -> int:
	var t := RenderingServer.get_video_adapter_type()
	var n := RenderingServer.get_video_adapter_name().to_upper()
	var tier := 3
	if t == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or t == RenderingDevice.DEVICE_TYPE_CPU or t == RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU \
			or n.contains("UHD GRAPHICS") or n.contains("IRIS") or n.contains("HD GRAPHICS") or n.contains("RADEON(TM) GRAPHICS") or n.contains("RADEON GRAPHICS") or n.contains("VEGA"):
		tier = 0
	elif RegEx.create_from_string("GT \\d|MX ?\\d|GTX (6|7|9)\\d\\d|GTX 10(3|5)0|GTX 1650|QUADRO (K|P[0-9]{3}\\b|T[0-9]{3,4}\\b)|RX (4[0-9]0|5[0-7]0|550|560|640|6400|6500)\\b|R[579] |HD [5-8][0-9]{3}|ARC A3").search(n):
		tier = 1
	elif RegEx.create_from_string("GTX 10(6|7|8)0|GTX 16(6|5)0|RTX 20(5|6)0|RTX 3050|RX (580|590|5500|5600)|ARC A(5|7)").search(n):
		tier = 2
	var cores := OS.get_processor_count()
	if cores <= 4:
		tier = mini(tier, 1)
	elif cores <= 8:
		tier = mini(tier, 2)
	return tier


## Oyunun fareyi yakalamak isteyip istemediği (oynanış = true, menü / konuşma = false). Telefonda motor fareyi yakalayamaz ve
## Input.mouse_mode hep "görünür" döner: durumu soran her yer (kamera, dokunmatik katman, takılı kalma bekçisi) buraya bakar.
var mouse_cap := false
var _no_cap := OS.get_environment("TOUCH_NOCAP") != ""   # deneme: telefondaki gibi fare hiç yakalanmaz
func mouse(cap: bool) -> void:
	mouse_cap = cap
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if cap and not _no_cap else Input.MOUSE_MODE_VISIBLE


## Ekran kipi değişince Windows imleci gizli bırakabiliyor: fare serbestse kısa gizle-göster ile imleç geri gelir
func _cursor_refresh() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Dört kademeli seçim: 0 Patates (en zayıf telefon / bilgisayar: çimen, gölge, çizgi, parıltı yok, yarı çözünürlük, kısa görüş),
## 1 Düşük, 2 Orta, 3 Yüksek
const QUALITY4_NAMES := ["Patates", "Düşük", "Orta", "Yüksek"]
func quality4() -> int:
	return 0 if bool(settings.get("potato", false)) else clampi(int(settings.get("quality", 2)), 0, 2) + 1


func set_quality4(i: int) -> void:
	settings["potato"] = i <= 0
	set_quality(maxi(0, i - 1))
	if i <= 0:
		settings["view"] = 0.4
		settings["res_scale"] = 0.5
		settings["aa"] = 0
		settings["dreamy"] = false
		apply_graphics()


func set_quality(q: int) -> void:
	settings["quality"] = clampi(q, 0, 2)
	settings["view"] = [0.65, 1.0, 1.3][settings["quality"]]
	settings["shadows"] = settings["quality"] > 0
	# anime çizgileri kalite ön ayarıyla açılmaz (2026-12-04 kullanıcı: ilk açılışta çizgi + yumuşak filtre kapalı; isteyen ayardan açar)
	_quality_details(settings["quality"])
	apply_graphics()


## Kalite ön ayarının ayrıntıları: kenar yumuşatma, ortam gölgesi, çözünürlük ölçeği, çimen, kalabalık
func _quality_details(q: int) -> void:
	settings["aa"] = [1, 1, 2][q]
	settings["ssao"] = q == 2
	settings["res_scale"] = 0.75 if q == 0 else 1.0
	settings["grass"] = [0, 2, 3][q]
	settings["crowd"] = q


## Ayarları sahneye uygula: gölge mesafesi/bölme, çizgiler, çimen yarıçapı, NPC yoğunluğu
func apply_graphics() -> void:
	apply_frame()
	apply_audio()
	Dangle.off = not bool(settings.get("dangle_phys", true))   # saç / kumaş / bant fiziği (kapalı: sabit görünüm)
	var q = int(settings.get("quality", 2))
	if world == null:
		return
	var env = world.get("env")
	if env:
		env.apply_sun_shadow_profile(q, bool(settings["shadows"]))   # keskin güneş gölgesi: tek kaynak (Environment)
		RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if q >= 2 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)   # ev içi lamba gölgesi: düşük kademe kenarı noktalı yapıyordu
		if env.post:
			env.post.visible = bool(settings["outline"])
			# normal dokusu yalnız Forward+'ta: telefonda (Mobile / Uyumluluk) derinlik çizgili kopya; derlenemeyen gölgelendirici çiziciyi çökertiyordu
			if RenderingServer.get_current_rendering_method() != "forward_plus" and env.post_mat and env.post_mat.shader and not env.post_mat.shader.resource_path.ends_with("_mobile.gdshader"):
				env.post_mat.shader = load("res://shaders/outline_post_mobile.gdshader")
		env.set_dreamy(bool(settings.get("dreamy", true)))
		# dolgu yükü (yaprak kartları üst üste biner: ormanda kare hızını çözünürlük + kenar yumuşatma + ortam gölgesi belirler):
		# Yüksek aynen; Orta'da kenar yumuşatma hafif yönteme geçer, ortam gölgesi kapanır; Düşük'te ayrıca %75 çözünürlük
		# ayrıntılar ayarlardan (kalite ön ayarı bunları birlikte kurar): kenar yumuşatma 0 kapalı, 1 FXAA, 2 MSAA 2x, 3 MSAA 4x
		var aa := int(settings.get("aa", 2))
		var vp = world.get_viewport()
		if vp:
			vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(aa, 0, 3)]
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
			vp.scaling_3d_scale = clampf(float(settings.get("res_scale", 1.0)) * display_render_scale(), 0.25, 1.0)
			# yükseltme kipi (2026-12-06 kullanıcı: "dengeli, performans gibi seçenekleri yok"): AMD FSR'ın standart iç çözünürlük oranları;
			# yükseltme açıkken çözünürlük ölçeğinin yerini alır
			if int(settings.get("upscale", 0)) > 0:
				vp.scaling_3d_scale = clampf(UPSCALE_MODE_SCALE[clampi(int(settings.get("up_mode", 2)), 0, UPSCALE_MODE_SCALE.size() - 1)] * display_render_scale(), 0.25, 1.0)
			# görüntü yükseltme (2026-12-02 kullanıcı: "DLSS ve FSR desteği"): motorun kendi AMD FSR 1.0 / FSR 2.2'si (DLSS motorda yok).
			# FSR 2.2 zamansal: kendi kenar yumuşatmasını yapar (MSAA / FXAA kapanır), yalnız Forward+'ta çalışır -> telefonda FSR 1.0
			var up := clampi(int(settings.get("upscale", 0)), 0, 2)
			var fwd: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
			if up == 2 and not fwd:
				up = 1
			vp.scaling_3d_mode = [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR, Viewport.SCALING_3D_MODE_FSR2][up]
			vp.fsr_sharpness = 0.2
			if up == 2:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		var potato := bool(settings.get("potato", false))
		if vp:
			vp.mesh_lod_threshold = 6.0 if potato else 1.0   # Patates: modeller daha erken kaba kademeye iner
		var ee = env.get("env")
		if ee:
			ee.ssao_enabled = bool(settings.get("ssao", true))
			ee.glow_enabled = not potato
	var gl := clampi(int(settings.get("grass", 3)), 0, 3)   # 0 kapalı, 1 az, 2 orta, 3 çok
	var grass = world.get_node_or_null("Grass")
	if grass:
		grass.set_grass_level(gl)
	npc_scale = [0.45, 0.8, 1.2][clampi(int(settings.get("crowd", q)), 0, 2)] * (0.6 if bool(settings.get("potato", false)) else 1.0)   # kalabalık: büyük köyde Az 16, Orta 28, Kalabalık 43 kişi (hemen uygulanır)


var npc_scale := 1.0


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("ayarlar", k, settings[k])
	cf.save(SETTINGS_PATH)
	_render_thread_cfg()
	apply_settings()


## Çizimi ayrı çekirdekte çalıştırma ayarı (motor bunu "deneysel" sayıyor: yalnız oyuncu açarsa). Motor bu seçimi açılışta
## okur: yayınlanan oyunda exe'nin yanına override.cfg yazılır / silinir, bir sonraki açılışta geçerli olur.
func _render_thread_cfg() -> void:
	if not OS.has_feature("template") or OS.has_feature("mobile"):
		return
	var path := OS.get_executable_path().get_base_dir().path_join("override.cfg")
	var want := bool(settings.get("render_thread", false))
	var cf := ConfigFile.new()
	cf.load(path)
	var has := int(cf.get_value("rendering", "driver/threads/thread_model", 1)) == 2
	var drv := String(settings.get("render_driver", "vulkan"))
	var has_drv := String(cf.get_value("rendering", "rendering_device/driver.windows", "vulkan"))
	if want == has and (drv == has_drv or OS.get_name() != "Windows"):
		return
	if want:
		cf.set_value("rendering", "driver/threads/thread_model", 2)
	elif cf.has_section_key("rendering", "driver/threads/thread_model"):
		cf.erase_section_key("rendering", "driver/threads/thread_model")
	if OS.get_name() == "Windows":
		if drv == "d3d12":
			cf.set_value("rendering", "rendering_device/driver.windows", "d3d12")
		elif cf.has_section_key("rendering", "rendering_device/driver.windows"):
			cf.erase_section_key("rendering", "rendering_device/driver.windows")
	if cf.get_sections().is_empty():
		DirAccess.remove_absolute(path)
	else:
		cf.save(path)


## Ekran: mod (çerçevesiz tam ekran / tam ekran / pencere) + çözünürlük.
## Pencerede çözünürlük = pencere boyutu ("" = ekranı kapla). Tam ekranda monitörün kendi çözünürlüğü değişmez (Godot desteklemez):
## seçilen çözünürlük 3B çizim çözünürlüğü olur (arayüz keskin kalır, kare hızı kazancı aynıdır).
const WIN_MODES := ["borderless", "full", "window"]
const RESOLUTIONS := ["1280x720", "1366x768", "1600x900", "1920x1080", "2560x1440", "3840x2160"]


static func win_mode_label(k: String) -> String:
	match k:
		"borderless": return "Çerçevesiz tam ekran"
		"full": return "Tam ekran"
	return "Pencere"


## Ayardaki ekran modu (eski "display" kaydından da çevrilir)
func win_mode() -> String:
	var m = String(settings.get("win_mode", ""))
	if m in WIN_MODES:
		return m
	var d = String(settings.get("display", ""))
	if d == "full" or (d == "" and bool(settings.get("fullscreen", false))):
		return "borderless"
	return "window"


func resolution_key() -> String:
	var r = String(settings.get("resolution", ""))
	if r == "" and String(settings.get("win_mode", "")) == "":
		var d = String(settings.get("display", ""))
		if d.contains("x"):
			r = d
	return r if r in RESOLUTIONS else ""


## Seçicide gösterilen çözünürlükler: ekrana sığanlar; ilk seçenek "" (pencerede ekranı kapla, tam ekranda ekranın kendi çözünürlüğü)
func resolution_options() -> Array:
	var scr = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	var out := [""]
	for r in RESOLUTIONS:
		var pp = r.split("x")
		if int(pp[0]) <= scr.x and int(pp[1]) <= scr.y and int(pp[0]) != scr.x:
			out.append(r)
	return out


func resolution_label(r: String) -> String:
	if r == "":
		if win_mode() == "window":
			return LazyFx.g("Lang").t("Ekranı kapla")
		var scr = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
		return LazyFx.g("Lang").t("%d × %d (ekran)") % [scr.x, scr.y]
	return r.replace("x", " × ")


## Tam ekranda seçilen çözünürlüğün 3B çizim payı (pencerede 1)
## FSR kipleri: Yerel, Ultra Kalite, Kalite, Dengeli, Performans, Ultra Performans (iç çözünürlük oranı)
const UPSCALE_MODE_SCALE := [1.0, 0.77, 0.67, 0.59, 0.5, 0.33]
const UPSCALE_MODE_NAMES := ["Yerel", "Ultra Kalite", "Kalite", "Dengeli", "Performans", "Ultra Performans"]


func display_render_scale() -> float:
	var r = resolution_key()
	if win_mode() == "window" or r == "":
		return 1.0
	var scr = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	return clampf(float(r.split("x")[0]) / maxf(1.0, float(scr.x)), 0.25, 1.0)


func apply_settings() -> void:
	var m = win_mode()
	var r = resolution_key()
	if Array(OS.get_cmdline_user_args()).any(func(ta): return String(ta).begins_with("--test=")) and not "--onscreen" in OS.get_cmdline_user_args():
		# test koşusu: pencere ekranın dışında açılır (kullanıcının önüne gelmesin), boyutu ekran kadar (ölçümler aynı kalsın)
		var tscr = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		DisplayServer.window_set_size(tscr.size)
		DisplayServer.window_set_position(tscr.position + Vector2i(tscr.size.x * 3 + 400, 0))
	else:
		# ekran kipi yalnız değiştiyse yeniden kurulur: her "Kaydet"te pencere -> tam ekran geçişi Windows'ta fare imlecini gizliyordu
		var cur := DisplayServer.window_get_mode()
		var changed := false
		if m == "borderless":
			if cur != DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)   # Godot'ta FULLSCREEN = çerçevesiz pencere tam ekran (alt-tab hızlı)
				changed = true
		elif m == "full":
			if cur != DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)   # özel tam ekran
				changed = true
		elif r == "":
			if cur != DisplayServer.WINDOW_MODE_MAXIMIZED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
				changed = true
		else:
			var pp = r.split("x")
			var scr = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			var want = Vector2i(mini(int(pp[0]), scr.size.x), mini(int(pp[1]), scr.size.y - 32))
			if cur != DisplayServer.WINDOW_MODE_WINDOWED or DisplayServer.window_get_size() != want:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_size(want)
				DisplayServer.window_set_position(scr.position + (scr.size - want) / 2)
				changed = true
		if changed:
			_cursor_refresh.call_deferred()   # gerçek kip değişiminden sonra imleç yeniden gösterilir
	apply_audio()
	LazyFx.g("Lang").apply(lang())
	get_tree().root.content_scale_factor = float(settings.get("ui_scale", 1.0))   # arayüz ölçeği (yalnız 2B arayüz; 3B görüntü etkilenmez)
	apply_frame()
	apply_graphics()   # tam ekranda çözünürlük = 3B çizim ölçeği


## Arayüz dili: ayardaki; ilk kurulumda İngilizce (load_settings), eski kayıtta boşsa bilgisayarın dili
func lang() -> String:
	var l := String(settings.get("lang", ""))
	if l in LazyFx.g("Lang").CODES:
		return l
	return "tr" if OS.get_locale_language() == "tr" else "en"


## Ana ses düzeyi (Master veriyolu; müzik ve efekt düzeyleri kendi yerlerinde çarpılır)
func apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	var m := clampf(float(settings.get("master", 1.0)), 0.0, 1.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(m, 0.001)))
	AudioServer.set_bus_mute(bus, m <= 0.001)


## Dikey eşitleme ve FPS sınırı (ayarlardan; hemen uygulanır)
const FPS_LIMITS := [0, 30, 40, 45, 60, 75, 90, 120, 144, 165, 240]
func apply_frame() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(settings.get("vsync", true)) else DisplayServer.VSYNC_DISABLED)
	_fps_eff = -1
	_fps_tick()


## Kartı boşuna koşturma (2026-12-02: oyuncunun kartı ısınıyordu): oyunda ayardaki sınır; ana menü / duraklatma / yükleme 30;
## pencere arka plandayken 10. Testler (ayrı masaüstünde, odaksız) etkilenmez.
var _fps_eff := -1
var _focused := true
var perf_uncap := false   # performans paneli F5 denemesi: FPS sınırı yok (ayarlara kaydedilmez)
var _is_test := (Array(OS.get_cmdline_user_args()).any(func(a): return String(a).begins_with("--test")) or Array(OS.get_cmdline_args()).any(func(a): return String(a).begins_with("--test"))) and not OS.has_environment("FPSCAP_REAL")
func _fps_tick() -> void:
	var cap := 0 if perf_uncap else maxi(0, int(settings.get("max_fps", 60)))
	if not _is_test:
		if not _focused:
			cap = 10
		elif player == null or paused or get_tree().paused:
			cap = 30 if cap == 0 else mini(cap, 30)
	if cap != _fps_eff:
		_fps_eff = cap
		Engine.max_fps = cap


# ------------------------------------------------------------------ kayıt
## Kayıt klasörü: ayardaki yer (yoksa oluşturulur), olmazsa varsayılan user://kayitlar
func save_dir() -> String:
	var d := str(settings.get("save_dir", ""))
	if d != "" and (DirAccess.dir_exists_absolute(d) or DirAccess.make_dir_recursive_absolute(d) == OK):
		return d
	return SAVE_DIR


## Seçilebilir kayıt yerleri: [yol, görünen ad]; varsayılan, oyunun klasörü, C dışındaki sürücüler, ayardaki özel yol
func save_dir_options() -> Array:
	var out: Array = [["", Lang.t("Varsayılan (AppData)")]]
	if not OS.has_feature("editor"):
		out.append([OS.get_executable_path().get_base_dir().path_join("ChakraWarriors_Kayitlar"), Lang.t("Oyunun klasörü")])
	if OS.get_name() == "Windows":
		for i in DirAccess.get_drive_count():
			var dn := DirAccess.get_drive_name(i)
			if dn.to_upper().begins_with("C"):
				continue
			out.append([dn + "/ChakraWarriors_Kayitlar", Lang.t("%s sürücüsü") % dn])
	var cur := str(settings.get("save_dir", ""))
	var found := false
	for o in out:
		if o[0] == cur:
			found = true
	if not found:
		out.append([cur, cur])
	return out


## Kayıt yerini değiştir: yeni klasör yazılabilir mi dene, eski kayıtları (yedekleriyle) oraya kopyala; eskiler silinmez
func set_save_dir(path: String) -> bool:
	var old := save_dir()
	var nd := SAVE_DIR if path == "" else path
	if DirAccess.make_dir_recursive_absolute(nd) != OK and not DirAccess.dir_exists_absolute(nd):
		return false
	var probe := nd.path_join(".yazma_denemesi")
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("ok")
	f.close()
	DirAccess.remove_absolute(probe)
	if ProjectSettings.globalize_path(old) != ProjectSettings.globalize_path(nd):
		# yuva tek takım taşınır (ana kayıt + yedeği): hedefte o yuvadan herhangi bir dosya varsa hiçbirine dokunulmaz — eskiden dosya
		# dosya kopyalanıyordu, iki klasörün farklı geçmişleri karışıyordu (ana dosya bir klasörden, yedek öbüründen)
		_flush_saves()
		for s in [1, 2, 3]:
			var fns := ["kayit_%d.json" % s, "kayit_%d.json.bak" % s]
			var src := fns.filter(func(fn): return FileAccess.file_exists(old.path_join(fn)))
			if src.is_empty() or fns.any(func(fn): return FileAccess.file_exists(nd.path_join(fn)) or DirAccess.dir_exists_absolute(nd.path_join(fn))):
				continue
			for fn in src:
				# kopya doğrulanır: hata ya da boyu tutmayan dosya -> ayar değişmez, kayıtlar eski yerde kalır
				if DirAccess.copy_absolute(old.path_join(fn), nd.path_join(fn)) != OK or not FileAccess.file_exists(nd.path_join(fn)) \
						or FileAccess.get_file_as_bytes(nd.path_join(fn)).size() != FileAccess.get_file_as_bytes(old.path_join(fn)).size():
					return false
	settings["save_dir"] = path
	save_settings()
	return true


func save_path(slot: int) -> String:
	return "%s/kayit_%d.json" % [save_dir(), slot]


## Kayıt yuvasını kalıcı olarak sil
func delete_slot(slot: int) -> void:
	_flush_saves()
	_save_gen += 1   # bekleyen eski yazma silinen kaydı geri getirmesin
	var p := save_path(slot)
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
	if FileAccess.file_exists(p + ".bak"):
		DirAccess.remove_absolute(p + ".bak")


## Kayda yazılan konum: iç mekândaysa (oda dünyanın üstünde kurulur, yüklemede yoktur) kapının dışı — eskiden Hokage
## binasında kaydedip yükleyen gökte doğuyordu
func _save_pos() -> Array:
	var p: Vector3 = player.global_position
	if TailedBeasts.mind != null:   # zihin dünyasında kayıt: dışarıdaki gerçek yerin yazılır (yüklemede gökteki kafeste açılmasın)
		p = TailedBeasts.mind_return
	if Interiors.inst != null and Interiors.inst.inside != "" and not Interiors.inst.door.is_empty():
		var d: Dictionary = Interiors.inst.door
		p = Interiors.inst._exit_floor(d.get("out", d["pos"]))
	return [p.x, p.y + 0.5, p.z]


func save_game() -> bool:
	if profile.is_empty():
		return false
	_flush_saves()   # süren arka plan yazması bitsin: aynı yuvaya iki yazıcı aynı .tmp / .bak'ı kullanmasın
	_save_gen += 1
	if player:
		profile["pos"] = _save_pos()
	if world and world.has_method("get_time_of_day"):
		profile["time"] = world.get_time_of_day()
	profile["saved_at"] = Time.get_datetime_string_from_system(false, true)
	profile["world_ver"] = WORLD_VERSION
	var path := save_path(int(profile.get("slot", 1)))
	if not _write_save(path, JSON.stringify(profile, " ")):
		Hud.msg(Lang.t("Kayıt yazılamadı! Disk dolu olabilir ya da kayıt klasörüne yazma izni yok. Eski kaydın korunuyor."), Color(1, 0.4, 0.35), 6.0)
		return false
	return true


## Kaydı güvenli yaz (2026-12-04 Discord: "kaydettim, menüye döndüm, her şey gitti"): sayı olmayan değerler (nan / inf)
## JSON'u bozuyordu -> yükleme kaydı okuyamıyordu. Temizlenir; önce geçici dosyaya yazılır, eski kayıt .bak olarak kalır.
static func _json_clean(txt: String) -> String:
	if not ("nan" in txt or "inf" in txt):
		return txt
	# yalnız tırnak dışındaki sayı yerleri: metin içindeki "Akira,inf,Test" değişmez
	var re := RegEx.new()
	re.compile(r"(\"(?:[^\"\\]|\\.)*\")|([:\[,]\s*)-?(?:nan|inf)(?=\s*[,\]\}])")
	var out := ""
	var at := 0
	for m in re.search_all(txt):
		if m.get_string(1) != "":
			continue
		out += txt.substr(at, m.get_start() - at) + m.get_string(2) + "0"
		at = m.get_end()
	return out + txt.substr(at)


## Kayıt geçerli mi: boş / eksik dosya ({} ya da görünüşü olmayan) yükleme ekranını ve oyunu bozuyordu, sağlam yedeğin yerine geçiyordu
static func valid_save(d) -> bool:
	return d is Dictionary and d.has("name") and d.get("look") is Dictionary


## Diskteki dosya geçerli bir kayıt mı (yazmadan önce: geçersiz ana dosya sağlam yedeğin üstüne geçmesin)
static func _file_valid(p: String) -> bool:
	if not FileAccess.file_exists(p):
		return false
	var txt := FileAccess.get_file_as_string(p)
	return txt.length() > 64 and txt.contains("\"look\"") and txt.contains("\"name\"")


func _write_save(path: String, txt: String) -> bool:
	txt = _json_clean(txt)
	if not DirAccess.dir_exists_absolute(save_dir()):
		DirAccess.make_dir_recursive_absolute(save_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("KAYIT yazılamadı: %s (%d)" % [path, FileAccess.get_open_error()])
		return false   # eski kayıt yerinde kalır (doğrudan üstüne yazmak yarım dosya bırakabilir)
	f.store_string(txt)
	f.close()
	# disk doluysa dosya yarım yazılır (2026-12-04 Discord: C sürücüsünde yer yoktu, kayıt "kayboldu"): boyu tutmazsa
	# eski kayda dokunulmaz, oyuncu uyarılır
	if FileAccess.get_file_as_bytes(tmp).size() != txt.to_utf8_buffer().size():
		DirAccess.remove_absolute(tmp)
		push_warning("KAYIT yarım yazıldı (disk dolu?): %s" % path)
		return false
	if FileAccess.file_exists(path):
		if _file_valid(path) or not _file_valid(path + ".bak"):
			if FileAccess.file_exists(path + ".bak"):
				DirAccess.remove_absolute(path + ".bak")
			DirAccess.rename_absolute(path, path + ".bak")
		else:   # ana dosya bozuk, yedek sağlam: yedek korunur, bozuk dosya ayrı adla saklanır
			if FileAccess.file_exists(path + ".bozuk"):
				DirAccess.remove_absolute(path + ".bozuk")
			DirAccess.rename_absolute(path, path + ".bozuk")
	if DirAccess.rename_absolute(tmp, path) != OK:
		if FileAccess.file_exists(path + ".bak") and not FileAccess.file_exists(path):
			DirAccess.rename_absolute(path + ".bak", path)   # yerine koyamadık: eskisi geri
		return false
	return true


## Otomatik kayıt (dakikada bir): ana akışta yalnız profilin kopyası alınır; metne çevirme + diske yazma iş parçacığında.
## Eskiden ~1 MB kayıt her dakika ana akışta girintili metne çevrilip yazılıyordu: her yerde dakikada bir ~140 ms donma.
## Geçici dosyaya yazılıp yerine konur (yazarken oyun kapanırsa kayıt bozulmaz).
var _save_busy := false
var _save_task := -1
var _save_gen := 0       # her elle kayıt / silme artırır: eski arka plan yazması sonradan gelip üstüne yazmaz
var _save_ok := true
var _save_notify := false


## Süren arka plan yazmasını bekle (elle kayıt, yuva silme, klasör değişimi öncesi)
func _flush_saves() -> void:
	if _save_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_save_task)
		_save_task = -1
		_save_busy = false


func save_game_async(notify := false) -> void:
	if profile.is_empty() or _save_busy:
		return
	var t0 := Time.get_ticks_usec()
	if player:
		profile["pos"] = _save_pos()
	if world and world.has_method("get_time_of_day"):
		profile["time"] = world.get_time_of_day()
	profile["saved_at"] = Time.get_datetime_string_from_system(false, true)
	profile["world_ver"] = WORLD_VERSION
	var snap: Dictionary = profile.duplicate(true)
	var path := save_path(int(profile.get("slot", 1)))
	_save_busy = true
	_save_notify = notify
	_save_task = WorkerThreadPool.add_task(_save_worker.bind(snap, path, _save_gen))
	print("KAYIT oto: ana akışta %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))


func _save_worker(snap: Dictionary, path: String, gen: int) -> void:
	var ok := true
	if gen == _save_gen:   # bu arada elle kaydedildi / silindi: eski anlık görüntü yazılmaz
		ok = _write_save(path, JSON.stringify(snap))
	_save_done.call_deferred(ok)


func _save_done(ok: bool) -> void:
	_save_busy = false
	if _save_task >= 0 and WorkerThreadPool.is_task_completed(_save_task):
		WorkerThreadPool.wait_for_task_completion(_save_task)
		_save_task = -1
	_save_ok = ok
	if not ok:
		Hud.msg(Lang.t("Kayıt yazılamadı! Disk dolu olabilir ya da kayıt klasörüne yazma izni yok. Eski kaydın korunuyor."), Color(1, 0.4, 0.35), 6.0)
	elif _save_notify:
		Hud.msg(Lang.t("Otomatik kaydedildi."), Color(0.6, 1, 0.6))


## Yuvanın okunabilir kaydı: ana dosya, o yoksa / bozuksa yedeği (ana dosya taşınırken kesinti olursa yalnız yedek kalabilir)
func _slot_data(slot: int):
	var p := save_path(slot)
	for f in [p, p + ".bak"]:
		if FileAccess.file_exists(f):
			var d = _read_save(f)
			if valid_save(d):
				var rk = d.get("rank", 0)
				d["rank"] = clampi(int(rk) if (rk is int or rk is float) else 0, 0, Data.RANKS.size() - 1)
				return d
	return null


func load_game(slot: int) -> bool:
	_flush_saves()
	var d = _slot_data(slot)
	if d == null:
		return false
	profile = d
	profile["slot"] = slot
	Buffs.reset()   # önceki kaydın buff'ları bu kayda taşınmasın
	LazyFx.g("Modes").reset_state()   # önceki karakterin mod beklemeleri / açık canavar modu bu karaktere geçmesin
	if int(profile.get("world_ver", 1)) != WORLD_VERSION:
		profile["pos"] = null  # dünya ölçeği değişti: eski konum anlamsız, köyde başla
		profile["world_ver"] = WORLD_VERSION
	_migrate_jutsu_ids()
	# doğum zamanı eksik çocuk (eski kayıt): her denetimde "şimdi doğdu" sayılıp akademide takılı kalıyordu; bir kez yazılır
	for kid in profile.get("children", []):
		if kid is Dictionary and not (kid.get("born") is float or kid.get("born") is int):
			kid["born"] = Time.get_unix_time_from_system()
	# eski kayıt: Hoshigaki oyuncu normal tenle kalmış olabilir (klan teni mavi / soluk gri)
	if String(profile.get("clan", "")) == "hoshigaki" and profile.get("look") is Dictionary:
		var sk = profile["look"].get("skin")
		var col := Color(0.96, 0.8, 0.66)
		if sk is Color:
			col = sk
		elif sk is String:   # JSON kaydı: "(r, g, b, a)"
			var parts = String(sk).strip_edges().trim_prefix("(").trim_suffix(")").split(",")
			if parts.size() >= 3:
				col = Color(float(parts[0]), float(parts[1]), float(parts[2]))
		if col.b < col.r + 0.02:   # mavimsi/gri değilse (normal insan teni)
			profile["look"]["skin"] = ClanWorld.HOSHIGAKI_SKINS[0]
	return true


## Takma ad zincirini sonuna dek çöz (kurama_kokuangyo -> yuhi_kokuangyo -> kokuangyo; tek adımda eski kayıtta jutsu
## sessizce kayboluyordu). Döngüye karşı en çok 8 adım.
static func _alias_end(al: Dictionary, j: String) -> String:
	for i in 8:
		if not al.has(j):
			break
		j = String(al[j])
	return j


## Birleştirilen kopya jutsular (Data jutsu._aliases) ve kaldırılan eşyalar eski kayıtlarda güncellenir
func _migrate_jutsu_ids() -> void:
	var al: Dictionary = Data.jutsu.get("_aliases", {})
	var learned: Array = []
	for j in profile.get("learned", []):
		var nj = _alias_end(al, String(j))
		if Data.jutsu.has(nj) and not nj in learned:
			learned.append(nj)
	profile["learned"] = learned
	for j in learned:
		if String(j).begins_with("bashosen_") and not "bashosen" in LazyFx.g("Gear").owned_ids(profile):
			LazyFx.g("Gear").grant(profile, "bashosen")
			break
	# 2026-12-10 kullanıcı: "bazı skiller çıkıp girince alt bardan yok oluyor" — göz / canavar / Kamui / Susanoo teknikleri çalışma anında
	# tanımlanır (SpecialSlots); bu denetim onlardan önce koşup yuvayı boşaltıyordu, "görüldü" kaydı yüzünden de geri konmuyordu
	LazyFx.g("SpecialSlots").refresh(profile)
	var slots: Array = profile.get("slots", [])
	for i in slots.size():
		var sj = _alias_end(al, String(slots[i]))
		slots[i] = sj if Data.jutsu.has(sj) else ""
	LazyFx.g("Modes").migrate_slots(profile)   # mod jutsuları yuvadan Modlar sekmesine
	var inv: Dictionary = profile.get("inventory", {})
	for k in inv.keys():   # klan tekniğine dönüşen jutsuların satılık parşömenleri kalktı
		if String(k).begins_with("scroll_") and Data.jutsu.has(String(k).substr(7)) and not Data.items.has(k):
			inv.erase(k)


func _read_save(p: String):
	var txt := FileAccess.get_file_as_string(p)
	var d = JSON.parse_string(txt)
	if d == null and txt != "":
		d = JSON.parse_string(_json_clean(txt))   # eski bozuk kayıt (nan / inf) kurtarılır
	return d if d is Dictionary else null


func slot_summary(slot: int) -> String:
	var d: Dictionary = {}
	var d0 = _slot_data(slot)
	if d0 is Dictionary:
		d = d0
	if d.is_empty():
		var p := save_path(slot)
		if FileAccess.file_exists(p) or FileAccess.file_exists(p + ".bak"):
			return Lang.t("⚠ Kayıt okunamadı (dosya bozuk) — yükleme denenebilir, yedek aranır")
		return ""
	return "%s — %s, Güç %d  (%s)" % [d.get("name", "?"), Lang.t("Kaçak Ninja") if bool((d.get("flags", {}) as Dictionary).get("rogue", false)) else Data.RANKS[int(d["rank"])], int(d.get("level", 1)), d.get("saved_at", "")]


## Sonsuz tekrarlı Tween: yayın motorunda süre harcamayan tur (hedefi silinmiş, süresi 0) oyunu kilitler; her tur en az 1 ms sürsün.
## Doğrudan set_loops() yazma; tools/loop_guard.py yayından önce hepsini buna çevirir.
func safe_loops(tw: Tween, n := 0) -> Tween:
	tw.set_loops(n)
	if n <= 0:
		tw.tween_interval(0.001)
	return tw

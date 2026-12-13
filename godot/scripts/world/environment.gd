extends Node3D
## Gökyüzü, güneş/ay, gece-gündüz döngüsü, bölgesel hava durumu, sis, bloom ve anime çizgi post-efekti.

const DAY_LENGTH := 1800.0  # saniye (30 dk = 1 gün); 2026-12-12 oyuncu: "gün döngüsü daha uzun olsun" (eski 20 dk)

var time_of_day = 0.35  # 0=gece yarısı, .25 şafak, .5 öğle, .75 gün batımı
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var post: MeshInstance3D
var post_mat: ShaderMaterial
var rain: GPUParticles3D
var splash: GPUParticles3D
var snow: GPUParticles3D
var weather = "açık"
var weather_t = 0.0
var region_weather = "açık"
var overcast = 0.0
var shake = 0.0
var flash = 0.0
var tint = Color(0, 0, 0, 0)
var tint_target = Color(0, 0, 0, 0)
var fog_k := 0.0004   # açık havada uzak pus yoğunluğu (görüş mesafesine bölünür)
var _shaft_weight := 0.0

## KÖY ATMOSFERİ (2026-12-02 kullanıcı: "köylerde AŞIRI atmosfer eksikliği; animede nasıl tarif ediliyorsa öyle"): her köyün kaynak
## kartından (anime kareleri) ışık / renk / pus. Oyuncu köye yaklaştıkça (yarıçapın 1.25 -> 0.85'i) harmanlanır; iç mekânda yok.
## sat: renk doygunluğu, amb / night_amb: gündüz / gece ortam ışığı tonu, fog: pus rengi, fog_add: ek pus yoğunluğu, sun: güneş tonu.
const VILLAGE_ATMO := {
	# Kusa (kusa-card: ep 431 + Kakashi Gaiden): boğuk zeytin yeşili, yıpranmış beton, gece koyu teal; ormanda nemli hafif pus
	# Ame (Narutopedia + anime ep 127-129): hep yağmurlu, sanayileşmiş, gri tek renk, koyu kuleler, yoğun pus
	"ame": {"sat": 0.62, "amb": Color(0.36, 0.4, 0.46), "night_amb": Color(0.12, 0.15, 0.22), "fog": Color(0.42, 0.45, 0.5), "fog_add": 0.0035, "sun": Color(0.72, 0.76, 0.82)},
	# Tetsu (ref LandofIron.png: hiç dinmeyen kar, koyu gri gök, soğuk loşluk)
	"tetsu": {"sat": 0.7, "amb": Color(0.48, 0.5, 0.56), "night_amb": Color(0.12, 0.14, 0.2), "fog": Color(0.62, 0.64, 0.7), "fog_add": 0.0012, "sun": Color(0.8, 0.84, 0.92)},
	# Nami (deniz kasabası: tuzlu, sisli deniz havası, sıcak akşam ışığı — ref Land_of_Waves.png)
	"nami": {"sat": 0.95, "amb": Color(0.54, 0.54, 0.54), "night_amb": Color(0.16, 0.18, 0.22), "fog": Color(0.8, 0.84, 0.86), "fog_add": 0.0010, "sun": Color(1.0, 0.9, 0.78)},
	# Tani (kanyon: sıcak kumtaşı ışığı, nehirden hafif pus)
	"tani": {"sat": 1.0, "amb": Color(0.56, 0.5, 0.44), "night_amb": Color(0.18, 0.15, 0.14), "fog": Color(0.82, 0.74, 0.64), "fog_add": 0.0006, "sun": Color(1.0, 0.92, 0.8)},
	# Shimo (Ayaz Ülkesi: kırağı, soğuk mavi ışık, alçak buz sisi)
	"shimo": {"sat": 0.82, "amb": Color(0.5, 0.56, 0.64), "night_amb": Color(0.14, 0.18, 0.28), "fog": Color(0.76, 0.84, 0.92), "fog_add": 0.0009, "sun": Color(0.86, 0.92, 1.0)},
	# Yu (ref: kaplıca buharı her yerde, sıcak gün batımı tonları): sıcak, süt beyazı pus
	"yu": {"sat": 1.0, "amb": Color(0.56, 0.52, 0.48), "night_amb": Color(0.2, 0.17, 0.16), "fog": Color(0.86, 0.82, 0.76), "fog_add": 0.0009, "sun": Color(1.0, 0.92, 0.8)},
	# Oto (ref: kasvetli kayalık sığınaklar ülkesi; Ses Ülkesi): soluk, mora çalan gri sis, düşük doygunluk
	"oto": {"sat": 0.78, "amb": Color(0.44, 0.42, 0.5), "night_amb": Color(0.14, 0.12, 0.22), "fog": Color(0.56, 0.54, 0.62), "fog_add": 0.0006, "sun": Color(0.9, 0.88, 0.92)},
	# Taki (ref: göl + dev ağaç, tacın altında yeşil-turkuaz loşluk, ışık huzmeleri, nemli hava)
	"taki": {"sat": 1.0, "amb": Color(0.42, 0.56, 0.52), "night_amb": Color(0.12, 0.26, 0.28), "fog": Color(0.5, 0.68, 0.64), "fog_add": 0.0008, "sun": Color(0.92, 1.0, 0.9)},
	"kusa": {"sat": 1.06, "amb": Color(0.5, 0.56, 0.47), "night_amb": Color(0.16, 0.3, 0.34), "fog": Color(0.58, 0.66, 0.6), "fog_add": 0.0009, "sun": Color(1.0, 0.95, 0.84)},
}
var atmo_k := 0.0   # şu anki köy atmosferi ağırlığı (0..1)
var atmo_id := ""


func _atmo_weight() -> void:
	var best := 0.0
	var bid := ""
	if Game.player != null and not space:
		var pp: Vector3 = Game.player.global_position
		if pp.y < Game.terrain_height(pp.x, pp.z) + 800.0:   # iç mekân (dünyanın üstünde kurulu) değil
			var m := Game.to_map(pp)
			for vid in VILLAGE_ATMO:
				var v: Dictionary = Game.village(vid)
				if v.is_empty():
					continue
				var r: float = float(v["r"])
				var k := 1.0 - smoothstep(r * 0.85, r * 1.25, m.distance_to(Vector2(float(v["x"]), float(v["y"]))))
				if k > best:
					best = k
					bid = vid
	if bid != "":
		atmo_id = bid
	atmo_k = move_toward(atmo_k, best, get_process_delta_time() * 0.6)


func _apply_atmo(night: float) -> void:
	if atmo_k <= 0.001 or not VILLAGE_ATMO.has(atmo_id):
		return
	var a: Dictionary = VILLAGE_ATMO[atmo_id]
	var k := atmo_k
	env.adjustment_saturation = lerpf(env.adjustment_saturation, float(a["sat"]), k)
	var amb: Color = (a["amb"] as Color).lerp(a["night_amb"], night)
	env.ambient_light_color = env.ambient_light_color.lerp(amb, k * 0.65)
	var regional_fog: Color = a["fog"]
	regional_fog = regional_fog.lerp(regional_fog.darkened(0.76), night)
	env.fog_light_color = env.fog_light_color.lerp(regional_fog, k * 0.7)
	env.fog_density += float(a["fog_add"]) * k
	sun.light_color = sun.light_color * Color(1, 1, 1).lerp(a["sun"], k)


const DAY_SHADE := 0.17  # gündüz güneş gölgesi tabanının çarpanı (1 = eski soluk gölge)
const DAY_AMB := 0.13     # gündüz ortam ışığı (eski 0.3)
const PAL := {
	# zaman: [zenith, horizon, sun color, sun energy, ambient]
	"night": [Color(0.012, 0.022, 0.065), Color(0.045, 0.065, 0.13), Color(0.67, 0.77, 1.0), 0.20, Color(0.13, 0.19, 0.32)],   # serin ay ışığı, koyu fakat okunur gece
	"dawn": [Color(0.25, 0.32, 0.6), Color(0.98, 0.62, 0.42), Color(1.0, 0.72, 0.52), 0.9, Color(0.55, 0.45, 0.5)],
	"day": [Color(0.16, 0.45, 0.95), Color(0.62, 0.82, 1.0), Color(1.0, 0.88, 0.7), 1.6, Color(0.55, 0.66, 0.88)],
	"dusk": [Color(0.18, 0.2, 0.48), Color(1.0, 0.5, 0.3), Color(1.0, 0.66, 0.46), 0.8, Color(0.5, 0.38, 0.45)],
}


func _ready() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# ortam + yansıma ışığı gökyüzünden: gölgede kalan yer gökten hafif mavi ışık alır (simsiyah olmaz).
	# gök katkısı %75: kalan pay saate göre ambient rengi (gece ay ışığı tonu korunur, şehir karanlıkta kalmaz)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.75
	env.ambient_light_energy = 0.3   # gölgeleri yıkamasın (koyu, belirgin gölge)
	# anime görünüm: filmic ton eşleme renkleri soldurur; lineer + yüksek doygunluk
	# AgX: parlak alanlar (bulut, güneşli duvar) patlamaz; doygunluk 1,35 renk kaybını telafi eder. Pozlama saate bağlı (_process):
	# gündüz 0,8; gece 0,72 (yerel ay/fener ışığı okunur, tüm sahne yapay biçimde açılmaz)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.8
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_strength = 1.1
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.25
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.8)
	env.set_glow_level(4, 0.5)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0009
	env.fog_sky_affect = 0.0
	env.fog_height = 60.0
	env.fog_height_density = 0.0  # yer sisi yok: puslu görünüm olmasın
	env.fog_aerial_perspective = 0.5   # uzak pus gökyüzü renginde: görüş mesafesinin bittiği yer gökle kaynaşır
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	env.ssao_intensity = 2.0
	env.ssao_light_affect = 0.5   # güneşli yerde de etki etsin (0: yalnız ortam ışığını keser, ortam payı düşük olduğundan hiç görünmüyordu)
	env.adjustment_enabled = true   # hafif doygunluk / kontrast: pastel görünümden çıkış (1,18 / 1,08; yumuşak filtre kapalıyken)
	env.adjustment_saturation = 1.35
	env.adjustment_contrast = 1.08
	var we = WorldEnvironment.new()
	we.environment = env
	cam_attr = CameraAttributesPractical.new()
	we.camera_attributes = cam_attr
	add_child(we)
	set_dreamy(bool(Game.settings.get("dreamy", false)))

	sun = DirectionalLight3D.new()
	add_child(sun)
	apply_sun_shadow_profile(int(Game.settings.get("quality", 2)), bool(Game.settings.get("shadows", true)))
	# Yalnız isteğe bağlı hacimsel kip bu tek ana ışığı kullanır.
	env.volumetric_fog_enabled = false
	env.volumetric_fog_length = 80.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_anisotropy = 0.60
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_emission = Color.BLACK
	env.volumetric_fog_emission_energy = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = 0.85
	# gölge süzgeci: yüksek kalitede bir kademe yukarı (orta kademe gölge içinde kumlanma yapıyordu); Game.apply_graphics de aynısını yapar
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if int(Game.settings.get("quality", 2)) >= 2 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)   # ev içi lamba gölgesi: düşük kademe kenarı noktalı yapıyordu

	# anime çizgi + renk post-efekti (kameraya yapışık tam ekran quad)
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/outline_post.gdshader")
	post_mat.render_priority = 120
	post = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(2, 2)
	q.flip_faces = true
	post.mesh = q
	post.material_override = post_mat
	post.extra_cull_margin = 16384
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_make_rain()


func _make_rain() -> void:
	# yağmur: kamerayla birlikte gelen (yerel koordinat) ince damla çizgileri; kameraya çok yakın olanlar solar
	rain = GPUParticles3D.new()
	rain.amount = 2400   # 6000 saydam damla tüm ekranı kaplıyordu (FPS düşüşü)
	rain.lifetime = 0.8
	rain.local_coords = true
	rain.visibility_aabb = AABB(Vector3(-30, -40, -30), Vector3(60, 60, 60))
	var pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 2, 18)
	pm.direction = Vector3(0.12, -1, 0.05)
	pm.spread = 2.0
	pm.initial_velocity_min = 30.0
	pm.initial_velocity_max = 36.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	rain.process_material = pm
	var m = QuadMesh.new()
	m.size = Vector2(0.018, 0.32)   # kısa ince damla: uzun çizgiler ekranı kapatıp kör ediyordu
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.82, 0.9, 1.0, 0.3)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.5
	mat.distance_fade_max_distance = 6.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material = mat
	rain.draw_pass_1 = m
	rain.emitting = false
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	# yere düşen damla halkaları (oyuncunun etrafında)
	splash = GPUParticles3D.new()
	splash.amount = 120
	splash.lifetime = 0.35
	splash.local_coords = false
	splash.visibility_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 10, 40))
	var sp = ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(14, 0.05, 14)
	sp.gravity = Vector3.ZERO
	sp.initial_velocity_min = 0.0
	sp.initial_velocity_max = 0.0
	sp.scale_min = 0.3
	sp.scale_max = 0.6
	var sc = Curve.new()
	sc.add_point(Vector2(0, 0.2))
	sc.add_point(Vector2(1, 1.0))
	var sct = CurveTexture.new()
	sct.curve = sc
	sp.scale_curve = sct
	var grad = Gradient.new()
	grad.set_color(0, Color(0.85, 0.92, 1.0, 0.5))
	grad.set_color(1, Color(0.85, 0.92, 1.0, 0.0))
	var gt = GradientTexture1D.new()
	gt.gradient = grad
	sp.color_ramp = gt
	splash.process_material = sp
	var ring = TorusMesh.new()
	ring.inner_radius = 0.09
	ring.outer_radius = 0.11
	ring.rings = 12
	ring.ring_segments = 3
	var rm = StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.vertex_color_use_as_albedo = true
	ring.material = rm
	splash.draw_pass_1 = ring
	splash.emitting = false
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splash)
	# kar: yavaş süzülen yumuşak taneler (yağmur çizgisi değil)
	snow = GPUParticles3D.new()
	snow.amount = 2500
	snow.lifetime = 7.0
	snow.preprocess = 7.0
	snow.local_coords = true
	snow.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 50, 60))
	var kp = ParticleProcessMaterial.new()
	kp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	kp.emission_box_extents = Vector3(26, 2, 26)
	kp.direction = Vector3(0.2, -1, 0)
	kp.spread = 25.0
	kp.initial_velocity_min = 2.0
	kp.initial_velocity_max = 3.5
	kp.gravity = Vector3(0, -0.6, 0)
	kp.turbulence_enabled = true
	kp.turbulence_noise_strength = 1.2
	kp.turbulence_influence_min = 0.05
	kp.turbulence_influence_max = 0.15
	kp.scale_min = 0.6
	kp.scale_max = 1.3
	snow.process_material = kp
	var q = QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var km = StandardMaterial3D.new()
	km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	km.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	km.albedo_texture = FX.tex_soft
	km.albedo_color = Color(1, 1, 1, 0.9)
	km.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	km.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	km.distance_fade_min_distance = 0.4
	km.distance_fade_max_distance = 1.5
	q.material = km
	snow.draw_pass_1 = q
	snow.emitting = false
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)


var cam_attr: CameraAttributesPractical
## Yumuşak rüya filtresi (anime çizimi hissi): geniş yumuşak parlama (ışık haleleri), uzak mesafede hafif bulanıklık,
## biraz sıcak / pastel renk; kapalıyken keskin klasik görünüm
func set_dreamy(on: bool) -> void:
	if env == null:
		return
	env.glow_intensity = 0.55 if on else 0.3
	env.glow_bloom = 0.06 if on else 0.0
	env.glow_hdr_threshold = 0.95 if on else 1.25
	env.set_glow_level(5, 0.45 if on else 0.0)   # geniş hale
	if cam_attr:
		cam_attr.dof_blur_far_enabled = on
		cam_attr.dof_blur_far_distance = 140.0
		cam_attr.dof_blur_far_transition = 260.0
		cam_attr.dof_blur_amount = 0.05


func attach_post(cam: Camera3D) -> void:
	if not is_instance_valid(post) or not is_instance_valid(cam):
		return   # (ekran efekti düğümü silinmişse oyun buna takılıp açılışı yarıda bırakmasın)
	if post.get_parent():
		post.get_parent().remove_child(post)
	cam.add_child(post)
	post.position = Vector3(0, 0, -0.5)
	post.visible = Game.settings["outline"]


func get_time_of_day() -> float:
	return time_of_day


func _pal(t: float) -> Array:
	# 4 anahtar arasında yumuşak geçiş
	var keys = [[0.0, "night"], [0.2, "night"], [0.27, "dawn"], [0.36, "day"], [0.66, "day"], [0.74, "dusk"], [0.8, "night"], [1.0, "night"]]
	for i in keys.size() - 1:
		var a = keys[i]; var b = keys[i + 1]
		if t >= a[0] and t <= b[0]:
			var k = (t - a[0]) / maxf(0.0001, b[0] - a[0])
			k = k * k * (3.0 - 2.0 * k)
			var A: Array = PAL[a[1]]; var B: Array = PAL[b[1]]
			return [A[0].lerp(B[0], k), A[1].lerp(B[1], k), A[2].lerp(B[2], k), lerpf(A[3], B[3], k), A[4].lerp(B[4], k)]
	return PAL["day"]


func _process(dt: float) -> void:
	if not Game.paused:
		time_of_day = fmod(time_of_day + dt / DAY_LENGTH, 1.0)
	var p = _pal(time_of_day)
	var night = 1.0 - smoothstep(0.2, 0.3, time_of_day) + smoothstep(0.72, 0.82, time_of_day)
	night = clampf(night, 0.0, 1.0)
	env.tonemap_exposure = lerpf(0.8, 0.72, night)
	# Gökteki disk ve DirectionalLight aynı yörüngeyi kullanır.
	var ang: float = (time_of_day - 0.25) * TAU
	var phase: float = sin(ang)
	var hz := Vector3(cos(ang), 0.0, 0.55).normalized()
	var el: float = deg_to_rad(33.0) * phase
	var solar_dir: Vector3 = hz * cos(el) + Vector3.UP * sin(el)
	var lunar_dir: Vector3 = -solar_dir
	var key_dir: Vector3 = solar_dir if phase >= 0.0 else lunar_dir
	# Ufuktaki ana ışık yönü değişimi, enerji sıfıra yakınken olur.
	var horizon_fade: float = smoothstep(0.0, 0.18, absf(phase))
	sun.look_at_from_position(Vector3.ZERO, -key_dir, Vector3.UP)
	sky_mat.set_shader_parameter("solar_dir", solar_dir)
	sky_mat.set_shader_parameter("lunar_dir", lunar_dir)

	# bölgesel hava durumu
	_update_weather(dt)
	# saç/kumaş rüzgârı (ikincil hareket): hava durumuna göre
	var wtar = {"kum fırtınası": Vector3(7.0, 0, 2.5), "yağmur": Vector3(2.5, 0, 1.0), "kar": Vector3(2.0, 0, 0.6), "sis": Vector3(0.3, 0, 0.1)}.get(weather, Vector3(0.8, 0, 0.35))
	Dangle.wind = Dangle.wind.lerp((wtar as Vector3) * (0.4 + 0.6 * overcast if weather != "açık" else 1.0), clampf(dt * 0.5, 0.0, 1.0))
	var storm_zen := Color(0.4, 0.42, 0.48).lerp(Color(0.025, 0.035, 0.065), night)
	var storm_hor := Color(0.55, 0.57, 0.62).lerp(Color(0.055, 0.07, 0.11), night)
	var zen: Color = p[0].lerp(storm_zen, overcast * 0.45)
	var hor: Color = p[1].lerp(storm_hor, overcast * 0.45)
	sun.light_color = p[2]
	# doygunluk güneş sıcaklığına göre: gündüz 1,35 (AgX telafisi); şafak / akşam turuncu güneşte 1,05 (yoksa her şey turuncuya boğuluyordu)
	var warm = clampf((0.78 - p[2].b / maxf(p[2].r, 0.01)) / 0.32, 0.0, 1.0)
	env.adjustment_saturation = lerpf(1.35, 1.05, warm)
	sun.light_energy = float(p[3]) * horizon_fade * (1.0 - overcast * lerpf(0.4, 0.72, night))
	# gündüz gölgesi: öğle ışığında gölge tabanı açık kaldığından gölgeler seçilmiyordu ("gündüz gölge yok gibi"); güneş güçlendikçe
	# gölge tabanı kısılır ve ortam ışığı düşer. Akşam / gece (beğenilen görünüş) aynı kalır.
	var dayk = smoothstep(1.0, 1.5, float(p[3])) * (1.0 - overcast * 0.5)
	var shade: float = lerpf(1.0, DAY_SHADE, dayk)
	RenderingServer.global_shader_parameter_set("g_shade", shade if space else lerpf(shade, 0.42, night))
	if not space:
		env.ambient_light_energy = lerpf(lerpf(0.3, DAY_AMB, dayk), 0.12, night)
	var storm_amb := Color(0.5, 0.52, 0.58).lerp(Color(0.09, 0.12, 0.19), night)
	env.ambient_light_color = p[4].lerp(storm_amb, overcast * 0.35)
	var fog_tint := Color(0.45, 0.65, 0.95).lerp(Color(0.045, 0.07, 0.14), night)
	env.fog_light_color = hor.lerp(fog_tint, 0.4)
	if weather == "kar":
		env.fog_light_color = env.fog_light_color.lerp(Color(0.85, 0.89, 0.95).lerp(Color(0.13, 0.17, 0.24), night), clampf(overcast * 1.2, 0.0, 1.0))   # tipi: beyaz pus
		env.fog_density = maxf(env.fog_density, 0.0035 * overcast)
	if weather == "kum fırtınası":
		env.fog_light_color = env.fog_light_color.lerp(Color(0.78, 0.62, 0.42).lerp(Color(0.16, 0.115, 0.09), night), clampf(overcast * 1.2, 0.0, 1.0))   # kum pusu
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.72, 0.6, 0.44).lerp(Color(0.14, 0.105, 0.09), night), clampf(overcast, 0.0, 1.0) * 0.7)   # gölgeler mavi değil kum tonlu
	var fog_base = fog_k / maxf(0.4, float(Game.settings["view"]))
	env.fog_density = lerpf(fog_base, 0.006, overcast * (1.0 if weather in ["sis", "kum fırtınası"] else 0.08))
	# Gündüz sinematik renk/derinlik: köylerin kendine özgü tonu sonra uygulanır.
	# Gecenin normal ve Zifiri kiplerine dokunma.
	var cinema_level: int = clampi(int(Game.settings.get("atmosphere_quality", 1)), 0, 2)
	var cinema_inside: bool = is_instance_valid(Interiors.inst) and Interiors.inst.inside != ""
	var cinema_outdoor: bool = not space and not cinema_inside and not bool(Game.settings.get("potato", false))
	var cinema_day: float = (1.0 - smoothstep(0.02, 0.65, night)) if cinema_outdoor and cinema_level > 0 else 0.0
	var golden_hour: float = 1.0 - smoothstep(0.12, 0.65, absf(sin((time_of_day - 0.25) * TAU)))
	var clear_sky: float = 1.0 - clampf(float(overcast), 0.0, 1.0)
	var golden: float = cinema_day * golden_hour * clear_sky
	# Gölge rengi soğuk kalır; aydınlık alanlar hafif sıcak. Mevcut gölge atlası ve split sayısı aynı.
	sun.light_color = sun.light_color.lerp(sun.light_color * Color(1.0, 0.96, 0.91), cinema_day * 0.45)
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.45, 0.58, 0.76), cinema_day * clear_sky * 0.18)
	# Temas gölgesini küçük alana toplar; SSAO kapalıysa açmaz, atlas/bölme sayısı değişmez.
	env.ssao_radius = lerpf(1.5, 1.2, cinema_day)
	env.ssao_intensity = lerpf(2.0, 1.85, cinema_day)
	sun.shadow_blur = lerpf(SUN_BLUR, SUN_BLUR + 0.12, golden)   # keskin gölge profili tabanı (apply_sun_shadow_profile)
	# Uzak renk perspektifi: ön plandaki karakteri sis içinde yıkamak yerine uzak siluetleri ayırır.
	hor = hor.lerp(Color(0.92, 0.70, 0.47), golden * 0.19)
	env.fog_light_color = env.fog_light_color.lerp(hor, cinema_day * clear_sky * 0.22)
	env.fog_density *= 1.0 + cinema_day * clear_sky * 0.26
	env.fog_aerial_perspective = lerpf(0.5, 0.72, cinema_day)
	env.fog_sun_scatter = cinema_day * clear_sky * lerpf(0.055, 0.17, golden_hour)
	_atmo_weight()
	_apply_atmo(night)
	_update_sun_shafts(dt, cinema_level, cinema_outdoor, cinema_day, golden_hour, clear_sky)
	sky_mat.set_shader_parameter("cinematic_day", cinema_day)
	sky_mat.set_shader_parameter("golden_hour", golden)
	# İsteğe bağlı zifiri gece; normal ayarlar ve kapalı mekânlar aynen kalır.
	# Hava/köy paletinden SONRA uygula ki sis veya kar geceleri tekrar aydınlatmasın.
	var indoors: bool = is_instance_valid(Interiors.inst) and Interiors.inst.inside != ""
	var dark_night: float = smoothstep(0.55, 0.98, night) * 0.9 if bool(Game.settings.get("dark_night", false)) and not space and not indoors else 0.0
	if dark_night > 0.0:
		sun.light_energy = lerpf(sun.light_energy, minf(sun.light_energy, 0.07), dark_night)
		env.ambient_light_energy = lerpf(env.ambient_light_energy, minf(env.ambient_light_energy, 0.11), dark_night)
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.08, 0.095, 0.14), dark_night)
		env.fog_light_color = env.fog_light_color.lerp(Color(0.02, 0.028, 0.045), dark_night)
	# Tonemap/ekrana karartma uygulama: meşale, fener ve jutsu ışıkları karanlığı gerçekten delmeli.
	RenderingServer.global_shader_parameter_set("g_dark_night", dark_night)
	sky_mat.set_shader_parameter("dark_night", dark_night)
	sky_mat.set_shader_parameter("zenith", zen)
	sky_mat.set_shader_parameter("horizon", hor)
	sky_mat.set_shader_parameter("sun_tint", p[2])
	sky_mat.set_shader_parameter("night", night)
	RenderingServer.global_shader_parameter_set("g_night", smoothstep(0.35, 0.9, night))   # toon (pencere/fener) + fener dizileri
	sky_mat.set_shader_parameter("overcast", overcast)

	# efekt uniform'ları
	flash = maxf(0.0, flash - dt * 3.0)
	tint = tint.lerp(tint_target, minf(1.0, dt * 5.0))
	post_mat.set_shader_parameter("flash", flash)
	post_mat.set_shader_parameter("tint", tint)
	var cam = get_viewport().get_camera_3d()
	if cam:
		rain.global_position = cam.global_position + Vector3(0, 14, 0)
		snow.global_position = cam.global_position + Vector3(0, 12, 0)
		var fp = Game.player.global_position if Game.player else cam.global_position
		splash.global_position = Vector3(fp.x, Game.ground_height(fp.x, fp.z) + 0.03, fp.z)
	if space:
		_space_look()


## Hacimsel güneş huzmesi: varsayılan kapalı; yalnız kullanıcı seçerse ve Forward+ ise.
## Gerçek yönden gelen gölge/ışık, sabit ikinci bir DirectionalLight veya screen-space radial blur yok.
func _update_sun_shafts(dt: float, level: int, outdoor: bool, day: float, golden_hour: float, clear_sky: float) -> void:
	var supported: bool = level == 2 and outdoor and RenderingServer.get_current_rendering_method() == "forward_plus"
	if not supported or day <= 0.001:
		_shaft_weight = 0.0
		if env.volumetric_fog_enabled:
			env.volumetric_fog_enabled = false
		return
	# Gölge kapalıysa yapraklardan süzülen ışık da yok; kullanıcı ayarını zorla açma.
	var strength: float = day * clear_sky * (1.0 if bool(Game.settings.get("shadows", true)) else 0.4)
	_shaft_weight = move_toward(_shaft_weight, strength, dt * 1.8)
	var active: bool = _shaft_weight > 0.01
	if env.volumetric_fog_enabled != active:
		env.volumetric_fog_enabled = active
	if not active:
		return
	env.volumetric_fog_density = lerpf(0.0018, 0.0035, golden_hour) * _shaft_weight
	env.volumetric_fog_albedo = Color(0.79, 0.87, 1.0).lerp(Color(1.0, 0.89, 0.73), golden_hour * 0.55)


func _update_weather(dt: float) -> void:
	# bölgeye göre baskın hava: Yağmur Ülkesi hep yağmurlu, Su Ülkesi sisli, Rüzgar çölü kum fırtınası
	var reg = "açık"
	if Game.player:
		var m = Game.to_map(Game.player.global_position)
		for c in Game.world_info["countries"]:
			if m.distance_to(Vector2(c["x"], c["y"])) < float(c["r"]) * 0.8:
				match c["id"]:
					"rain": reg = "yağmur"
					"water": reg = "sis"
					"wind": reg = "kum fırtınası" if fmod(time_of_day * 3.0, 1.0) < 0.3 else "açık"
					"iron", "frost": reg = "kar"
	weather_t -= dt
	if weather_t <= 0.0:
		weather_t = randf_range(120, 300)
		region_weather = ["açık", "açık", "açık", "açık", "açık", "bulutlu", "yağmur"].pick_random()
	weather = reg if reg != "açık" else region_weather
	if Cheats.weather != "":
		weather = Cheats.weather   # Ayarlar > Hileler: zorlanan hava
	var target_overcast = {"açık": 0.0, "bulutlu": 0.5, "yağmur": 0.85, "sis": 0.7, "kum fırtınası": 0.8, "kar": 0.6}.get(weather, 0.0)
	overcast = move_toward(overcast, target_overcast, dt * 0.08)
	var indoor = Game.player != null and Game.player.global_position.y > Game.terrain_height(Game.player.global_position.x, Game.player.global_position.z) + 800.0
	rain.emitting = weather == "yağmur" and overcast > 0.4 and not indoor
	splash.emitting = rain.emitting
	snow.emitting = weather == "kar" and overcast > 0.3 and not indoor


## Kamui Kūkan (world/kamui_space.gd): oyuncu boyuttayken gök yok (simsiyah boşluk), pus karanlığa gömer, ışık tepeden
## soğuk ve düz (anime karelerinde gölge yok), gece / hava etkisi yok. Kapanınca saat döngüsü kaldığı yerden sürer.
var space := false


## Keskin anime gölgesi (ChatGPT yaması, GitHub issue #1, 2026-12-13): yarı gölgeli PCSS kapalı (açısal boyut 0), ilk kademe
## 16 / 26 / 35 m (eskiden ~17 m, gerisi kaba kademede bulanıyordu), süzgeç orta. Yalnız kurulumda ve ayar değişince çağrılır.
const SUN_BLUR := 0.35
func apply_sun_shadow_profile(quality: int, enabled: bool) -> void:
	if not is_instance_valid(sun):
		return
	var q := clampi(quality, 0, 2)
	sun.shadow_enabled = enabled and not space
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = [65.0, 100.0, 140.0][q]
	sun.directional_shadow_split_1 = [0.25, 0.26, 0.25][q]
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.82
	sun.light_angular_distance = 0.0
	sun.shadow_blur = SUN_BLUR
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if q >= 1 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 2048][q], true)


func set_space(on: bool) -> void:
	space = on
	if not on:
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.3
		env.fog_aerial_perspective = 0.5
		sun.shadow_enabled = Game.settings["shadows"]
	else:
		_space_look()


func _space_look() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.01, 0.016)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.7, 0.82)
	env.ambient_light_energy = 0.75
	env.fog_light_color = Color(0.008, 0.01, 0.016)
	env.fog_density = 0.0042
	env.fog_aerial_perspective = 0.0
	env.fog_sun_scatter = 0.0
	env.volumetric_fog_enabled = false
	_shaft_weight = 0.0
	env.tonemap_exposure = 0.9
	env.adjustment_saturation = 1.0
	sun.light_color = Color(0.8, 0.88, 1.0)
	sun.light_energy = 0.7
	sun.shadow_enabled = false
	sun.look_at_from_position(Vector3.ZERO, -Vector3(-0.35, 0.85, 0.4).normalized(), Vector3.UP)
	rain.emitting = false
	splash.emitting = false
	snow.emitting = false
	RenderingServer.global_shader_parameter_set("g_night", 0.0)
	RenderingServer.global_shader_parameter_set("g_dark_night", 0.0)
	sky_mat.set_shader_parameter("dark_night", 0.0)
	Dangle.wind = Vector3(0.15, 0, 0.05)


## Kamera sarsıntısı / ekran efektleri (dövüş için)
func add_shake(a: float) -> void:
	shake = maxf(shake, a)


func screen_flash(a: float) -> void:
	flash = maxf(flash, a)


func set_tint(c: Color) -> void:
	tint_target = c


## Geçici renk: süre dolunca kendisi temizler (çağıran düşman ölse bile ekran renkli kalmaz)
func flash_tint(c: Color, dur: float) -> void:
	tint_target = c
	get_tree().create_timer(dur).timeout.connect(set_tint.bind(Color(0, 0, 0, 0)))

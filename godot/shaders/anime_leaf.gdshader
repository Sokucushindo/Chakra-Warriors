shader_type spatial;
// Anime ağaç yaprak kartları (AnimeTree): yaprak öbeği atlası (R = yaprak parlaklığı, A = kesme), köşe rengi = öbeğin tonu
// (taç üstü açık, altı koyu; MultiMesh örnek rengi de çarpılır: yanık/kararmış ağaç). Normal taç merkezinden dışa: kütle gölgesi.
// Rüzgâr: toon.gdshader "sway" ile AYNI formül (gövde ve yapraklar birlikte salınır) + yaprak titreşimi.
render_mode cull_disabled, diffuse_toon, specular_disabled;

global uniform float g_shade;   // güneş gölgesinin koyuluğu: gündüz < 1 (gölge tabanı kısılır), akşam / gece 1
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float alpha_cut = 0.5;
uniform float sway = 1.0;
uniform float flutter = 1.0;
uniform float billboard = 1.0;   // kameraya dönen kart payı (CUSTOM0.w = kart boyu > 0 olanlar)
uniform vec3 shadow_tint = vec3(0.32, 0.4, 0.47);
global uniform float g_night;

void vertex() {
	// kabarık taç: kart ekran düzlemine döner (her açıdan dolu görünür). Gölge çiziminde (ortografik) dönmez: gölge kıpırdamasın
	if (CUSTOM0.w > 0.0 && billboard > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) {
		vec3 rw = INV_VIEW_MATRIX[0].xyz;
		vec3 uw = INV_VIEW_MATRIX[1].xyz;
		mat3 mb = mat3(MODEL_MATRIX);
		vec3 off = inverse(mb) * ((rw * CUSTOM1.x + uw * CUSTOM1.y) * CUSTOM0.w * length(mb[0]));
		VERTEX = mix(VERTEX, CUSTOM0.xyz + off, billboard);
	}
	if (sway > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float k = max(VERTEX.y - 1.5, 0.0);
		float ph = w.x * 0.13 + w.z * 0.09;
		float gust = 0.6 + 0.4 * sin(TIME * 0.35 + ph * 0.5);
		float s = (sin(TIME * 1.3 + ph) * 0.7 + sin(TIME * 2.9 + ph * 1.7) * 0.3) * sway * k * 0.026 * gust;
		float fl = sin(TIME * 7.0 + w.x * 1.9 + w.y * 2.3 + w.z * 1.3) * sway * 0.035 * smoothstep(2.5, 5.0, k);
		// yaprak kartı titreşimi: kartın köşeleri kendi içinde hafifçe dalgalanır (öbek nefes alır)
		float lf = sin(TIME * 3.1 + w.x * 0.7 + w.z * 0.9 + UV.x * 6.0) * 0.06 * flutter * smoothstep(1.0, 4.0, k);
		VERTEX.x += s + fl + lf;
		VERTEX.z += s * 0.7 - fl * 0.6 + lf * 0.6;
		VERTEX.y += fl * 0.5 + lf * 0.3;
	}
}

void fragment() {
	vec4 t = texture(leaf_tex, UV);
	// discard yerine alfa-kesme: Godot görünürlük aralığı geçişini (dither fade) uygulayabilsin; yoksa uzak/yakın
	// model değişimi ve uzakta kayboluş sert "pop" oluyordu
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	// yaprak parlaklığı tona çarpılır: açık yapraklar canlı sarı-yeşile, koyular derin yeşile kayar
	float b = t.r;
	vec3 vc = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));   // taşan (eksi) değerin kuvveti geçersiz sayı üretir (siyah kare)
	vc = mix(vc / 12.92, pow((vc + 0.055) / 1.055, vec3(2.4)), step(0.04045, vc));   // sRGB -> lineer (yoksa soluk/beyazımsı)
	vec3 c = vc * mix(0.58, 1.10, b);
	c = mix(c, c * vec3(1.03, 1.04, 0.94), smoothstep(0.75, 1.0, b) * 0.50);
	ALBEDO = c * (1.0 - g_night * 0.35);
	ROUGHNESS = 0.02;   // çizgi efekti yaprak kartlarının içine karalama çizmesin (çimen gibi)
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// iki keskin bant: güneşli yüz / yarı gölge / öbek altı (anime boyama)
	float t = smoothstep(-0.25, -0.15, ndl) * 0.45 + smoothstep(0.25, 0.35, ndl) * 0.55;
	float lit = t * clamp(ATTENUATION, 0.0, 1.0);   // gölgedeki yaprak gerçekten gölgede (eskiden ışığın %55'i kalıyordu)
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 shade = mix(shadow_tint * mix(1.0, g_shade, 0.6), vec3(1.0), lit);
		DIFFUSE_LIGHT += LIGHT_COLOR * shade / PI;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * (0.35 + 0.65 * t) * ATTENUATION / PI;
	}
}

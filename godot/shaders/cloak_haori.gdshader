// Bağ Modu ceketi (haori; CloakLook._haori): canavarın chakra dokusu (cloak_style), etekte kara alev dilleri, yakada
// canavarın kuyruk sayısı kadar magatama (ref refs/fx/kurama_link: Naruto'nun Bağ Modu ceketi). UV: x yan yana, y yakadan eteğe
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, blend_mix;
#include "res://shaders/cloak_style.gdshaderinc"
uniform int tomoe_n = 9;
uniform float rikudo = 0.0;   // Altı Yol Bilge Modu da açık: sırtta dokuz magatamalı halka (ref NTCM and SPSM)
uniform float six_paths = 0.0;   // On Kuyruk jinchūriki (Obito / Madara ref): alev etek yok; etekte magatama sırası + yırtık kenar
uniform vec4 hem_col : source_color = vec4(0.05, 0.03, 0.02, 1.0);
varying vec3 wp;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	vec4 s = cloak_shade(rim, wp, lp, TIME);
	vec3 c = s.rgb;
	// etekte kara alev dilleri (yukarı yalar)
	float x = UV.x * 22.0;
	float tongue = 0.9 - 0.09 * pow(abs(sin(x * 1.5708 + sin(TIME * 2.0 + x) * 0.3)), 0.6) + vn(vec2(x, TIME * 1.5)) * 0.05;
	float hem = step(tongue, UV.y) * (1.0 - six_paths);
	c = mix(c, hem_col.rgb, hem);
	if (six_paths > 0.5) {
		// yırtık etek ucu (Obito'nun ikinci dönüşümü): düzensiz sivri parçalar
		float torn = 0.93 + 0.06 * abs(sin(UV.x * 31.0)) * vn(vec2(UV.x * 17.0, 3.0));
		if (UV.y > torn) discard;
	}
	// yakada magatamalar (ön kenarlar boyunca, iki yanda yarı yarıya)
	float mk = 0.0;
	for (int i = 0; i < 10; i++) {
		if (i >= tomoe_n) break;
		float side = (i % 2 == 0) ? 0.06 : 0.94;
		float yy = 0.05 + float(i / 2) * 0.045;
		vec2 q = vec2((UV.x - side) * 3.2, UV.y - yy);
		if (length(q) < 0.016) mk = 1.0;
	}
	// Altı Yol: sırtın ortasında (UV.x 0.5) halka + çevresinde dokuz magatama
	if (rikudo > 0.5) {
		vec2 bq = vec2((UV.x - 0.5) * 3.0, UV.y - 0.3);
		float br = length(bq);
		if (abs(br - 0.075) < 0.008) mk = 1.0;
		for (int i = 0; i < 9; i++) {
			float b = float(i) * 0.6981;
			if (length(bq - vec2(cos(b), sin(b)) * 0.13) < 0.018) mk = 1.0;
		}
	}
	if (six_paths > 0.5) {   // etekte dokuz magatama (Madara'nın Altı Yol ceketi)
		for (int i = 0; i < 9; i++) {
			vec2 q = vec2((UV.x - (0.14 + float(i) * 0.09)) * 3.2, UV.y - 0.84);
			float d = length(q);
			float tail = length(q - vec2(-0.012, 0.022)) < 0.01 ? 1.0 : 0.0;
			if (d < 0.019 || tail > 0.5) mk = 1.0;
		}
	}
	// yaka şeridi
	if (UV.y < 0.025) mk = max(mk, 0.7);
	c = mix(c, hem_col.rgb, mk);
	ALBEDO = c;
	// opak (2026-12-08): yarı saydam çizimde arka panelin içi ön açıklıktan bedenin üstüne biniyordu
}

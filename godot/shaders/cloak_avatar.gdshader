// Bijū chakra avatarı (tam bağda tam dönüşüm; CloakLook.avatar_mat): canavarın bedeni etten değil kendi chakrasından —
// canavarın kendi pelerin dokusu (cloak_style), kenarda parlak alev, gövdeyi saran kara mühür kuşakları (Kurama Bağ Modu'nun dev
// altın Kurama'sındaki kara çizgiler gibi), içten yanan çekirdek
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, blend_mix;
#include "res://shaders/cloak_style.gdshaderinc"
uniform float band_scale = 0.35;   // kuşak sıklığı (canavarın boyuna göre)
uniform float near_fade = 0.0;
varying vec3 wp;
varying vec3 lp;
varying float camd;
void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	camd = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	vec4 s = cloak_shade(rim, wp * 0.12, lp, TIME);
	vec3 c = mix(s.rgb, vec3(1.0, 0.98, 0.9), pow(rim, 2.5) * 0.7);
	// 2026-12-08 kullanıcı: "dönüşümden sonraki çizgiler bile yanlış": canavarı zebra gibi saran yatay kuşaklar animede yok, kaldırıldı
	float band = 1.0;
	float mk = 1.0 - smoothstep(0.015, 0.03, band);
	c = mix(c, mark_col.rgb, mk * 0.9);
	ALBEDO = c;
	float a = clamp(0.82 + rim * 0.18, 0.0, 1.0);
	if (near_fade > 0.0) a *= smoothstep(near_fade * 0.25, near_fade, camd);
	ALPHA = max(a, mk * 0.9);
}

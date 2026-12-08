// Sürüm 2 (koyu, opak) örtü: derinlik yazar ki içindeki yüz / saç görünmesin. Jinchūriki pelerini gövde örtüsü (CloakLook): bedenin derili örgüsü dışa şişer, canavara özgü doku (cloak_style)
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;
#include "res://shaders/cloak_style.gdshaderinc"
uniform float grow = 0.06;
uniform float boil = 1.0;
varying vec3 wp;
varying vec3 lp;
void vertex() {
	float b = vn(VERTEX.xy * 9.0 + TIME * 2.0) * 0.6 + vn(VERTEX.zy * 7.0 - TIME * 1.5) * 0.4;
	VERTEX += NORMAL * grow * (0.75 + b * 0.7 * boil);
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	vec4 s = cloak_shade(rim, wp, lp, TIME);
	float mk = seal_marks(lp);
	ALBEDO = mix(s.rgb, mark_col.rgb, mk);
	ALPHA = max(s.a, mk * 0.95);
}

// Jinchūriki pelerini gövde örtüsü (CloakLook): bedenin derili örgüsü dışa şişer, canavara özgü doku (cloak_style)
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, blend_mix;
#include "res://shaders/cloak_style.gdshaderinc"
uniform float grow = 0.06;
uniform float boil = 1.0;
uniform float solid = 0.0;
uniform float bright = 1.0;
uniform float head_cut = 0.0;   // >0: boyun üstü örtülmez (yüz / baş kendi teninde; mod bedeni)   // mod bedeni: parlak chakra (çamur rengi değil)
uniform vec3 eye_a = vec3(0.0);   // yüz örtüsü: göz açıklığı delinir (gözler görünsün), yüz örgüsü uzayında
uniform vec3 eye_b = vec3(0.0);
uniform float eye_r = 0.0;   // giysi çıkarılınca (mod kıyafeti) chakra bedeni opak: altta çıplak beden seçilmesin
varying vec3 wp;
varying vec3 lp;
varying vec3 rp;   // dinlenme pozu konumu (mühür işaretleri)
void vertex() {
	float b = vn(VERTEX.xy * 9.0 + TIME * 2.0) * 0.6 + vn(VERTEX.zy * 7.0 - TIME * 1.5) * 0.4;
	VERTEX += NORMAL * grow * (0.75 + b * 0.7 * boil);
	lp = VERTEX;
	rp = CUSTOM0.xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (head_cut > 0.0 && rp.y > head_cut) discard;
	if (eye_r > 0.0) {
		vec3 da = (lp - eye_a) * vec3(1.0, 1.7, 0.6);
		vec3 db = (lp - eye_b) * vec3(1.0, 1.7, 0.6);
		if (min(length(da), length(db)) < eye_r) discard;
	}
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	vec4 s = cloak_shade(rim, wp, lp, TIME);
	float mk = seal_marks(rp);
	ALBEDO = mix(min(s.rgb * bright, vec3(1.0)), mark_col.rgb, mk);
	ALPHA = max(max(s.a, mk * 0.95), solid);
}

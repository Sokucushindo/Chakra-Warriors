// Jinchūriki pelerini parçaları (kuyruk, kulak, boynuz, kanat, dokunaç; CloakLook): aynı canavar dokusu + kendi salınımı.
// Kuyruk örgüsü yerel +Z boyunca kurulur: uca doğru artan kıvrılma (sway), kanat çırpma (flap).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, blend_mix;
#include "res://shaders/cloak_style.gdshaderinc"
uniform float solid = 0.0;      // mod parçaları dolu (On Kuyruk tarzı; cam gibi saydam değil)
uniform float sway = 0.0;      // kuyruk kıvrılma genliği (m)
uniform float len = 1.0;       // kuyruk boyu
uniform float phase = 0.0;
uniform float speed = 2.4;
uniform float flap = 0.0;      // kanat çırpma (rad)
varying vec3 wp;
varying vec3 lp;
void vertex() {
	if (sway > 0.0) {
		float t = clamp(VERTEX.z / len, 0.0, 1.0);
		float k = t * t;
		VERTEX.x += sin(TIME * speed + t * 3.2 + phase) * sway * k;
		VERTEX.y += cos(TIME * speed * 0.8 + t * 2.6 + phase * 1.7) * sway * 0.55 * k;
	}
	if (flap > 0.0) {
		float ang = sin(TIME * 34.0 + phase) * flap * clamp(abs(VERTEX.x) * 2.0, 0.0, 1.0);
		VERTEX.y += sin(ang) * abs(VERTEX.x);
	}
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float rim = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	vec4 s = cloak_shade(rim, wp, lp, TIME);
	ALBEDO = s.rgb;
	ALPHA = max(s.a, solid);
}

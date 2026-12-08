// Jinchūriki Sürüm 2 kemikleri: krem toon kemik + koyu anime kenar çizgisi (outline=true geçişi).
// bias: kemik derinlikte kameraya doğru itilir — örtünün (shroud) kalınlığını geçer ama bedenin ARKASINDAKİ kemik
// (karakter arkadan görülürken ön kol, kaburga) gövdenin arkasında kalır.
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_front;
uniform bool outline = false;
uniform float bias = 0.12;
uniform float width = 0.006;
uniform vec4 col : source_color = vec4(0.95, 0.91, 0.8, 1.0);
uniform vec4 line : source_color = vec4(0.2, 0.03, 0.02, 1.0);
varying float shade;

void vertex() {
	vec3 vtx = VERTEX + (outline ? NORMAL * width : vec3(0.0));
	vec4 v = MODELVIEW_MATRIX * vec4(vtx, 1.0);
	v.xyz += normalize(-v.xyz) * bias;
	POSITION = PROJECTION_MATRIX * v;
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	shade = dot(n, normalize(vec3(0.35, 0.8, 0.5)));
}

void fragment() {
	if (outline) {
		ALBEDO = line.rgb;
	} else {
		// iki ton cel: aydınlık krem, gölgede sıcak gri
		float s = step(0.05, shade);
		ALBEDO = mix(col.rgb * vec3(0.62, 0.55, 0.5), col.rgb, s);
	}
}

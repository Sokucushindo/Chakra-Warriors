shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Inuzuka ninken tüyü (Blender modeli, plan/blender/assets/inuzuka_dogs.py compose_coat/compose_ear ile aynı formül):
// gövde maskesi R = gölge payı, G = karın/alt renk payı, B = mürekkep çizgi; kulak maskesi R = kulak rengi payı.
// Renkler sRGB verilir (Blender tarafındaki COATS), sonuç doğrusala çevrilir.
uniform sampler2D mask_tex : filter_linear_mipmap;
uniform vec3 c_body = vec3(0.96, 0.93, 0.87);
uniform vec3 c_under = vec3(1.0, 0.98, 0.94);
uniform vec3 c_ear = vec3(0.45, 0.32, 0.27);
uniform vec3 s_body = vec3(0.7);
uniform vec3 s_under = vec3(0.7);
uniform bool is_ear = false;
const vec3 INK = vec3(0.10, 0.08, 0.09);

vec3 to_lin(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void fragment() {
	vec3 m = texture(mask_tex, UV).rgb;
	vec3 o;
	if (is_ear) {
		o = mix(c_body, c_ear, m.r);
	} else {
		vec3 col = mix(c_body, c_under, m.g);
		vec3 sh = mix(s_body, s_under, m.g);
		o = mix(col, sh, m.r);
		o = mix(o, INK, m.b);
	}
	ALBEDO = to_lin(o);
	ROUGHNESS = 1.0;
}

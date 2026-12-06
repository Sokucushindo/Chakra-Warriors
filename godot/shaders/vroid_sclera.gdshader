// VRoid göz akı: dōjutsu tüm gözü kaplayınca (Rinnegan) göz akı da boyanır; iki göz ayrı (model uzayı x işareti)
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 tint_r : source_color = vec4(1.0);   // sağ göz (model -x)
uniform vec4 tint_l : source_color = vec4(1.0);   // sol göz (model +x)
uniform float rings_r = 0.0;
uniform float rings_l = 0.0;
uniform vec3 eye_c_r = vec3(-0.032, 1.62, 0.08);
uniform vec3 eye_c_l = vec3(0.032, 1.62, 0.08);
uniform float iris_r3 = 0.011;
varying vec3 lp;

// Rinnegan: model uzayında göz merkezinden ince, eşit aralıklı halkalar — iris ve göz akı kesintisiz (referans: Sasuke/Nagato)
// 2026-12-06 (Discord referansı, kullanıcı onayıyla): siyah bebek, koyu mor iç disk, dışında geniş aralıklı kalın siyah halkalar.
// Ölçüler referans gözden (yarı yükseklik 250 px, yarı genişlik 410 px) oyun gözüne (85 x 235 px, ir ~ yarı yükseklik) oranlandı:
// bebek 0.24 ir, iç disk 0.62 ir, halka aralığı 0.72 ir, çizgi 0.08 ir (ilk denemede 0.36 hâlâ sıktı) -> göz yarısında 4-5 halka (eskiden 10-12 ince halka).
vec3 rinne_col(vec3 p, vec3 c, float ir) {
	float d = length((p - c).xy) / ir;
	float aa = fwidth(d) * 0.8 + 0.002;
	vec3 col = mix(vec3(0.34, 0.23, 0.47), vec3(0.30, 0.20, 0.42), clamp((d - 0.62) / 2.5, 0.0, 1.0));
	col = mix(vec3(0.19, 0.10, 0.29), col, smoothstep(0.62 - aa, 0.62 + aa, d));
	float rr = d - 0.62;
	float dl = rr < -0.03 ? 1e3 : abs(rr - round(rr / 0.72) * 0.72);
	col = mix(col, vec3(0.05, 0.03, 0.07), 1.0 - smoothstep(0.05 - aa, 0.05 + aa, dl));
	col = mix(vec3(0.02, 0.01, 0.03), col, smoothstep(0.24 - aa, 0.24 + aa, d));
	return col;
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec4 tx = texture(tex, UV);
	bool left = lp.x > 0.0;
	vec3 t = left ? tint_l.rgb : tint_r.rgb;
	float rg = left ? rings_l : rings_r;
	vec3 c = tx.rgb * t;
	if (rg > 0.5) {
		c = rinne_col(lp, left ? eye_c_l : eye_c_r, iris_r3);
	}
	if (tx.a < 0.5) discard;
	ALBEDO = c;
}

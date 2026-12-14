shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_schlick_ggx, depth_draw_always;

uniform vec4 deep : source_color = vec4(0.07, 0.25, 0.42, 1.0);
uniform vec4 shallow : source_color = vec4(0.22, 0.62, 0.72, 1.0);
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float murk = 0.12;
uniform float surface_displacement : hint_range(0.0, 1.0) = 1.0;
uniform float shore_foam_width : hint_range(0.05, 1.0) = 0.28;
global uniform float g_dark_night;

#include "res://shaders/water_ripples.gdshaderinc"

varying vec3 wpos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	VERTEX.y += surface_displacement * (sin(wp.x * 0.08 + t * 1.2) * 0.12
		+ cos(wp.z * 0.07 + t) * 0.12);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME;
	float dist_cam = length(VERTEX);
	// Distant micro-wave detail fades gracefully instead of sparkling/aliasing.
	float detail = 1.0 - smoothstep(28.0, 115.0, dist_cam);
	float mid = 1.0 - smoothstep(130.0, 420.0, dist_cam);
	vec2 slope = vec2(
		sin(p.x * 0.35 + t * 1.3) * 0.08,
		cos(p.y * 0.31 + t * 1.1) * 0.08
	) * mid;
	slope += vec2(
		sin(p.x * 1.1 - p.y * 0.7 + t * 2.1),
		sin(p.y * 1.3 + p.x * 0.5 - t * 1.7)
	) * 0.05 * mid;
	slope += vec2(
		sin((p.x + p.y) * 2.3 + t * 3.0),
		cos((p.x - p.y) * 2.1 - t * 2.6)
	) * 0.025 * detail;
	vec4 rf = ripple_field(p);   // jutsu / beden dalgaları (WaterWaves)
	vec3 n = normalize(vec3(slope.x - rf.y, 1.0, slope.y - rf.z));
	if (!FRONT_FACING) {
		n = -n;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// Reconstruct background depth: Godot 4.7 reverse-Z + both NDC conventions.
	float d = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
	#else
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
	#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float thick = 1.0;
	float shore = 0.0;
	if (d > 0.0 && abs(v.w) > 1e-8) {
		vec3 scene_view = v.xyz / v.w;
		if (scene_view.z < VERTEX.z - 0.005) {
			float path = length(scene_view - VERTEX);
			thick = 1.0 - exp(-path * max(murk, 0.001) * 1.6);
			// Vertical depth, not camera-ray distance: shoreline band stays on the ground.
			vec3 scene_world = (INV_VIEW_MATRIX * vec4(scene_view, 1.0)).xyz;
			float bottom = wpos.y - scene_world.y;
			if (bottom >= -0.025 && FRONT_FACING) {
				shore = (1.0 - smoothstep(0.035, max(shore_foam_width, 0.05), max(bottom, 0.0)))
					* (1.0 - smoothstep(1.5, 4.0, path));
			}
		}
	}
	float foam_pattern = 0.65 + 0.35 * sin(p.x * 2.1 + p.y * 1.4 + t * 2.2)
		* sin(p.y * 2.7 - p.x * 1.3 - t * 1.7);
	float foam = clamp(shore * foam_pattern * mid + rf.w * 0.85, 0.0, 1.0);

	// Fresnel controls transparency; reflection itself is the engine's lit sky/IBL.
	float cos_theta = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float grazing = pow(1.0 - cos_theta, 5.0);
	vec3 c = mix(shallow.rgb, deep.rgb, thick);
	ALBEDO = mix(c, vec3(0.90, 0.96, 0.98), foam * 0.76);
	float base_alpha = mix(0.55, 0.91, thick);
	ALPHA = clamp(mix(base_alpha, 0.97, grazing * 0.9) + foam * 0.24, 0.0, 1.0);
	ROUGHNESS = mix(mix(0.14, 0.19, 1.0 - mid), 0.34, foam);
	METALLIC = 0.0;
	SPECULAR = mix(0.65, 0.35, g_dark_night);
	// No EMISSION, fake sky glow, screen-color capture, SSR march or extra reflection camera.
}

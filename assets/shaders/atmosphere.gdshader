shader_type spatial;
// The band of air over the horizon: brightest where the view just grazes the planet, fading to space.
render_mode unshaded, cull_front, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;

uniform vec3 low_color : source_color = vec3(0.85, 0.98, 1.0);
uniform vec3 mid_color : source_color = vec3(0.435, 0.89, 1.0);
uniform vec3 high_color : source_color = vec3(0.12, 0.35, 0.85);
/** Planet radius in meters (sea level). */
uniform float planet_radius = 50.0;
/** How high the air reaches, in meters. */
uniform float thickness : hint_range(1.0, 60.0) = 16.0;
/** How quickly it thins out. Higher = a tighter band. */
uniform float falloff : hint_range(0.5, 6.0) = 1.8;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 ro = CAMERA_POSITION_WORLD;
	vec3 rd = normalize(world_pos - ro);
	float graze = length(ro + rd * max(dot(-ro, rd), 0.0));
	float h = clamp((graze - planet_radius) / thickness, 0.0, 1.0);
	vec3 c = mix(low_color, mid_color, smoothstep(0.0, 0.18, h));
	ALBEDO = mix(c, high_color, smoothstep(0.12, 0.75, h));
	ALPHA = pow(1.0 - h, falloff) * strength;
}

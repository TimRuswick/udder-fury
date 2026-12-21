shader_type spatial;
// The bellow's wall of pink light: solid at the bottom, gone at the top.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;

uniform vec3 ring_color : source_color = vec3(1.0, 0.435, 0.64);
uniform vec3 edge_color : source_color = vec3(1.0, 0.97, 0.91);
uniform float opacity : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	float y = clamp(UV.y * 2.0, 0.0, 1.0); // the side of a CylinderMesh uses the top half of the UVs
	ALBEDO = mix(ring_color, edge_color, smoothstep(0.7, 0.95, y));
	ALPHA = opacity * y * y;
}

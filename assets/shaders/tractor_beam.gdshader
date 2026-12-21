shader_type spatial;
// Rings of light climbing up the tractor beam. UV.y runs down the cone.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;

uniform vec3 beam_color : source_color = vec3(1.0, 0.435, 0.64);
uniform vec3 ring_color : source_color = vec3(1.0, 0.97, 0.91);
/** Rings visible at once. */
uniform float rings : hint_range(1.0, 20.0) = 5.0;
/** How fast they climb. */
uniform float climb : hint_range(-10.0, 10.0) = 2.2;
uniform float opacity : hint_range(0.0, 1.0) = 0.34;
uniform float ring_opacity : hint_range(0.0, 1.0) = 0.7;

void fragment() {
	float y = clamp(UV.y * 2.0, 0.0, 1.0); // the side of a CylinderMesh uses the top half of the UVs
	float r = step(0.74, fract(y * rings + TIME * climb));
	ALBEDO = mix(beam_color, ring_color, r);
	ALPHA = mix(opacity, ring_opacity, r) * mix(1.0, 0.45, y);
}

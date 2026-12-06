shader_type canvas_item;

uniform float wrist_center_x : hint_range(0.0, 1.0) = 0.505;
uniform float taper_start_y : hint_range(0.1, 0.5) = 0.48;
uniform float forearm_scale : hint_range(1.0, 2.2) = 1.62;

void fragment() {
	// Start linear-convex widening right at wrist crease (UV.y < 0.48) so there is no pinched waist.
	// Leaves fingers & all 14 ring overlays (UV.y >= 0.51) 100% untouched.
	float dist = clamp((taper_start_y - UV.y) / max(taper_start_y, 0.001), 0.0, 1.0);
	float t = pow(dist, 0.82);
	float sx = mix(1.0, forearm_scale, t);
	float sampled_x = wrist_center_x + (UV.x - wrist_center_x) / sx;
	if (sampled_x < 0.0 || sampled_x > 1.0) {
		COLOR = vec4(0.0);
	} else {
		COLOR = texture(TEXTURE, vec2(sampled_x, UV.y)) * COLOR;
	}
}

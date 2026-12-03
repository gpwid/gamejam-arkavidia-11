shader_type canvas_item;

uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec2 rect_size = vec2(188.0, 32.0);
uniform vec4 fill_color : source_color = vec4(0.90, 0.16, 0.22, 1.0);
uniform vec4 track_color : source_color = vec4(0.08, 0.05, 0.11, 1.0);
uniform float skew_slope = 0.26;
uniform float pad_x = 9.5;
uniform float pad_y = 5.5;


float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}


void fragment() {
	vec2 px = UV * rect_size;
	vec2 p = px - rect_size * 0.5;
	float half_w = rect_size.x * 0.5 - pad_x;
	float half_h = rect_size.y * 0.5 - pad_y;

	float sx = p.x + p.y * skew_slope;
	float d_bar = max(abs(sx) - half_w, abs(p.y) - half_h);

	vec2 ps = p - vec2(-2.0, 2.4);
	float sx_s = ps.x + ps.y * skew_slope;
	float d_shadow = max(abs(sx_s) - (half_w + 1.2), abs(ps.y) - (half_h + 1.2));
	float d_border = d_bar - 1.4;

	if (d_bar <= 0.0) {
		float fill_x = mix(-half_w, half_w, clamp(fill_ratio, 0.0, 1.0));
		float filled = step(sx, fill_x) * step(0.001, fill_ratio);
		COLOR = mix(track_color, fill_color, filled);
	} else if (d_border <= 0.0 || d_shadow <= 0.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		float d_outer = min(d_border, d_shadow);
		if (d_outer < 4.5) {
			float n = hash12(floor(px * 0.85));
			float prob = 1.0 - smoothstep(0.2, 4.5, d_outer);
			float dot_on = step(1.0 - prob * 0.92, n);
			COLOR = vec4(1.0, 1.0, 1.0, dot_on * 0.95);
		} else {
			COLOR = vec4(0.0, 0.0, 0.0, 0.0);
		}
	}
}

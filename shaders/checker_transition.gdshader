shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool reverse = false;
uniform vec2 grid_size = vec2(16.0, 9.0);
uniform vec4 fill_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec2 scaled = UV * grid_size;
	vec2 cell = floor(scaled);
	vec2 local = fract(scaled) - 0.5;
	float checker = mod(cell.x + cell.y, 2.0);
	float diag = (cell.x / max(grid_size.x - 1.0, 1.0)) * 0.65
		+ (cell.y / max(grid_size.y - 1.0, 1.0)) * 0.35;
	float delay = diag * 0.54 + checker * 0.14;
	float step_t = clamp((progress - delay) / 0.32, 0.0, 1.0);
	float tile_fill = reverse ? (1.0 - step_t) : step_t;
	vec2 dist = abs(local) * 2.0;
	if (tile_fill > 0.001 && max(dist.x, dist.y) <= tile_fill * 1.02) {
		COLOR = fill_color;
	} else {
		COLOR = vec4(0.0);
	}
}

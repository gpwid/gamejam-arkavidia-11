shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear;

uniform float curvature : hint_range(0.0, 0.25) = 0.048;
uniform float bezel_softness : hint_range(0.001, 0.04) = 0.006;
uniform float scanline_count : hint_range(120.0, 480.0) = 240.0;
uniform float scanline_opacity : hint_range(0.0, 0.8) = 0.36;
uniform float grille_strength : hint_range(0.0, 0.6) = 0.26;
uniform float grille_density : hint_range(160.0, 640.0) = 360.0;
uniform float bloom_strength : hint_range(0.0, 0.8) = 0.28;
uniform float chromatic_aberration : hint_range(0.0, 0.01) = 0.0028;
uniform float vhs_chroma_bleed : hint_range(0.0, 0.01) = 0.0032;
uniform float vhs_tracking_strength : hint_range(0.0, 0.02) = 0.0042;
uniform float vhs_noise_opacity : hint_range(0.0, 0.3) = 0.055;
uniform float vignette_strength : hint_range(0.0, 0.8) = 0.20;
uniform float glass_glare : hint_range(0.0, 0.25) = 0.06;


float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}


vec2 curve_uv(vec2 uv) {
	vec2 centered = uv * 2.0 - 1.0;
	vec2 offset = centered.yx * centered.yx * curvature;
	centered += centered * offset;
	centered *= 0.985;
	return centered * 0.5 + 0.5;
}


vec3 sample_vhs_rgb(vec2 uv, float edge_dist) {
	// Radial convergence error (stronger near tube edges) + horizontal VHS chroma bleed.
	float ca = chromatic_aberration * (0.45 + 1.4 * edge_dist);
	float r = texture(SCREEN_TEXTURE, vec2(clamp(uv.x + ca + vhs_chroma_bleed, 0.0, 1.0), uv.y)).r;
	float g = texture(SCREEN_TEXTURE, uv).g;
	float b = texture(SCREEN_TEXTURE, vec2(clamp(uv.x - ca - vhs_chroma_bleed * 0.6, 0.0, 1.0), uv.y)).b;
	return vec3(r, g, b);
}


void fragment() {
	vec2 uv = curve_uv(SCREEN_UV);

	// Crisp rounded CRT tube mask instead of muddy black fade.
	vec2 edge_d = min(uv, 1.0 - uv);
	float tube_mask = smoothstep(0.0, bezel_softness, edge_d.x) * smoothstep(0.0, bezel_softness, edge_d.y);

	if (tube_mask <= 0.001) {
		COLOR = vec4(0.012, 0.01, 0.018, 1.0);
	} else {
		// Periodic VHS tracking wave + subtle horizontal micro-jitter (0 when vhs_tracking_strength == 0).
		float track_pos = fract(TIME * 0.14);
		float track_band = smoothstep(0.045, 0.0, abs(uv.y - track_pos));
		float jitter = sin(uv.y * 120.0 + TIME * 28.0) * vhs_tracking_strength * track_band;
		jitter += (hash12(vec2(floor(uv.y * 240.0), floor(TIME * 30.0))) - 0.5) * vhs_tracking_strength * 0.3 * (0.25 + track_band * 2.5);
		vec2 sample_uv = vec2(clamp(uv.x + jitter, 0.0, 1.0), uv.y);

		vec2 from_center = uv - vec2(0.5);
		float edge_dist = dot(from_center, from_center) * 2.0;

		vec3 base_col = sample_vhs_rgb(sample_uv, edge_dist);

		// Fast phosphor bloom/halation so bright UI & highlights glow onto adjacent lines.
		vec2 px = vec2(1.0 / 640.0, 1.0 / 360.0);
		vec3 blur = (
			texture(SCREEN_TEXTURE, clamp(sample_uv + vec2(px.x * 2.0, 0.0), 0.0, 1.0)).rgb +
			texture(SCREEN_TEXTURE, clamp(sample_uv - vec2(px.x * 2.0, 0.0), 0.0, 1.0)).rgb +
			texture(SCREEN_TEXTURE, clamp(sample_uv + vec2(0.0, px.y * 1.5), 0.0, 1.0)).rgb +
			texture(SCREEN_TEXTURE, clamp(sample_uv - vec2(0.0, px.y * 1.5), 0.0, 1.0)).rgb
		) * 0.25;
		vec3 col = base_col + max(blur - vec3(0.28), vec3(0.0)) * bloom_strength;

		// Beam-width CRT scanlines (bright pixels swell into the dark line).
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		float scan_wave = sin(uv.y * scanline_count * 6.2831853) * 0.5 + 0.5;
		float effective_scan = mix(scanline_opacity, scanline_opacity * 0.35, clamp(luma, 0.0, 1.0));
		col *= 1.0 - effective_scan * (1.0 - scan_wave);

		// RGB phosphor aperture grille (breaks clean digital vectors into CRT subpixels).
		float phase = uv.x * grille_density * 6.2831853;
		vec3 grille = vec3(
			0.5 + 0.5 * sin(phase),
			0.5 + 0.5 * sin(phase + 2.0943951),
			0.5 + 0.5 * sin(phase + 4.1887902)
		);
		col *= mix(vec3(1.0), grille * 1.35 + vec3(0.28), grille_strength);

		// Brightness compensation for scanline + grille energy loss.
		col *= 1.0 + scanline_opacity * 0.22 + grille_strength * 0.12;

		// VHS static speckles (0 when vhs_noise_opacity == 0).
		if (vhs_noise_opacity > 0.0001) {
			float grain = hash12(uv * vec2(640.0, 360.0) + floor(TIME * 24.0) * 19.0);
			float static_line = step(0.985, grain) * track_band * 0.22 * clamp(vhs_noise_opacity * 10.0, 0.0, 1.0);
			col += (grain - 0.5) * vhs_noise_opacity + vec3(static_line);
		}

		// Subtle tube glass glare near top-left + mild edge vignette.
		float glare = smoothstep(0.65, 0.0, length(uv - vec2(0.22, 0.16))) * glass_glare;
		col += vec3(glare * 0.85, glare * 0.9, glare);

		float vig = clamp(1.0 - edge_dist * vignette_strength, 0.25, 1.0);
		col *= vig * tube_mask;

		COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
	}
}

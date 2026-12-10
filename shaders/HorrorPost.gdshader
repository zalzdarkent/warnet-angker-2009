shader_type canvas_item;
// Indie-horror grade: VHS chromatic aberration, desaturated sickly green/amber
// split-toning, crushed blacks, ordered dither, grain, heavy vignette, rare tracking glitch.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.3;
uniform float color_levels : hint_range(8.0, 64.0) = 22.0;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.45;
uniform float grain_strength : hint_range(0.0, 0.2) = 0.05;
uniform float aberration : hint_range(0.0, 0.01) = 0.0018;
uniform float grade : hint_range(0.0, 1.0) = 0.40;

float bayer4x4(vec2 pos) {
	int x = int(mod(pos.x, 4.0));
	int y = int(mod(pos.y, 4.0));
	int idx = x + y * 4;
	float m[16] = float[16](
		0.0/16.0,  8.0/16.0,  2.0/16.0, 10.0/16.0,
		12.0/16.0, 4.0/16.0, 14.0/16.0,  6.0/16.0,
		3.0/16.0, 11.0/16.0,  1.0/16.0,  9.0/16.0,
		15.0/16.0, 7.0/16.0, 13.0/16.0,  5.0/16.0
	);
	return m[idx] - 0.5;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - vec2(0.5);
	float d2 = dot(c, c);

	// Rare subtle VHS tracking tear: a thin horizontal band slides sideways.
	float band_t = floor(TIME * 0.55);
	float band_y = hash12(vec2(band_t, 3.1));
	float active_band = step(0.975, hash12(vec2(band_t, 9.7)));
	float tear = active_band * smoothstep(0.018, 0.0, abs(uv.y - band_y)) * 0.0045 * sin(TIME * 40.0);
	uv.x += tear;

	// Chromatic aberration grows toward the edges.
	vec2 off = c * aberration * (1.0 + d2 * 14.0);
	vec3 col;
	col.r = texture(screen_texture, uv + off).r;
	col.g = texture(screen_texture, uv).g;
	col.b = texture(screen_texture, uv - off).b;

	// Colour grade: desaturate, crush blacks, green shadows / amber highlights.
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 gray = vec3(l);
	col = mix(col, gray, 0.28 * grade);
	vec3 shadow_tint = vec3(0.86, 1.0, 0.9);
	vec3 high_tint = vec3(1.06, 0.98, 0.84);
	col *= mix(shadow_tint, high_tint, smoothstep(0.1, 0.7, l));
	col = pow(col, vec3(1.0 + 0.08 * grade));
	col = max(col - 0.004 * grade, 0.0);

	// Slow breathing luminance wobble + faint scanlines.
	col *= 1.0 - 0.025 * sin(TIME * 1.3 + uv.y * 3.0);
	col *= 1.0 - 0.05 * (0.5 + 0.5 * sin(FRAGCOORD.y * 3.14159));

	// Ordered dither + quantization
	float dither = bayer4x4(FRAGCOORD.xy) * (dither_strength / color_levels);
	col = floor((col + dither) * color_levels + 0.5) / color_levels;

	// Film grain, stronger in the dark
	float grain = (hash12(FRAGCOORD.xy + fract(TIME * 37.0) * 100.0) - 0.5) * grain_strength * (1.4 - l);
	col += grain;

	// Heavy vignette
	float vig = smoothstep(0.1, 0.62, d2) * vignette_strength;
	col *= (1.0 - vig);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}

shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.28;
uniform float color_levels : hint_range(8.0, 64.0) = 24.0;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.62;
uniform float grain_strength : hint_range(0.0, 0.2) = 0.035;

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
	vec3 col = texture(screen_texture, SCREEN_UV).rgb;

	// Subtle PS1-inspired ordered dither + quantization
	float dither = bayer4x4(FRAGCOORD.xy) * (dither_strength / color_levels);
	col = floor((col + dither) * color_levels + 0.5) / color_levels;

	// Subtle VHS / analog film grain
	float grain = (hash12(FRAGCOORD.xy + fract(TIME * 37.0) * 100.0) - 0.5) * grain_strength;
	col += grain;

	// Moody horror corner vignette
	vec2 uv_centered = SCREEN_UV - vec2(0.5);
	float dist = dot(uv_centered, uv_centered);
	float vig = smoothstep(0.18, 0.72, dist) * vignette_strength;
	col *= (1.0 - vig);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}

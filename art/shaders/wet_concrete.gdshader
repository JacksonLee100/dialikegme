// 潮湿混凝土地面：冷灰蓝基调 + 方砖接缝 + 噪声积水（低粗糙度高反射，配合 SSR）+ 锈水污痕。
// 概念图参考：第7区排污主干道。
shader_type spatial;

uniform sampler2D noise_tex : hint_default_white, repeat_enable, filter_linear_mipmap;
uniform vec3 concrete_dark : source_color = vec3(0.12, 0.135, 0.145);
uniform vec3 concrete_light : source_color = vec3(0.30, 0.32, 0.33);
uniform vec3 stain_color : source_color = vec3(0.22, 0.13, 0.07);
uniform float tile_size = 3.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.5;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = texture(noise_tex, p * 0.035).r;
	float n2 = texture(noise_tex, p * 0.21).r;
	float n3 = texture(noise_tex, p * 0.9).r;
	vec2 cell = floor(p / tile_size);
	float tile_var = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 g = abs(fract(p / tile_size) - 0.5);
	float seam = smoothstep(0.478, 0.5, max(g.x, g.y));
	vec3 base = mix(concrete_dark, concrete_light, n2 * 0.55 + n3 * 0.25 + tile_var * 0.2);
	float stain = smoothstep(0.62, 0.8, texture(noise_tex, p * 0.07 + vec2(3.1, 7.7)).r);
	base = mix(base, stain_color, stain * 0.5);
	base *= 1.0 - seam * 0.7;
	float wet = smoothstep(0.62 - wetness * 0.12, 0.7 - wetness * 0.08, n) ;
	wet = max(wet, seam * 0.6);
	ALBEDO = base * (1.0 - wet * 0.55);
	ROUGHNESS = mix(0.85 - n3 * 0.1, 0.05, wet);
	SPECULAR = 0.5;
}

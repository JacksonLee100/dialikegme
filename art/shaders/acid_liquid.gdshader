// 放射性酸液：荧光绿 #47d91f，流动波纹 + 气泡高亮 + 边缘泡沫。
shader_type spatial;
render_mode cull_disabled;

uniform vec3 acid_color : source_color = vec3(0.28, 0.85, 0.12);
uniform float flow_speed = 0.35;
uniform sampler2D noise_tex : hint_default_white, repeat_enable, filter_linear_mipmap;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * flow_speed;
	float a = texture(noise_tex, p * 0.25 + vec2(t, t * 0.6)).r;
	float b = texture(noise_tex, p * 0.5 - vec2(t * 0.7, t)).r;
	float bub = pow(smoothstep(0.55, 0.95, a * b * 1.8), 2.0);
	float foam = smoothstep(0.82, 0.98, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	ALBEDO = acid_color * 0.12;
	EMISSION = acid_color * (0.8 + a * 0.6 + bub * 3.0 + foam * 1.5);
	ROUGHNESS = 0.04;
	METALLIC = 0.1;
	NORMAL_MAP = normalize(vec3(a - b, b - a, 1.0)) * 0.5 + 0.5;
}

// 警示条纹（黄黑斜纹）叠加锈蚀磨损 —— 清道夫-IV型 机甲护肩。
shader_type spatial;

uniform vec3 stripe_a : source_color = vec3(0.85, 0.62, 0.08);
uniform vec3 stripe_b : source_color = vec3(0.05, 0.05, 0.05);
uniform vec3 rust_color : source_color = vec3(0.40, 0.18, 0.07);
uniform float stripe_width = 0.12;
uniform float wear : hint_range(0.0, 1.0) = 0.45;
uniform sampler2D noise_tex : hint_default_white, repeat_enable, filter_linear_mipmap;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	float s = step(0.5, fract((obj_pos.x + obj_pos.y) / stripe_width));
	vec3 c = mix(stripe_a, stripe_b, s);
	float n = texture(noise_tex, obj_pos.xy * 1.7 + obj_pos.zz * 0.9).r;
	float r = smoothstep(1.0 - wear - 0.1, 1.0 - wear + 0.1, n);
	ALBEDO = mix(c, rust_color * (0.6 + n * 0.6), r);
	ROUGHNESS = mix(0.55, 0.95, r);
	METALLIC = mix(0.3, 0.1, r);
}

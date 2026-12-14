// 锈蚀金属：三平面噪声在“裸金属 ↔ 锈斑”之间混合，锈处降低金属度、提高粗糙度。
// 概念图参考：管钳、栓动步枪机匣、清道夫机甲外壳。
shader_type spatial;

uniform vec3 metal_color : source_color = vec3(0.55, 0.56, 0.58);
uniform vec3 rust_color : source_color = vec3(0.50, 0.24, 0.09);
uniform vec3 rust_dark : source_color = vec3(0.17, 0.08, 0.04);
uniform float rust_amount : hint_range(0.0, 1.0) = 0.5;
uniform float metallic_value : hint_range(0.0, 1.0) = 0.85;
uniform float noise_scale = 0.8;
uniform sampler2D noise_tex : hint_default_white, repeat_enable, filter_linear_mipmap;

varying vec3 obj_pos;
varying vec3 obj_normal;

void vertex() {
	obj_pos = VERTEX;
	obj_normal = NORMAL;
}

float tri(vec3 p, vec3 n, float s) {
	vec3 b = pow(abs(n), vec3(4.0));
	b /= (b.x + b.y + b.z + 0.0001);
	return texture(noise_tex, p.yz * s).r * b.x + texture(noise_tex, p.xz * s).r * b.y + texture(noise_tex, p.xy * s).r * b.z;
}

void fragment() {
	float n = tri(obj_pos, obj_normal, noise_scale);
	float n2 = tri(obj_pos, obj_normal, noise_scale * 4.3);
	float m = n * 0.7 + n2 * 0.3;
	float rust = smoothstep(1.0 - rust_amount - 0.18, 1.0 - rust_amount + 0.18, m);
	vec3 r = mix(rust_dark, rust_color, n2);
	ALBEDO = mix(metal_color * (0.7 + 0.3 * n2), r, rust);
	METALLIC = mix(metallic_value, 0.1, rust);
	ROUGHNESS = mix(0.32 + n2 * 0.25, 0.92, rust);
}

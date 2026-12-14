// 污损布料：长风衣、防化服、兜帽。噪声斑驳的污渍 + 细纹理，整体高粗糙度。
shader_type spatial;

uniform vec3 cloth_color : source_color = vec3(0.30, 0.26, 0.18);
uniform vec3 grime_color : source_color = vec3(0.10, 0.09, 0.07);
uniform float grime_amount : hint_range(0.0, 1.0) = 0.45;
uniform float noise_scale = 0.6;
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
	float weave = tri(obj_pos, obj_normal, noise_scale * 30.0);
	float grime = smoothstep(1.0 - grime_amount - 0.3, 1.0 - grime_amount + 0.3, n);
	// 下摆 / 低处更脏
	grime = clamp(grime + smoothstep(0.6, 0.0, obj_pos.y) * 0.25 * grime_amount, 0.0, 1.0);
	vec3 c = cloth_color * (0.8 + 0.35 * weave);
	ALBEDO = mix(c, grime_color, grime * 0.6);
	ROUGHNESS = 0.9 - grime * 0.15;
	METALLIC = 0.0;
}

// 变异血肉 / 皮毛：暗色肌理 + 由噪声阈值生成的荧光绿毒囊斑点（自发光）。
// 概念图参考：下水道变异爬虫的感染脓包、污秽聚合体的毒囊。
shader_type spatial;

uniform vec3 flesh_color : source_color = vec3(0.55, 0.42, 0.38);
uniform vec3 flesh_dark : source_color = vec3(0.22, 0.14, 0.12);
uniform vec3 toxic_color : source_color = vec3(0.28, 0.85, 0.12);
uniform float spot_amount : hint_range(0.0, 1.0) = 0.2;
uniform float toxic_energy = 2.5;
uniform float noise_scale = 1.2;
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
	float n2 = tri(obj_pos, obj_normal, noise_scale * 5.0);
	float spots = smoothstep(1.0 - spot_amount, 1.0 - spot_amount + 0.04, n2 * 0.6 + n * 0.4);
	float pulse = 0.75 + 0.25 * sin(TIME * 2.3 + n * 20.0);
	vec3 skin = mix(flesh_dark, flesh_color, smoothstep(0.25, 0.75, n));
	ALBEDO = mix(skin, toxic_color * 0.4, spots);
	EMISSION = toxic_color * spots * toxic_energy * pulse;
	ROUGHNESS = mix(0.75, 0.15, spots);
	SPECULAR = 0.4;
}

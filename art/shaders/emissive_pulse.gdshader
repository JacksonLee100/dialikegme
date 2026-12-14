// 脉动自发光：护目镜、肩灯、铝热火焰（暖橘 #ff8c24）、旧世界能量导管（青蓝 #00e5ff）、毒囊（荧光绿 #47d91f）。
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.04, 0.04, 0.04);
uniform vec3 glow_color : source_color = vec3(0.0, 0.9, 1.0);
uniform float energy = 4.0;
uniform float pulse_speed = 2.0;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.3;
uniform float flicker : hint_range(0.0, 1.0) = 0.0;

varying vec3 obj_pos;

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	float wave = 0.5 + 0.5 * sin(TIME * pulse_speed + obj_pos.y * 6.0 + obj_pos.z * 4.0);
	float flick = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 37.0 + obj_pos.x * 13.0)) * (0.5 + 0.5 * sin(TIME * 23.0));
	float p = (1.0 - pulse_amount + pulse_amount * wave) * flick;
	ALBEDO = base_color + glow_color * 0.15;
	EMISSION = glow_color * energy * p;
	ROUGHNESS = 0.25;
	METALLIC = 0.0;
}

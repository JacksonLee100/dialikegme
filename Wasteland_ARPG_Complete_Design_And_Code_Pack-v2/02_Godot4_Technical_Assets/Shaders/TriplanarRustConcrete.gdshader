shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

group_uniforms Base_Concrete;
uniform vec4 concrete_albedo : source_color = vec4(0.18, 0.21, 0.20, 1.0);
uniform sampler2D concrete_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float triplanar_scale : hint_range(0.05, 2.0) = 0.25;
uniform float roughness_wetness : hint_range(0.05, 1.0) = 0.28;

group_uniforms Rust_And_Grime;
uniform vec4 rust_albedo : source_color = vec4(0.32, 0.14, 0.08, 1.0);
uniform float rust_amount : hint_range(0.0, 1.0) = 0.45;
uniform float rust_sharpness : hint_range(1.0, 10.0) = 3.5;
uniform float water_line_height = 0.35;

varying vec3 world_pos;
varying vec3 world_normal;

vec4 sample_triplanar(sampler2D tex, vec3 pos, vec3 norm, float scale) {
    vec3 blending = abs(norm);
    blending = normalize(max(blending, 0.00001));
    float b = (blending.x + blending.y + blending.z);
    blending /= vec3(b);

    vec4 xaxis = texture(tex, pos.yz * scale);
    vec4 yaxis = texture(tex, pos.xz * scale);
    vec4 zaxis = texture(tex, pos.xy * scale);
    return xaxis * blending.x + yaxis * blending.y + zaxis * blending.z;
}

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
    float detail = sample_triplanar(concrete_noise, world_pos, world_normal, triplanar_scale).r;
    float micro_detail = sample_triplanar(concrete_noise, world_pos, world_normal, triplanar_scale * 4.0).r;

    float rust_mask = clamp(pow(detail * 0.7 + micro_detail * 0.3, rust_sharpness) * (rust_amount * 2.5), 0.0, 1.0);
    float damp_mask = 1.0 - smoothstep(0.0, water_line_height, world_pos.y);

    vec3 base_col = concrete_albedo.rgb * (0.75 + 0.5 * micro_detail);
    vec3 mixed_col = mix(base_col, rust_albedo.rgb * (0.8 + 0.4 * detail), rust_mask);
    mixed_col = mix(mixed_col, mixed_col * vec3(0.45, 0.55, 0.42), damp_mask * 0.65);

    ALBEDO = mixed_col;
    METALLIC = mix(0.1, 0.65, rust_mask);
    float puddle = smoothstep(0.4, 0.65, detail);
    ROUGHNESS = mix(roughness_wetness, 0.88, max(rust_mask, puddle * (1.0 - damp_mask)));
}

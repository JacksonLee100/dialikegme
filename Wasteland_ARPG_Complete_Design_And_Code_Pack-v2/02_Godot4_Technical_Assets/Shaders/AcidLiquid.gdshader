shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 deep_acid_color : source_color = vec4(0.06, 0.16, 0.04, 1.0);
uniform vec4 toxic_glow_color : source_color = vec4(0.28, 0.85, 0.12, 1.0);
uniform sampler2D flow_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float flow_speed = 0.06;
uniform float glow_intensity : hint_range(0.5, 5.0) = 2.2;
uniform float bubble_threshold : hint_range(0.5, 0.95) = 0.76;

void fragment() {
    vec2 uv1 = UV * vec2(1.0, 6.0) + vec2(0.0, -TIME * flow_speed);
    vec2 uv2 = UV * vec2(1.5, 8.0) + vec2(sin(TIME * 0.3) * 0.05, -TIME * flow_speed * 1.45);

    float n1 = texture(flow_noise, uv1).r;
    float n2 = texture(flow_noise, uv2).r;
    float combined = (n1 + n2) * 0.5;

    float edge_dist = abs(UV.x - 0.5) * 2.0;
    float edge_foam = smoothstep(0.78, 0.98, edge_dist + (n1 - 0.5) * 0.25);
    float bubbles = smoothstep(bubble_threshold, bubble_threshold + 0.08, n1 * n2 * 1.6);

    vec3 col = mix(deep_acid_color.rgb, toxic_glow_color.rgb, smoothstep(0.35, 0.75, combined));
    col = mix(col, toxic_glow_color.rgb * 1.5, max(edge_foam, bubbles));

    ALBEDO = col * 0.4;
    ROUGHNESS = 0.15;
    METALLIC = 0.1;
    EMISSION = col * glow_intensity * (0.45 + 0.55 * max(combined, max(edge_foam, bubbles)));
}

shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 rarity_color : source_color = vec4(1.0, 0.55, 0.14, 1.0);
uniform float beam_intensity : hint_range(0.5, 6.0) = 2.4;
uniform float rise_speed = 1.5;

void fragment() {
    float vertical_fade = smoothstep(0.0, 0.65, UV.y) * smoothstep(1.0, 0.88, UV.y);
    float streaks = sin(UV.x * 37.699 + TIME * 2.0) * 0.5 + 0.5;
    float upward_pulse = fract(UV.y * 3.0 + TIME * rise_speed);
    float energy_band = smoothstep(0.0, 0.5, upward_pulse) * smoothstep(1.0, 0.5, upward_pulse);
    float fresnel = pow(abs(dot(NORMAL, VIEW)), 1.4);
    float alpha = vertical_fade * fresnel * (0.35 + 0.45 * streaks + 0.35 * energy_band);

    ALBEDO = rarity_color.rgb * beam_intensity;
    ALPHA = clamp(alpha, 0.0, 0.85);
}

shader_type canvas_item;

uniform vec4 tint_color: source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float corner_radius: hint_range(0.0, 0.5) = 0.12;
uniform float highlight_strength: hint_range(0.0, 1.0) = 0.3;
uniform float shadow_strength: hint_range(0.0, 1.0) = 0.3;
uniform float alpha: hint_range(0.0, 1.0) = 0.88;

void fragment() {
    vec2 uv = UV;

    // 顶部高光
    float highlight = smoothstep(0.5, 0.0, uv.y) * highlight_strength;
    // 底部阴影
    float shadow = smoothstep(0.5, 1.0, uv.y) * shadow_strength;

    vec4 col = tint_color;
    col.rgb += highlight;
    col.rgb -= shadow;
    col.a = alpha;

    COLOR = col;
}
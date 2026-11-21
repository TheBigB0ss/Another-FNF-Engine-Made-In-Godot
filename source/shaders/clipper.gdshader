shader_type canvas_item;

uniform vec2 rect_center = vec2(0.65, 0.68);
uniform vec2 rect_size = vec2(0.28, 0.32);

uniform float darkness = 0.55;
uniform float feather = 0.0;

void fragment() {
    vec2 uv = SCREEN_UV;

    vec2 half_size = rect_size * 0.5;

    vec2 dist = abs(uv - rect_center);

    float mask = max(
        dist.x - half_size.x,
        dist.y - half_size.y
    );

    float alpha = smoothstep(
        -feather,
        feather + 0.0001,
        mask
    );

    COLOR = vec4(0.0, 0.0, 0.0, alpha * darkness);
}
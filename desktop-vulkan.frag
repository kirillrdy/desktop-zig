#version 450
// Premultiplied colour, faded by opacity; formats without alpha are opaque.
layout(push_constant) uniform Draw {
    vec4 rect;
    vec4 out_x;
    vec4 out_y;
    vec2 viewport;
    vec2 uv_origin;
    vec2 uv_x;
    vec2 uv_y;
    float opacity;
    float opaque_alpha;
    vec2 falloff;
    vec4 box;
    float radius;
} draw;
layout(set = 0, binding = 0) uniform sampler2D picture;
layout(location = 0) in vec2 uv;
layout(location = 1) in vec2 pixel;
layout(location = 0) out vec4 color;
// Distance outside the rounded box, negative inside.
float distance_to_box() {
    vec2 half_size = draw.box.zw * 0.5;
    vec2 q = abs(pixel - draw.box.xy - half_size) - half_size + draw.radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - draw.radius;
}
void main() {
    // A falloff range makes the box a shadow, fading from falloff.x to falloff.y.
    if (draw.falloff.y > draw.falloff.x) {
        color = vec4(0.0, 0.0, 0.0, draw.opacity * (1.0 - smoothstep(draw.falloff.x, draw.falloff.y, distance_to_box())));
        return;
    }
    vec4 texel = texture(picture, uv);
    if (draw.opaque_alpha > 0.5) texel.a = 1.0;
    float coverage = draw.box.z > 0.0 ? clamp(0.5 - distance_to_box(), 0.0, 1.0) : 1.0;
    color = texel * draw.opacity * coverage;
}

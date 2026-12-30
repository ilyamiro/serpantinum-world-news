#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float side;
    float gap;
    vec2 size;
};

layout(binding = 1) uniform sampler2D frontPage;
layout(binding = 2) uniform sampler2D backPage;

const float PI = 3.14159265;

vec4 over(vec4 top, vec4 below) {
    return top + below * (1.0 - top.a);
}

vec4 page(sampler2D leaf, float along, float y, bool turned) {
    float width = size.x - gap;
    float u = (along - gap) / width;
    float inside = clamp(along - gap + 0.5, 0.0, 1.0) * clamp(size.x - along + 0.5, 0.0, 1.0);
    bool mirrored = turned == (side > 0.0);
    return texture(leaf, vec2(mirrored ? 1.0 - u : u, y)) * inside;
}

vec4 lit(vec4 colour, float light) {
    return vec4(colour.rgb * min(light, 1.0) + colour.a * max(light - 1.0, 0.0), colour.a);
}

void main() {
    float y = qt_TexCoord0.y;
    float x = (qt_TexCoord0.x * 2.0 - 1.0) * size.x * side;
    float lift = sin(PI * progress);
    float radius = max(size.x * 0.15 * lift, 0.001);
    float fold = max(0.0, size.x * (1.0 - progress - 0.17 * lift * y * (0.45 + 0.55 * y)));
    float d = x - fold;
    float tip = 2.0 * fold + PI * radius - size.x;
    float bent = size.x - fold;
    float reach = bent > PI * radius ? tip : (bent > PI * 0.5 * radius ? fold + radius * sin(bent / radius) : size.x);
    float outer = fold + radius * (bent > PI * 0.5 * radius ? 1.0 : sin(bent / radius));

    float soft = size.x * (0.05 + 0.16 * lift);
    float ahead = bent > PI * 0.5 * radius && x < reach ? exp(-(reach - x) / (soft * 0.6)) * 0.42 * lift : 0.0;
    float behind = x > outer ? exp(-(x - outer) / soft) * 0.5 * lift : 0.0;
    float edge = step(abs(x), size.x);
    vec4 colour = vec4(0.0, 0.0, 0.0, max(ahead, behind) * edge);

    if (d < 0.0) {
        colour = over(vec4(0.0, 0.0, 0.0, ahead * edge), x > 0.0 ? page(frontPage, x, y, false) : vec4(0.0));
        float along = fold + PI * radius - d;
        colour = over(page(backPage, along, y, true), colour);
    } else if (d < radius) {
        float angle = asin(d / radius);
        float turn = d / radius;
        colour = over(lit(page(frontPage, fold + radius * angle, y, false), 1.0 - 0.45 * turn * turn), colour);
        float light = 1.0 + 0.07 * sin(PI * turn) - 0.4 * pow(turn, 4.0);
        colour = over(lit(page(backPage, fold + radius * (PI - angle), y, true), light), colour);
    }
    fragColor = colour * qt_Opacity;
}

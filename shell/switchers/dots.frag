#version 440
// qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o dots.frag.qsb dots.frag      (qsb comes with qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float cell;
    vec2 area;
};
layout(binding = 1) uniform sampler2D source;

void main()
{
    vec2 p = qt_TexCoord0 * area;
    vec2 middle = (floor(p / cell) + 0.5) * cell;
    float way = (middle.x + middle.y * 0.45) / (area.x + area.y * 0.45);    // 0 at the top left, 1 at the bottom right
    float radius = clamp((progress * 1.5 - way) / 0.5, 0.0, 1.0) * cell * 0.74;
    fragColor = texture(source, qt_TexCoord0) * (radius > 0.0 ? smoothstep(radius - 0.7, radius + 0.7, distance(p, middle)) : 1.0) * qt_Opacity;
}

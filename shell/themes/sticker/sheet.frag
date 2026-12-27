#version 440
// qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o sheet.frag.qsb sheet.frag      (qsb comes with qt6-shadertools)
// A sheet of vinyl that covers the screen and is rolled up from one side: its front, the shadow it casts on what lies below it,
// and the roll with the paper of its back. One picture for every size of screen, and the roll can move.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;       // of the roll
    vec2 area;          // the size, in the pixels of the design
    vec2 fold;          // where the sheet begins to leave the ground, at the top and at the bottom
    vec2 rest;          // how much of it there is after that
    float down;         // 1: it is rolled up from below, for an upright screen
    vec4 front;
    vec4 back;
    vec4 dark;
};

float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453) - 0.5; }
float soft(float s, float wide) { return smoothstep(-wide, wide, s); }

void main()
{
    vec2 p = qt_TexCoord0 * area;
    vec2 q = mix(p, p.yx, down);                    // x across the roll, y along it
    float along = q.y / mix(area.y, area.x, down);
    float slope = (fold.y - fold.x) / mix(area.y, area.x, down);
    float n = 1.0 / sqrt(1.0 + slope * slope), pi = 3.14159265;
    float s = (q.x - mix(fold.x, fold.y, along)) * n, gap = mix(rest.x, rest.y, along) * n;
    float t = clamp(s / radius, 0.0, 1.0), turn = asin(t);
    float under = radius * turn, over = s > 0.0 ? radius * (pi - turn) : pi * radius - s;    // the way along the sheet, below and above
    float e = clamp(radius - s, 0.0, 1.0);
    float flat_ = clamp(0.5 - s, 0.0, 1.0), up = s > 0.0 ? e * clamp(gap - under, 0.0, 1.0) : 0.0, roll = clamp(gap - over, 0.0, 1.0) * e;
    float noise = 1.0 + 0.03 * grain(p);

    // the shadow on the ground, from the outermost edge of the sheet
    float edge = gap > radius * pi * 0.5 ? radius : s > 0.0 ? radius * sin(min(gap / radius, pi * 0.5)) : 0.0;
    vec4 colour = vec4(dark.rgb, 1.0) * (0.5 * (1.0 - soft(s - edge - 26.0, 78.0)));

    // the front, darker where it turns up
    float shade = 1.0 - 0.5 * t * t + 0.22 * exp(-pow((s - radius * 0.28) / (radius * 0.16), 2.0));
    vec3 face = clamp(front.rgb * noise * (s > 0.0 ? shade : 1.0), 0.0, 1.0);
    // with the shadow of the roll on it
    face = mix(face, dark.rgb, 0.42 * soft(s - (pi * radius - gap) + 20.0, 52.0) * step(1.0, gap - 0.5 * radius));
    float there = max(flat_, up);
    colour = mix(colour, vec4(face, 1.0), there);

    // the back: paper, lighter where the roll faces up, dark where it turns under, and a thin light line at its end
    float light = s > 0.0 ? 0.60 + 0.44 * sqrt(clamp(1.0 - pow((t - 0.12) / 0.9, 2.0), 0.0, 1.0)) : 1.02 - 0.13 * clamp(-s / (radius * 1.6), 0.0, 1.0);
    vec3 paper = clamp(back.rgb * light * noise, 0.0, 1.0);
    paper += (1.0 - paper) * exp(-pow((s - radius * 0.30) / (radius * 0.17), 2.0)) * 0.30;
    paper = mix(paper, vec3(1.0), 0.5 * clamp(1.0 - abs(gap - over - 1.5) / 1.5, 0.0, 1.0));
    colour = mix(colour, vec4(paper, 1.0), roll);
    fragColor = colour * qt_Opacity;
}

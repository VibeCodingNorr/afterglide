#version 440
// Temporal smoothing: fades each new video frame in over the previous output,
// so slow playback looks fluid instead of stepping from frame to frame.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float k;
};
layout(binding = 1) uniform sampler2D current;
layout(binding = 2) uniform sampler2D previous;

void main() {
    vec4 c = texture(current, qt_TexCoord0);
    vec4 p = texture(previous, qt_TexCoord0);
    fragColor = mix(p, c, k) * qt_Opacity;
}

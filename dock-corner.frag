#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boxSize;
    float cornerRadius;
    vec4 surfaceColor;
    vec4 edgeColor;
};

void main() {
    vec2 halfSize = 0.5 * boxSize;
    vec2 q = abs(qt_TexCoord0 * boxSize - halfSize) - halfSize + cornerRadius;
    float distanceToEdge = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - cornerRadius;
    float pixel = max(fwidth(distanceToEdge), 0.001);
    float cover = 1.0 - smoothstep(-1.65 * pixel, 0.0, distanceToEdge);
    float rim = smoothstep(-2.7 * pixel, -1.0 * pixel, distanceToEdge);
    fragColor = mix(surfaceColor, edgeColor, rim) * cover * qt_Opacity;
}

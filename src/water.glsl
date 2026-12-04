// Animated water – shared shader body.
// Used by both the KDE wallpaper (compiled to .qsb) and preview.html (WebGL).
// Expects uniforms: time, resolution, deepColor, shallowColor, waveScale.

float hash12(vec2 p) {
    p = mod(p, 289.0);
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash22(vec2 p) {
    p = mod(p, 289.0);
    p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
    return fract(sin(p) * 43758.5453);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash12(i);
    float b = hash12(i + vec2(1.0, 0.0));
    float c = hash12(i + vec2(0.0, 1.0));
    float d = hash12(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
    float s = 0.0;
    float a = 0.5;
    mat2 rot = mat2(1.6, 1.2, -1.2, 1.6);
    for (int i = 0; i < 5; i++) {
        s += a * vnoise(p);
        p = rot * p;
        a *= 0.5;
    }
    return s;
}

// Distance to the nearest cell border of a slowly morphing cell pattern.
float cellEdge(vec2 p, float t) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    float d1 = 8.0;
    float d2 = 8.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 g = vec2(float(x), float(y));
            vec2 o = hash22(i + g);
            o = 0.5 + 0.42 * sin(t + 6.2831 * o);
            float d = length(g + o - f);
            if (d < d1) { d2 = d1; d1 = d; }
            else if (d < d2) { d2 = d; }
        }
    }
    return d2 - d1;
}

// Bright light lines on the sea floor.
float caustics(vec2 p, float t) {
    vec2 w = vec2(fbm(p * 0.6 + t * 0.05), fbm(p * 0.6 - t * 0.04 + 7.3));
    p += (w - 0.5) * 1.2;
    float e1 = cellEdge(p, t * 0.9);
    float e2 = cellEdge(p * 1.3 + 3.1, -t * 0.7 + 1.7);
    float c1 = pow(1.0 - smoothstep(0.0, 0.22, e1), 2.5);
    float c2 = pow(1.0 - smoothstep(0.0, 0.22, e2), 2.5);
    return (c1 + c2) * 0.5;
}

vec3 waterColor(vec2 fragCoord) {
    vec2 uv = fragCoord / resolution.y;
    float t = time;
    vec2 p = uv * waveScale * 3.0;

    // Water surface: height field and its normal.
    float e = 0.02;
    vec2 drift = vec2(t * 0.03, t * 0.018);
    vec2 sp = p * 1.2 + drift;
    float h  = fbm(sp);
    float hx = fbm(sp + vec2(e, 0.0));
    float hy = fbm(sp + vec2(0.0, e));
    vec3 n = normalize(vec3((h - hx) / e * 0.3, (h - hy) / e * 0.3, 1.0));

    // Static depth map: sandbanks and deeper channels.
    float depth = smoothstep(0.25, 0.75, fbm(uv * 1.6 + vec2(3.7, 1.2)));
    vec3 col = mix(shallowColor.rgb, deepColor.rgb, depth);

    // Caustics, shifted by the surface normal (refraction).
    float c = caustics(p * 1.5 + n.xy * 0.5, t * 0.5);
    col += c * (1.0 - depth) * 0.45 * vec3(0.85, 0.95, 1.0);

    // Sun glints on the surface.
    vec3 L = normalize(vec3(0.35, 0.5, 0.8));
    vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
    float spec = pow(max(dot(n, H), 0.0), 300.0);
    col += spec * vec3(1.0, 0.97, 0.9) * 1.1;

    // Soft vignette.
    vec2 q = fragCoord / resolution;
    col *= 0.82 + 0.18 * pow(16.0 * q.x * q.y * (1.0 - q.x) * (1.0 - q.y), 0.25);
    return col;
}

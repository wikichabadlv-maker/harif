#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Small building blocks: a repeatable random number and smooth noise.

static float hash21(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float noise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + float2(1.0, 0.0));
    float c = hash21(i + float2(0.0, 1.0));
    float d = hash21(i + float2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

static float fbm(float2 p) {
    float value = 0.0;
    float gain = 0.5;
    for (int i = 0; i < 5; i++) {
        value += gain * noise(p);
        p = p * 2.02 + float2(17.0, 9.0);
        gain *= 0.5;
    }
    return value;
}

// One layer of stars on a grid, each at a random spot in its cell.
static float stars(float2 p, float cell, float time, float amount) {
    float2 g = floor(p / cell);
    float h = hash21(g);
    float2 centre = (g + 0.5 + (float2(hash21(g + 1.3), hash21(g + 7.1)) - 0.5) * 0.8) * cell;
    float d = length(p - centre);
    float twinkle = 0.55 + 0.45 * sin(time * (0.8 + h * 2.5) + h * 40.0);
    float size = 0.7 + 1.6 * hash21(g + 3.7);
    return step(1.0 - amount, h) * smoothstep(size, 0.0, d) * twinkle;
}

// A drifting nebula with three depths of stars. Clouds fold into themselves
// slowly, and everything leans with the phone, the near stars most.
[[ stitchable ]] half4 nebula(float2 position, half4 color, float2 size, float time, float2 tilt,
                              half4 deep, half4 mid, half4 bright, float energy) {
    float2 uv = position / max(size.y, 1.0);
    uv += tilt * 0.06;
    float t = time;

    float2 q = float2(fbm(uv * 1.5 + float2(0.0, t * 0.05)),
                      fbm(uv * 1.5 + float2(5.2, -t * 0.04)));
    float2 r = float2(fbm(uv * 1.5 + 3.0 * q + float2(1.7, 9.2) + t * 0.03),
                      fbm(uv * 1.5 + 3.0 * q + float2(8.3, 2.8) - t * 0.025));
    float f = fbm(uv * 1.5 + 3.2 * r);

    float3 col = mix(float3(deep.rgb) * 0.35, float3(deep.rgb), smoothstep(0.0, 0.5, f));
    col = mix(col, float3(mid.rgb), smoothstep(0.30, 0.78, f) * 0.9);
    col = mix(col, float3(bright.rgb), smoothstep(0.55, 1.05, length(r) * f * 1.9) * 0.9);

    // Filaments of light where the folds are sharpest.
    float ridge = pow(1.0 - abs(2.0 * fbm(uv * 3.0 + r * 2.0) - 1.0), 6.0);
    col += float3(bright.rgb) * ridge * 0.22 * energy;

    // A soft dark edge keeps the eye in the middle.
    float2 centred = position / size - 0.5;
    col *= 1.0 - 0.55 * dot(centred, centred) * 1.6;

    float glow = stars(position + tilt * 10.0, 38.0, t, 0.22) * 0.55
               + stars(position + tilt * 24.0 + 11.0, 61.0, t * 1.3, 0.20) * 0.85
               + stars(position + tilt * 46.0 + 31.0, 97.0, t * 1.7, 0.16) * 1.2;
    col += float3(1.0, 0.97, 0.92) * glow;

    return half4(half3(col), 1.0) * color.a;
}

// A holographic sheen: faint rainbow bands and one bright streak that slide
// across the surface as the phone tilts.
[[ stitchable ]] half4 foil(float2 position, half4 color, float2 size, float2 tilt, float time, float strength) {
    float2 uv = position / size;
    float sweep = uv.x * 1.1 + uv.y * 1.7 + tilt.x * 1.5 - tilt.y * 1.1;
    float band = sin(sweep * 6.2831 + time * 0.35);
    float3 rainbow = 0.5 + 0.5 * cos(6.2831 * (band * 0.5 + float3(0.0, 0.33, 0.67)));
    float streak = pow(max(0.0, 1.0 - abs(uv.x + uv.y * 0.55 - 0.75 - tilt.x * 0.9 + 0.08 * sin(time * 0.5)) * 2.4), 4.0);
    float grain = noise(position * 0.9) * 0.04;
    float3 c = float3(color.rgb);
    c += (rainbow * 0.13 + streak * 0.42 + grain) * strength * color.a;
    return half4(half3(c), color.a);
}

// A ring that travels outward from a point and bends what it passes over.
[[ stitchable ]] half4 ripple(float2 position, SwiftUI::Layer layer, float2 origin, float time,
                              float amplitude, float frequency, float decay, float speed) {
    float distance = length(position - origin);
    float delay = distance / speed;
    float t = max(0.0, time - delay);
    float amount = amplitude * sin(frequency * t) * exp(-decay * t);
    float2 direction = distance > 0.001 ? (position - origin) / distance : float2(0.0, 0.0);
    half4 c = layer.sample(position + amount * direction);
    c.rgb += half(0.35 * (amount / amplitude)) * c.a;
    return c;
}

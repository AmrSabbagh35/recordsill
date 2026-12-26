#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static float hash(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

static float noise(float2 p) {
    float2 cell = floor(p), f = fract(p);
    f = f * f * (3 - 2 * f);
    return mix(mix(hash(cell), hash(cell + float2(1, 0)), f.x),
               mix(hash(cell + float2(0, 1)), hash(cell + float2(1, 1)), f.x), f.y);
}

static float clouds(float2 p) {
    float sum = 0, weight = 0.5;
    for (int i = 0; i < 4; i++) { sum += weight * noise(p); p = p * 2.03 + 17.1; weight *= 0.5; }
    return sum / 0.9375;
}

/// The new cover spreads like ink in water, with a glowing edge.
[[stitchable]] half4 inkReveal(float2 position, half4 color, float2 size, float progress, float seed, half4 glow) {
    if (progress >= 1) return color;
    float2 p = (position - size * float2(0.5, 0.5)) / size.y;
    float field = length(p) * 0.8 + (clouds(p * 3 + seed) - 0.5) * 1.1 + (clouds(p * 11 - seed) - 0.5) * 0.22;
    float edge = mix(-0.75, 1.6, progress);
    float shown = 1 - smoothstep(edge - 0.05, edge, field);
    float rim = smoothstep(edge - 0.22, edge - 0.02, field) * (1 - progress * progress);
    half3 lit = mix(color.rgb, glow.rgb * color.a, half(rim * 0.9));
    return half4(lit, color.a) * half(shown);
}

/// The old cover is dragged along by the ink before it disappears.
[[stitchable]] float2 inkPull(float2 position, float2 size, float progress, float seed) {
    float2 p = position / size.y;
    float2 drift = float2(clouds(p * 3 + seed), clouds(p * 3 - seed + 9)) - 0.5;
    // Kept inside, so that the edges of the cover never come loose.
    return clamp(position + drift * 70 * progress, float2(1), size - 1);
}

/// A ring that travels out from a point, like a drop on water.
[[stitchable]] half4 ripple(float2 position, SwiftUI::Layer layer, float2 size, float2 origin, float time) {
    float2 away = position - origin;
    float distance = length(away);
    float t = max(0.0, time - distance / 420);
    float height = 13 * sin(13 * t) * exp(-5.5 * t);
    float2 direction = distance > 0.5 ? away / distance : float2(0);
    half4 color = layer.sample(clamp(position + height * direction, float2(1), size - 1));
    color.rgb += half(height / 13 * 0.28) * color.a;
    return color;
}

/// A record whose bands are the album's songs. `gaps` holds where each song
/// starts, from 0 at the rim to 1 at the label.
[[stitchable]] half4 record(float2 position, half4 color, float2 size, float light, float playedTo,
                            float2 song, half4 accent, device const float *gaps, int count) {
    float2 p = (position - size / 2) / (size.x / 2);
    float r = length(p);
    if (r > 1) return half4(0);
    float t = (0.95 - r) / (0.95 - 0.42);
    bool isGrooved = t > 0 && t < 1;
    float value = 0.055;
    if (isGrooved) {
        float ring = floor(r * 190);
        value += 0.035 * hash(float2(ring, 3)) + 0.012 * sin(r * 900);
        for (int i = 1; i < count; i++) {
            // The smooth strip between songs catches more light than grooves.
            float strip = 1 - smoothstep(0.004, 0.013, abs(t - gaps[i]));
            value = mix(value, 0.2, strip);
        }
    }
    // Grooves reflect a lamp as two opposite wedges that stay put as it turns.
    float angle = atan2(p.y, p.x);
    float wedge = pow(abs(cos(angle - light)), 26) * 0.34 + pow(abs(cos(angle - light - 1.15)), 60) * 0.13;
    value += wedge * (isGrooved ? 0.75 + 0.5 * hash(float2(floor(r * 95), 7)) : 0.35);
    half3 result = half3(value);
    if (isGrooved && t >= song.x && t <= song.y) {
        // The part of this song already played is lit in the cover's colour.
        float played = 1 - smoothstep(playedTo - 0.004, playedTo + 0.004, t);
        result += accent.rgb * half(0.06 + 0.3 * played);
    }
    float rim = 1 - smoothstep(0.985, 1.0, r);
    return half4(result, 1) * half(rim) * color.a;
}

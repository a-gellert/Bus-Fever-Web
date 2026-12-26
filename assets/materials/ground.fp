#version 140

// Everything flat in one pass: soil or water of the location, the road around the lot, the lot itself.
// Distances are in world units, which are close to window pixels, so edges are smoothed by one unit.

in highp vec2 var_p;

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 ground_a;
    mediump vec4 ground_b;
    mediump vec4 speck_a;   // a: share of cells with a speck
    mediump vec4 speck_b;
    highp vec4 pattern;     // blob size, blob strength, stripe width, stripe strength
    highp vec4 pattern2;    // tile size, tile strength, speck cell, speck radius
    mediump vec4 road;
    mediump vec4 road_edge; // kerb
    mediump vec4 road_line;
    mediump vec4 lot_a;
    mediump vec4 lot_b;
    mediump vec4 lot_line;
    highp vec4 lot;         // centre x, y, half width, half height
    highp vec4 band;        // the straight road: centre x, y, half width, half height
    highp vec4 size;        // unit, road margin, kerb width, clouds
    highp vec4 water;       // normal x, y, distance, on
    mediump vec4 water_color;
    highp vec4 clock;       // time
};

highp float hash(highp vec2 p)
{
    p = fract(p * vec2(0.1031, 0.1137));
    p += dot(p, p.yx + 33.33);
    return fract((p.x + p.y) * p.x * 7.13);
}

highp float noise(highp vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

highp float box(highp vec2 p, highp vec4 b, highp float r)
{
    vec2 q = abs(p - b.xy) - b.zw + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float cover(highp float d) { return clamp(0.5 - d, 0.0, 1.0); }

void main()
{
    highp vec2 p = var_p;
    highp float u = size.x;

    // soil
    float blob = noise(p / pattern.x) * 0.65 + noise(p / pattern.x * 2.7 + 7.0) * 0.35;
    vec3 col = mix(ground_a.rgb, ground_b.rgb, smoothstep(0.42, 0.58, blob) * pattern.y);
    highp float s = abs(fract((p.x * 0.8 + p.y * 0.6) / (pattern.z * 2.0)) - 0.5) * 2.0;
    col = mix(col, ground_b.rgb, smoothstep(0.46, 0.54, s) * pattern.w);
    if (pattern2.y > 0.0) {
        highp vec2 t = p / pattern2.x;
        t.x += step(1.0, mod(t.y, 2.0)) * 0.5;
        highp vec2 e = abs(fract(t) - 0.5);
        float joint = smoothstep(0.5 - 1.6 / pattern2.x, 0.5 - 0.4 / pattern2.x, max(e.x, e.y));
        col *= 1.0 + (hash(floor(t)) - 0.5) * pattern2.y - joint * pattern2.y;
    }
    if (speck_a.a > 0.0) {
        highp vec2 c = floor(p / pattern2.z);
        float h = hash(c + 3.0);
        if (h < speck_a.a) {
            float h2 = hash(c + 17.0), h3 = hash(c + 29.0);
            highp vec2 at = (c + 0.25 + 0.5 * vec2(h2, h3)) * pattern2.z;
            highp vec2 d = p - at;
            float a = h2 * 6.28;
            d = vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a)) * vec2(1.0, 1.0 + speck_b.a);
            col = mix(col, h3 < 0.5 ? speck_a.rgb : speck_b.rgb, cover(length(d) - pattern2.w * (0.6 + 0.6 * h3)));
        }
    }

    // sea
    if (water.w > 0.5) {
        highp float along = dot(p, vec2(-water.y, water.x));
        highp float d = dot(p, water.xy) - water.z + sin(along / u * 0.55) * u * 0.35 + sin(along / u * 0.21 + clock.x * 0.5) * u * 0.25;
        vec3 sea = water_color.rgb * (0.94 + 0.12 * noise(p / u * vec2(0.5, 1.3) + clock.x * 0.35));
        sea = mix(sea + 0.16, sea, clamp(d / (u * 2.2), 0.0, 1.0));
        col = mix(col, col * 0.86, clamp(1.0 + d / (u * 0.8), 0.0, 1.0));
        col = mix(col, sea, cover(-d));
        float foam = cover(abs(d - u * 0.10) - u * 0.10) + 0.55 * cover(abs(d - u * (0.75 + 0.22 * sin(clock.x * 0.9))) - u * 0.05);
        col = mix(col, vec3(1.0), clamp(foam, 0.0, 0.95));
    }

    // road: a ring around the lot joined with the straight one, soft inner corners
    highp float d1 = box(p, vec4(lot.xy, lot.zw + size.y), u * 1.3);
    highp float d2 = box(p, band, u * 0.4);
    highp float k = u * 0.9;
    highp float h = clamp(0.5 + 0.5 * (d2 - d1) / k, 0.0, 1.0);
    highp float d = mix(d2, d1, h) - k * h * (1.0 - h);
    col *= 1.0 - 0.20 * (1.0 - smoothstep(0.0, u * 0.35, d));
    col = mix(col, road_edge.rgb, cover(d));
    highp float kerb = size.z;
    vec3 asphalt = road.rgb * (0.975 + 0.05 * hash(floor(p * 0.5)));
    asphalt *= 1.0 - 0.10 * (1.0 - smoothstep(0.0, u * 0.3, -d - kerb));
    col = mix(col, asphalt, cover(d + kerb));
    col = mix(col, road_line.rgb, cover(abs(d + kerb + u * 0.17) - u * 0.035) * road_line.a);

    // lot
    highp float dl = box(p, vec4(lot.xy, lot.zw + u * 0.36), u * 0.75);
    col *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, u * 0.28, dl)) * step(0.0, dl);
    vec2 cell = floor((p - lot.xy) / u);
    vec3 floor_col = mix(lot_a.rgb, lot_b.rgb, mod(cell.x + cell.y, 2.0));
    floor_col *= 1.0 - 0.07 * (1.0 - smoothstep(0.0, u * 0.8, -dl));
    col = mix(col, lot_line.rgb, cover(dl));
    col = mix(col, floor_col, cover(dl + u * 0.12));

    // clouds pass over
    if (size.w > 0.0) {
        col *= 1.0 - size.w * smoothstep(0.50, 0.66, noise(p / (u * 7.0) + vec2(clock.x * 0.045, clock.x * 0.02)));
    }
    out_fragColor = vec4(col, 1.0);
}

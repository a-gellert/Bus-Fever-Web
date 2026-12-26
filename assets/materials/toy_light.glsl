// Light of the toy world, shared by everything three-dimensional. Z is up.
// The render script fills these from the current location (modules/view/themes.lua).
uniform fs_light
{
    mediump vec4 sun_dir;      // xyz: towards the sun
    mediump vec4 sun_color;
    mediump vec4 sky_color;    // light from above
    mediump vec4 bounce_color; // light from the ground
    mediump vec4 eye_dir;      // xyz: towards the camera (one direction for the whole picture)
};

// base: sRGB colour, gloss 0..1
vec3 toy_shade(vec3 base, vec3 n, float gloss)
{
    float ndl = dot(n, sun_dir.xyz);
    float lit = smoothstep(-0.12, 0.85, ndl);
    vec3 col = base * (mix(bounce_color.rgb, sky_color.rgb, n.z * 0.5 + 0.5) + sun_color.rgb * lit);
    vec3 h = normalize(sun_dir.xyz + eye_dir.xyz);
    float ndh = max(dot(n, h), 0.0);
    float ndv = max(dot(n, eye_dir.xyz), 0.0);
    float rim = 1.0 - ndv;
    col += sun_color.rgb * (pow(ndh, 60.0) * 0.85 + pow(ndh, 12.0) * 0.10) * gloss;
    col += sky_color.rgb * rim * rim * rim * (0.10 + 0.35 * gloss) * max(n.z + 0.35, 0.0);
    return col;
}

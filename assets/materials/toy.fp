#version 140

// Toy plastic. The surface code sits in the alpha of the vertex colour (tools/blender/geo.py):
// 0 glows, 1 painted, 2 light paint, 3 dark paint, 4 glass, 5 metal, 7 as it is.
// The alpha of the tint scales the gloss: vehicles shine, trees and rocks do not.

in mediump vec3 var_normal;
in mediump vec4 var_color;
in mediump vec4 var_tint;

out vec4 out_fragColor;

#include "/assets/materials/toy_light.glsl"

void main()
{
    float code = floor(var_color.a * 7.0 + 0.5);
    vec3 base = var_color.rgb;
    vec3 n = normalize(var_normal);
    if (code < 0.5) {
        out_fragColor = vec4(base, 1.0);
        return;
    }
    float gloss = 0.12;
    if (code < 1.5) {
        base *= var_tint.rgb;
        gloss = 0.55;
    } else if (code < 2.5) {
        base *= mix(var_tint.rgb, vec3(1.0), 0.18 + 0.30 * var_tint.a);
        gloss = 0.35;
    } else if (code < 3.5) {
        base *= var_tint.rgb * mix(vec3(0.74), var_tint.rgb, 0.2);
        gloss = 0.35;
    } else if (code < 4.5) {
        float up = 0.5 + 0.5 * dot(n, normalize(vec3(-0.3, -0.4, 0.8)));
        base = mix(base, base * 0.5 + sky_color.rgb * 0.55, up * up * 0.55);
        gloss = 1.0;
    } else if (code < 5.5) {
        gloss = 0.8;
    }
    out_fragColor = vec4(min(toy_shade(base, n, gloss * var_tint.a), vec3(1.0)), 1.0);
}

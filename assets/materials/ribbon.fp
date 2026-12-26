#version 140

in mediump vec3 var_normal;
in mediump vec4 var_color;

out vec4 out_fragColor;

#include "/assets/materials/toy_light.glsl"

void main()
{
    out_fragColor = vec4(min(toy_shade(var_color.rgb, normalize(var_normal), 0.05), vec3(1.0)), 1.0);
}

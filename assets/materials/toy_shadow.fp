#version 140

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 shadow_color;
};

void main()
{
    out_fragColor = shadow_color;
}

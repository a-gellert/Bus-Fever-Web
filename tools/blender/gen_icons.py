"""Booster icons rendered from the game models: blender -b --factory-startup --python tools/blender/gen_icons.py
Writes assets/images/icon_{vip,arrange,jumble}.png, 192 px with a transparent background."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
import gen_models as gm  # noqa: E402
from geo import *  # noqa: E402,F403

OUT = os.path.join(ROOT, "assets", "images")
RED, BLUE, GOLD, GREEN = (1.0, 0.045, 0.075), (0.013, 0.22, 1.0), (1.0, 0.50, 0.0), (0.03, 0.54, 0.07)


def toy_material(tint):
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    els = ramp.color_ramp.elements
    els[0].position, els[0].color = 0.0, (1, 1, 1, 1)
    els[1].position, els[1].color = 0.5 / 7, (*tint, 1)
    for pos, c in ((1.5 / 7, tuple(a + (1 - a) * 0.4 for a in tint)), (2.5 / 7, tuple(a * 0.45 for a in tint)), (3.5 / 7, (1, 1, 1))):
        els.new(pos).color = (*c, 1)
    gamma = nt.nodes.new("ShaderNodeGamma")
    gamma.inputs["Gamma"].default_value = 2.2
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    nt.links.new(vc.outputs["Alpha"], ramp.inputs["Fac"])
    nt.links.new(vc.outputs["Color"], gamma.inputs["Color"])
    nt.links.new(gamma.outputs["Color"], mix.inputs["A"])
    nt.links.new(ramp.outputs["Color"], mix.inputs["B"])
    nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.28
    return m


def crown():
    g = lathe([(0.36, 0.0), (0.39, 0.03), (0.39, 0.17), (0.35, 0.19)], 20, rgb("ff9d12"), MATTE)
    ring = []
    n = 5
    for i in range(n * 8):
        a = 2 * math.pi * i / (n * 8)
        k = abs(((i / 8.0) % 1.0) - 0.5) * 2  # 1 at a point, 0 between two
        ring.append((a, 0.17 + 0.30 * k, 0.36 + 0.10 * k))
    low = [V(0.36 * math.cos(a), 0.15, 0.36 * math.sin(a)) for a, _, _ in ring]
    top = [V(r * math.cos(a), y, r * math.sin(a)) for a, y, r in ring]
    inner = [V((r - 0.05) * math.cos(a), y, (r - 0.05) * math.sin(a)) for a, y, r in ring]
    base = [V(0.30 * math.cos(a), 0.15, 0.30 * math.sin(a)) for a, _, _ in ring]
    g += loft([low, top, inner, base], rgb("ffc72e"), MATTE, flip=True)
    for i in range(n):
        a = 2 * math.pi * i / n
        g += ellipsoid((0.45 * math.cos(a), 0.50, 0.45 * math.sin(a)), (0.075, 0.075, 0.075), 10, 7, rgb("ff3b4e"), MATTE)
    return g


def swap_arrow(side):
    pts = [(1.02 * math.cos(math.radians(a)), 0.0, side * 1.02 * math.sin(math.radians(a))) for a in range(35, 150, 8)]
    g = tube(pts, 0.085, 8, rgb("ffffff"), MATTE)
    a, b = Vector(pts[-2]), Vector(pts[-1])
    d = (b - a).normalized()
    return g + cone(b, b + d * 0.42, 0.24, 12, rgb("ffffff"), MATTE)


def render(name, parts, scale, look=(0, 0.42, 0), yaw=-38, pitch=36):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    for g, tint in parts:
        make_object("o", g, bake_ao(g, 0.3, 0.5), toy_material(tint), 40.0)
    for e, rot in ((3.4, (42, -28, 20)), (0.9, (60, 40, 0))):
        l = bpy.data.lights.new("l", "SUN")
        l.energy, l.angle = e, 0.2
        o = bpy.data.objects.new("l", l)
        o.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(o)
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.85, 0.92, 1, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    cam = bpy.data.cameras.new("c")
    cam.type, cam.ortho_scale = "ORTHO", scale
    co = bpy.data.objects.new("c", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    t = g2b(look)
    p, y = math.radians(pitch), math.radians(yaw)
    d = Vector((math.cos(p) * math.sin(y), -math.cos(p) * math.cos(y), math.sin(p)))
    co.location = t + d * 20
    co.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    sc.render.resolution_x = sc.render.resolution_y = 192
    sc.render.film_transparent = True
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 64
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)


render("icon_vip", [(gm.bus_s(), GOLD), (crown().scale(1.05).move(-0.1, 0.86, 0), GOLD)], 2.05, (0, 0.66, 0), yaw=42, pitch=26)
render("icon_arrange", [(gm.passenger_3().rot(ry=-90).move(-0.62, 0, 0), RED), (gm.passenger_2().rot(ry=-90).move(0.0, 0, 0.12), RED),
                        (gm.passenger_4().rot(ry=-90).move(0.62, 0, 0), BLUE)], 1.86, (0, 0.52, 0), yaw=0, pitch=22)
render("icon_jumble", [(gm.bus_s().scale(0.62).move(0, 0, -0.36), RED), (gm.bus_s().rot(ry=180).scale(0.62).move(0, 0, 0.36), GREEN),
                       (swap_arrow(1), RED), (swap_arrow(-1).rot(ry=0), RED)], 2.45, (0, 0.2, 0), yaw=28, pitch=52)

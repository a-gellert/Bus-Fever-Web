"""Contact sheet of the models, seen like in the game: blender -b --factory-startup --python tools/blender/sheet.py -- out.png [names...]"""
import math
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
args = sys.argv[sys.argv.index("--") + 1:]
out, names = args[0], args[1:]
folder = os.path.join(ROOT, "assets", "models")
names = names or sorted(f[:-4] for f in os.listdir(folder) if f.endswith(".glb"))
TINTS = [(1.0, 0.05, 0.08), (0.02, 0.28, 1.0), (1.0, 0.5, 0.0), (0.03, 0.6, 0.12), (0.3, 0.08, 0.75), (1.0, 0.12, 0.38)]

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
x = y = row = 0.0
for i, name in enumerate(names):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(folder, name + ".glb"))
    obs = [o for o in bpy.data.objects if o not in before]
    me = [o for o in obs if o.type == "MESH"][0]
    w, d = me.dimensions.x + 0.5, me.dimensions.y + 0.7
    if x + w > 14:
        x, y, row = 0.0, y - row, 0.0
    lo = min(v.co.x for v in me.data.vertices)
    me.location = Vector((x - lo, y, 0))
    x, row = x + w, max(row, d + 0.6)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = me.data.color_attributes[0].name
    code = nt.nodes.new("ShaderNodeMath"); code.operation = "MULTIPLY"; code.inputs[1].default_value = 7.0
    nt.links.new(vc.outputs["Alpha"], code.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    t = TINTS[i % len(TINTS)]
    if name in ("tree_round", "tree_tall", "fir", "bush", "palm", "flowers", "planter", "bamboo", "cactus", "cactus_ball", "block_hedge"):
        t = (0.12, 0.5, 0.06)
    light = tuple(a + (1 - a) * 0.4 for a in t)
    dark = tuple(a * 0.5 for a in t)
    els = ramp.color_ramp.elements
    els[0].position, els[0].color = 0.0, (1, 1, 1, 1)
    els[1].position, els[1].color = 0.5 / 7, (*t, 1)
    for pos, c in ((1.5 / 7, light), (2.5 / 7, dark), (3.5 / 7, (1, 1, 1))):
        e = els.new(pos); e.color = (*c, 1)
    nt.links.new(vc.outputs["Alpha"], ramp.inputs["Fac"])
    mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MULTIPLY"; mix.inputs["Factor"].default_value = 1.0
    gamma = nt.nodes.new("ShaderNodeGamma"); gamma.inputs["Gamma"].default_value = 2.2
    nt.links.new(vc.outputs["Color"], gamma.inputs["Color"])
    nt.links.new(gamma.outputs["Color"], mix.inputs["A"])
    nt.links.new(ramp.outputs["Color"], mix.inputs["B"])
    nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.35
    me.data.materials.clear(); me.data.materials.append(m)
y -= row

bpy.ops.mesh.primitive_plane_add(size=60)
g = bpy.data.materials.new("g"); g.use_nodes = True
g.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.65, 0.75, 1)
bpy.context.object.data.materials.append(g)
sun = bpy.data.lights.new("s", "SUN"); sun.energy = 3.2; sun.angle = 0.05
so = bpy.data.objects.new("s", sun); so.rotation_euler = (math.radians(38), math.radians(-22), 0); scene.collection.objects.link(so)
w = bpy.data.worlds.new("w"); scene.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.85, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.8
cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"
co = bpy.data.objects.new("c", cam); scene.collection.objects.link(co); scene.camera = co
tilt = math.radians(40)
h = -y
cam.ortho_scale = 14.6
cy = y / 2 + 0.6
co.rotation_euler = (tilt, 0, 0)
co.location = (7.0, cy - math.sin(tilt) * 30, math.cos(tilt) * 30)
scene.render.resolution_x = 1500
scene.render.resolution_y = max(300, int(1500 * (h * math.cos(tilt) + 1.6) / 14.6))
if scene.render.resolution_y > scene.render.resolution_x:
    cam.ortho_scale = 14.6 * scene.render.resolution_y / scene.render.resolution_x
scene.render.engine = "CYCLES"  # EEVEE needs a window on this machine
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
scene.render.filepath = os.path.abspath(out)
bpy.ops.render.render(write_still=True)

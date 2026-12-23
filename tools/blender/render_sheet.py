"""Lámina de revisión: coloca los .glb indicados en fila y los renderiza.

Uso: blender --background --factory-startup --python tools/blender/render_sheet.py -- salida.png [--back] modelo...
"""
import math
import os
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import MODELS  # noqa: E402

arguments = sys.argv[sys.argv.index("--") + 1:]
back = "--back" in arguments
output, *names = [a for a in arguments if a != "--back"]
for thing in list(bpy.data.objects):
    bpy.data.objects.remove(thing, do_unlink=True)

# Cada modelo se normaliza a 1 m para comparar formas; las medidas reales salen por consola.
columns = min(len(names), math.ceil(math.sqrt(len(names) * 1.7)))
for index, name in enumerate(names):
    known = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, name + ".glb"))
    added = [o for o in bpy.data.objects if o not in known]
    corners = [o.matrix_world @ Vector(c) for o in added if o.type == "MESH" for c in o.bound_box]
    low = Vector([min(c[i] for c in corners) for i in range(3)])
    high = Vector([max(c[i] for c in corners) for i in range(3)])
    size = high - low
    print("SIZE %s x=%.3f y=%.3f z=%.3f" % (name, size.x, size.z, size.y))
    holder = bpy.data.objects.new("Holder", None)
    bpy.context.scene.collection.objects.link(holder)
    for o in added:
        if o.parent is None:
            o.parent = holder
    scale = 1.0 / max(size)
    turned = math.pi if back else 0.0
    holder.scale = (scale,) * 3
    holder.rotation_euler.z = turned
    middle = (low + high) / 2 * scale
    if back:
        middle.x, middle.y = -middle.x, -middle.y
    holder.location = Vector(((index % columns) * 1.25, 0, -(index // columns) * 1.25)) - middle

rows = math.ceil(len(names) / columns)
center = Vector(((columns - 1) * 0.625, 0, -(rows - 1) * 0.625))
scene = bpy.context.scene
camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
camera.data.type = "ORTHO"
camera.data.ortho_scale = max(columns * 1.3, rows * 1.3 * 1.6)
direction = Vector((0.5, -1.0, 0.42)).normalized()
camera.location = center + direction * 20
camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
scene.collection.objects.link(camera)
scene.camera = camera
for rotation, energy in (((0.7, 0.35, 0.3), 3.0), ((1.1, -0.6, -0.9), 1.2)):
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = energy
    sun.rotation_euler = rotation
    scene.collection.objects.link(sun)
scene.world = bpy.data.worlds.new("World")
scene.world.use_nodes = True
scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.16, 0.18, 0.2, 1)
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x = 1600
scene.render.resolution_y = 1000
scene.render.filepath = output
bpy.ops.render.render(write_still=True)

"""Funciones comunes de los modelos. Todo se describe en coordenadas de Godot: metros, +Y arriba,
frente hacia +Z. La conversión a Blender (Z arriba) ocurre solo al crear la malla.

Uso: blender --background --factory-startup --python-exit-code 1 --python tools/blender/<grupo>.py

Los nodos se llaman "Mesh" (o nombres sin guiones): Godot interpreta sufijos como -col o _wheel.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector, noise

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))

# nombre: (color sRGB, metal, rugosidad, emisión sRGB, fuerza, alfa)
PALETTE = {
    "shell": ((0.74, 0.76, 0.75), 0.0, 0.5, None, 0, 1),
    "steel": ((0.46, 0.49, 0.52), 0.55, 0.42, None, 0, 1),
    "dark": ((0.17, 0.19, 0.22), 0.1, 0.55, None, 0, 1),
    "rubber": ((0.08, 0.08, 0.09), 0.0, 0.85, None, 0, 1),
    "accent": ((0.88, 0.42, 0.08), 0.0, 0.5, None, 0, 1),
    "brass": ((0.78, 0.6, 0.28), 0.7, 0.35, None, 0, 1),
    "screen": ((0.03, 0.07, 0.08), 0.0, 0.25, (0.04, 0.16, 0.18), 0.6, 1),
    "glow": ((0.7, 0.95, 1.0), 0.0, 0.4, (0.6, 0.92, 1.0), 1.6, 1),
    "lamp": ((1.0, 0.98, 0.94), 0.0, 0.4, (1.0, 0.96, 0.88), 2.2, 1),
    "glass": ((0.62, 0.85, 0.88), 0.0, 0.08, None, 0, 0.2),
    "amber": ((0.95, 0.76, 0.32), 0.0, 0.3, None, 0, 1),
    "blue": ((0.2, 0.44, 0.82), 0.0, 0.5, None, 0, 1),
    "red": ((0.76, 0.24, 0.2), 0.0, 0.45, None, 0, 1),
    "paper": ((0.93, 0.91, 0.83), 0.0, 0.9, None, 0, 1),
    "ink": ((0.3, 0.3, 0.34), 0.0, 0.9, None, 0, 1),
    "coat": ((0.84, 0.85, 0.83), 0.0, 0.85, None, 0, 1),
    "shirt": ((0.36, 0.5, 0.56), 0.0, 0.85, None, 0, 1),
    "trousers": ((0.2, 0.22, 0.28), 0.0, 0.9, None, 0, 1),
    "skin": ((0.74, 0.6, 0.52), 0.0, 0.65, None, 0, 1),
    "hair": ((0.2, 0.16, 0.14), 0.0, 0.8, None, 0, 1),
    "flesh": ((0.17, 0.09, 0.19), 0.0, 0.38, None, 0, 1),
    "sinew": ((0.36, 0.13, 0.22), 0.0, 0.42, None, 0, 1),
    "ember": ((1.0, 0.45, 0.2), 0.0, 0.4, (1.0, 0.36, 0.12), 1.8, 1),
    "slime": ((0.45, 0.9, 0.55), 0.0, 0.4, (0.3, 0.9, 0.45), 1.2, 1),
    "fluid": ((0.3, 0.72, 0.5), 0.0, 0.1, (0.1, 0.35, 0.2), 0.3, 0.28),
    "mirror": ((0.72, 0.86, 0.92), 0.25, 0.12, (0.3, 0.42, 0.48), 0.35, 1),
    "stone": ((0.25, 0.23, 0.25), 0.0, 0.9, None, 0, 1),
    "archive": ((0.4, 0.42, 0.36), 0.2, 0.6, None, 0, 1),
    "bone": ((0.56, 0.48, 0.47), 0.0, 0.5, None, 0, 1),
}


def _linear(color):
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in color)


def material(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    color, metal, rough, emission, strength, alpha = PALETTE[name]
    result = bpy.data.materials.new(name)
    result.use_nodes = True
    result.use_backface_culling = alpha == 1
    shader = result.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*_linear(color), 1)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Alpha"].default_value = alpha
    if alpha < 1:
        result.surface_render_method = "BLENDED"
    if emission:
        shader.inputs["Emission Color"].default_value = (*_linear(emission), 1)
        shader.inputs["Emission Strength"].default_value = strength
    return result


def turn(x=0, y=0, z=0):
    """Rotación en grados, como rotation_degrees."""
    return Euler((math.radians(x), math.radians(y), math.radians(z)), "XYZ").to_matrix().to_4x4()


class Part:
    """Una malla con varios materiales; cada parte exportada es un nodo.

    Con `parent` (otra Part de la misma llamada a save) cuelga de su nodo y gira con él.
    """

    def __init__(self, name="Mesh", origin=(0, 0, 0), wear=0.16, parent=None):
        self.name = name
        self.parent = parent
        self.origin = Vector(origin)
        self.wear = wear
        self.verts, self.faces, self.looks = [], [], []

    # --- Primitivas ---

    def box(self, center, size, look, bevel=0.0, rot=None, taper=(1, 1)):
        """taper reduce la cara superior en X y Z."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            top = v.co.y > 0
            v.co = Vector((v.co.x * size[0] * (taper[0] if top else 1), v.co.y * size[1],
                           v.co.z * size[2] * (taper[1] if top else 1)))
        if bevel:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, profile=0.5, affect="EDGES")
        self._merge(bm, look, Matrix.Translation(center) @ (rot or Matrix()))

    def cyl(self, start, end, radius, look, radius_end=None, sides=12, bevel=0.0):
        start, end = Vector(start), Vector(end)
        radius_end = radius if radius_end is None else radius_end
        if bevel:
            step = (end - start).normalized() * bevel
            self.tube([start, start + step, end - step, end],
                      [radius - bevel, radius, radius_end, radius_end - bevel], look, sides)
        else:
            self.tube([start, end], [radius, radius_end], look, sides)

    def ball(self, center, radius, look, segments=12, rings=8, rot=None):
        """radius: número o (x, y, z)."""
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=1)
        scale = (radius,) * 3 if isinstance(radius, (int, float)) else radius
        # Los polos de la esfera de Blender van en Z; aquí se llevan a Y.
        matrix = Matrix.Translation(center) @ (rot or Matrix()) @ Matrix.Diagonal((*scale, 1)) @ turn(x=90)
        self._merge(bm, look, matrix)

    def torus(self, center, major, minor, look, segments=20, sides=8, rot=None, arc=360.0):
        """Anillo alrededor de Y; con arc < 360 queda abierto y tapado."""
        matrix = Matrix.Translation(center) @ (rot or Matrix())
        closed = arc >= 360.0
        count = segments if closed else segments + 1
        points = [matrix @ Vector((math.cos(math.radians(arc) * i / segments) * major, 0,
                                   math.sin(math.radians(arc) * i / segments) * major))
                  for i in range(count)]
        self.tube(points, [minor] * count, look, sides, closed=closed)

    def prism(self, outline, depth, look, center=(0, 0, 0), rot=None):
        """Polígono en XY extruido a lo largo de Z, centrado."""
        bm = bmesh.new()
        back = [bm.verts.new((x, y, -depth / 2)) for x, y in outline]
        front = [bm.verts.new((x, y, depth / 2)) for x, y in outline]
        bm.faces.new(back)
        bm.faces.new(front)
        for i in range(len(outline)):
            j = (i + 1) % len(outline)
            bm.faces.new((back[i], back[j], front[j], front[i]))
        self._merge(bm, look, Matrix.Translation(center) @ (rot or Matrix()))

    def tube(self, points, radii, look, sides=8, closed=False, side=None, lump=0.0, seed=0.0):
        """Tubo por una polilínea. Cada radio es un número o (ancho, alto). `side` fija el eje de
        ancho; `lump` deforma la superficie con ruido."""
        points = [Vector(p) for p in points]
        count = len(points)
        bm = bmesh.new()
        rings, normal = [], None
        for i, point in enumerate(points):
            before = points[i - 1] if i or closed else point
            after = points[(i + 1) % count] if i < count - 1 or closed else point
            tangent = (after - before).normalized()
            if side is not None:
                normal = Vector(side)
            elif normal is None:
                normal = Vector((0, 1, 0)) if abs(tangent.y) < 0.9 else Vector((1, 0, 0))
            normal = (normal - tangent * normal.dot(tangent)).normalized()
            across = tangent.cross(normal)
            wide, high = radii[i] if isinstance(radii[i], tuple) else (radii[i], radii[i])
            ring = []
            for k in range(sides):
                angle = math.tau * (k + 0.5) / sides
                offset = normal * math.cos(angle) * wide + across * math.sin(angle) * high
                if lump:
                    offset *= 1 + lump * noise.noise((point + offset) * 5 + Vector((seed, 0, 0)))
                ring.append(bm.verts.new(point + offset))
            rings.append(ring)
        for i in range(count if closed else count - 1):
            a, b = rings[i], rings[(i + 1) % count]
            for k in range(sides):
                n = (k + 1) % sides
                bm.faces.new((a[k], a[n], b[n], b[k]))
        if not closed:
            bm.faces.new(rings[0])
            bm.faces.new(rings[-1])
        self._merge(bm, look, Matrix())

    def mirrored(self, build):
        """Ejecuta build(part) y añade su copia reflejada en X."""
        half = Part()
        build(half)
        self._append(half.verts, half.faces, half.looks)
        flipped = [Vector((-v.x, v.y, v.z)) for v in half.verts]
        self._append(flipped, [tuple(reversed(f)) for f in half.faces], half.looks)

    def attach(self, part, matrix):
        """Añade otra pieza ya construida, colocada con `matrix`."""
        self._append([matrix @ v for v in part.verts], part.faces, part.looks)

    # --- Montaje ---

    def _merge(self, bm, look, matrix):
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-6)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bm.verts.index_update()
        self._append([matrix @ v.co for v in bm.verts],
                     [tuple(v.index for v in f.verts) for f in bm.faces], [look] * len(bm.faces))
        bm.free()

    def _append(self, verts, faces, looks):
        base = len(self.verts)
        self.verts += verts
        self.faces += [tuple(i + base for i in f) for f in faces]
        self.looks += looks

    def build(self, smooth_angle=40.0):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([TO_BLENDER @ (v - self.origin) for v in self.verts], [], self.faces)
        names = sorted(set(self.looks))
        for name in names:
            mesh.materials.append(material(name))
        for face, look in zip(mesh.polygons, self.looks):
            face.material_index = names.index(look)
            face.use_smooth = True
        mesh.set_sharp_from_angle(angle=math.radians(smooth_angle))
        self._paint_wear(mesh)
        thing = bpy.data.objects.new(self.name, mesh)
        thing.location = TO_BLENDER @ self.origin
        bpy.context.scene.collection.objects.link(thing)
        return thing

    def _paint_wear(self, mesh):
        """Suciedad en colores de vértice: manchas suaves y oscurecimiento cerca de la base."""
        layer = mesh.color_attributes.new("Wear", "FLOAT_COLOR", "CORNER")
        low = min(v.y for v in self.verts)
        for loop in mesh.loops:
            v = self.verts[loop.vertex_index]
            tone = 1 - self.wear * (0.5 + 0.5 * noise.noise(v * 3.1 + Vector((7, 3, 1))))
            tone -= self.wear * max(0.0, 1 - (v.y - low) / 0.25) * 0.8
            layer.data[loop.index].color = (tone, tone, tone, 1)


def save(name, *parts, smooth_angle=40.0):
    """Exporta las partes a assets/models/<name>.glb e informa de sus triángulos."""
    for old in list(bpy.data.objects):
        bpy.data.objects.remove(old, do_unlink=True)
    triangles = 0
    built = {part: part.build(smooth_angle) for part in parts}
    for part, thing in built.items():
        if part.parent:
            thing.parent = built[part.parent]
            thing.location = TO_BLENDER @ (part.origin - part.parent.origin)
        mesh = thing.data
        mesh.calc_loop_triangles()
        triangles += len(mesh.loop_triangles)
    os.makedirs(MODELS, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(MODELS, name + ".glb"), export_format="GLB", export_yup=True,
        export_apply=True, export_animations=False, export_texcoords=False,
        export_vertex_color="ACTIVE", export_cameras=False, export_lights=False)
    print("MODEL %s triangles=%d" % (name, triangles))

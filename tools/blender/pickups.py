"""Grupo 2: objetos recogibles, documento y caja. Origen en la base salvo la caja, centrada."""
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import Part, save, turn  # noqa: E402


def cable_coil():
    p = Part()
    for i, radius in enumerate((0.078, 0.086, 0.08)):
        p.torus((0.003 * i, 0.017 + i * 0.022, 0), radius, 0.015, "blue", 22, 6)
    for angle in (0, 120, 240):
        a = math.radians(angle)
        p.box((math.cos(a) * 0.082, 0.039, math.sin(a) * 0.082), (0.05, 0.082, 0.022), "rubber", 0.006,
              turn(y=-angle))
    # Cabo suelto con su clavija.
    p.tube([(0.03, 0.018, 0.078), (0.0, 0.03, 0.055), (-0.02, 0.02, 0.015), (0.0, 0.016, -0.02)],
           [0.011] * 4, "blue", 6)
    p.cyl((0.0, 0.016, -0.015), (0.02, 0.016, -0.05), 0.015, "rubber", sides=8)
    p.cyl((0.02, 0.016, -0.05), (0.026, 0.016, -0.062), 0.008, "brass", sides=6)
    return p


def relay():
    p = Part()
    p.box((0, 0.014, 0), (0.15, 0.028, 0.2), "dark", 0.006)
    p.box((0, 0.07, -0.005), (0.11, 0.09, 0.14), "red", 0.008)
    p.box((0, 0.117, -0.005), (0.07, 0.006, 0.09), "paper")
    for i in range(3):
        p.box((0, 0.1205, -0.03 + i * 0.022), (0.045, 0.002, 0.006), "ink")
    p.box((0, 0.075, 0.066), (0.07, 0.05, 0.006), "dark")
    p.box((0, 0.083, 0.07), (0.018, 0.018, 0.004), "glow")
    for z in (-0.088, 0.085):
        for x in (-0.045, 0, 0.045):
            p.cyl((x, 0.026, z), (x, 0.036, z), 0.012, "brass", sides=8)
    return p


def keycard():
    p = Part(wear=0.08)
    p.box((0, 0.006, 0.02), (0.18, 0.006, 0.12), "shell", 0.002)
    p.box((0, 0.0095, -0.022), (0.176, 0.002, 0.026), "accent")
    p.box((-0.05, 0.0095, 0.032), (0.05, 0.002, 0.056), "ink")
    for i, width in enumerate((0.08, 0.06, 0.07)):
        p.box((0.02 + width / 2 - 0.01, 0.0095, 0.012 + i * 0.02), (width, 0.002, 0.006), "ink")
    # Cinta para el cuello, hacia el fondo.
    p.box((0, 0.008, -0.044), (0.03, 0.008, 0.02), "steel", 0.002)
    loop = [(0, -0.05), (-0.05, -0.055), (-0.085, -0.075), (-0.06, -0.098), (0, -0.104),
            (0.055, -0.1), (0.088, -0.08), (0.05, -0.058), (0, -0.05)]
    p.tube([(x, 0.005, z) for x, z in loop], [(0.002, 0.005)] * len(loop), "accent", 4)
    return p


def document():
    p = Part(wear=0.1)
    p.box((0, 0.006, 0), (0.24, 0.012, 0.32), "dark", 0.004)
    p.box((0.004, 0.0145, 0.012), (0.21, 0.005, 0.28), "paper", rot=turn(y=2))
    p.box((0, 0.0185, 0.01), (0.205, 0.003, 0.275), "paper", rot=turn(y=-1))
    p.box((-0.03, 0.021, -0.085), (0.12, 0.002, 0.014), "accent")
    for i, width in enumerate((0.16, 0.15, 0.165, 0.1, 0.16, 0.14, 0.06)):
        p.box((-0.085 + width / 2, 0.021, -0.055 + i * 0.024), (width, 0.002, 0.006), "ink")
    p.box((0, 0.024, -0.14), (0.1, 0.02, 0.03), "steel", 0.005)
    p.cyl((-0.035, 0.03, -0.15), (0.035, 0.03, -0.15), 0.008, "steel", sides=8)
    return p


def crate():
    """Contenedor de 0,6 m. Puede volcar, así que todas las caras están resueltas."""
    p = Part()
    p.box((0, 0, 0), (0.55, 0.55, 0.55), "shell", 0.01)
    edge = 0.27
    for a in (-1, 1):
        for b in (-1, 1):
            p.box((0, a * edge, b * edge), (0.5, 0.06, 0.06), "steel")
            p.box((a * edge, 0, b * edge), (0.06, 0.5, 0.06), "steel")
            p.box((a * edge, b * edge, 0), (0.06, 0.06, 0.5), "steel")
            for c in (-1, 1):
                p.box((a * 0.265, b * 0.265, c * 0.265), (0.07, 0.07, 0.07), "dark", 0.012)
    # Junta de la tapa y herrajes.
    p.box((0, 0.13, 0), (0.562, 0.014, 0.562), "rubber")
    for angle in (0, 90, 180, 270):
        rot = turn(y=angle)
        for x in (-0.12, 0.12):
            at = rot @ _vec(x, 0.13, 0.283)
            p.box(at, (0.05, 0.08, 0.016), "accent", 0.004, rot)
        at = rot @ _vec(0, -0.08, 0.279)
        p.box(at, (0.2, 0.12, 0.01), "dark", 0.004, rot)
        p.box(rot @ _vec(0, -0.08, 0.286), (0.16, 0.022, 0.012), "steel", 0.003, rot)
    p.box((0, 0.279, 0), (0.24, 0.01, 0.16), "paper")
    for i in range(3):
        p.box((-0.02, 0.285, -0.04 + i * 0.035), (0.15, 0.003, 0.01), "ink")
    return p


def _vec(x, y, z):
    from mathutils import Vector
    return Vector((x, y, z))


for build in (cable_coil, relay, keycard, document, crate):
    save(build.__name__, build())

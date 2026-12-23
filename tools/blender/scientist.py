"""Grupo 4: cuerpo del científico mientras lo usa el parásito. Origen entre los pies, frente +Z.

Mascarilla y gafas cubren la cara: no representa a nadie. La postura es algo torcida a propósito.
"""
import os
import sys

from mathutils import Matrix

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import Part, save, turn  # noqa: E402

WIDE = (1, 0, 0)


def leg(p, side, forward):
    x = side * 0.1
    p.tube([(x * 0.9, 0.82, 0), (x * 1.05, 0.5, 0.02 + forward * 0.5), (x * 1.15, 0.09, forward)],
           [0.08, 0.07, 0.055], "trousers", 8)
    p.box((x * 1.2, 0.045, forward + 0.045), (0.095, 0.09, 0.26), "rubber", 0.022, turn(y=side * 8), (0.85, 0.75))


def arm(p, side, elbow, wrist, fingers):
    shoulder = (side * 0.185, 1.365, 0)
    p.tube([(side * 0.09, 1.395, 0), shoulder, elbow, wrist], [0.055, 0.068, 0.054, 0.048], "coat", 8)
    x, y, z = wrist
    p.tube([wrist, (x, y - 0.03, z + 0.01)], [0.036, 0.034], "skin", 6)
    p.ball((x, y - 0.075, z + 0.015), (0.026, 0.055, 0.045), "skin", 8, 6)
    for i in range(4):
        spread = (i - 1.5) * 0.022
        p.tube([(x, y - 0.11, z + 0.015 + spread), (x - side * 0.012, y - 0.155, z + 0.02 + spread * fingers),
                (x - side * 0.035, y - 0.195 + abs(spread) * 0.4, z + 0.03 + spread * fingers * 1.3)],
               [0.011, 0.01, 0.007], "skin", 5)
    p.tube([(x - side * 0.01, y - 0.06, z + 0.05), (x - side * 0.03, y - 0.11, z + 0.075)],
           [0.012, 0.008], "skin", 5)


def head():
    """Origen en la base del cráneo."""
    p = Part()
    p.ball((0, 0.12, 0.005), (0.078, 0.115, 0.095), "skin", 12, 9)
    p.ball((0, 0.15, -0.018), (0.086, 0.102, 0.098), "hair", 12, 8)
    for s in (-1, 1):
        p.ball((s * 0.08, 0.11, 0.0), (0.013, 0.03, 0.02), "skin", 6, 5)
        p.box((s * 0.082, 0.122, 0.03), (0.006, 0.018, 0.09), "rubber")
    # Gafas de protección y mascarilla.
    p.box((0, 0.125, 0.068), (0.146, 0.052, 0.052), "rubber", 0.014)
    p.box((0, 0.125, 0.09), (0.124, 0.034, 0.014), "screen", 0.006)
    p.box((0, 0.062, 0.07), (0.11, 0.082, 0.07), "shirt", 0.022, turn(x=-8), (0.95, 1.0))
    return p


def scientist():
    p = Part(wear=0.2)
    leg(p, -1, 0.05)
    leg(p, 1, -0.03)
    # Bata: anillos (altura, ancho, fondo, adelanto).
    rings = ((0.48, 0.25, 0.18, 0.0), (0.7, 0.222, 0.16, 0.0), (0.95, 0.185, 0.128, 0.0), (1.12, 0.19, 0.128, 0.0),
             (1.3, 0.21, 0.135, 0.004), (1.4, 0.18, 0.115, 0.006), (1.47, 0.085, 0.08, 0.014))
    p.tube([(0, y, z) for y, _, _, z in rings], [(w, d) for _, w, d, _ in rings], "coat", 14, side=WIDE)
    p.prism([(-0.06, 1.45), (0, 1.2), (0.06, 1.45)], 0.03, "shirt", (0, 0, 0.118), turn(x=0))
    for s in (-1, 1):
        p.box((s * 0.05, 1.31, 0.135), (0.045, 0.27, 0.012), "coat", 0.004, turn(z=s * -11, x=-3))
        p.box((s * 0.115, 0.82, 0.135), (0.11, 0.13, 0.014), "coat", 0.004, turn(x=-7, y=s * 22))
    p.box((0, 0.83, 0.146), (0.008, 0.66, 0.006), "ink", rot=turn(x=-5))
    for y in (0.78, 0.92, 1.06):
        p.cyl((0.02, y, 0.128), (0.02, y, 0.158 - (y - 0.78) * 0.06), 0.01, "ink", sides=6)
    p.box((0.11, 1.24, 0.124), (0.05, 0.07, 0.008), "paper", rot=turn(y=22))
    p.box((0.11, 1.262, 0.13), (0.04, 0.014, 0.004), "accent", rot=turn(y=22))
    # Manchas oscuras que suben desde la nuca.
    p.ball((0, 1.42, -0.095), (0.034, 0.07, 0.025), "sinew", 8, 6)
    for s in (-1, 1):
        p.tube([(s * 0.01, 1.44, -0.1), (s * 0.05, 1.36, -0.125), (s * 0.075, 1.24, -0.135),
                (s * 0.06, 1.1, -0.128)], [0.012, 0.012, 0.009, 0.003], "sinew", 5)
    arm(p, -1, (-0.275, 1.12, -0.03), (-0.27, 0.86, 0.03), 1.0)
    arm(p, 1, (0.31, 1.13, -0.07), (0.33, 0.88, 0.07), 1.9)
    p.tube([(0, 1.42, 0.005), (0.01, 1.55, 0.035)], [0.055, 0.048], "skin", 8)
    p.attach(head(), Matrix.Translation((0.012, 1.52, 0.03)) @ turn(x=10, z=-14))
    return p


save("scientist", scientist(), smooth_angle=50)

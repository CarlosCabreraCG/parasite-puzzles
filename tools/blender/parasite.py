"""Grupo 5: forma verdadera del parásito. Origen en el suelo; mira hacia -Z, como espera ParasiteForm.

Partes que anima dream/parasite_form.gd: Leg0..Leg7 (origen en la cadera; las pares a la izquierda),
RibsL y RibsR (bisagra vertical), Core y Eyes (su material lo pone el juego).
"""
import math
import os
import sys

from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import Part, save  # noqa: E402

WIDE = (1, 0, 0)
CORE = (0, 2.0, -0.4)
EYES = ((-0.17, 3.08, -1.4, 0.07), (0.15, 3.0, -1.44, 0.1), (0.03, 3.17, -1.32, 0.05), (-0.07, 2.91, -1.54, 0.045))


def spike(p, base, tip, radius, look="bone", sides=6):
    base, tip = Vector(base), Vector(tip)
    middle = base.lerp(tip, 0.5) + Vector((0, 0.02, 0))
    p.tube([base, middle, tip], [radius, radius * 0.6, radius * 0.08], look, sides)


def body():
    p = Part("Body", wear=0.3)
    spine = (((0, 1.0, 0.95), 0.09), ((0, 1.12, 0.78), 0.22), ((0, 1.35, 0.6), 0.32), ((0, 1.65, 0.46), 0.33),
             ((0, 1.95, 0.32), 0.38), ((0, 2.25, 0.14), 0.44), ((0, 2.5, -0.1), 0.42), ((0, 2.68, -0.36), 0.3),
             ((0, 2.82, -0.58), 0.21), ((0, 2.95, -0.74), 0.2))
    p.tube([at for at, _ in spine], [(r * 1.05, r) for _, r in spine], "flesh", 14, side=WIDE, lump=0.22)
    # Cráneo alargado con placa ósea y dos mandíbulas.
    p.tube([(0, 2.96, -0.55), (0, 3.02, -0.75), (0, 3.0, -1.0), (0, 2.98, -1.25), (0, 2.95, -1.42), (0, 2.9, -1.58)],
           [(0.12, 0.12), (0.23, 0.22), (0.28, 0.25), (0.25, 0.22), (0.19, 0.17), (0.08, 0.07)],
           "flesh", 14, side=WIDE, lump=0.12, seed=4)
    p.tube([(0, 3.1, -0.42), (0, 3.19, -0.7), (0, 3.19, -0.98), (0, 3.12, -1.2)],
           [(0.05, 0.03), (0.17, 0.06), (0.16, 0.07), (0.05, 0.03)], "bone", 10, side=WIDE, lump=0.15)
    for x, y, z, r in EYES:
        p.ball((x * 0.93, y - 0.012, z + r * 0.5), r * 1.22, "sinew", 10, 6)
    for s in (-1, 1):
        jaw = [(s * 0.17, 2.86, -0.95), (s * 0.24, 2.7, -1.2), (s * 0.18, 2.62, -1.48), (s * 0.05, 2.66, -1.7)]
        p.tube(jaw, [0.075, 0.065, 0.045, 0.012], "flesh", 8, lump=0.2, seed=s)
        for i in range(5):
            t = i / 4
            base = Vector(jaw[1]).lerp(Vector(jaw[2]), t) if t < 1 else Vector(jaw[2])
            spike(p, base + Vector((-s * 0.02, 0.03, 0)), base + Vector((-s * 0.07, 0.15 - t * 0.04, -0.03)), 0.016, sides=5)
        # Cordones entre cuello y hombros, y brazos de carne donde nacen las patas.
        p.tube([(s * 0.12, 2.85, -0.7), (s * 0.3, 2.6, -0.5), (s * 0.36, 2.25, -0.2)],
               [0.04, 0.05, 0.06], "sinew", 6, lump=0.2)
        p.tube([(s * 0.1, 1.55, 0.62), (s * 0.29, 1.76, 0.42), (s * 0.34, 1.82, 0.1), (s * 0.34, 1.83, -0.2),
                (s * 0.3, 1.84, -0.52), (s * 0.24, 1.88, -0.66)],
               [0.14, 0.17, 0.16, 0.14, 0.12, 0.05], "flesh", 9, lump=0.25, seed=s * 3)
        p.tube([(s * 0.34, 1.85, -0.1), (s * 0.38, 2.05, -0.05), (s * 0.3, 2.3, 0.0)],
               [0.1, 0.09, 0.12], "flesh", 8, lump=0.2)
    # Lecho del núcleo.
    p.ball((0, 2.0, -0.08), (0.3, 0.42, 0.2), "sinew", 12, 8)
    # Espinas dorsales, mayores hacia los hombros.
    for i, (y, z, size) in enumerate(((1.42, 0.92, 0.16), (1.7, 0.8, 0.24), (1.98, 0.7, 0.32), (2.28, 0.56, 0.4),
                                      (2.55, 0.33, 0.42), (2.78, 0.05, 0.34), (2.9, -0.24, 0.24))):
        lean = (i % 2 - 0.5) * 0.12
        # La base queda enterrada en el lomo.
        spike(p, (lean * 0.4, y - 0.03, z - 0.1), (lean, y + size * 0.75, z + size * 0.6), 0.055 + size * 0.06)
    for x, z, length in ((-0.08, 0.92, 0.75), (0.06, 0.9, 0.9), (0.0, 0.98, 0.6)):
        p.tube([(x, 1.06, z - 0.05), (x * 2, 0.95, z + 0.18), (x * 3.5, 0.85 - length * 0.4, z + 0.3),
                (x * 3, 1.0 - length, z + 0.2)], [0.045, 0.035, 0.022, 0.006], "sinew", 6)
    return p


def ribs(side):
    """Costillas que se cierran sobre el núcleo; giran sobre la vertical de su origen."""
    hinge = (side * 0.4, 2.0, -0.12)
    p = Part("RibsR" if side > 0 else "RibsL", hinge, wear=0.3)
    p.tube([(side * 0.36, 1.68, -0.1), (side * 0.42, 2.0, -0.14), (side * 0.36, 2.34, -0.12)],
           [0.05, 0.075, 0.05], "flesh", 7, lump=0.2)
    for i in range(5):
        y = 1.68 + i * 0.165
        reach = 1 - 0.09 * abs(i - 2)
        p.tube([(side * 0.38, y, -0.12), (side * 0.52 * reach, y + 0.03, -0.38), (side * 0.42 * reach, y + 0.02, -0.7 * reach),
                (side * 0.2, y - 0.02, -0.9 * reach), (side * 0.03, y - 0.06 - side * 0.02, -0.94 * reach)],
               [0.042, 0.04, 0.034, 0.024, 0.005], "bone", 6)
    return p


def core():
    p = Part("Core", CORE, wear=0.0)
    p.ball(CORE, 0.35, "sinew", 16, 12)
    for i in range(6):
        a = math.tau * i / 6
        ring = []
        for k in range(7):
            t = math.pi * (0.08 + 0.84 * k / 6)
            twist = a + math.sin(t * 2 + i) * 0.25
            r = 0.365
            ring.append((math.cos(twist) * math.sin(t) * r, CORE[1] + math.cos(t) * r, CORE[2] + math.sin(twist) * math.sin(t) * r))
        p.tube(ring, [0.012, 0.024, 0.03, 0.032, 0.03, 0.024, 0.012], "sinew", 5)
    return p


def eyes():
    p = Part("Eyes", (0, 3.0, -1.4), wear=0.0)
    for x, y, z, r in EYES:
        p.ball((x, y, z), r, "red", 12, 8)
    return p


def leg(index):
    side = -1 if index % 2 == 0 else 1
    row = index // 2
    hip = Vector((side * 0.25, 1.8, 0.4 - row * 0.3))
    knee = hip + Vector((side * (1.0 + row * 0.12), 0.9, 0.9 - row * 0.75))
    foot = hip + Vector((side * (1.5 + row * 0.1), -1.8, 1.4 - row * 1.1))
    p = Part("Leg%d" % index, hip, wear=0.3)
    up = Vector((0, 1, 0))
    upper = [hip, hip.lerp(knee, 0.2) + up * 0.05, hip.lerp(knee, 0.5) + up * 0.09, hip.lerp(knee, 0.82) + up * 0.04, knee]
    p.tube(upper, [0.12, 0.13, 0.085, 0.06, 0.075], "flesh", 8, lump=0.25, seed=index)
    p.ball(knee, 0.092, "flesh", 8, 6)
    outward = (knee - hip).normalized()
    spike(p, knee, knee + outward * 0.26 + up * 0.14, 0.05)
    bow = Vector((side * 0.12, 0, 0))
    lower = [knee, knee.lerp(foot, 0.14) + bow * 0.7, knee.lerp(foot, 0.4) + bow, knee.lerp(foot, 0.7) + bow * 0.4,
             knee.lerp(foot, 0.86)]
    p.tube(lower, [0.07, 0.085, 0.05, 0.036, 0.03], "flesh", 8, lump=0.25, seed=index + 9)
    p.tube([knee.lerp(foot, 0.82), knee.lerp(foot, 0.9), foot], [0.043, 0.034, 0.004], "bone", 6)
    # Tendón y púas.
    p.tube([hip.lerp(knee, 0.55) + up * -0.06, knee + up * -0.14 - outward * 0.05, lower[2] - bow * 0.6],
           [0.014, 0.018, 0.012], "sinew", 5)
    for t in (0.3, 0.5, 0.66):
        at = knee.lerp(foot, t) + bow * (0.9 if t < 0.6 else 0.5)
        spike(p, at, at + Vector((side * 0.12, 0.09, 0)), 0.022, sides=5)
    return p


save("parasite", body(), core(), eyes(), ribs(-1), ribs(1), *[leg(i) for i in range(8)], smooth_angle=60)

"""Grupo 4: científico articulado. Origen entre los pies, frente +Z, en reposo con los brazos caídos.

Mascarilla y gafas cubren la cara: no representa a nadie. ScientistFigure anima las piezas por nombre:
Body > Head, Infection, ArmL/R > ForearmL/R; ThighL/R > ShinL/R; TailL/R (faldones de la bata).
"""
import os
import sys

from mathutils import Matrix

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import Part, save, turn  # noqa: E402

WIDE = (1, 0, 0)
WEAR = 0.2


def rings(p, look, sides, *levels):
    """Cada nivel: (altura, ancho, fondo, adelanto[, x])."""
    p.tube([(v[4] if len(v) > 4 else 0, v[0], v[3]) for v in levels], [(v[1], v[2]) for v in levels], look, sides,
           side=WIDE)


def leg(side, tag):
    x = side * 0.1
    hip = (x, 0.88, 0)
    knee = (x * 1.05, 0.48, 0.01)
    thigh = Part("Thigh" + tag, hip, WEAR)
    rings(thigh, "trousers", 12, (0.92, 0.082, 0.09, 0, x), (0.78, 0.084, 0.092, 0.004, x), (0.6, 0.07, 0.078, 0.008, x),
          (0.48, 0.06, 0.066, 0.01, x * 1.05))
    thigh.ball(knee, (0.06, 0.06, 0.067), "trousers", 12, 8)
    shin = Part("Shin" + tag, knee, WEAR, thigh)
    x *= 1.05
    rings(shin, "trousers", 12, (0.48, 0.057, 0.063, 0.01, x), (0.36, 0.061, 0.068, -0.004, x),
          (0.2, 0.053, 0.058, -0.004, x), (0.1, 0.061, 0.066, 0.0, x), (0.075, 0.059, 0.064, 0.0, x))
    # Zapato: suela, empeine y cordones.
    toe = turn(y=side * 6)
    shin.box((x, 0.014, 0.05), (0.098, 0.028, 0.285), "dark", 0.009, toe)
    shin.tube([(x, 0.06, -0.075), (x, 0.068, 0.0), (x + side * 0.004, 0.052, 0.09), (x + side * 0.01, 0.036, 0.165),
               (x + side * 0.012, 0.03, 0.185)],
              [(0.036, 0.038), (0.045, 0.05), (0.046, 0.036), (0.038, 0.02), (0.018, 0.01)], "rubber", 12, side=WIDE)
    for i in range(3):
        shin.box((x + side * 0.004, 0.1 - i * 0.01, 0.048 + i * 0.024), (0.05, 0.007, 0.008), "paper", rot=turn(x=22))
    # Faldón de la bata: gira menos que el muslo y lo envuelve.
    tail = Part("Tail" + tag, hip, WEAR)
    x = side * 0.104
    rings(tail, "coat", 16, (0.95, 0.098, 0.128, 0, side * 0.09), (0.8, 0.116, 0.15, 0, x), (0.62, 0.128, 0.17, 0, x * 1.1),
          (0.5, 0.134, 0.18, 0, x * 1.15), (0.49, 0.124, 0.168, 0, x * 1.15))
    tail.box((side * 0.135, 0.8, 0.147), (0.115, 0.13, 0.014), "coat", 0.005, turn(x=-7, y=side * 14))
    tail.box((side * 0.135, 0.862, 0.147), (0.12, 0.024, 0.02), "shell", 0.004, turn(x=-7, y=side * 14))
    return thigh, shin, tail


def arm(side, tag, body):
    shoulder = (side * 0.19, 1.35, 0)
    elbow = (side * 0.235, 1.1, -0.01)
    wrist = (side * 0.245, 0.865, 0.01)
    x, y, z = wrist
    upper = Part("Arm" + tag, shoulder, WEAR, body)
    upper.ball(shoulder, (0.058, 0.06, 0.064), "coat", 14, 10)
    upper.tube([shoulder, (side * 0.214, 1.24, 0), elbow], [0.059, 0.059, 0.053], "coat", 12)
    upper.ball(elbow, 0.053, "coat", 12, 8)
    fore = Part("Forearm" + tag, elbow, WEAR, upper)
    fore.tube([elbow, (side * 0.241, 0.98, 0.0), (x, y + 0.03, z), (x, y, z)], [0.051, 0.05, 0.046, 0.05], "coat", 12)
    fore.tube([(x, y + 0.006, z), (x, y - 0.012, z)], [0.044, 0.04], "shirt", 12)
    # Guantes de laboratorio.
    fore.tube([(x, y, z), (x, y - 0.035, z + 0.004)], [0.034, 0.03], "blue", 10)
    fore.ball((x, y - 0.075, z + 0.008), (0.021, 0.05, 0.041), "blue", 10, 8)
    for i in range(4):
        spread = (i - 1.5) * 0.02
        length = (0.062, 0.076, 0.072, 0.054)[3 - i]
        fore.tube([(x, y - 0.105, z + 0.008 + spread), (x - side * 0.006, y - 0.108 - length * 0.55, z + 0.014 + spread),
                   (x - side * 0.022, y - 0.108 - length, z + 0.022 + spread)], [0.0105, 0.0098, 0.007], "blue", 6)
    fore.tube([(x - side * 0.004, y - 0.05, z + 0.04), (x - side * 0.016, y - 0.085, z + 0.062),
               (x - side * 0.022, y - 0.112, z + 0.066)], [0.013, 0.012, 0.008], "blue", 6)
    return upper, fore


def head(body):
    p = Part("Head", (0, 1.51, 0.02), 0.1, body)
    at = Matrix.Translation((0, 1.51, 0.02))
    h = Part()
    h.ball((0, 0.13, 0.0), (0.077, 0.1, 0.095), "skin", 16, 12)
    h.ball((0, 0.075, 0.022), (0.058, 0.062, 0.066), "skin", 14, 10)
    # Pelo: casquete, nuca y mechones.
    h.ball((0, 0.158, -0.014), (0.086, 0.088, 0.096), "hair", 16, 10)
    h.ball((0, 0.105, -0.045), (0.075, 0.08, 0.062), "hair", 12, 8)
    for i in range(6):
        s = (i - 2.5) * 0.024
        h.tube([(s, 0.232, 0.01), (s * 1.15 + 0.012, 0.228, 0.055), (s * 1.3 + 0.022, 0.196, 0.082)],
               [(0.02, 0.012), (0.018, 0.012), (0.005, 0.004)], "hair", 6)
    for s in (-1, 1):
        h.ball((s * 0.079, 0.115, -0.004), (0.011, 0.028, 0.018), "skin", 8, 6)
        h.box((s * 0.083, 0.14, 0.018), (0.005, 0.02, 0.11), "rubber", rot=turn(y=s * -6))
        h.tube([(s * 0.05, 0.085, 0.078), (s * 0.076, 0.1, 0.03), (s * 0.084, 0.118, -0.012)], [0.0025] * 3, "paper", 5)
    # Gafas de protección con montura y mascarilla plegada.
    h.box((0, 0.14, 0.073), (0.142, 0.056, 0.05), "rubber", 0.016)
    for s in (-1, 1):
        h.box((s * 0.031, 0.14, 0.095), (0.054, 0.036, 0.014), "screen", 0.008, turn(y=s * 9))
    h.box((0, 0.07, 0.066), (0.106, 0.082, 0.062), "shirt", 0.024, turn(x=-8), (0.9, 1.0))
    for i in range(3):
        h.box((0, 0.05 + i * 0.019, 0.0975 - i * 0.002), (0.082, 0.004, 0.005), "paper", rot=turn(x=-8))
    p.attach(h, at)
    return p


def torso():
    p = Part("Body", (0, 0.92, 0), WEAR)
    rings(p, "coat", 20, (0.88, 0.186, 0.13, 0), (1.0, 0.176, 0.124, 0), (1.12, 0.186, 0.127, 0), (1.27, 0.205, 0.134, 0.004),
          (1.36, 0.212, 0.122, 0.004), (1.405, 0.18, 0.105, 0.006),
          (1.44, 0.115, 0.088, 0.01), (1.465, 0.075, 0.072, 0.014))
    p.tube([(0, 1.42, 0.008), (0, 1.55, 0.02)], [0.053, 0.05], "skin", 12)
    # Camisa, corbata, solapas y cuello.
    p.prism([(-0.062, 1.44), (0, 1.17), (0.062, 1.44)], 0.03, "shirt", (0, 0, 0.122))
    p.prism([(-0.013, 1.43), (-0.019, 1.24), (0, 1.2), (0.019, 1.24), (0.013, 1.43)], 0.008, "red", (0, 0, 0.14))
    p.box((0, 1.425, 0.136), (0.03, 0.028, 0.018), "red", 0.005)
    for s in (-1, 1):
        p.box((s * 0.052, 1.3, 0.138), (0.048, 0.27, 0.012), "coat", 0.004, turn(z=s * -12, x=-3))
        p.box((s * 0.082, 1.372, 0.13), (0.055, 0.04, 0.012), "coat", 0.004, turn(z=s * 28, x=-10))
        p.tube([(s * 0.066, 1.44, 0.075), (s * 0.082, 1.475, 0.01), (s * 0.05, 1.488, -0.055), (0, 1.49, -0.07)],
               [(0.01, 0.026)] * 4, "coat", 6)
    p.box((0, 1.03, 0.131), (0.007, 0.28, 0.006), "ink")
    for y in (0.93, 1.03, 1.13):
        p.cyl((0.018, y, 0.126), (0.018, y, 0.139), 0.0095, "ink", sides=8)
    # Bolsillo con bolígrafos y credencial.
    pocket = turn(y=20)
    p.box((-0.112, 1.24, 0.127), (0.08, 0.09, 0.01), "coat", 0.004, turn(y=-20))
    for i, look in enumerate(("blue", "ink", "red")):
        p.cyl((-0.13 + i * 0.016, 1.23, 0.128 + i * 0.005), (-0.13 + i * 0.016, 1.306, 0.126 + i * 0.005), 0.0045, look, sides=6)
    p.box((0.112, 1.23, 0.13), (0.056, 0.078, 0.006), "paper", 0.002, pocket)
    p.box((0.112, 1.256, 0.1335), (0.056, 0.018, 0.004), "accent", rot=pocket)
    p.box((0.102, 1.222, 0.137), (0.018, 0.024, 0.003), "ink", rot=pocket)
    p.box((0, 1.0, -0.127), (0.2, 0.035, 0.012), "coat", 0.004)
    return p


def infection(body):
    """Raíces que suben desde la nuca; el falso científico no las lleva."""
    p = Part("Infection", (0, 1.42, -0.1), 0.0, body)
    p.ball((0, 1.44, -0.07), (0.032, 0.066, 0.028), "sinew", 10, 8)
    for s in (-1, 1):
        p.tube([(s * 0.01, 1.45, -0.09), (s * 0.05, 1.38, -0.122), (s * 0.08, 1.26, -0.128), (s * 0.06, 1.1, -0.126)],
               [0.012, 0.012, 0.009, 0.003], "sinew", 6)
        p.tube([(s * 0.045, 1.39, -0.12), (s * 0.12, 1.36, -0.1), (s * 0.17, 1.28, -0.076)], [0.009, 0.007, 0.002], "sinew", 6)
        p.tube([(s * 0.012, 1.47, -0.07), (s * 0.045, 1.52, -0.045), (s * 0.055, 1.58, -0.02)], [0.009, 0.007, 0.002], "sinew", 6)
    return p


body = torso()
save("scientist", body, head(body), infection(body), *arm(-1, "L", body), *arm(1, "R", body), *leg(-1, "L"), *leg(1, "R"),
     smooth_angle=50)

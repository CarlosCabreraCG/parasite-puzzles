"""Grupo 3: mobiliario. Origen en el suelo y frente hacia +Z, salvo que se indique otra cosa."""
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import Part, save, turn  # noqa: E402


def lab_table():
    """3,2 x 0,9 x 0,8. El nivel la estira en X entre 3 y 4 m."""
    p = Part()
    p.box((0, 0.88, 0), (3.2, 0.04, 0.8), "shell", 0.008)
    p.box((0, 0.845, 0), (3.12, 0.03, 0.72), "dark")
    for x in (-1.5, 1.5):
        for z in (-0.33, 0.33):
            p.box((x, 0.42, z), (0.05, 0.84, 0.05), "steel", 0.006)
            p.box((x, 0.015, z), (0.08, 0.03, 0.08), "rubber")
        p.box((x, 0.2, 0), (0.04, 0.04, 0.62), "steel")
    p.box((0, 0.2, -0.33), (2.96, 0.04, 0.04), "steel")
    p.box((0, 0.55, -0.35), (2.96, 0.5, 0.015), "steel")
    # Cajonera y armario.
    p.box((0.95, 0.44, 0.0), (0.9, 0.74, 0.66), "shell", 0.008)
    for i in range(3):
        y = 0.7 - i * 0.235
        p.box((0.95, y, 0.334), (0.84, 0.21, 0.016), "shell", 0.005)
        p.box((0.95, y + 0.05, 0.35), (0.3, 0.02, 0.02), "dark")
    p.box((-0.9, 0.44, 0.0), (1.0, 0.74, 0.66), "shell", 0.008)
    for x in (-1.145, -0.655):
        p.box((x, 0.44, 0.334), (0.47, 0.7, 0.016), "shell", 0.005)
    for x in (-0.95, -0.85):
        p.box((x, 0.55, 0.35), (0.02, 0.18, 0.02), "dark")
    p.box((0.95, 0.045, 0), (0.86, 0.07, 0.6), "dark")
    p.box((-0.9, 0.045, 0), (0.96, 0.07, 0.6), "dark")
    p.box((0, 0.88, 0.402), (3.1, 0.012, 0.004), "accent")
    return p


def narrow_table():
    """1,5 x 0,9 x 0,4, para el pasillo y la esclusa."""
    p = Part()
    p.box((0, 0.88, 0), (1.5, 0.04, 0.4), "shell", 0.008)
    p.box((0, 0.83, 0), (1.42, 0.06, 0.34), "dark")
    for x in (-0.68, 0.68):
        for z in (-0.15, 0.15):
            p.box((x, 0.4, z), (0.04, 0.8, 0.04), "steel", 0.005)
            p.box((x, 0.015, z), (0.06, 0.03, 0.06), "rubber")
    p.box((0, 0.25, 0), (1.4, 0.025, 0.34), "steel", 0.004)
    p.box((-0.32, 0.35, 0), (0.5, 0.17, 0.26), "shell", 0.012)
    p.box((-0.32, 0.375, 0.134), (0.16, 0.03, 0.01), "accent")
    p.box((0.34, 0.31, 0), (0.36, 0.09, 0.24), "dark", 0.01)
    p.box((0, 0.88, 0.202), (1.42, 0.012, 0.004), "accent")
    return p


def chair():
    """Silla de laboratorio; quien se sienta mira a +Z."""
    p = Part()
    for i in range(5):
        a = math.tau * i / 5 + 0.3
        x, z = math.cos(a), math.sin(a)
        p.tube([(x * 0.03, 0.1, z * 0.03), (x * 0.25, 0.075, z * 0.25)], [0.022, 0.015], "steel", 6)
        p.cyl((x * 0.25 - z * 0.014, 0.03, z * 0.25 + x * 0.014),
              (x * 0.25 + z * 0.014, 0.03, z * 0.25 - x * 0.014), 0.03, "rubber", sides=8)
    p.cyl((0, 0.08, 0), (0, 0.28, 0), 0.032, "dark", sides=10)
    p.cyl((0, 0.28, 0), (0, 0.43, 0), 0.02, "steel", sides=8)
    p.box((0, 0.435, 0), (0.24, 0.03, 0.24), "dark")
    p.box((0, 0.48, 0.01), (0.46, 0.07, 0.44), "shirt", 0.025)
    p.tube([(0, 0.44, -0.12), (0, 0.45, -0.25), (0, 0.52, -0.285), (0, 0.78, -0.265)],
           [(0.03, 0.012)] * 4, "steel", 6, side=(1, 0, 0))
    p.box((0, 0.79, -0.235), (0.42, 0.32, 0.05), "shirt", 0.02, turn(x=-6))
    return p


def shelf():
    """Estantería de 1,6 x 2,0 x 0,45 con material guardado."""
    p = Part()
    for x in (-0.78, 0.78):
        for z in (-0.2, 0.2):
            p.box((x, 1.0, z), (0.04, 2.0, 0.04), "steel")
            p.box((x, 0.012, z), (0.07, 0.024, 0.05), "rubber")
        p.box((x, 1.95, 0), (0.03, 0.03, 0.38), "steel")
    levels = (0.16, 0.74, 1.32, 1.9)
    for y in levels:
        p.box((0, y, 0), (1.54, 0.03, 0.44), "steel", 0.004)
        p.box((0, y, 0.222), (1.54, 0.02, 0.004), "accent")
    p.box((0, 1.0, -0.21), (1.5, 0.03, 0.01), "steel", rot=turn(z=45))
    p.box((0, 1.0, -0.21), (1.5, 0.03, 0.01), "steel", rot=turn(z=-45))
    # Cajas.
    for x, y, w, h, look in ((-0.48, 0.175, 0.5, 0.36, "shell"), (0.12, 0.175, 0.46, 0.28, "dark"),
                             (0.45, 0.755, 0.5, 0.32, "shell"), (-0.42, 1.335, 0.46, 0.26, "dark"),
                             (0.55, 1.335, 0.3, 0.34, "shell")):
        p.box((x, y + h / 2, 0), (w, h, 0.34), look, 0.012)
        p.box((x, y + h * 0.82, 0), (w + 0.012, 0.014, 0.352), "rubber")
        p.box((x, y + h * 0.4, 0.172), (w * 0.45, h * 0.28, 0.006), "paper")
    # Archivadores.
    for i, (look, tall) in enumerate((("blue", 0.3), ("shell", 0.3), ("red", 0.3), ("shell", 0.28),
                                      ("blue", 0.3), ("dark", 0.29))):
        p.box((-0.68 + i * 0.075, 0.755 + tall / 2, 0.03), (0.066, tall, 0.26), look, 0.004)
        p.box((-0.68 + i * 0.075, 0.9, 0.162), (0.04, 0.09, 0.003), "paper")
    # Frascos.
    for i, look in enumerate(("amber", "glow", "amber")):
        x = -0.02 + i * 0.13
        p.cyl((x, 1.335, 0.05), (x, 1.48, 0.05), 0.045, look, sides=10, bevel=0.008)
        p.cyl((x, 1.48, 0.05), (x, 1.515, 0.05), 0.03, "rubber", sides=10)
    return p


def electrical_cabinet():
    """Cuadro de 0,8 x 1,9 x 0,35 con tubos que suben al techo (3 m)."""
    p = Part()
    p.box((0, 0.05, -0.01), (0.76, 0.1, 0.3), "dark")
    p.box((0, 1.0, -0.01), (0.8, 1.8, 0.33), "steel", 0.012)
    for x in (-1, 1):
        p.box((x * 0.195, 0.98, 0.158), (0.375, 1.66, 0.016), "shell", 0.006)
        for i in range(4):
            p.box((x * 0.195, 0.3 + i * 0.035, 0.167), (0.24, 0.013, 0.004), "rubber")
        for y in (0.35, 1.6):
            p.box((x * 0.392, y, 0.155), (0.02, 0.1, 0.03), "dark")
    p.box((0.05, 1.0, 0.172), (0.035, 0.2, 0.02), "dark", 0.005)
    p.box((0.05, 1.03, 0.186), (0.02, 0.1, 0.014), "accent")
    # Señal de riesgo eléctrico.
    p.prism([(-0.1, -0.08), (0.1, -0.08), (0, 0.095)], 0.006, "amber", (-0.195, 1.42, 0.168))
    p.prism([(0.012, 0.045), (-0.03, -0.012), (-0.002, -0.012), (-0.014, -0.058), (0.03, 0.004),
             (0.002, 0.004)], 0.004, "rubber", (-0.195, 1.41, 0.172))
    # Indicadores.
    p.box((0.195, 1.5, 0.168), (0.26, 0.2, 0.01), "dark", 0.004)
    for i, look in enumerate(("glow", "amber", "red")):
        p.cyl((0.115 + i * 0.08, 1.54, 0.17), (0.115 + i * 0.08, 1.54, 0.182), 0.02, look, sides=10)
        p.box((0.115 + i * 0.08, 1.46, 0.174), (0.05, 0.03, 0.004), "paper")
    for x, r in ((-0.2, 0.045), (-0.06, 0.03), (0.2, 0.045)):
        p.cyl((x, 1.88, -0.06), (x, 3.0, -0.06), r, "steel", sides=10)
        p.cyl((x, 1.9, -0.06), (x, 1.94, -0.06), r + 0.015, "dark", sides=10)
        p.cyl((x, 2.5, -0.06), (x, 2.54, -0.06), r + 0.012, "dark", sides=10)
    return p


def containment_chamber():
    """Cámara de 1,2 x 2,5 x 1,2 con cristal. Lo que contuvo ya no está."""
    p = Part()
    p.box((0, 0.06, 0), (1.2, 0.12, 1.2), "dark", 0.02)
    p.cyl((0, 0.12, 0), (0, 0.42, 0), 0.57, "shell", sides=20, bevel=0.025)
    p.cyl((0, 0.42, 0), (0, 0.46, 0), 0.5, "steel", sides=20)
    p.cyl((0, 0.458, 0), (0, 0.464, 0), 0.42, "rubber", sides=20)
    p.torus((0, 0.462, 0), 0.45, 0.012, "glow", 24, 4)
    p.cyl((0, 2.08, 0), (0, 2.38, 0), 0.57, "shell", sides=20, bevel=0.025)
    p.cyl((0, 2.38, 0), (0, 2.5, 0), 0.4, "dark", 0.3, sides=16)
    p.torus((0, 2.076, 0), 0.45, 0.012, "glow", 24, 4)
    for angle in (45, 135, 225, 315):
        a = math.radians(angle)
        x, z = math.cos(a) * 0.535, math.sin(a) * 0.535
        p.box((x, 1.25, z), (0.05, 1.7, 0.05), "steel", 0.006, turn(y=-angle))
    # Mando frontal.
    p.box((0, 0.27, 0.57), (0.34, 0.2, 0.06), "dark", 0.01)
    p.box((-0.05, 0.285, 0.603), (0.18, 0.11, 0.008), "screen")
    p.box((0.11, 0.28, 0.605), (0.05, 0.05, 0.012), "accent", 0.004)
    for i in range(7):
        a = math.radians(-60 + i * 20) + math.pi / 2
        if abs(i - 3) < 1:
            continue
        p.box((math.cos(a) * 0.572, 2.23, math.sin(a) * 0.572), (0.1, 0.08, 0.01), "accent",
              rot=turn(y=90 - math.degrees(a)))
    # Sujeción vacía, con las argollas forzadas, y restos secos.
    p.cyl((0, 0.46, -0.3), (0, 2.08, -0.3), 0.035, "steel", sides=8)
    for y, spread, tilt in ((0.95, 0.17, 12), (1.6, 0.13, -18)):
        p.torus((0.02, y, -0.13), spread, 0.014, "steel", 12, 5, turn(x=tilt, y=100), arc=250)
    for x, z, w in ((0.05, 0.05, 0.2), (-0.16, 0.14, 0.09), (0.2, -0.1, 0.07)):
        p.ball((x, 0.466, z), (w, 0.012, w * 0.7), "sinew", 10, 4)
    for i in range(3):
        p.tube([(0.02 + i * 0.05, 0.47, 0.1), (0.1 + i * 0.05, 0.476, 0.25), (0.13 + i * 0.045, 0.62, 0.42),
                (0.12 + i * 0.045, 0.86 + i * 0.09, 0.437)], [(0.012, 0.004)] * 4, "sinew", 4)
    glass = Part("Glass", wear=0.0)
    glass.tube([(0, 0.45, 0), (0, 2.09, 0)], [0.48, 0.48], "glass", 20)
    return p, glass


def pipe_run():
    """Tramo de 4 m a lo largo de X. Origen en la pared (z = 0) a la altura del tubo mayor."""
    p = Part()
    for y, z, r, look in ((0, 0.1, 0.055, "shell"), (-0.13, 0.08, 0.035, "steel"),
                          (-0.21, 0.07, 0.022, "accent")):
        # Los extremos doblan y entran en la pared.
        bend = r * 1.6
        p.tube([(-2, y, 0), (-2, y, z - bend * 0.3), (-2 + bend, y, z), (2 - bend, y, z),
                (2, y, z - bend * 0.3), (2, y, 0)], [r] * 6, look, 10, side=(0, 1, 0))
    for x in (-1.5, 0.5):
        p.box((x, -0.09, 0.012), (0.07, 0.34, 0.024), "dark")
        for y, z, r in ((0, 0.1, 0.055), (-0.13, 0.08, 0.035), (-0.21, 0.07, 0.022)):
            p.cyl((x - 0.02, y, z), (x + 0.02, y, z), r + 0.01, "dark", sides=10)
            p.box((x, y, z / 2), (0.03, 0.03, z), "dark")
    for x in (-0.6, 1.4):
        p.cyl((x - 0.05, 0, 0.1), (x + 0.05, 0, 0.1), 0.072, "steel", sides=12, bevel=0.01)
    p.box((-0.2, 0, 0.1), (0.3, 0.118, 0.118), "blue", 0.02)
    return p


def ceiling_lamp():
    """1,2 x 0,08 x 0,32. Origen en el techo; cuelga hacia abajo."""
    p = Part(wear=0.08)
    p.box((0, -0.03, 0), (1.2, 0.06, 0.32), "shell", 0.012)
    p.box((0, -0.063, 0), (1.12, 0.012, 0.25), "dark")
    for z in (-0.06, 0.06):
        p.cyl((-0.53, -0.07, z), (0.53, -0.07, z), 0.022, "lamp", sides=8)
    for x in (-0.36, 0, 0.36):
        p.box((x, -0.078, 0), (0.012, 0.02, 0.25), "steel")
    return p


for build in (lab_table, narrow_table, chair, shelf, electrical_cabinet, pipe_run, ceiling_lamp):
    save(build.__name__, build())
save("containment_chamber", *containment_chamber())

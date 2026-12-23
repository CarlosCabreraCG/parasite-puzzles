"""Grupo 6: instrumental de sobremesa. Origen en la base y frente hacia +Z. Decorativo, sin colisión."""
import math
import os
import sys

from mathutils import Matrix

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import Part, save, turn  # noqa: E402

WIDE = (1, 0, 0)


def microscope():
    """Quien lo usa está en +Z y mira por los oculares."""
    p = Part()
    p.box((0, 0.022, 0), (0.18, 0.044, 0.25), "shell", 0.012)
    p.box((0, 0.047, 0.0), (0.1, 0.01, 0.1), "dark", 0.003)
    p.cyl((0, 0.05, -0.01), (0, 0.075, -0.01), 0.026, "lamp", sides=16)
    p.tube([(0, 0.03, -0.095), (0, 0.17, -0.1), (0, 0.27, -0.085), (0, 0.32, -0.03)],
           [(0.034, 0.028), (0.03, 0.026), (0.03, 0.026), (0.034, 0.03)], "shell", 12, side=WIDE)
    # Platina, muestra y enfoque.
    p.box((0, 0.13, -0.015), (0.15, 0.012, 0.14), "dark", 0.004)
    p.box((0, 0.138, -0.01), (0.076, 0.003, 0.026), "glass")
    p.ball((0, 0.139, -0.01), (0.009, 0.002, 0.009), "sinew", 8, 4)
    for s in (-1, 1):
        p.box((s * 0.045, 0.14, -0.01), (0.03, 0.004, 0.008), "steel")
        p.cyl((s * 0.03, 0.1, -0.098), (s * 0.062, 0.1, -0.098), 0.026, "dark", sides=16, bevel=0.004)
        p.cyl((s * 0.062, 0.1, -0.098), (s * 0.075, 0.1, -0.098), 0.014, "steel", sides=12)
    # Cabezal, revólver y objetivos.
    p.box((0, 0.325, -0.01), (0.09, 0.055, 0.11), "shell", 0.014)
    p.cyl((0, 0.27, -0.01), (0, 0.3, -0.01), 0.038, "steel", sides=16, bevel=0.005)
    for i, length in enumerate((0.09, 0.06, 0.05)):
        a = math.tau * i / 3 - math.pi / 2
        top = (math.cos(a) * 0.02, 0.272, -0.01 + math.sin(a) * 0.02)
        end = (math.cos(a) * 0.034, 0.272 - length, -0.01 + math.sin(a) * 0.034)
        p.cyl(top, end, 0.012, "steel", 0.008, 10)
    for s in (-1, 1):
        p.cyl((s * 0.028, 0.33, 0.02), (s * 0.031, 0.395, 0.09), 0.017, "dark", 0.015, 12)
        p.cyl((s * 0.031, 0.395, 0.09), (s * 0.032, 0.41, 0.106), 0.019, "rubber", 0.02, 12)
    return p


def workstation():
    """Monitor, teclado y ratón."""
    p = Part()
    p.box((0, 0.008, -0.08), (0.22, 0.016, 0.16), "dark", 0.006)
    p.tube([(0, 0.01, -0.1), (0, 0.16, -0.11), (0, 0.24, -0.1)], [(0.03, 0.012)] * 3, "steel", 8, side=WIDE)
    tilt = turn(x=-5)
    p.box((0, 0.285, -0.075), (0.52, 0.32, 0.03), "dark", 0.008, tilt)
    p.box((0, 0.285, -0.1), (0.3, 0.2, 0.03), "dark", 0.012, tilt)
    # Pantalla en coordenadas propias: registro del paciente con un latido a dos ritmos.
    s = Part()
    s.box((0, 0, 0), (0.49, 0.275, 0.004), "screen")
    beat = ((-0.22, 0), (-0.16, 0), (-0.145, 0.05), (-0.13, -0.035), (-0.115, 0), (-0.03, 0), (-0.018, 0.028),
            (-0.006, -0.02), (0.006, 0), (0.09, 0), (0.105, 0.05), (0.12, -0.035), (0.135, 0), (0.22, 0))
    s.tube([(x, 0.07 + y, 0.003) for x, y in beat], [0.002] * len(beat), "glow", 4)
    for i, width in enumerate((0.2, 0.14, 0.18, 0.1)):
        s.box((-0.22 + width / 2, -0.01 - i * 0.026, 0.003), (width, 0.007, 0.002), "glow")
    for i, high in enumerate((0.04, 0.07, 0.055, 0.095, 0.075)):
        s.box((0.08 + i * 0.032, -0.115 + high / 2, 0.003), (0.02, high, 0.002), "red" if i == 3 else "blue")
    p.attach(s, Matrix.Translation((0, 0.291, -0.06)) @ tilt)
    p.box((0.235, 0.14, -0.046), (0.008, 0.005, 0.004), "glow")
    # Teclado y ratón.
    p.box((-0.03, 0.012, 0.13), (0.4, 0.018, 0.14), "dark", 0.005, turn(x=3))
    for row in range(4):
        for key in range(12):
            p.box((-0.202 + key * 0.031, 0.025 - row * 0.0015, 0.083 + row * 0.03), (0.025, 0.008, 0.024), "steel")
    p.ball((0.24, 0.012, 0.13), (0.028, 0.018, 0.045), "dark", 12, 8)
    return p


def glassware():
    """Gradilla con tubos, matraz, vaso y placa de Petri."""
    p = Part()
    for y in (0.012, 0.07):
        p.box((-0.12, y, 0), (0.26, 0.01, 0.07), "steel", 0.003)
    for x in (-0.245, 0.005):
        p.box((x, 0.04, 0), (0.01, 0.08, 0.07), "steel", 0.003)
    for i, look in enumerate(("amber", "sinew", "blue", "amber", "sinew")):
        x = -0.216 + i * 0.048
        p.cyl((x, 0.02, 0), (x, 0.142, 0), 0.0125, "glass", sides=10)
        p.cyl((x, 0.022, 0), (x, 0.06 + (i * 7 % 4) * 0.014, 0), 0.0105, look, sides=10)
        p.cyl((x, 0.138, 0), (x, 0.154, 0), 0.0145, "rubber", sides=10)
    # Matraz Erlenmeyer.
    p.tube([(0.1, 0.002, -0.02), (0.1, 0.012, -0.02), (0.1, 0.1, -0.02), (0.1, 0.15, -0.02), (0.1, 0.156, -0.02)],
           [0.054, 0.058, 0.02, 0.019, 0.024], "glass", 18)
    p.tube([(0.1, 0.006, -0.02), (0.1, 0.014, -0.02), (0.1, 0.052, -0.02)], [0.05, 0.053, 0.037], "amber", 18)
    # Vaso con varilla.
    p.cyl((0.21, 0.002, 0.01), (0.21, 0.09, 0.01), 0.036, "glass", 0.038, 18)
    p.cyl((0.21, 0.005, 0.01), (0.21, 0.045, 0.01), 0.0335, "blue", sides=18)
    p.cyl((0.195, 0.01, 0.0), (0.243, 0.15, 0.03), 0.003, "steel", sides=6)
    # Placa de Petri con cultivo.
    p.cyl((0.03, 0.001, 0.1), (0.03, 0.016, 0.1), 0.045, "glass", sides=20)
    p.cyl((0.03, 0.002, 0.1), (0.03, 0.007, 0.1), 0.042, "paper", sides=20)
    for x, z, r in ((0.02, 0.09, 0.012), (0.045, 0.11, 0.008), (0.036, 0.084, 0.006), (0.015, 0.117, 0.007)):
        p.ball((x, 0.008, z), (r, 0.004, r), "sinew", 8, 5)
    return p


def centrifuge():
    p = Part()
    p.tube([(0, 0.012, 0), (0, 0.03, 0), (0, 0.18, 0), (0, 0.205, 0)],
           [(0.17, 0.19), (0.18, 0.2), (0.17, 0.19), (0.15, 0.17)], "shell", 24, side=WIDE)
    p.torus((0, 0.205, 0), 0.125, 0.009, "dark", 28, 8)
    p.cyl((0, 0.2, 0), (0, 0.209, 0), 0.12, "dark", sides=28)
    p.cyl((0, 0.2, 0), (0, 0.23, 0), 0.03, "steel", 0.024, 14)
    for i in range(8):
        a = math.tau * i / 8
        x, z = math.cos(a), math.sin(a)
        p.cyl((x * 0.09, 0.205, z * 0.09), (x * 0.07, 0.226, z * 0.07), 0.013, "sinew" if i % 4 == 0 else "blue", sides=8)
    # Tapa abierta hacia atrás.
    p.cyl((0, 0.345, -0.2), (0, 0.338, -0.222), 0.14, "shell", 0.128, 28)
    p.cyl((0, 0.3465, -0.195), (0, 0.345, -0.2), 0.115, "dark", sides=28)
    for s in (-1, 1):
        p.box((s * 0.05, 0.205, -0.176), (0.03, 0.04, 0.03), "steel", 0.004)
    # Panel frontal.
    p.box((0, 0.09, 0.192), (0.17, 0.085, 0.022), "dark", 0.006, turn(x=-3))
    p.box((-0.03, 0.1, 0.205), (0.085, 0.036, 0.004), "screen")
    p.box((-0.03, 0.1, 0.2075), (0.056, 0.01, 0.002), "glow")
    p.cyl((0.052, 0.1, 0.2), (0.052, 0.1, 0.217), 0.016, "steel", sides=14)
    for i, look in enumerate(("accent", "shell", "shell")):
        p.box((-0.06 + i * 0.03, 0.066, 0.205), (0.02, 0.012, 0.006), look, 0.002)
    for x in (-0.1, 0.1):
        for z in (-0.12, 0.12):
            p.cyl((x, 0, z), (x, 0.02, z), 0.018, "rubber", sides=10)
    return p


for name, build in (("microscope", microscope), ("workstation", workstation), ("glassware", glassware),
                    ("centrifuge", centrifuge)):
    save(name, build(), smooth_angle=45)

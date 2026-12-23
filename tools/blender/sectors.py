"""Grupo 7: salas nuevas y piezas de sus puzles. Origen en el suelo y frente hacia +Z, salvo que se diga."""
import math
import os
import sys

from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import Part, save, turn  # noqa: E402

WIDE = (1, 0, 0)


def ring(count, radius, start=0.0):
    for i in range(count):
        a = math.tau * i / count + math.radians(start)
        yield i, a, math.cos(a) * radius, math.sin(a) * radius


# --- Piezas de puzle ---

def glyph(part, index, at, size, look, rot=None, stroke=1.0):
    """Los seis símbolos de la estela, en el plano XY. Orden de PuzzleTypes.SYMBOLS."""
    matrix = Matrix.Translation(at) @ (rot or Matrix())

    def line(points, width=0.09):
        part.tube([matrix @ Vector((x * size, y * size, 0)) for x, y in points],
                  [width * size * stroke] * len(points), look, 5)

    def arc(cx, cy, r, a, b, steps=8):
        return [(cx + math.cos(math.radians(a + (b - a) * i / steps)) * r,
                 cy + math.sin(math.radians(a + (b - a) * i / steps)) * r) for i in range(steps + 1)]

    if index == 0:  # Espiral
        line([(math.cos(t * 0.75) * (0.06 + t * 0.026), math.sin(t * 0.75) * (0.06 + t * 0.026)) for t in range(17)])
    elif index == 1:  # Ojo
        line(arc(0, -0.28, 0.55, 30, 150))
        line(arc(0, 0.28, 0.55, 210, 330))
        part.ball(matrix @ Vector((0, 0, 0)), 0.13 * size, look, 8, 5)
    elif index == 2:  # Garra
        for x in (-0.28, 0, 0.28):
            line([(x + 0.14, 0.46), (x + 0.04, 0.05), (x - 0.12, -0.44)])
    elif index == 3:  # Luna
        line(arc(0, 0, 0.45, 60, 300, 12))
        line(arc(0.2, 0, 0.39, 93, 267, 10))
    elif index == 4:  # Colmena
        line(arc(0, 0, 0.45, 0, 360, 6))
        for a in (90, 210, 330):
            line([(0, 0), (math.cos(math.radians(a)) * 0.4, math.sin(math.radians(a)) * 0.4)])
    else:  # Raíz
        line([(0, 0.48), (0, 0)])
        for x in (-0.36, 0, 0.36):
            line([(0, 0.05), (x * 0.6, -0.18), (x, -0.48)])


def symbol_dial():
    """Marco fijo; el símbolo elegido queda arriba, bajo la muesca."""
    p = Part()
    p.cyl((0, 0, -0.005), (0, 0, 0.012), 0.138, "steel", sides=24, bevel=0.004)
    p.prism([(-0.02, 0.165), (0.02, 0.165), (0, 0.132)], 0.03, "accent", (0, 0, 0.022))
    return p


def dial_ring():
    """Gira sobre Z en pasos de 60 grados: con giro 60·n queda arriba el símbolo n."""
    p = Part()
    p.cyl((0, 0, 0.012), (0, 0, 0.03), 0.126, "brass", sides=24, bevel=0.004)
    p.cyl((0, 0, 0.03), (0, 0, 0.055), 0.036, "dark", 0.03, 14)
    for i in range(6):
        a = math.radians(90 - 60 * i)
        glyph(p, i, (math.cos(a) * 0.084, math.sin(a) * 0.084, 0.031), 0.05, "rubber", turn(z=-60 * i))
    return p


def gear():
    p = Part()
    for radius, y, count in ((0.075, 0.0, 14), (0.042, 0.022, 9)):
        p.cyl((0, y, 0), (0, y + 0.022, 0), radius, "brass" if y else "steel", sides=24, bevel=0.003)
        for _, a, x, z in ring(count, radius + 0.006):
            p.box((x, y + 0.011, z), (0.022, 0.02, 0.015), "brass" if y else "steel", 0.003,
                  turn(y=-math.degrees(a)))
    p.cyl((0, 0.04, 0), (0, 0.052, 0), 0.02, "dark", sides=10)
    return p


def mirror_base():
    p = Part()
    p.cyl((0, 0, 0), (0, 0.05, 0), 0.24, "dark", 0.2, 20)
    p.cyl((0, 0.05, 0), (0, 0.16, 0), 0.07, "steel", 0.055, 14)
    p.torus((0, 0.052, 0), 0.17, 0.008, "accent", 24, 5)
    return p


def light_mirror():
    """Marco con dos caras de espejo, normales a Z; gira sobre Y."""
    p = Part(wear=0.05)
    p.cyl((0, 0.14, 0), (0, 0.2, 0), 0.075, "dark", sides=14)
    for x in (-1, 1):
        p.box((x * 0.2, 0.66, 0), (0.03, 0.96, 0.05), "steel", 0.006)
        p.box((x * 0.2, 0.45, 0), (0.042, 0.06, 0.06), "accent", 0.006)
    for y in (0.19, 1.13):
        p.box((0, y, 0), (0.43, 0.03, 0.05), "steel", 0.006)
    p.box((0, 0.66, 0), (0.37, 0.91, 0.02), "mirror")
    p.cyl((0, 1.14, 0), (0, 1.2, 0), 0.03, "dark", sides=10)
    return p


def _tripod(p):
    p.box((0, 0.02, 0), (0.36, 0.04, 0.36), "dark", 0.01)
    p.cyl((0, 0.04, 0), (0, 0.32, 0), 0.05, "steel", sides=12)


def light_emitter():
    """El haz sale a 0,45 m hacia +Z."""
    p = Part()
    _tripod(p)
    p.box((0, 0.45, -0.03), (0.24, 0.24, 0.3), "shell", 0.02)
    p.cyl((0, 0.45, 0.11), (0, 0.45, 0.17), 0.07, "dark", 0.055, 18)
    p.cyl((0, 0.45, 0.165), (0, 0.45, 0.176), 0.03, "ember", sides=14)
    for i in range(4):
        p.box((0, 0.575, -0.12 + i * 0.05), (0.2, 0.02, 0.02), "dark")
    p.box((0.122, 0.45, -0.03), (0.006, 0.05, 0.2), "accent")
    p.tube([(0, 0.4, -0.17), (0, 0.2, -0.176), (0, 0.03, -0.17)], [0.014] * 3, "rubber", 6)
    return p


def light_receiver():
    p = Part()
    _tripod(p)
    p.cyl((0, 0.45, -0.1), (0, 0.45, 0.1), 0.15, "shell", sides=22, bevel=0.015)
    p.torus((0, 0.45, 0.1), 0.11, 0.018, "dark", 22, 6, turn(x=90))
    p.cyl((0, 0.45, 0.09), (0, 0.45, 0.112), 0.085, "ember", 0.05, 18)
    for _, a, x, y in ring(3, 0.15, 90):
        p.box((x, 0.45 + y, 0.09), (0.03, 0.03, 0.05), "accent", 0.005, turn(z=math.degrees(a)))
    return p


def pressure_plate():
    """Placa de 0,9 m. Las muescas de las esquinas quedan a ras; el centro es lo que se hunde."""
    p = Part()
    p.box((0, 0.004, 0), (0.94, 0.024, 0.94), "dark", 0.004)
    p.box((0, 0.018, 0), (0.84, 0.024, 0.84), "steel", 0.008)
    for x in (-1, 1):
        for z in (-1, 1):
            p.box((x * 0.33, 0.031, z * 0.33), (0.12, 0.004, 0.12), "accent")
    p.torus((0, 0.031, 0), 0.2, 0.006, "accent", 28, 4)
    glyph(p, 4, (0, 0.02, 0), 0.26, "dark", turn(x=-90))
    return p


# --- Cámara de ensayos ---

def analyzer():
    """Espectrómetro colgado del techo: origen arriba, baja 3,2 m."""
    p = Part()
    p.cyl((0, -0.25, 0), (0, 0, 0), 1.5, "dark", sides=28)
    p.cyl((0, -0.9, 0), (0, -0.25, 0), 0.75, "shell", 1.0, 24)
    p.cyl((0, -1.7, 0), (0, -0.9, 0), 0.5, "steel", sides=20, bevel=0.03)
    p.torus((0, -1.35, 0), 1.35, 0.13, "shell", 36, 10)
    p.torus((0, -1.35, 0), 1.35, 0.145, "accent", 36, 5, arc=60)
    for i, a, x, z in ring(6, 1.3):
        p.cyl((x * 0.35, -1.35, z * 0.35), (x, -1.35, z), 0.05, "steel", sides=8)
        p.cyl((x, -1.35, z), (x * 0.9, -0.25, z * 0.9), 0.04, "dark", sides=8)
        p.box((x, -1.35, z), (0.22, 0.36, 0.34), "dark", 0.03, turn(y=-math.degrees(a)))
    p.cyl((0, -2.3, 0), (0, -1.7, 0), 0.16, "shell", 0.42, 20)
    for y in (-1.85, -2.0, -2.15):
        p.torus((0, y, 0), 0.4 + (y + 1.85) * 0.42, 0.03, "brass", 24, 6)
    p.cyl((0, -3.0, 0), (0, -2.3, 0), 0.05, "steel", 0.14, 14)
    p.cyl((0, -3.2, 0), (0, -3.0, 0), 0.012, "ember", 0.045, 10)
    return p


def control_desk():
    """Consola inclinada para la mesa; origen en el tablero."""
    p = Part()
    p.prism([(-0.16, 0), (0.2, 0), (0.2, 0.05), (-0.16, 0.24)], 1.1, "shell", rot=turn(y=-90))
    s = Part()
    s.box((0, 0, 0), (1.04, 0.012, 0.34), "dark", 0.004)
    for x, w in ((-0.36, 0.24), (0.02, 0.4)):
        s.box((x, 0.008, -0.05), (w, 0.008, 0.16), "screen")
        for i in range(3):
            s.box((x - w * 0.2, 0.013, -0.1 + i * 0.045), (w * (0.5 - i * 0.1), 0.002, 0.01), "glow")
    for i in range(12):
        s.box((-0.44 + i * 0.055, 0.012, 0.09), (0.036, 0.014, 0.036),
              ("shell", "accent", "shell", "blue")[i % 4], 0.004)
    for i in range(3):
        s.cyl((0.3 + i * 0.08, 0, 0.09), (0.3 + i * 0.08, 0.035, 0.09), 0.024, "steel", sides=12)
        s.box((0.3 + i * 0.08, 0.012, -0.02), (0.012, 0.01, 0.1), "rubber")
    p.attach(s, Matrix.Translation((0, 0.155, 0.01)) @ turn(x=27.8))
    return p


def server_rack():
    p = Part()
    p.box((0, 1.05, 0), (0.8, 2.1, 0.66), "dark", 0.012)
    p.box((0, 0.04, 0), (0.76, 0.08, 0.69), "rubber")
    for row in range(9):
        y = 0.22 + row * 0.205
        p.box((0, y, 0.335), (0.68, 0.18, 0.02), "steel" if row % 4 else "shell", 0.004)
        for i in range(5):
            p.box((-0.26 + i * 0.05, y, 0.347), (0.03, 0.12, 0.004), "rubber")
        for i in range(4):
            p.box((0.08 + i * 0.045, y + 0.03, 0.347), (0.018, 0.012, 0.005),
                  ("glow", "amber", "glow", "red")[(row + i * 3) % 4])
        p.box((0.2, y - 0.04, 0.347), (0.2, 0.02, 0.004), "dark")
    for x in (-0.37, 0.37):
        p.box((x, 1.05, 0.34), (0.03, 2.0, 0.02), "steel")
    return p


def whiteboard():
    """Centrada; se apoya en la pared por z = 0."""
    p = Part(wear=0.08)
    p.box((0, 0, 0.012), (1.7, 1.0, 0.024), "steel", 0.006)
    p.box((0, 0, 0.026), (1.62, 0.92, 0.006), "coat")
    p.box((0, -0.5, 0.05), (1.3, 0.02, 0.08), "steel", 0.004)
    for i, look in enumerate(("blue", "red", "ink")):
        p.cyl((-0.3 + i * 0.16, -0.48, 0.055), (-0.18 + i * 0.16, -0.48, 0.055), 0.01, look, sides=6)
    for i, width in enumerate((0.5, 0.42, 0.55, 0.3)):
        p.box((-0.72 + width / 2, 0.34 - i * 0.09, 0.03), (width, 0.014, 0.002), "blue")
    glyph(p, 0, (0.36, 0.06, 0.028), 0.6, "red", stroke=0.25)
    for i in range(4):
        p.box((-0.6 + i * 0.12, -0.24, 0.03), (0.012, 0.18, 0.002), "ink")
    p.box((-0.42, -0.24, 0.031), (0.5, 0.012, 0.002), "ink", rot=turn(z=18))
    return p


# --- Bioarchivo ---

def specimen_tank():
    p = Part()
    p.cyl((0, 0, 0), (0, 0.5, 0), 0.5, "dark", sides=22, bevel=0.03)
    p.cyl((0, 0.5, 0), (0, 0.55, 0), 0.45, "steel", sides=22)
    p.cyl((0, 2.15, 0), (0, 2.5, 0), 0.5, "dark", 0.42, 22)
    p.torus((0, 0.555, 0), 0.38, 0.014, "slime", 24, 5)
    p.box((0, 0.27, 0.48), (0.32, 0.22, 0.05), "shell", 0.01)
    p.box((-0.04, 0.29, 0.507), (0.18, 0.1, 0.006), "screen")
    p.box((-0.05, 0.29, 0.511), (0.12, 0.012, 0.002), "glow")
    p.cyl((0.105, 0.29, 0.5), (0.105, 0.29, 0.515), 0.018, "red", sides=10)
    for x in (-0.24, 0.24):
        p.tube([(x, 2.4, -0.25), (x, 2.56, -0.25), (x, 2.6, -0.3), (x, 2.6, -0.48)], [0.035] * 4, "rubber", 8)
    for _, a, x, z in ring(4, 0.45, 45):
        p.box((x, 1.35, z), (0.035, 1.62, 0.035), "steel", rot=turn(y=-math.degrees(a)))
    # Espécimen: un cuerpo enroscado con zarcillos.
    body = [(math.sin(i * 0.7) * 0.11, 0.95 + i * 0.085, math.cos(i * 0.7) * 0.09) for i in range(10)]
    p.tube(body, [0.03, 0.06, 0.09, 0.115, 0.12, 0.11, 0.1, 0.085, 0.09, 0.05], "flesh", 9, lump=0.4, seed=3)
    p.ball((body[8][0], 1.68, body[8][2] + 0.05), 0.035, "slime", 8, 6)
    for i, a, x, z in ring(5, 0.2, 20):
        p.tube([(x * 0.4, 1.05, z * 0.4), (x * 0.9, 0.86, z * 0.9), (x * 0.8, 0.7 - i * 0.02, z * 1.2)],
               [0.022, 0.014, 0.006], "sinew", 5)
    glass = Part("Glass", wear=0.0)
    glass.tube([(0, 0.55, 0), (0, 2.16, 0)], [0.42, 0.42], "fluid", 22)
    return p, glass


# --- Archivo ---

def archive_cabinet():
    p = Part()
    p.box((0, 1.0, -0.01), (1.5, 2.0, 0.46), "archive", 0.01)
    p.box((0, 0.03, 0.0), (1.46, 0.06, 0.48), "dark")
    for column in range(3):
        for row in range(5):
            x, y = -0.49 + column * 0.49, 0.26 + row * 0.375
            out = 0.05 if (column, row) == (1, 3) else 0.0
            p.box((x, y, 0.225 + out / 2), (0.46, 0.35, 0.02 + out), "archive", 0.006)
            p.box((x, y + 0.07, 0.238 + out), (0.16, 0.07, 0.006), "paper")
            p.box((x, y - 0.05, 0.243 + out), (0.14, 0.022, 0.016), "brass", 0.004)
    return p


def stele():
    """Losa traída del meteorito, sobre una peana de museo. Lleva los seis símbolos."""
    p = Part()
    p.box((0, 0.09, 0), (1.1, 0.18, 0.6), "dark", 0.02)
    p.box((0, 0.24, 0.27), (0.3, 0.1, 0.01), "brass")
    outline = [(-0.42, 0.18), (0.4, 0.18), (0.45, 0.9), (0.38, 1.7), (0.12, 2.26), (-0.16, 2.3), (-0.4, 1.86),
               (-0.46, 1.1)]
    p.prism(outline, 0.24, "stone")
    p.prism([(x * 0.86, 0.26 + (y - 0.18) * 0.93) for x, y in outline], 0.3, "stone")
    for i in range(6):
        glyph(p, i, (-0.17 + (i % 2) * 0.34, 1.72 - (i // 2) * 0.46, 0.152), 0.3, "ember")
    for x in (-0.5, 0.5):
        p.box((x, 0.5, 0), (0.04, 0.66, 0.1), "steel", 0.006)
        p.box((x * 0.92, 0.8, 0), (0.1, 0.05, 0.34), "steel", 0.006)
    return p


# --- Ingeniería ---

def coolant_tank():
    p = Part()
    p.cyl((0, 0.35, 0), (0, 0.6, 0), 0.5, "shell", 0.76, 24)
    p.cyl((0, 0.6, 0), (0, 2.7, 0), 0.76, "shell", sides=24)
    p.cyl((0, 2.7, 0), (0, 3.0, 0), 0.76, "shell", 0.42, 24)
    for y in (0.7, 1.65, 2.6):
        p.torus((0, y, 0), 0.765, 0.03, "steel", 28, 6)
    p.cyl((0, 1.1, 0), (0, 1.35, 0), 0.768, "blue", sides=24)
    for _, a, x, z in ring(4, 0.6, 45):
        p.box((x, 0.32, z), (0.12, 0.64, 0.12), "dark", 0.01, turn(y=-math.degrees(a)))
    p.tube([(0, 2.95, 0), (0, 3.3, 0), (0, 3.4, -0.1), (0, 3.4, -0.8)], [0.11] * 4, "steel", 12)
    p.tube([(0, 0.4, 0), (0, 0.2, 0), (0, 0.13, 0.12), (0, 0.13, 0.7)], [0.09] * 4, "steel", 12)
    p.cyl((0, 1.95, 0.74), (0, 1.95, 0.8), 0.12, "dark", sides=18)
    p.cyl((0, 1.95, 0.8), (0, 1.95, 0.806), 0.1, "paper", sides=18)
    p.box((0.02, 1.975, 0.81), (0.012, 0.08, 0.004), "red", rot=turn(z=-35))
    return p


def pump():
    p = Part()
    p.box((0, 0.08, 0), (1.2, 0.16, 0.8), "dark", 0.015)
    p.cyl((-0.5, 0.55, 0), (0.16, 0.55, 0), 0.27, "blue", sides=20, bevel=0.03)
    for i in range(6):
        p.torus((-0.4 + i * 0.09, 0.55, 0), 0.275, 0.012, "blue", 20, 5, turn(z=90))
    p.cyl((0.16, 0.55, 0), (0.28, 0.55, 0), 0.1, "steel", sides=12)
    p.cyl((0.27, 0.55, 0), (0.5, 0.55, 0), 0.34, "steel", sides=22, bevel=0.03)
    p.cyl((0.385, 0.6, 0), (0.385, 1.06, 0), 0.1, "steel", sides=14)
    p.cyl((0.385, 1.04, 0), (0.385, 1.1, 0), 0.16, "dark", sides=14)
    p.cyl((0.5, 0.55, 0), (0.6, 0.55, 0), 0.13, "dark", sides=14)
    p.box((-0.17, 0.85, 0), (0.24, 0.1, 0.2), "shell", 0.012)
    for x in (-0.35, 0.05):
        p.box((x, 0.24, 0), (0.1, 0.2, 0.5), "dark", 0.01)
    p.box((-0.17, 0.5, 0.29), (0.2, 0.1, 0.006), "accent")
    return p


def reactor_core():
    """Columna de 4,6 m con ventanas al núcleo y ocho conductos."""
    p = Part()
    p.cyl((0, 0, 0), (0, 0.4, 0), 1.4, "dark", sides=32, bevel=0.04)
    p.torus((0, 0.42, 0), 1.25, 0.04, "accent", 36, 6)
    p.cyl((0, 0.4, 0), (0, 1.2, 0), 1.1, "steel", 0.85, 28)
    p.cyl((0, 1.2, 0), (0, 3.0, 0), 0.5, "ember", sides=20)
    p.cyl((0, 3.0, 0), (0, 3.8, 0), 0.85, "steel", 1.1, 28)
    p.cyl((0, 3.8, 0), (0, 4.2, 0), 1.2, "dark", sides=28, bevel=0.04)
    p.cyl((0, 4.2, 0), (0, 4.6, 0), 0.7, "shell", 0.5, 20)
    for y in (1.65, 2.1, 2.55):
        p.torus((0, y, 0), 0.72, 0.05, "brass", 28, 6)
    for i, a, x, z in ring(8, 0.8):
        p.box((x, 2.1, z), (0.12, 1.9, 0.1), "shell", 0.012, turn(y=-math.degrees(a)))
        ux, uz = x / 0.8, z / 0.8
        if i % 2:
            p.tube([(ux * 0.9, 3.4, uz * 0.9), (ux * 1.2, 3.3, uz * 1.2), (ux * 1.27, 3.0, uz * 1.27),
                    (ux * 1.27, 0.3, uz * 1.27)], [0.07] * 4, "steel", 8)
    for i, a, x, z in ring(4, 0.35, 45):
        p.cyl((x, 4.2, z), (x, 4.56, z), 0.07, "accent", sides=10)
    return p


def rail_track():
    """Tramo de 4 m a lo largo de Z, casi a ras de suelo."""
    p = Part()
    for i in range(6):
        p.box((0, 0.008, -1.67 + i * 0.667), (1.3, 0.016, 0.2), "dark", 0.003)
    for x in (-0.45, 0.45):
        p.box((x, 0.02, 0), (0.07, 0.03, 4.0), "steel", 0.004)
    return p


def rail_cart():
    p = Part()
    p.box((0, 0.36, 0), (1.2, 0.12, 1.8), "dark", 0.015)
    for z in (-0.55, 0.55):
        p.cyl((-0.55, 0.19, z), (0.55, 0.19, z), 0.03, "steel", sides=8)
        for x in (-0.45, 0.45):
            p.cyl((x - 0.05, 0.19, z), (x + 0.05, 0.19, z), 0.16, "steel", sides=18, bevel=0.01)
    for x in (-1, 1):
        p.box((x * 0.62, 0.78, 0), (0.05, 0.72, 1.74), "accent", 0.01, turn(z=-x * 3))
        for z in (-0.6, 0, 0.6):
            p.box((x * 0.64, 0.78, z), (0.05, 0.7, 0.06), "dark", 0.008)
    for z in (-1, 1):
        p.box((0, 0.78, z * 0.86), (1.2, 0.72, 0.05), "accent", 0.01)
        p.box((0, 0.36, z * 0.9), (0.3, 0.1, 0.02), "steel", 0.004)
    # Carga: roca del meteorito.
    for x, y, z, r in ((-0.2, 0.72, -0.4, 0.36), (0.25, 0.7, 0.05, 0.38), (-0.18, 0.74, 0.45, 0.34)):
        p.ball((x, y, z), (r, r * 0.8, r * 1.05), "stone", 9, 6, turn(x=x * 90, z=z * 70))
    p.ball((0.08, 0.98, 0.1), (0.05, 0.03, 0.05), "ember", 7, 5)
    return p


# --- Sala de descanso ---

def vending_machine():
    p = Part()
    p.box((0, 0.99, -0.02), (1.0, 1.9, 0.74), "red", 0.02)
    p.box((0, 0.03, -0.02), (0.92, 0.06, 0.68), "rubber")
    p.box((-0.13, 1.15, 0.352), (0.64, 1.3, 0.012), "dark", 0.004)
    for row in range(5):
        y = 0.62 + row * 0.24
        p.box((-0.13, y, 0.362), (0.6, 0.014, 0.02), "steel")
        for i in range(6):
            look = ("blue", "amber", "accent", "shell", "slime")[(row * 2 + i) % 5]
            if (row, i) not in ((1, 2), (3, 4), (3, 5)):
                p.cyl((-0.375 + i * 0.098, y + 0.01, 0.362), (-0.375 + i * 0.098, y + 0.15, 0.362), 0.033, look, sides=8)
    p.box((-0.13, 0.27, 0.355), (0.62, 0.2, 0.02), "rubber", 0.006)
    p.box((0.34, 1.35, 0.355), (0.18, 0.12, 0.012), "screen")
    p.box((0.34, 1.36, 0.362), (0.12, 0.014, 0.002), "glow")
    for row in range(4):
        for i in range(3):
            p.box((0.29 + i * 0.05, 1.22 - row * 0.05, 0.356), (0.034, 0.034, 0.012), "steel", 0.003)
    p.box((0.34, 0.94, 0.356), (0.1, 0.03, 0.01), "rubber")
    p.box((0, 1.87, 0.354), (0.9, 0.1, 0.012), "lamp")
    return p


def kitchenette():
    """Encimera de 2,4 m con fregadero, microondas y cafetera. Tablero a 0,9 m."""
    p = Part()
    p.box((0, 0.45, -0.02), (2.36, 0.82, 0.52), "shell", 0.008)
    p.box((0, 0.05, 0), (2.3, 0.1, 0.5), "dark")
    p.box((0, 0.88, 0), (2.4, 0.04, 0.6), "steel", 0.006)
    for i in range(4):
        x = -0.885 + i * 0.59
        p.box((x, 0.5, 0.246), (0.56, 0.7, 0.016), "shell", 0.006)
        p.box((x + 0.2, 0.74, 0.26), (0.02, 0.14, 0.02), "dark")
    # Con la cocina girada 180 grados, el lado +X queda a la izquierda de quien la usa.
    p.box((-0.85, 1.04, -0.06), (0.52, 0.28, 0.38), "dark", 0.01)
    p.box((-0.91, 1.04, 0.135), (0.34, 0.2, 0.01), "screen")
    p.box((-0.65, 1.1, 0.135), (0.08, 0.03, 0.008), "glow")
    p.box((0.92, 1.0, -0.1), (0.24, 0.2, 0.24), "dark", 0.01)
    p.box((0.92, 1.18, -0.06), (0.24, 0.18, 0.32), "dark", 0.01)
    p.cyl((0.92, 0.905, 0.1), (0.92, 1.05, 0.1), 0.07, "glass", 0.06, 14)
    p.cyl((0.92, 0.908, 0.1), (0.92, 0.94, 0.1), 0.066, "flesh", sides=14)
    for x, look in ((0.62, "coat"), (0.52, "blue")):
        p.cyl((x, 0.9, -0.14), (x, 0.99, -0.14), 0.038, look, sides=12)
    return p


def mess_table():
    p = Part()
    p.cyl((0, 0.73, 0), (0, 0.76, 0), 0.5, "coat", sides=28, bevel=0.006)
    p.cyl((0, 0.03, 0), (0, 0.73, 0), 0.05, "steel", sides=12)
    p.cyl((0, 0, 0), (0, 0.04, 0), 0.32, "dark", 0.26, 20)
    p.box((0.12, 0.772, 0.1), (0.32, 0.02, 0.24), "accent", 0.006, turn(y=25))
    p.cyl((-0.2, 0.76, -0.12), (-0.2, 0.85, -0.12), 0.038, "blue", sides=12)
    # Café derramado hace días.
    p.ball((-0.08, 0.761, -0.24), (0.11, 0.003, 0.07), "flesh", 10, 4)
    return p


def sofa():
    p = Part()
    p.box((0, 0.22, 0), (1.9, 0.28, 0.8), "shirt", 0.04)
    p.box((0, 0.56, -0.32), (1.9, 0.48, 0.2), "shirt", 0.05, turn(x=-8))
    for x in (-1, 1):
        p.box((x * 0.92, 0.4, 0.02), (0.16, 0.5, 0.8), "shirt", 0.04)
        p.box((x * 0.42, 0.41, 0.06), (0.8, 0.14, 0.6), "shirt", 0.035)
        for z in (-0.32, 0.34):
            p.box((x * 0.88, 0.05, z), (0.06, 0.1, 0.06), "dark")
    p.box((0.55, 0.53, -0.08), (0.4, 0.3, 0.1), "coat", 0.04, turn(x=-22, z=8))
    return p


for build in (symbol_dial, dial_ring, gear, mirror_base, light_mirror, light_emitter, light_receiver,
              pressure_plate, analyzer, control_desk, server_rack, whiteboard, archive_cabinet, stele,
              coolant_tank, pump, reactor_core, rail_track, rail_cart, vending_machine, kitchenette,
              mess_table, sofa):
    save(build.__name__, build())
save("specimen_tank", *specimen_tank())

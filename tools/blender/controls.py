"""Grupo 1: puerta, terminal y controles."""
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import Part, save, turn  # noqa: E402


def screws(part, x, y, z, radius=0.008):
    for sx in (-1, 1):
        for sy in (-1, 1):
            part.cyl((sx * x, sy * y, z), (sx * x, sy * y, z + 0.004), radius, "steel", sides=6)


def stripes(part, x_from, x_to, y, height, z, depth, count):
    """Franjas diagonales de aviso."""
    step = (x_to - x_from) / count
    for i in range(count):
        x = x_from + step * i
        part.prism([(x, y), (x + step * 0.5, y), (x + step, y + height), (x + step * 0.5, y + height)],
                   depth, "accent", (0, 0, z))


def door_frame():
    """Marco fuera del hueco de 1,4 x 2,2. El lado -X tiene la ranura por la que se oculta la hoja."""
    p = Part()
    for s in (-1, 1):
        for x in (-1, 1):
            p.box((x * 0.775, 1.1, s * 0.114), (0.15, 2.2, 0.028), "shell", 0.008)
            p.box((x * 0.775, 0.16, s * 0.12), (0.156, 0.32, 0.03), "dark", 0.008)
            p.box((x * 0.775, 1.72, s * 0.13), (0.03, 0.5, 0.006), "accent")
        p.box((0, 2.33, s * 0.114), (1.7, 0.26, 0.028), "shell", 0.008)
        p.box((0, 2.32, s * 0.128), (0.72, 0.15, 0.012), "dark", 0.004)
        for x in (-1, 1):
            p.box((x * 0.6, 2.32, s * 0.13), (0.2, 0.03, 0.008), "steel")
        # Jamba izquierda partida: entre z = -0,055 y 0,055 pasa la hoja.
        p.box((-0.697, 1.1, s * 0.09), (0.012, 2.2, 0.07), "dark")
        p.box((0, 2.196, s * 0.09), (1.4, 0.012, 0.07), "dark")
    p.box((0.695, 1.1, 0), (0.012, 2.2, 0.25), "dark")
    p.box((0, 0.003, 0), (1.4, 0.006, 0.25), "steel")
    return p


def door_leaf():
    """Origen en el centro de la hoja (1,1 m sobre el suelo)."""
    p = Part()
    p.box((-0.0075, -0.005, 0), (1.395, 2.19, 0.07), "steel", 0.006)
    for s in (-1, 1):
        p.box((0, 0.62, s * 0.037), (1.26, 0.72, 0.018), "shell", 0.006)
        p.box((0, -0.2, s * 0.037), (1.26, 0.8, 0.018), "shell", 0.006)
        p.box((0, -0.88, s * 0.037), (1.26, 0.36, 0.018), "dark", 0.006)
        p.box((0, 0.6, s * 0.046), (0.66, 0.3, 0.01), "dark", 0.004)
        p.box((0, 0.6, s * 0.05), (0.56, 0.2, 0.006), "screen")
        stripes(p, -0.6, 0.6, -1.0, 0.1, s * 0.046, 0.004, 9)
        p.box((0.5, -0.12, s * 0.046), (0.06, 0.34, 0.01), "dark", 0.004)
        p.box((-0.2, -0.45, s * 0.046), (0.7, 0.02, 0.004), "steel")
    return p


def door_panel():
    """Mando de pared de 0,22 x 0,30 x 0,06."""
    p = Part()
    p.box((0, 0, -0.005), (0.22, 0.3, 0.05), "shell", 0.01)
    p.box((0, 0.065, 0.021), (0.17, 0.11, 0.008), "screen", 0.003)
    for i, width in enumerate((0.1, 0.12, 0.07)):
        p.box((-0.06 + width / 2, 0.092 - i * 0.026, 0.0255), (width, 0.008, 0.002), "glow")
    p.box((0, -0.065, 0.021), (0.17, 0.1, 0.008), "dark", 0.003)
    p.prism([(-0.03, -0.022), (0.03, -0.022), (0, 0.026)], 0.012, "accent", (-0.04, -0.065, 0.028))
    p.prism([(-0.03, 0.022), (0.03, 0.022), (0, -0.026)], 0.012, "steel", (0.04, -0.065, 0.028))
    return p


def door_lever():
    """Palanca de emergencia de 0,20 x 0,44 x 0,10; la pared queda en z = -0,05."""
    p = Part()
    p.box((0, 0, -0.04), (0.2, 0.44, 0.02), "shell", 0.006)
    stripes(p, -0.085, 0.085, 0.165, 0.035, -0.029, 0.004, 4)
    stripes(p, -0.085, 0.085, -0.2, 0.035, -0.029, 0.004, 4)
    p.box((0, -0.09, -0.02), (0.13, 0.12, 0.03), "dark", 0.006)
    p.cyl((-0.055, -0.09, 0.0), (0.055, -0.09, 0.0), 0.026, "steel", sides=10)
    p.box((0, 0.01, 0.018), (0.028, 0.2, 0.018), "steel", 0.004, turn(x=6))
    p.cyl((-0.065, 0.12, 0.03), (0.065, 0.12, 0.03), 0.02, "accent", sides=10, bevel=0.005)
    return p


def terminal():
    """Consola de 0,8 x 1,4 x 0,3 con origen en el suelo. La mitad trasera queda en la pared."""
    p = Part()
    p.box((0, 0.04, -0.015), (0.72, 0.08, 0.26), "dark")
    p.box((0, 0.42, -0.015), (0.76, 0.7, 0.27), "shell", 0.012)
    p.box((0, 0.4, 0.121), (0.6, 0.5, 0.012), "steel", 0.004)
    for i in range(5):
        p.box((0, 0.28 + i * 0.035, 0.129), (0.4, 0.014, 0.006), "rubber")
    p.box((0.24, 0.52, 0.13), (0.02, 0.1, 0.012), "dark")
    p.box((0, 0.69, 0.121), (0.76, 0.025, 0.008), "accent")
    # Teclado inclinado.
    tilt = turn(x=20)
    p.box((0, 0.79, 0.075), (0.78, 0.05, 0.24), "dark", 0.008, tilt)
    for row in range(3):
        for column in range(9):
            at = tilt @ _vec(-0.2 + column * 0.043, 0.028, -0.035 + row * 0.042)
            p.box((at.x - 0.08, at.y + 0.79, at.z + 0.075), (0.034, 0.012, 0.032), "shell", rot=tilt)
    at = tilt @ _vec(0.27, 0.03, 0.01)
    p.box((at.x, at.y + 0.79, at.z + 0.075), (0.1, 0.016, 0.1), "accent", 0.004, tilt)
    # Monitor.
    p.box((0, 1.12, -0.02), (0.8, 0.56, 0.26), "shell", 0.014)
    p.box((0, 1.1, 0.12), (0.7, 0.45, 0.05), "screen")
    for x in (-1, 1):
        p.box((x * 0.37, 1.1, 0.13), (0.04, 0.5, 0.06), "dark", 0.008)
    for y in (0.86, 1.34):
        p.box((0, y, 0.13), (0.78, 0.04, 0.06), "dark", 0.008)
    p.box((0.3, 1.382, 0.112), (0.06, 0.012, 0.006), "glow")
    return p


def _vec(x, y, z):
    from mathutils import Vector
    return Vector((x, y, z))


def source_panel():
    """Caja de 0,40 x 0,50 x 0,10 que aloja palanca, válvula, zócalo o lector."""
    p = Part()
    p.box((0, 0, 0), (0.4, 0.5, 0.1), "shell", 0.014)
    p.box((0, 0.01, 0.05), (0.27, 0.29, 0.012), "dark", 0.004)
    p.box((0, -0.2, 0.05), (0.38, 0.075, 0.01), "dark", 0.003)
    p.box((-0.06, 0.2, 0.05), (0.2, 0.022, 0.006), "accent")
    p.cyl((0.15, 0.2, 0.045), (0.15, 0.2, 0.056), 0.036, "dark", sides=12)
    screws(p, 0.178, 0.228, 0.05)
    for x in (-0.08, 0.08):
        p.cyl((x, 0.24, -0.01), (x, 0.275, -0.01), 0.024, "steel", sides=8)
    return p


def source_post():
    """Poste con origen en el suelo; sostiene la caja a 1,2 m."""
    p = Part()
    p.box((0, 0.01, -0.06), (0.32, 0.02, 0.26), "dark", 0.005)
    p.box((0, 0.65, -0.075), (0.1, 1.28, 0.05), "steel", 0.008)
    p.box((0, 0.07, -0.075), (0.16, 0.1, 0.09), "dark", 0.008)
    p.tube([(0.035, 0.02, -0.045), (0.035, 0.5, -0.04), (0.035, 0.96, -0.04)], [0.012] * 3, "rubber", 6)
    for x in (-0.12, 0.12):
        for z in (-0.15, 0.03):
            p.cyl((x, 0.02, z), (x, 0.032, z), 0.014, "steel", sides=6)
    return p


def source_lever():
    """Gira sobre X; sobresale hacia +Z."""
    p = Part()
    p.cyl((-0.05, 0, 0), (0.05, 0, 0), 0.036, "steel", sides=14, bevel=0.005)
    p.box((0, 0, 0.075), (0.026, 0.026, 0.12), "steel", 0.004)
    p.cyl((-0.05, 0, 0.14), (0.05, 0, 0.14), 0.02, "accent", sides=10, bevel=0.005)
    return p


def valve_handwheel():
    """Volante sobre el eje Z. Tres radios y una marca hacen visible el giro de 90 grados."""
    p = Part()
    p.torus((0, 0, 0), 0.098, 0.013, "accent", 20, 6, turn(x=90))
    p.cyl((0, 0, -0.05), (0, 0, 0.02), 0.024, "steel", sides=10, bevel=0.004)
    p.cyl((0, 0, -0.05), (0, 0, -0.035), 0.045, "steel", sides=8)
    for angle in (90, 210, 330):
        a = math.radians(angle)
        p.cyl((0, 0, 0), (math.cos(a) * 0.095, math.sin(a) * 0.095, 0), 0.009, "steel", sides=6)
    p.ball((0, 0.098, 0.004), 0.02, "shell", 8, 6)
    return p


def fuse_socket():
    p = Part()
    p.box((0, 0, 0), (0.12, 0.25, 0.02), "rubber", 0.005)
    for y in (-0.072, 0.072):
        p.box((0, y, 0.012), (0.08, 0.03, 0.008), "brass")
        for x in (-1, 1):
            p.box((x * 0.036, y, 0.026), (0.007, 0.03, 0.034), "brass")
    for y in (-0.108, 0.108):
        p.cyl((0, y, 0.01), (0, y, 0.015), 0.01, "steel", sides=6)
    return p


def fuse():
    """Cartucho vertical de 0,18 m, centrado."""
    p = Part()
    p.cyl((0, -0.055, 0), (0, 0.055, 0), 0.026, "amber", sides=14)
    for s in (-1, 1):
        p.cyl((0, s * 0.05, 0), (0, s * 0.09, 0), 0.031, "brass", sides=14, bevel=0.005)
    p.cyl((0, -0.012, 0), (0, 0.012, 0), 0.0275, "red", sides=14)
    return p


def card_reader():
    p = Part()
    p.box((0, 0, 0), (0.2, 0.17, 0.04), "steel", 0.008)
    p.box((0, 0.045, 0.021), (0.15, 0.045, 0.006), "screen")
    p.box((0, 0.045, 0.0245), (0.09, 0.008, 0.002), "glow")
    p.box((0, -0.032, 0.026), (0.17, 0.05, 0.03), "dark", 0.006)
    p.box((0, -0.032, 0.042), (0.14, 0.008, 0.002), "rubber")
    p.box((0, -0.05, 0.042), (0.12, 0.008, 0.002), "accent")
    return p


def system_panel():
    """Mando de sistema de 0,40 x 0,50 x 0,08. El piloto de estado lo pone la escena."""
    p = Part()
    p.box((0, 0, -0.008), (0.4, 0.5, 0.064), "shell", 0.012)
    p.box((0, 0.09, 0.026), (0.32, 0.22, 0.012), "dark", 0.004)
    p.box((0, -0.14, 0.026), (0.32, 0.14, 0.012), "dark", 0.004)
    p.cyl((-0.07, -0.14, 0.03), (-0.07, -0.14, 0.042), 0.045, "steel", sides=12)
    p.box((-0.07, -0.14, 0.05), (0.022, 0.08, 0.022), "accent", 0.004, turn(z=35))
    for i in range(3):
        p.box((0.08, -0.105 - i * 0.032, 0.034), (0.09, 0.012, 0.006), "steel")
    screws(p, 0.18, 0.23, 0.024)
    return p


for build in (door_frame, door_leaf, door_panel, door_lever, terminal, source_panel, source_post,
              source_lever, valve_handwheel, fuse_socket, fuse, card_reader, system_panel):
    save(build.__name__, build())

# Area 4's sky (the user, 2026-12-14: ... dawn -> solar eclipse -> light): its colours, and pictures of it drawn with the
# same sums as the material (setup_area4_eclipse.py), to settle the look before Unreal. The clouds and stars are the
# textures area 2 and 3 already have (T_DawnClouds, T_NightStars).
#   Open 0: the sun hidden behind a black moon, a thin ring and its corona, deep purple, stars, embers round the horizon
#   Open 0.1 -> 0.4: the moon slides off and the light bursts out;  -> 1: a golden morning with rays from the sun
# Run with Blender's own python: build_eclipse_sky.py out.png   (four rows: Open 0, 0.2, 0.33, 1)
import math
import os
import sys

import numpy as np

SUN_AZIMUTH, SUN_ELEVATION, BRIGHT_ELEVATION = 8.0, 14.0, 38.0    # degrees; the way on is +X (the tower, the gate)
LOOK = {                                         # linear colours: 0 = eclipse, 1 = the light is back
    "Horizon0": (0.26, 0.085, 0.085), "Horizon1": (1.05, 0.50, 0.13),
    "Middle0": (0.070, 0.028, 0.105), "Middle1": (0.86, 0.45, 0.17),
    "Upper0": (0.022, 0.013, 0.062), "Upper1": (0.50, 0.40, 0.34),
    "Zenith0": (0.006, 0.005, 0.026), "Zenith1": (0.13, 0.22, 0.42),
    "CloudShade0": (0.018, 0.010, 0.036), "CloudShade1": (0.50, 0.27, 0.20),
    "CloudLit0": (0.135, 0.050, 0.125), "CloudLit1": (1.70, 1.05, 0.50),
    "Mist0": (0.085, 0.032, 0.072), "Mist1": (0.92, 0.50, 0.19),
    "Corona": (0.72, 0.74, 1.00), "Ring": (1.60, 1.15, 1.00), "SunColor": (1.0, 0.72, 0.36), "Moon": (0.003, 0.002, 0.007),
}
NUMBERS = {"CloudAmount": 0.85, "StarAmount": 2.2, "SunDisc": 16.0, "MoonSize": 3.6, "SunSize": 2.9, "Gain": 1.0}


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def mix(a, b, t):
    t = np.asarray(t, float)
    return a + (b - a) * (t[..., None] if t.ndim else t)


def sun_direction(opened):
    a, e = math.radians(SUN_AZIMUTH), math.radians(SUN_ELEVATION + (BRIGHT_ELEVATION - SUN_ELEVATION) * opened)
    return np.array([math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)])


def sky(d, cloud, lit, stars, opened):
    # The same steps as SKY_CODE in setup_area4_eclipse.py.
    c = {k: np.array(v) for k, v in LOOK.items()}
    n = NUMBERS
    sun = sun_direction(opened)
    opened = max(0.0, (opened - 0.1) / 0.9)          # the eclipse is held a moment while the view comes to it
    day = float(smooth(0.03, 0.75, opened))
    slip = float(smooth(0.0, 0.32, opened))
    col = {k: mix(c[k + "0"], c[k + "1"], day) for k in ("Horizon", "Middle", "Upper", "Zenith", "CloudShade", "CloudLit", "Mist")}
    z = d[..., 2]
    # degrees round the sun
    right = np.array([-sun[1], sun[0], 0.0]) / math.hypot(sun[0], sun[1])
    over = np.cross(sun, right)
    over = over * (1.0 if over[2] > 0 else -1.0)
    s = (d * sun).sum(-1)
    px, py = (d * right).sum(-1), (d * over).sum(-1)
    flat = np.maximum(np.hypot(px, py), 1e-5)
    r = np.degrees(np.arccos(np.clip(s, -1.0, 1.0)))
    px, py = px / flat * r, py / flat * r
    a = np.arctan2(py, px)
    out = mix(np.broadcast_to(col["Horizon"], d.shape), col["Middle"], smooth(0.0, 0.17, z))
    out = mix(out, col["Upper"], smooth(0.12, 0.45, z))
    out = mix(out, col["Zenith"], smooth(0.38, 0.95, z))
    out = out + stars * (n["StarAmount"] * (1.0 - day) * smooth(0.10, 0.40, z) * smooth(7.0, 24.0, r))[..., None]
    # what the sun gives the air: little in the eclipse, a burst as the moon moves off, then a wide warm glow with rays
    rays = np.clip(0.5 + 0.30 * np.sin(a * 5.0 + 0.7) + 0.22 * np.sin(a * 11.0 + 2.1) + 0.16 * np.sin(a * 23.0 + 4.0), 0.0, 1.0)
    burst = slip * (1.0 - smooth(0.32, 0.9, opened))
    glow = (0.50 * np.exp(-r / 5.0) + 0.30 * np.exp(-r / 18.0)) * slip + (0.9 * np.exp(-r / 9.0)) * burst + 0.34 * rays * rays * np.exp(-r / 24.0) * slip
    out = out + c["SunColor"] * glow[..., None]
    out = mix(out, mix(np.broadcast_to(col["CloudShade"], d.shape), col["CloudLit"], lit), cloud * n["CloudAmount"] * smooth(4.0, 10.0, r))
    # the corona: a bright ring hugging the moon and long soft streamers
    edge = np.maximum(r - n["MoonSize"], 0.0)
    stream = 0.45 + 0.30 * np.sin(a * 2.0 + 0.5) + 0.20 * np.sin(a * 5.0 + 1.9) + 0.12 * np.sin(a * 9.0 + 4.2) + 0.07 * np.sin(a * 17.0 + 1.0)
    stream = np.clip(stream, 0.05, 1.2)
    dark = 1.0 - slip
    out = out + (c["Ring"] * (1.5 * np.exp(-edge / 0.20))[..., None] + c["Corona"] * (0.55 * np.exp(-edge / 1.1) * (0.5 + 0.5 * stream) + 0.34 * stream * np.exp(-edge / 4.2))[..., None]) * dark
    # the sun, and the moon in front of it
    out = out + c["SunColor"] * n["SunDisc"] * ((1.0 - smooth(n["SunSize"] - 0.15, n["SunSize"] + 0.15, r)))[..., None] * slip
    mx, my = -8.5 * slip, -5.0 * slip
    moon = (1.0 - smooth(n["MoonSize"] - 0.10, n["MoonSize"] + 0.10, np.hypot(px - mx, py - my))) * (1.0 - float(smooth(0.12, 0.26, opened)))
    out = mix(out, np.broadcast_to(c["Moon"], d.shape), moon)
    out = mix(np.broadcast_to(col["Mist"], d.shape), out, smooth(0.0, 0.10, z))
    return np.maximum(out, 0.0) * n["Gain"]


def preview(path):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import build_dawn_clouds as dawn
    star_map, cloud_map = dawn.read_png(os.path.join(dawn.OUT, "T_NightStars.png")) ** 2.2, dawn.read_png(os.path.join(dawn.OUT, "T_DawnClouds.png"))
    rows = []
    for opened, yaw, pitch in ((0.0, 0.0, 10.0), (0.2, 0.0, 10.0), (0.33, 0.0, 14.0), (1.0, 0.0, 22.0)):
        w, h = 1280, 480
        y, x = np.mgrid[0:h, 0:w]
        right, up = (x - w / 2.0) / (w / 2.0), (h / 2.0 - y) / (w / 2.0)
        p, a = math.radians(pitch), math.radians(yaw)
        forward, side = np.array([math.cos(p) * math.cos(a), math.cos(p) * math.sin(a), math.sin(p)]), np.array([-math.sin(a), math.cos(a), 0.0])
        d = forward + right[..., None] * side + up[..., None] * np.cross(forward, side)
        d /= np.linalg.norm(d, axis=-1, keepdims=True)
        u, v = np.arctan2(d[..., 1], d[..., 0]) / (2 * math.pi) % 1.0, np.arccos(np.clip(d[..., 2], -1, 1)) / math.pi
        def pick(image):
            hh, ww = image.shape[:2]
            return image[np.clip((v * hh).astype(int), 0, hh - 1), (u * ww).astype(int) % ww]
        cloud = pick(cloud_map)
        col = sky(d, cloud[..., 0], cloud[..., 1], pick(star_map), opened) * 0.9
        col = col * (2.51 * col + 0.03) / (col * (2.43 * col + 0.59) + 0.14)
        rows.append(np.clip(col, 0, 1) ** (1 / 2.2))
    dawn.write_png(path, np.concatenate(rows, 0))


if __name__ == "__main__":
    preview(sys.argv[1])
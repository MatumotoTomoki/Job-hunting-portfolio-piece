# Area 3's dawn sky (the user, 2026-12-14: evening -> night -> dawn): the clouds for M_DawnSky and a picture of the whole
# sky drawn with the same sums as the material (setup_area3_dawn.py), to settle the colours before Unreal.
#   SourceArt/Textures/Sky/T_DawnClouds.png   4096 x 2048, equirectangular (u = atan2(y, x) / 2 pi, v = from the zenith
#                                             down): R = cloud, G = how much the sun lights it; thin high streaks
#   --preview <out.png>                       the view towards the sun, and the one away from it
# Run with Blender's own python (numpy is in it):
#   "C:\Program Files\Blender Foundation\Blender 5.2\5.2\python\bin\python.exe" build_dawn_clouds.py [--preview out.png]
import math
import os
import struct
import sys
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "SourceArt", "Textures", "Sky")
W, H = 4096, 2048

# The look. setup_area3_dawn.py reads the lines from here to sun_direction(), so the picture and the material agree.
SUN_AZIMUTH, SUN_ELEVATION = 35.0, 12.0          # degrees; azimuth from +X towards +Y, where the route goes
LOOK = {                                         # linear colours
    "HorizonFar": (0.25, 0.115, 0.20), "HorizonSun": (0.95, 0.27, 0.05),
    "MiddleFar": (0.125, 0.09, 0.22), "MiddleSun": (0.52, 0.15, 0.13),
    "UpperFar": (0.032, 0.05, 0.165), "UpperSun": (0.11, 0.09, 0.21),
    "Zenith": (0.010, 0.020, 0.085),
    "CloudShade": (0.095, 0.055, 0.14), "CloudFar": (0.42, 0.15, 0.20), "CloudSun": (1.50, 0.46, 0.12),
    "MistFar": (0.21, 0.115, 0.19), "MistSun": (0.78, 0.26, 0.08),
    "SunColor": (1.0, 0.50, 0.17),
}
NUMBERS = {"CloudAmount": 0.9, "StarAmount": 1.6, "SunDisc": 14.0, "Gain": 1.0}

def sun_direction():
    a, e = math.radians(SUN_AZIMUTH), math.radians(SUN_ELEVATION)
    return np.array([math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)])


def write_png(path, rgb):
    data = (np.clip(rgb, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    h, w, _ = data.shape
    raw = np.concatenate([np.zeros((h, 1), np.uint8), data.reshape(h, w * 3)], axis=1).tobytes()

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    with open(path, "wb") as out:
        out.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                  + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def read_png(path):
    body = open(path, "rb").read()
    at, data, w, h, channels = 8, b"", 0, 0, 3
    while at < len(body):
        size, kind = struct.unpack(">I4s", body[at:at + 8])
        if kind == b"IHDR":
            w, h, depth, colour = struct.unpack(">IIBB", body[at + 8:at + 18])
            channels = {2: 3, 6: 4}[colour]
            if depth != 8:
                raise RuntimeError("8 bit only")
        elif kind == b"IDAT":
            data += body[at + 8:at + 8 + size]
        at += 12 + size
    raw = np.frombuffer(zlib.decompress(data), np.uint8).reshape(h, w * channels + 1)
    out = np.zeros((h, w * channels), np.uint8)
    above = np.zeros(w * channels, np.int32)
    for y in range(h):
        kind, row = raw[y, 0], raw[y, 1:].astype(np.int32)
        if kind == 2:
            row = (row + above) & 255
        elif kind == 1:
            row = np.cumsum(row.reshape(w, channels), axis=0).reshape(-1) & 255
        elif kind in (3, 4):
            line = row.tolist()
            up = above.tolist()
            for i in range(len(line)):
                left = line[i - channels] if i >= channels else 0
                if kind == 3:
                    line[i] = (line[i] + (left + up[i]) // 2) & 255
                else:
                    corner = up[i - channels] if i >= channels else 0
                    p = left + up[i] - corner
                    pa, pb, pc = abs(p - left), abs(p - up[i]), abs(p - corner)
                    line[i] = (line[i] + (left if pa <= pb and pa <= pc else up[i] if pb <= pc else corner)) & 255
            row = np.array(line, np.int32)
        out[y] = row
        above = row
    return out.reshape(h, w, channels)[..., :3].astype(np.float32) / 255.0


def lattice(x, y, seed):
    n = (x.astype(np.int64) * 374761393 + y.astype(np.int64) * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def noise(x, y, seed):
    x0, y0 = np.floor(x), np.floor(y)
    fx, fy = x - x0, y - y0
    fx, fy = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fy * fy * fy * (fy * (fy * 6 - 15) + 10)
    a, b = lattice(x0, y0, seed), lattice(x0 + 1, y0, seed)
    c, d = lattice(x0, y0 + 1, seed), lattice(x0 + 1, y0 + 1, seed)
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(x, y, seed, octaves=6):
    total, size, weight = 0.0, 0.5, 0.0
    for i in range(octaves):
        total = total + size * noise(x, y, seed + i)
        weight += size
        x, y, size = x * 2.03 + 17.1, y * 2.03 - 9.7, size * 0.5
    return total / weight


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def clouds(directions):
    # A thin layer far overhead, seen in perspective (it closes up towards the horizon), drawn out across the sunrise.
    z = np.maximum(directions[..., 2], 0.0)
    a = math.radians(SUN_AZIMUTH + 62.0)
    px, py = directions[..., 0] / (z + 0.13), directions[..., 1] / (z + 0.13)
    along, across = px * math.cos(a) + py * math.sin(a), -px * math.sin(a) + py * math.cos(a)
    sun = np.array([math.cos(math.radians(SUN_AZIMUTH)), math.sin(math.radians(SUN_AZIMUTH))])
    step = 0.10

    def density(u, v):
        bend = fbm(u * 0.5, v * 0.5, 11, 3) - 0.5
        banks = fbm(u * 0.42 + bend * 0.8, v * 1.0 + bend * 1.6, 21, 4)
        fine = fbm(u * 1.5 + bend * 2.0, v * 5.2 + bend * 3.0, 31, 6)
        return banks * 0.62 + fine * 0.38
    here = density(along, across)
    # towards the sun there is less cloud in the way: lit
    to_u, to_v = sun[0] * math.cos(a) + sun[1] * math.sin(a), -sun[0] * math.sin(a) + sun[1] * math.cos(a)
    there = density(along + to_u * step, across + to_v * step)
    cover = smooth(0.47, 0.70, here)
    lit = np.clip(0.55 + (here - there) * 7.0 - smooth(0.60, 0.80, here) * 0.35, 0.0, 1.0)
    cover = cover * smooth(0.02, 0.10, directions[..., 2]) * (1.0 - 0.55 * smooth(0.45, 0.95, directions[..., 2]))
    return cover, lit


def mix(a, b, t):
    return a + (b - a) * t[..., None]


def sky(d, cover, lit, stars):
    # The same steps as SKY_CODE in setup_area3_dawn.py.
    c = {k: np.array(v) for k, v in LOOK.items()}
    sun = sun_direction()
    z = d[..., 2]
    s = np.clip((d * sun).sum(-1), 0.0, 1.0)
    flat = np.maximum(np.hypot(d[..., 0], d[..., 1]), 1e-4)
    h = np.clip((d[..., 0] * sun[0] + d[..., 1] * sun[1]) / flat / math.hypot(sun[0], sun[1]) * 0.5 + 0.5, 0.0, 1.0)
    near = h ** 3
    horizon, middle, upper = mix(c["HorizonFar"], c["HorizonSun"], near), mix(c["MiddleFar"], c["MiddleSun"], near), mix(c["UpperFar"], c["UpperSun"], near)
    col = mix(horizon, middle, smooth(0.0, 0.20, z))
    col = mix(col, upper, smooth(0.14, 0.46, z))
    col = mix(col, np.broadcast_to(c["Zenith"], col.shape), smooth(0.38, 0.95, z))
    col = col + stars * (NUMBERS["StarAmount"] * smooth(0.30, 0.75, z) * (1.0 - 0.7 * h))[..., None]
    glow = 0.30 * s ** 8 + 0.55 * s ** 60
    col = col + c["SunColor"] * glow[..., None]
    disc = smooth(math.cos(math.radians(1.9)), math.cos(math.radians(1.6)), s)
    col = col + c["SunColor"] * (disc * NUMBERS["SunDisc"])[..., None]
    cloud = mix(np.broadcast_to(c["CloudShade"], col.shape), mix(c["CloudFar"], c["CloudSun"], near), lit)
    col = mix(col, cloud, cover * NUMBERS["CloudAmount"])
    mist = mix(c["MistFar"], c["MistSun"], s ** 4)
    col = mix(mist, col, smooth(0.0, 0.10, z))
    return col * NUMBERS["Gain"]


def grid():
    v, u = np.mgrid[0:H, 0:W]
    lon, lat = (u + 0.5) / W * 2.0 * math.pi, (0.5 - (v + 0.5) / H) * math.pi
    return np.stack([np.cos(lat) * np.cos(lon), np.cos(lat) * np.sin(lon), np.sin(lat)], -1)


def preview(path):
    star_map = read_png(os.path.join(OUT, "T_NightStars.png")) ** 2.2
    views = []
    for yaw, pitch in ((20.0, 12.0), (SUN_AZIMUTH + 180.0, 24.0)):
        w, h = 1280, 620
        y, x = np.mgrid[0:h, 0:w]
        right, up = (x - w / 2.0) / (w / 2.0), (h / 2.0 - y) / (w / 2.0)      # 90 degrees across
        p, a = math.radians(pitch), math.radians(yaw)
        forward, side = np.array([math.cos(p) * math.cos(a), math.cos(p) * math.sin(a), math.sin(p)]), np.array([-math.sin(a), math.cos(a), 0.0])
        over = np.cross(forward, side)
        d = forward + right[..., None] * side + up[..., None] * over
        d /= np.linalg.norm(d, axis=-1, keepdims=True)
        u, v = np.arctan2(d[..., 1], d[..., 0]) / (2 * math.pi) % 1.0, np.arccos(np.clip(d[..., 2], -1, 1)) / math.pi
        stars = star_map[np.clip((v * H).astype(int), 0, H - 1), (u * W).astype(int) % W]
        cover, lit = clouds(d)
        col = sky(d, cover, lit, stars)
        col = col * 0.9
        col = col * (2.51 * col + 0.03) / (col * (2.43 * col + 0.59) + 0.14)          # about the engine's film curve
        views.append(np.clip(col, 0, 1) ** (1 / 2.2))
    write_png(path, np.concatenate(views, 0))


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--preview" in args:
        preview(args[args.index("--preview") + 1])
    if "--texture" in args or "--preview" not in args:
        cover, lit = clouds(grid())
        write_png(os.path.join(OUT, "T_DawnClouds.png"), np.stack([cover, lit, np.zeros_like(lit)], -1))
        print("clouds", os.path.join(OUT, "T_DawnClouds.png"), "cover", round(float(cover.mean()), 3))
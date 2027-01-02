"""Writes grass_clump.glb, one original clump of tapered blades. Run: python assets/world/build_grass.py"""

import json
import math
import random
import struct
from pathlib import Path

random.seed(7)
positions, normals, indices = [], [], []


def blade(x, z, height, width, yaw, bend):
    side = (math.cos(yaw), math.sin(yaw))
    forward = (-math.sin(yaw), math.cos(yaw))
    start = len(positions)
    # three levels that narrow and curve, then the tip
    for level, (rise, taper) in enumerate([(0, 1.0), (0.4, 0.8), (0.75, 0.5)]):
        lean = bend * rise * rise
        for sign in (-1, 1):
            half = sign * width * taper / 2
            positions.append((x + side[0] * half + forward[0] * lean, height * rise, z + side[1] * half + forward[1] * lean))
    positions.append((x + forward[0] * bend, height, z + forward[1] * bend))
    normals.extend([(forward[0], 0.0, forward[1])] * 7)
    for a, b, c in [(0, 1, 3), (0, 3, 2), (2, 3, 5), (2, 5, 4), (4, 5, 6)]:
        indices.extend((start + a, start + b, start + c))


for i in range(14):
    angle = i / 14 * math.tau + random.uniform(-0.3, 0.3)
    radius = random.uniform(0.15, 1.0)
    blade(
        math.cos(angle) * radius,
        math.sin(angle) * radius,
        random.uniform(1.1, 2.0),
        random.uniform(0.28, 0.42),
        random.uniform(0, math.tau),
        random.uniform(0.15, 0.55),
    )

position_bytes = b"".join(struct.pack("<3f", *p) for p in positions)
normal_bytes = b"".join(struct.pack("<3f", *n) for n in normals)
index_bytes = struct.pack(f"<{len(indices)}H", *indices)
index_bytes += b"\0" * (-len(index_bytes) % 4)
blob = position_bytes + normal_bytes + index_bytes

document = {
    "asset": {"version": "2.0"},
    "scene": 0,
    "scenes": [{"nodes": [0]}],
    "nodes": [{"mesh": 0, "name": "GrassClump"}],
    "meshes": [{"name": "GrassClump", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1}, "indices": 2}]}],
    "buffers": [{"byteLength": len(blob)}],
    "bufferViews": [
        {"buffer": 0, "byteOffset": 0, "byteLength": len(position_bytes)},
        {"buffer": 0, "byteOffset": len(position_bytes), "byteLength": len(normal_bytes)},
        {"buffer": 0, "byteOffset": len(position_bytes) + len(normal_bytes), "byteLength": len(indices) * 2},
    ],
    "accessors": [
        {
            "bufferView": 0,
            "componentType": 5126,
            "count": len(positions),
            "type": "VEC3",
            "min": [min(p[i] for p in positions) for i in range(3)],
            "max": [max(p[i] for p in positions) for i in range(3)],
        },
        {"bufferView": 1, "componentType": 5126, "count": len(normals), "type": "VEC3"},
        {"bufferView": 2, "componentType": 5123, "count": len(indices), "type": "SCALAR"},
    ],
}

text = json.dumps(document).encode()
text += b" " * (-len(text) % 4)
glb = struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(blob))
glb += struct.pack("<I4s", len(text), b"JSON") + text
glb += struct.pack("<I4s", len(blob), b"BIN\0") + blob
Path(__file__).with_name("grass_clump.glb").write_bytes(glb)
extent = document["accessors"][0]
print(f"{len(indices) // 3} triangles, min {extent['min']}, max {extent['max']}")

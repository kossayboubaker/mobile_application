"""Génère assets/models/anatomy_body.glb — modèle 3D anatomique original (glTF 2.0 binaire).

Créé par le projet (aucune ressource tierce) : volumes simples (ellipsoïdes) placés
selon les noms de nœuds attendus par data/processed/anatomy_muscles.json et par
les 10 groupes musculaires de l'application. Le maillage est volontairement léger
(adapté mobile / WebView). Les couleurs de base par groupe sont surchargées à
l'exécution selon le rôle du muscle (primaire / secondaire / stabilisateur).
"""

import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "assets" / "models" / "anatomy_body.glb"

LAT_SEGMENTS = 7
LON_SEGMENTS = 12

# nom du nœud -> (groupe, centre (x, y, z), rayons (rx, ry, rz))
PARTS: list[tuple[str, str, tuple[float, float, float], tuple[float, float, float]]] = []


def add(name: str, group: str, cx: float, cy: float, cz: float, rx: float, ry: float, rz: float):
    PARTS.append((name, group, (cx, cy, cz), (rx, ry, rz)))


def mirror(base: str, group: str, cx: float, cy: float, cz: float, rx: float, ry: float, rz: float):
    add(f"{base}_left", group, -abs(cx), cy, cz, rx, ry, rz)
    add(f"{base}_right", group, abs(cx), cy, cz, rx, ry, rz)


# --- Base corporelle neutre (non musculaire) ---
add("base_head", "base", 0.0, 1.69, 0.0, 0.09, 0.115, 0.10)
add("base_neck", "base", 0.0, 1.565, 0.0, 0.05, 0.06, 0.05)
add("base_torso", "base", 0.0, 1.22, -0.01, 0.155, 0.27, 0.095)
add("base_pelvis", "base", 0.0, 0.97, 0.0, 0.155, 0.10, 0.10)
mirror("base_hand", "base", 0.48, 0.94, 0.01, 0.035, 0.06, 0.03)
mirror("base_foot", "base", 0.10, 0.035, 0.055, 0.048, 0.035, 0.115)

# --- Ceinture scapulaire / tronc ---
mirror("pectoralis_major", "chest", 0.092, 1.385, 0.085, 0.088, 0.064, 0.045)
mirror("latissimus_dorsi", "back", 0.112, 1.24, -0.068, 0.075, 0.115, 0.05)
mirror("trapezius", "back", 0.068, 1.475, -0.055, 0.07, 0.068, 0.045)
mirror("erector_spinae", "back", 0.05, 1.19, -0.078, 0.04, 0.13, 0.04)
add("rectus_abdominis", "abs", 0.0, 1.17, 0.088, 0.072, 0.155, 0.038)
mirror("obliques", "abs", 0.105, 1.17, 0.028, 0.036, 0.105, 0.04)

# --- Bras ---
mirror("deltoid", "shoulders", 0.21, 1.44, 0.0, 0.068, 0.068, 0.068)
mirror("biceps_brachii", "biceps", 0.265, 1.32, 0.018, 0.046, 0.095, 0.046)
mirror("triceps_brachii", "triceps", 0.267, 1.32, -0.032, 0.046, 0.095, 0.044)
mirror("forearms", "forearms", 0.40, 1.085, 0.0, 0.04, 0.115, 0.04)

# --- Hanches / jambes ---
mirror("gluteus_maximus", "glutes", 0.095, 0.975, -0.082, 0.075, 0.085, 0.065)
mirror("quadriceps", "quadriceps", 0.10, 0.74, 0.042, 0.064, 0.195, 0.058)
mirror("hamstrings", "hamstrings", 0.10, 0.74, -0.045, 0.06, 0.195, 0.054)
mirror("adductors", "adductors", 0.045, 0.80, 0.0, 0.04, 0.15, 0.05)
mirror("abductors", "abductors", 0.155, 0.915, 0.0, 0.04, 0.09, 0.055)
mirror("gastrocnemius", "calves", 0.10, 0.345, -0.035, 0.046, 0.11, 0.046)
mirror("soleus", "calves", 0.10, 0.225, -0.02, 0.04, 0.08, 0.04)

GROUP_COLORS = {
    "base": (0.22, 0.26, 0.24, 1.0),
    "chest": (0.72, 1.0, 0.21, 1.0),
    "back": (0.86, 0.55, 0.45, 1.0),
    "shoulders": (0.98, 0.75, 0.25, 1.0),
    "biceps": (0.45, 0.83, 0.98, 1.0),
    "triceps": (0.44, 0.66, 0.98, 1.0),
    "abs": (0.98, 0.92, 0.35, 1.0),
    "quadriceps": (0.55, 0.9, 0.55, 1.0),
    "hamstrings": (0.98, 0.55, 0.62, 1.0),
    "glutes": (0.72, 0.55, 0.98, 1.0),
    "calves": (0.42, 0.86, 0.78, 1.0),
    "forearms": (0.78, 0.72, 0.98, 1.0),
    "adductors": (0.90, 0.70, 0.55, 1.0),
    "abductors": (0.60, 0.78, 0.95, 1.0),
}


def ellipsoid(rx: float, ry: float, rz: float):
    vertices: list[tuple[float, float, float]] = []
    for lat in range(LAT_SEGMENTS + 1):
        theta = math.pi * lat / LAT_SEGMENTS
        sin_theta = math.sin(theta)
        cos_theta = math.cos(theta)
        for lon in range(LON_SEGMENTS):
            phi = 2.0 * math.pi * lon / LON_SEGMENTS
            vertices.append(
                (
                    rx * sin_theta * math.cos(phi),
                    ry * cos_theta,
                    rz * sin_theta * math.sin(phi),
                )
            )
    indices: list[int] = []
    for lat in range(LAT_SEGMENTS):
        for lon in range(LON_SEGMENTS):
            a = lat * LON_SEGMENTS + lon
            b = lat * LON_SEGMENTS + (lon + 1) % LON_SEGMENTS
            c = (lat + 1) * LON_SEGMENTS + lon
            d = (lat + 1) * LON_SEGMENTS + (lon + 1) % LON_SEGMENTS
            indices.extend([a, c, b, b, c, d])
    return vertices, indices


def build() -> bytes:
    json_doc: dict = {
        "asset": {"version": "2.0", "generator": "Sport Energy anatomy generator"},
        "scene": 0,
        "scenes": [{"name": "Anatomy", "nodes": []}],
        "nodes": [],
        "meshes": [],
        "materials": [],
        "accessors": [],
        "bufferViews": [],
        "buffers": [{"byteLength": 0}],
    }
    material_index: dict[str, int] = {}
    for group, color in GROUP_COLORS.items():
        material_index[group] = len(json_doc["materials"])
        json_doc["materials"].append(
            {
                "name": f"mat_{group}",
                "pbrMetallicRoughness": {
                    "baseColorFactor": list(color),
                    "metallicFactor": 0.15,
                    "roughnessFactor": 0.65,
                },
                "doubleSided": True,
            }
        )

    binary = bytearray()
    for name, group, center, radii in PARTS:
        vertices, indices = ellipsoid(*radii)
        position_bytes = b"".join(struct.pack("<3f", *vertex) for vertex in vertices)
        index_bytes = b"".join(struct.pack("<H", index) for index in indices)
        # alignement 4 octets
        while len(binary) % 4:
            binary.append(0)
        position_offset = len(binary)
        binary.extend(position_bytes)
        json_doc["bufferViews"].append(
            {
                "buffer": 0,
                "byteOffset": position_offset,
                "byteLength": len(position_bytes),
                "target": 34962,
            }
        )
        position_view = len(json_doc["bufferViews"]) - 1
        while len(binary) % 4:
            binary.append(0)
        index_offset = len(binary)
        binary.extend(index_bytes)
        json_doc["bufferViews"].append(
            {
                "buffer": 0,
                "byteOffset": index_offset,
                "byteLength": len(index_bytes),
                "target": 34963,
            }
        )
        index_view = len(json_doc["bufferViews"]) - 1

        xs = [v[0] for v in vertices]
        ys = [v[1] for v in vertices]
        zs = [v[2] for v in vertices]
        json_doc["accessors"].append(
            {
                "bufferView": position_view,
                "componentType": 5126,
                "count": len(vertices),
                "type": "VEC3",
                "min": [min(xs), min(ys), min(zs)],
                "max": [max(xs), max(ys), max(zs)],
            }
        )
        position_accessor = len(json_doc["accessors"]) - 1
        json_doc["accessors"].append(
            {
                "bufferView": index_view,
                "componentType": 5123,
                "count": len(indices),
                "type": "SCALAR",
                "min": [min(indices)],
                "max": [max(indices)],
            }
        )
        index_accessor = len(json_doc["accessors"]) - 1

        json_doc["meshes"].append(
            {
                "name": f"mesh_{name}",
                "primitives": [
                    {
                        "attributes": {"POSITION": position_accessor},
                        "indices": index_accessor,
                        "material": material_index[group],
                        "mode": 4,
                    }
                ],
            }
        )
        mesh_index = len(json_doc["meshes"]) - 1
        json_doc["nodes"].append(
            {
                "name": name,
                "mesh": mesh_index,
                "translation": list(center),
                "extras": {"group": group},
            }
        )
        json_doc["scenes"][0]["nodes"].append(len(json_doc["nodes"]) - 1)

    json_doc["buffers"][0]["byteLength"] = len(binary)
    json_bytes = json.dumps(json_doc, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4:
        json_bytes += b" "

    total_length = 12 + 8 + len(json_bytes) + 8 + len(binary)
    glb = bytearray()
    glb.extend(struct.pack("<4sII", b"glTF", 2, total_length))
    glb.extend(struct.pack("<I4s", len(json_bytes), b"JSON"))
    glb.extend(json_bytes)
    glb.extend(struct.pack("<I4s", len(binary), b"BIN\x00"))
    glb.extend(binary)
    return bytes(glb)


def main() -> None:
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    data = build()
    OUTPUT.write_bytes(data)
    print(f"Wrote {OUTPUT} ({len(data)} bytes, {len(PARTS)} nodes)")


if __name__ == "__main__":
    main()

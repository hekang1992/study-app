"""Run Art/sync_keeper.command to rebuild the iOS mesh from Winter-Chibi.blend.
Geometry and paint live in the source. The keeper_joint attribute binds a
piece to its moving part. Hidden lashes and the butterfly also ship to iOS.
"""
import base64
import hashlib
import json
import struct
import sys
import math
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
# Share the existing per-joint contact lighting with the other meadow assets.
import bake_contact

assert bpy.context.scene.get("keeper_revision") == 2, "Expected the refined Winter-Chibi source"
objects = [o for o in bpy.context.scene.objects if o.get("keeper_joint")]
# Blender world coordinates. Rotate the face about the middle of the head
# so looking up at the atlas camera keeps the chin inside the padded hood.
pivots = {
    "BootL": (-.39, -.15, 1.05), "BootR": (.39, -.15, 1.05),
    "LegL": (-.35, 0, 1.10), "LegR": (.35, 0, 1.10),
    "KneeL": (-.35, 0, .71), "KneeR": (.35, 0, .71),
    "LashL": (-.48375, -1.06113, 3.35352), "LashR": (.48375, -1.06113, 3.35352),
    "Butterfly": (0, 0, 0), "WingL": (0, 0, 0), "WingR": (0, 0, 0),
    "Keeper": (0, 0, 0), "Look": (0, 0, 3.48),
    "EyeL": (-.48375, -1.085, 3.35352), "EyeR": (.48375, -1.085, 3.35352),
    "SleeveL": (-.826, 0, 2.16), "SleeveR": (.826, 0, 2.16),
}
def axes(v):
    return (v.x, v.z, -v.y)

def encode(data):
    return base64.b64encode(data).decode("ascii")


buffers = {k: (bytearray(), bytearray(), bytearray()) for k in pivots}
for o in objects:
    o.hide_viewport = False
    if o.get("keeper_trim"):
        continue
    # Strip render subdivisions and simplify the curved silhouettes at map scale.
    for m in o.modifiers:
        if m.type == 'SUBSURF':
            m.show_viewport = False
    if o.type == "CURVE":
        o.data.bevel_resolution = 1
        o.data.resolution_u = 2
    elif o.name.startswith("Zip"):
        for m in o.modifiers:
            if m.type == "BEVEL":
                m.segments = 1
    else:
        target = 9000 if o.name == 'Soft cheeks' else 1400 if o.name == 'Cocoa cap' else 310
        if o.name.startswith(('Fringe', 'Amber iris', 'Glossy button', 'Happy smile')):
            target = 560
        elif o.name.startswith("Muff"):
            target = 1700
        o.modifiers.new("Atlas", 'DECIMATE').ratio = min(1, target / len(o.data.vertices))

deps = bpy.context.evaluated_depsgraph_get()
for o in objects:
    name = o["keeper_joint"]
    vertex, faces, rgba = buffers[name]
    obj = o.evaluated_get(deps)
    mesh = obj.to_mesh()
    matrix = obj.matrix_world
    normal = matrix.to_3x3().inverted().transposed()
    start = len(vertex) // 24
    paint = mesh.color_attributes.active_color
    base = o.active_material.diffuse_color
    if o.active_material.use_nodes and not paint:
        bsdf = next((n for n in o.active_material.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf:
            base = bsdf.inputs["Base Color"].default_value
    if paint and paint.domain == "CORNER":
        loops = {loop.vertex_index: loop.index for loop in mesh.loops}
    for v in mesh.vertices:
        xyz = axes(matrix @ v.co - Vector(pivots[name]))
        vertex.extend(struct.pack("<6f", *xyz, *axes((normal @ v.normal).normalized())))
        color = base if not paint else paint.data[v.index if paint.domain == 'POINT' else loops[v.index]].color
        rgba.extend(round(255 * min(1, max(0, c))) for c in color[:3])
        rgba.append(255)
    mesh.calc_loop_triangles()
    for tri in mesh.loop_triangles:
        ids = [start + i for i in tri.vertices]
        if matrix.is_negative:
            ids.reverse()
        faces.extend(struct.pack("<3H", *ids))
    obj.to_mesh_clear()
meshes = {}
def node(name, parent, children=()):
    vertices, faces, rgba = buffers[name]
    print(name, len(vertices)//24, 'vertices', len(faces)//6, 'triangles')
    assert vertices and faces and len(vertices) == 6 * len(rgba)
    assert len(vertices)//24 < 65536 and all(math.isfinite(v[0]) for v in struct.iter_unpack("<f",vertices))
    assert max(i[0] for i in struct.iter_unpack("<H",faces)) < len(vertices)//24
    key = name  # Temporary key during local occlusion baking
    meshes[key] = dict(vertices=encode(vertices), faces=encode(faces), rgba=encode(rgba))
    if name in ("Look", "Keeper", "SleeveL", "SleeveR"):
        bake_contact.bake([dict(mesh=key, q=[0,0,0,1], s=[1,1,1], p=[0,0,0])], meshes)
        shade = base64.b64decode(bake_contact.cache[key])
        for i, light in enumerate(shade):
            for k in range(3):
                rgba[4*i+k] = round(rgba[4*i+k] * (.22 + .78 * light / 255))
        meshes[key]['rgba'] = encode(rgba)
    digest = hashlib.sha256(vertices + faces + rgba).hexdigest()[:16]
    meshes[digest] = meshes.pop(key)
    pos = axes(Vector(pivots[name]) - Vector(pivots[parent]))
    return dict(name=name, mesh=digest, p=pos, q=[0,0,0,1], s=[1,1,1], children=children)

head = node("Look", "Keeper", [node(part + side, "Look") for part in ("Eye", "Lash") for side in "LR"])
parts = [node(part + side, "Keeper") for part in ("Sleeve", "Leg", "Knee", "Boot") for side in "LR"]
butterfly = node("Butterfly", "Butterfly", [node("Wing" + side, "Butterfly") for side in "LR"])
root = node("Keeper", "Keeper", [head, *parts, butterfly])
path = Path(__file__).resolve().parents[1] / "Island" / "Keeper.json"
tmp = path.with_suffix(".json.new")
tmp.write_text(json.dumps(dict(meshes=meshes, models={"Keeper": root}), separators=(',', ':')))
tmp.replace(path)

"""Blender -b --factory-startup -P Art/bake_contact.py after the model exports.
Short-range AO per rigid island. Never bake between separately movable joints.
"""
import base64
import json
from math import pi, sqrt, cos, sin
from pathlib import Path

import numpy as np
from mathutils import Quaternion
from mathutils.bvhtree import BVHTree

app = Path(__file__).resolve().parents[1] / 'Island'
cache = {}
samples = 24
rays = []
for i in range(samples):
    a = i * pi * (3 - sqrt(5))
    r = sqrt((i + .5) / samples)
    rays.append((r * cos(a), r * sin(a), sqrt(1 - r*r)))


def bake(batch, store):
    if not batch:
        return
    coords, normals, faces, ranges = [], [], [], []
    index = 0
    for node in batch:
        key = node['mesh']
        raw = store[key]
        stream = np.frombuffer(base64.b64decode(raw['vertices']), '<f4').reshape(-1, 6)
        x,y,z,w = node['q']
        rotation = np.array(Quaternion((w,x,y,z)).to_matrix()).T
        coords.append(stream[:, :3] * node['s'] @ rotation + node['p'])
        normals.append(stream[:, 3:] / node['s'] @ rotation)
        tri = np.frombuffer(base64.b64decode(raw['faces']), '<u2').reshape(-1, 3)
        faces.append(index + tri.astype(np.int32))
        ranges.append((key, index, index + len(stream)))
        index += len(stream)
    if all(key in cache for key, _, _ in ranges):
        return
    pos = np.vstack(coords)
    normal = np.vstack(normals)
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
    tri = np.vstack(faces)
    tree = BVHTree.FromPolygons(pos.tolist(), tri.tolist(), all_triangles=True)
    reach = np.linalg.norm(np.ptp(pos, axis=0)) * .096
    origin = (pos + normal * (.005 * reach)).tolist()
    tangent = np.cross(normal, [0., 0., 1.])
    tangent[np.abs(normal[:, 2]) > .98] = [1.,0.,0.]
    tangent -= (tangent * normal).sum(1)[:, None] * normal
    tangent /= np.maximum(np.linalg.norm(tangent, axis=1, keepdims=True), 1e-9)
    side = np.cross(normal, tangent)
    occ = np.zeros(len(pos))
    for u,v,w in rays:
        directions = (u*tangent + v*side + w*normal).tolist()
        for i, (point, direction) in enumerate(zip(origin, directions)):
            dist = tree.ray_cast(point, direction, reach)[3]
            if dist is not None:
                occ[i] += (1 - dist/reach)**2
    occ /= samples
    # Smooth neighbouring vertices within each triangle fan to prevent speckle.
    a, b = tri.flatten(), np.roll(tri,1,axis=1).flatten()
    total = np.bincount(a, occ[b], minlength=len(pos)) + np.bincount(b, occ[a], minlength=len(pos))
    weight = np.bincount(a, minlength=len(pos)) + np.bincount(b, minlength=len(pos))
    occ = .74 * occ + .26 * total / np.maximum(weight,1)
    light = np.rint(255 * (1 - np.minimum(.53, occ * .88))).astype('u1')
    for key, start, end in ranges:
        cache.setdefault(key, base64.b64encode(light[start:end]).decode())


def visit(root, store, shared):
    # Character primitives can be reused at unrelated positions. Bake only
    # self-occlusion for those meshes to keep the highlights on moving eyes.
    batch = []
    for child in root['children']:
        if 'mesh' in child:
            if shared:
                bake([child], store)
            else:
                batch.append(child)
        if child['children']:
            visit(child, store, shared)
    bake(batch, store)


if __name__ == '__main__':
    for file in sorted(app.glob('*.json')):
        if not file.stem.startswith(('Meadow','AtlasLandmarks','DockModels','Classic','Forge','HarbourLine','Loose','ToyMeshes')):
            continue
        lib = json.loads(file.read_text())
        for root in lib['models'].values():
            visit(root, lib['meshes'], file.stem == 'ToyMeshes')
        assert lib['meshes'].keys() <= cache.keys(), file
        print('Baked', file.stem, len(cache), flush=True)
    (app / 'ModelShading.json').write_text(json.dumps(cache, sort_keys=True, separators=(',',':')))

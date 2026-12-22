"""Check the actual iOS vertex buffers after applying the atlas transforms."""
import base64
import itertools
import json
import sys
from math import cos, sin
from pathlib import Path

import numpy as np


def vertices(node, library):
    children = [vertices(c, library) for c in node['children']]
    if 'mesh' in node:
        mesh = library['meshes'][node['mesh']]
        v = np.frombuffer(base64.b64decode(mesh['vertices']), '<f4').reshape(-1, 6)
        assert np.frombuffer(base64.b64decode(mesh['faces']), '<u2').max() < len(v)
        children.append(v[:, :3])
    p = np.vstack(children) * node['s']
    x, y, z, w = node['q']
    cross = 2 * np.cross([x, y, z], p)
    return p + w * cross + np.cross([x, y, z], cross) + node['p']


def placed(prop):
    x, z, scale = prop['x'], prop['z'], prop['scale']
    c, s = cos(prop['yaw']), sin(prop['yaw'])
    return models[prop['name']] @ np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]]) * scale + [x, prop['level'], z]


# A separating plane between whole meshes also separates all triangles.
angles = np.arange(180) * np.pi / 180
axes = np.array([np.cos(angles), np.zeros_like(angles), np.sin(angles)])
models = {}
for catalog in ['AtlasLandmarks', 'HarbourLine']:
    lib = json.loads(Path('Island', catalog + '.json').read_text())
    for key, root in lib['models'].items():
        models[key] = vertices(root, lib)
assert {'orchardApple', 'pennantTower', 'blueCottage', 'orchardBarn', 'picnicStack', 'daisyPatch'} <= models.keys()
failed = []
groups = json.loads(sys.stdin.readline())
actors = groups.pop('actors')
mill, sails, beacon, pond, house = groups.pop('garden')
# Full rotation swept disc of the sails, excluding the spindle connection.
blade = placed(sails)
radius = np.hypot(blade[:, 0], blade[:, 1] - sails['level']).max()
tower = placed(mill)
shell = tower[np.hypot(tower[:, 0], tower[:, 1] - sails['level']) > .08]
assert blade[:, 2].min() - shell[:, 2].max() > .02
assert sails['level'] - radius > .08
print('Windmill 360 degree sweep clear of ground and shell')
toys = json.loads(Path('Island/ToyMeshes.json').read_text())
models['sub'] = vertices(toys['models']['sub'], toys)
for label, props in groups.items():
    ranges = []
    for prop in props:
        points = placed(prop)
        assert abs(points[:, 1].min()) < 0.01, prop
        projection = points @ axes
        ranges.append((projection.min(axis=0), projection.max(axis=0)))
    gap = min(max((a - d).max(), (c - b).max()) for (a, b), (c, d) in itertools.combinations(ranges, 2))
    print(f'{label}: {gap:.3f} map units')
    if gap < 0.035:
        failed.append(label)
assert not failed, f'Insufficient atlas clearance: {failed}'

# Sample the exported pivots at the same elapsed times as the display link.
bird, bunny, sub, *fish = actors
poses = np.loadtxt(sys.stdin)
assert poses.shape == (1501, 13)
trees = [placed(tree) for tree in groups['trees']]
fruit = [placed(apple) for apple in groups['apples']]
hull = placed(sub)


def rotation(axis, angle):
    eye = np.eye(3)
    k = np.cross(eye, eye[axis])
    return eye + sin(angle)*k + (1-cos(angle))*(k @ k)


def pivots(node, name):
    if node['name'].split('.')[0] == name:
        yield node
    for child in node['children']:
        yield from pivots(child, name)


def joint(model, name):
    for part in pivots(toys['models'][model], name):
        mesh = np.vstack([vertices(c, toys) for c in part['children']])
        yield np.array(part['p']), mesh


wings = list(joint('chick', 'Wing hinge'))
ears = list(joint('bunny', 'Ear pivot'))
tail, = joint('fish', 'Tail pivot')
assert len(wings) == len(ears) == 2
body = np.vstack([vertices(c, toys) for c in toys['models']['fish']['children']
                  if not c['name'].startswith('Tail pivot')])
face = next(pivots(toys['models']['bunny'], 'Bunny | look'))['p']
ear_gap = wing_gap = swim_gap = np.inf
# Use a separating axis per neighbour. Rigid transforms apply to all
# vertices, so positive projected gaps also separate triangle interiors.
def separation(points, static, axis):
    return (static @ axis).min() - (points @ axis).max()


for turn, lean, flap, tilt, droop, *swim in poses:
    for origin, mesh in wings:
        side = np.sign(origin[0])
        points = mesh @ rotation(2, flap * side) + origin
        pivot = np.array([0, .44, 0])
        points = (points - pivot) @ rotation(0, lean) @ rotation(1, turn) + pivot
        points = points * bird['scale'] + [bird['x'], bird['level'], bird['z']]
        for apple in fruit:
            axis = np.array([np.sign(apple[:, 0].mean()), -.5, 1.0])
            wing_gap = min(wing_gap, separation(points, apple, axis / np.linalg.norm(axis)))
    for origin, mesh in ears:
        side = np.sign(origin[0])
        points = mesh @ rotation(2, -side * (.27 + droop)) + origin
        points = points @ rotation(2, tilt) @ rotation(0, -.35) + face
        # Jump and stretch affect Y only. Check in the ground plane.
        points = points @ rotation(1, bunny['yaw']) * bunny['scale'] + [bunny['x'], 0, bunny['z']]
        for tree in trees:
            axis = np.array([np.sign(tree[:, 0].mean()), 0, -1.0])
            ear_gap = min(ear_gap, separation(points, tree, axis / np.sqrt(2)))
    for prop, (x, z, yaw, wag) in zip(fish, np.reshape(swim, (2, 4))):
        # Fin pitch only affects its narrow cross section. Include a small
        # margin for that rotation and measure the tail independently.
        tail_points = tail[1] @ rotation(1, wag) + tail[0]
        forward = rotation(1, yaw + .14 * wag)[:, 2]
        rear = min((body @ forward).min(), (tail_points @ forward).min())
        swim_gap = min(swim_gap, z + rear * prop['scale'] - hull[:, 2].max())

print(f'1501 poses: wing/apple {wing_gap:.3f}, ear/tree {ear_gap:.3f}, fish/sub {swim_gap:.3f}')
assert min(wing_gap, ear_gap, swim_gap) > .025

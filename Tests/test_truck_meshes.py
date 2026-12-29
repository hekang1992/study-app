"""Compare the rest pose of each assembled workshop model to its detachable pieces."""
import base64
import json
import unittest
from pathlib import Path

import numpy as np

APP = Path(__file__).resolve().parents[1] / 'Island'


def points(lib, node, origin):
    offset = np.asarray(node['p']) + origin
    if 'mesh' in node:
        raw = base64.b64decode(lib['meshes'][node['mesh']]['vertices'])
        yield np.frombuffer(raw, '<f4').reshape(-1, 6)[:, :3] + offset
    for child in node['children']:
        yield from points(lib, child, offset)


class WorkshopGeometry(unittest.TestCase):
    def test_sockets_match_running_models(self):
        parts = json.loads((APP / 'ModuleList.json').read_text())
        for kit in range(31):
            with self.subTest(kit=kit):
                name = 'Classic' if kit == 20 else f'Forge{kit if kit<20 else kit-1}'
                forge = json.loads((APP / f'{name}.json').read_text())
                loose = json.loads((APP / f'Loose{kit}.json').read_text())
                reference = np.vstack(list(points(forge, forge['models'][name], 0)))
                pieces = []
                for p in parts:
                    if p['kit'] == kit:
                        node = loose['models'][f"brick{p['id']}"]
                        # ModuleStage overwrites the root transform on every drag.
                        self.assertEqual(node['p'], [0, 0, 0])
                        pieces.extend(points(loose, node, p['origin']))
                assembled = np.vstack(pieces)
                # The two Blender exports round to 6 and 4 decimal places.
                for direction in ([1, 0, 0], [0, 1, 0], [0, 0, 1], [.3, .4, -.5]):
                    np.testing.assert_allclose(np.sort(assembled @ direction),
                                               np.sort(reference @ direction), atol=.0003, rtol=0)

    def test_ride_clearance(self):
        for kit in [16, 17, 18]:
            tag = f'Forge{kit if kit<20 else kit-1}'
            lib = json.loads((APP / f'{tag}.json').read_text())
            root = lib['models'][tag]
            mount = (next(c for c in root['children'] if c['name'].startswith('Rim'))
                     if kit == 16 else root)
            fixed = np.vstack([v for c in root['children'] if 'mesh' in c
                               for v in points(lib, c, 0)])
            seats = [c for c in mount['children'] if c['name'].startswith('S') and (kit == 16 or not c['name'].startswith('S3'))]
            self.assertEqual(len(seats), 8 if kit == 16 else 6)
            for seat in seats:
                x, y, z = seat['p']
                if kit == 16:
                    # Bound both swing directions at the lowest wheel position.
                    cabin = np.vstack(list(points(lib, seat, -np.array(seat['p']))))
                    floor = fixed[fixed[:, 1] < 19, 1].max()
                    bottom = mount['p'][1] - np.hypot(x, y) + cabin[:, 1].min()
                    self.assertGreater(bottom - .051 * np.abs(cabin[:, 0]).max(), floor)
                    continue
                radius = np.hypot(x, z)
                self.assertAlmostEqual(radius, 86 if kit == 17 else 92, places=4)
                if kit == 17:
                    rider = next(c for c in seat['children'] if c['name'].startswith('Pony'))
                    moving = np.vstack(list(points(lib, rider, 0)))
                    self.assertGreater(y + moving[:, 1].min() - 9, 29.5)
                    self.assertLess(y + moving[:, 1].max() + 9, 132.5)
                else:
                    moving = np.vstack(list(points(lib, seat, -np.array(seat['p']))))
                    self.assertGreaterEqual(y + moving[:, 1].min(), 25 - .001)
                    self.assertLess(y + moving[:, 1].max(), 141 - 51)
                extent = np.hypot(moving[:, 0], moving[:, 2]).max()
                self.assertGreater(radius - extent, 18)
                self.assertLess(2 * extent, np.sqrt(3) * radius)

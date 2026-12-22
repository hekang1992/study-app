"""Check shipped buffers, including the secondary parts used by saved builds."""
import base64
import json
import unittest
from pathlib import Path
import numpy as np

app = Path(__file__).resolve().parents[1] / 'Island'


class SceneModels(unittest.TestCase):
    def test_meshes_and_contact_shading(self):
        shade = json.loads((app / 'ModelShading.json').read_text())
        used = set()
        for file in app.glob('*.json'):
            data = json.loads(file.read_text())
            if not isinstance(data, dict) or 'meshes' not in data:
                continue
            todo = list(data['models'].values())
            while todo:
                item = todo.pop()
                todo.extend(item['children'])
                if 'mesh' in item:
                    self.assertIn(item['mesh'], data['meshes'])
                self.assertTrue(np.isfinite(item['p'] + item['q'] + item['s']).all())
                self.assertTrue(all(abs(x) > 1e-8 for x in item['s']))
            for key, mesh in data['meshes'].items():
                used.add(key)
                vertices = np.frombuffer(base64.b64decode(mesh['vertices']), '<f4').reshape(-1, 6)
                self.assertTrue(np.isfinite(vertices).all(), key)
                self.assertEqual(len(base64.b64decode(shade[key])), len(vertices), key)
                tri = np.frombuffer(base64.b64decode(mesh['faces']), '<u2').reshape(-1, 3)
                a, b, c = vertices[tri, :3].transpose(1, 0, 2)
                self.assertTrue((np.linalg.norm(np.cross(b-a, c-a), axis=1) > 0).all(), key)
        self.assertEqual(set(shade), used)

    def test_windmill_depth(self):
        data = json.loads((app / 'Forge15.json').read_text())
        slots = {}
        for child in data['models']['Forge15']['children']:
            if not child['name'].startswith('S'):
                continue
            parts = [np.frombuffer(base64.b64decode(data['meshes'][node['mesh']]['vertices']),
                     '<f4').reshape(-1, 6)[:, 2] for node in child['children'] if 'mesh' in node]
            slots[child['name'].split('.')[0]] = np.concatenate(parts) + child['p'][2]
        # All these parts spin in XY, so Z separation holds for the entire cycle.
        for sail in ['S00','S01']:
            for gear in ['S10','S11','S20','S21']:
                self.assertGreater(slots[sail].min() - slots[gear].max(), 3.0)

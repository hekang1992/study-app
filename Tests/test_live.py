import base64
import json
import math
import struct
import unittest
from pathlib import Path

APP = Path(__file__).resolve().parents[1] / 'Island'


class LiveTests(unittest.TestCase):
    def test_blender_parts(self):
        lib = json.loads((APP / 'ToyMeshes.json').read_text())
        self.assertEqual(set(lib['models']), {
            'train', 'fish', 'sub', 'chick', 'bunny', 'dino', 'butterfly',
            'toast', 'salad', 'slice', 'cheese'})
        self.assertEqual(len(lib['meshes']), 36)
        used = set()
        names = set()

        def visit(node):
            names.add(node['name'].split('.')[0])
            for field, width in [('p', 3), ('q', 4), ('s', 3)]:
                self.assertEqual(len(node[field]), width)
                self.assertTrue(all(map(math.isfinite, node[field])))
            if 'mesh' in node:
                used.add(node['mesh'])
                self.assertRegex(node['color'], '^[a-fA-F0-9]{6}$')
            for child in node['children']:
                visit(child)

        for model in lib['models'].values():
            visit(model)
        self.assertEqual(used, set(lib['meshes']))
        self.assertFalse({'Axle', 'Tail pivot', 'Rotor', 'Nod', 'Body', 'Wing hinge'} - names)
        for item in lib['meshes'].values():
            vertices, faces = [base64.b64decode(item[k], validate=True) for k in ('vertices', 'faces')]
            self.assertTrue(vertices and faces)
            self.assertEqual(len(vertices) % 24, 0)
            self.assertEqual(len(faces) % 6, 0)
            self.assertTrue(all(math.isfinite(x) for x, in struct.iter_unpack('<f', vertices)))
            self.assertLess(max(i for i, in struct.iter_unpack('<H', faces)), len(vertices) // 24)

    def test_solid_parts(self):
        kits = json.loads((APP / 'Workshop.json').read_text())[:20]  # legacy solids only
        expected = {'base' + str(kit['id']) for kit in kits}
        expected.update(p['image'] for kit in kits for p in kit['parts'])
        expected.update(['carrot', 'corn', 'tomato'])
        shapes = json.loads((APP / 'ToySolids.json').read_text())
        self.assertEqual(len(expected), 183)
        self.assertEqual(expected, set(shapes))
        for rows in shapes.values():
            self.assertTrue(rows)
            for row in rows:
                self.assertEqual(len(row), 11)
                self.assertTrue(all(map(math.isfinite, row)))
                self.assertTrue(all(x > 0 for x in row[3:6]))

    def test_no_movies(self):
        for path in APP.rglob('*'):
            self.assertNotIn(path.suffix.lower(), {'.mp4', '.mov', '.m4v'})
            if path.suffix == '.swift':
                self.assertNotRegex(path.read_text(), 'AVPlayer|VideoPlayer|StoryClip')

    def test_harbour(self):
        lib=json.loads((APP/'HarbourLine.json').read_text())
        self.assertEqual(set(lib['models']), {'harbourEngine','harbourCoach','bayStation','blueSpruce','orchard','shoreBoat','schoolBus','Sunny','Poppy','Sky'})
        used=set()
        for key,root in lib['models'].items():
            nodes=[root]
            for node in nodes:
                nodes.extend(node['children'])
                if 'mesh' in node:
                    used.add(node['mesh'])
                    self.assertRegex(node['color'], '^[a-fA-F0-9]{6}$')
            if key in ['Sunny','Poppy','Sky']:
                for joint in ['Wave','Step','Wrist','Look']:
                    self.assertEqual(sum(n['name'].startswith(joint) for n in nodes),2)
            if key=='schoolBus':
                self.assertEqual(sum(n['name'].startswith('Tyre') for n in nodes),4)
                self.assertTrue(any(n['name']=='Suspension' for n in nodes))
            if key in ['harbourEngine','harbourCoach']:
                self.assertEqual(sum(n['name'].startswith('Driving wheel') for n in nodes),6 if key=='harbourEngine' else 4)
        self.assertEqual(set(lib['meshes']),used)
        for data in lib['meshes'].values():
            vertices=base64.b64decode(data['vertices'],validate=True)
            faces=base64.b64decode(data['faces'],validate=True)
            self.assertEqual(len(vertices)%24,0)
            self.assertEqual(len(faces)%6,0)
            self.assertLess(max(i for i, in struct.iter_unpack('<H',faces)),len(vertices)//24)

    def test_workshop_assemblies(self):
        for key in ["Classic"] + ["Forge%d" % i for i in range(30)]:
            lib = json.loads((APP / (key + '.json')).read_text())
            nodes = [lib["models"][key]]
            names = set()
            for n in nodes:
                names.add(n["name"].split('.')[0])
                nodes.extend(n["children"])
                if 'mesh' in n:
                    self.assertIn(n['mesh'],lib["meshes"])
            if key=="Classic":
                self.assertFalse({'Chassis','Belt','Gear','Motor','Input','Output','MotorShaft','FrontTire','RearTire','FrontFan','RearFan'} - names)
            else:
                self.assertTrue(all('S%d%d'%(i,j) in names for i in range(4) for j in range(2)))
            for chunk in lib["meshes"].values():
                data=base64.b64decode(chunk['vertices'],validate=True)
                faces=base64.b64decode(chunk['faces'],validate=True)
                self.assertEqual(len(data)%24,0)
                self.assertEqual(len(faces)%6,0)
                self.assertLess(max(i for i, in struct.iter_unpack('<H',faces)),len(data)//24)
                self.assertTrue(all(math.isfinite(f) for f, in struct.iter_unpack('<f',data)))

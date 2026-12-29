"""Generate reversible shipping puzzles. Each state stores one shortest hint."""
from pathlib import Path
from collections import deque, defaultdict
from random import Random
from base64 import b64encode
import json, struct

def encode(piles, height):
    return sum((v+1) << ((2 if len(piles)<=4 else 3)*(height*i+j)) for i,pile in enumerate(piles)
               for j,v in enumerate(pile))

def chapter(colors, height, lengths):
    goal = tuple([(v,)*height for v in range(colors)] + [()])
    queue = deque([goal])
    route = {encode(goal, height): (0, 0)}
    layers = defaultdict(list)
    while queue:
        piles = queue.popleft()
        n = route[encode(piles, height)][0] + 1
        for source, a in enumerate(piles):
            if not a:
                continue
            for target, b in enumerate(piles):
                if target == source or len(b) == height:
                    continue
                other = list(piles)
                other[source],other[target] = a[:-1],b+a[-1:]
                code = encode(other, height)
                if code not in route:
                    route[code] = (n, target*8+source)
                    queue.append(other)
                    layers[n].append(other)
    rng = Random(133*colors + height)
    starts = []
    for length in lengths:
        options = layers[length]
        # Prefer a layout that changes many positions from the last puzzle.
        candidates = rng.sample(options, min(30,len(options)))
        def contrast(state):
            return sum(a!=b for a,b in zip(state,starts[-1])) if starts else 0
        choice = max(candidates, key=contrast)
        starts.append(choice)
        options.remove(choice)
    binary=b''.join(struct.pack('<IBB',key,*route[key]) for key in sorted(route))
    print(colors, height, len(starts),len(route),starts[0])
    return dict(height=height, starts=starts, routes=b64encode(binary).decode())

def spread(a,b,n):
    return [round(a+(b-a)*i/(n-1)) for i in range(n)]

chapters = [
    chapter(2,2,[1,2,2,3,3,3,4,4,4,5,5,5,6,6,7]),
    chapter(3,2,spread(3,10,25)),
    chapter(4,2,spread(6,14,30)),
    chapter(3,3,spread(8,16,30)),
]
assert sum(len(c['starts']) for c in chapters)==100
(Path(__file__).resolve().parents[1]/'Island/DockRoutes.json').write_text(
    json.dumps(chapters,separators=(',',':')))

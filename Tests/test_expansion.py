"""The old free-build ids are saved on disk. Never recycle #20 or bricks 0..276."""
from pathlib import Path
import json
def test_expansion():
    kits=json.loads(Path('Island/Workshop.json').read_text())
    bricks=json.loads(Path('Island/ModuleList.json').read_text())
    assert [k['name'] for k in kits[20:]] == '压路机 叉车 清扫车 登高车 隧道钻机 热气球 飞艇 四旋翼无人机 帆船 气垫船'.split(),len(kits)
    assert [b['id'] for b in bricks]==list(range(len(bricks)))
    assert max(b['kit'] for b in bricks[:277])==20
    assert min(b['kit'] for b in bricks[277:])==21
    for k in kits[20:]:
        parts=[b for b in bricks if b['kit']==k['id']+1]
        assert sum(not b['original'] for b in parts)==4
        assert all(sum(b['title']==p['name'] for b in parts)==1 for p in k['parts'])
        assert len(parts)>=10
if __name__=='__main__':
    test_expansion()

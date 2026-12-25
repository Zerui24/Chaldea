"""Write a deterministic resource pack, retaining all historical resource packs."""
import json, zipfile, hashlib, sys
from pathlib import Path
def bundle(patch, game, data):
 target=game/'resources'/'sweep.pak'
 target.parent.mkdir(exist_ok=True,parents=True)
 with zipfile.ZipFile(target,'w') as z:
  for p in sorted(patch.rglob('*')):
   if not p.is_file() or p.suffix not in {'.webp','.png'}:continue
   z.writestr(zipfile.ZipInfo(p.relative_to(patch).as_posix()),p.read_bytes())
  count=len(z.filelist)
 b=data/'bundles.json'
 d=json.loads(b.read_text())
 d['sweep']={'entries':count,'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'size':target.stat().st_size}
 b.write_text(json.dumps(d,indent=2)+'\n')
 print('sweep.pak',count,target.stat().st_size)

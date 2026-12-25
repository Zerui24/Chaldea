"""Create a local-only optional small patch from the original & new Windows files."""
from pathlib import Path
import argparse,struct,json,base64,hashlib,gzip,io,zipfile
root=Path(__file__).resolve().parents[1]
def entries(pkg):
 assert pkg[:4]==b'GDPC' and len(pkg)>112
 i=struct.unpack_from('<Q',pkg,32)[0]
 base=struct.unpack_from('<Q',pkg,24)[0]
 count=struct.unpack_from('<I',pkg,i)[0];i+=4
 for _ in range(count):
  n=struct.unpack_from('<I',pkg,i)[0];i+=4+n
  offset,size=struct.unpack_from('<QQ',pkg,i);i+=36
  if size>60:
   x=base+offset
   yield x,size,hashlib.sha256(pkg[x:x+size]).digest()
def generate(old,game,out):
 base=old.read_bytes()
 expected=json.loads((root/'history/v0.41.2/manifest.json').read_text())['files']['Chaldea.pck']
 assert hashlib.sha256(base).hexdigest()==expected['sha256']
 ptrs={digest:(offset,size) for offset,size,digest in entries(base)}
 pck=(game/'Chaldea.pck').read_bytes()
 z=io.BytesIO()
 with zipfile.ZipFile(z,'w') as f:
  for k in ['Chaldea.pck','resources/sweep.pak','manifest.json','先读我.txt']:
   f.writestr(zipfile.ZipInfo('Chaldea/'+k), (game/k).read_bytes())
 data=z.getvalue()
 prefix=30+len('Chaldea/Chaldea.pck')
 assert data[prefix:prefix+len(pck)]==pck
 ops=[];rest=bytearray();at=0
 def extra(stop):
  if stop>at:
   rest.extend(data[at:stop]);ops.append([-1,stop-at])
 for offset,size,digest in sorted(entries(pck)):
  if digest not in ptrs:continue
  old_offset,old_size=ptrs[digest]
  assert size==old_size and offset+prefix>=at
  extra(offset+prefix)
  ops.append([old_offset,size])
  at=offset+prefix+size
 extra(len(data))
 info=dict(ops=ops,baseSize=len(base),baseHash=expected['sha256'],size=len(data),hash=hashlib.sha256(data).hexdigest())
 template=Path(__file__).with_name('delta-template.html').read_text()
 out.write_text(template.replace('__META__',json.dumps(info,separators=(',',':'))).replace('__PATCH__',base64.b64encode(gzip.compress(rest,6,mtime=0)).decode()),encoding='utf-8')
 print('Offline update generator',out.stat().st_size,'bytes')
if __name__=='__main__':
 arg=argparse.ArgumentParser();arg.add_argument('old',type=Path);arg.add_argument('out',type=Path);a=arg.parse_args()
 generate(a.old,root/'release',a.out)

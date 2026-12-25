"""Offline assembly of the two large Godot bundles stored in Git, Python 3.11+."""
from pathlib import Path
import argparse
import hashlib
import json
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BUNDLES = ROOT / 'release' / 'resources'
PARTS = ROOT / 'asset-parts'
SIZE = 48 * 1024**2
LARGE = ('actions', 'music')


def matches(path, info):
    if not path.is_file() or path.stat().st_size != info['size']:
        return False
    with path.open('rb') as file:
        return hashlib.file_digest(file, 'sha256').hexdigest() == info['sha256']


def unpack(name, info):
    target = BUNDLES / (name + '.pak')
    if matches(target, info):
        print('OK ', target.name)
        return
    if target.exists():
        raise SystemExit(f'Refusing to overwrite {target}. Back up and move it, then retry.')
    count = (info['size'] + SIZE - 1) // SIZE
    BUNDLES.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(dir=BUNDLES, prefix='.assemble-') as scratch:
        temporary = Path(scratch) / target.name
        with temporary.open('wb') as output:
            for index in range(1, count + 1):
                part = PARTS / f'{name}.{index:03d}.part'
                if not part.is_file():
                    raise SystemExit(f'Missing part: {part}. Check your Git checkout.')
                data = part.read_bytes()
                if len(data) != min(SIZE, info['size'] - (index - 1) * SIZE):
                    raise SystemExit(f'Incorrect part size: {part}')
                output.write(data)
        if not matches(temporary, info):
            raise SystemExit(f'Incomplete or changed parts for {target.name}. Check your Git checkout.')
        if target.exists():
            raise SystemExit(f'{target} was created by another process. Retry.')
        temporary.rename(target)
    print('Assembled and verified', target.name)


def split(name, info):
    bundle = BUNDLES / (name + '.pak')
    if not matches(bundle, info):
        raise SystemExit(f'Does not match project/data/bundles.json: {bundle}')
    PARTS.mkdir(exist_ok=True)
    with bundle.open('rb') as source:
        index = 0
        while data := source.read(SIZE):
            index += 1
            part = PARTS / f'{name}.{index:03d}.part'
            if not part.exists() or part.read_bytes() != data:
                part.write_bytes(data)
    print('Prepared', name, 'in', index, 'parts')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--split', action='store_true', help='Refresh tracked parts after updating the bundles and manifest')
    args = parser.parse_args()
    manifest = json.loads((ROOT / 'project/data/bundles.json').read_text(encoding='utf-8'))
    for name in LARGE:
        (split if args.split else unpack)(name, manifest[name])
    for name, info in manifest.items():
        target = BUNDLES / (name + '.pak')
        if not matches(target, info):
            raise SystemExit(f'Missing or incorrect bundle: {target}')
    print('Verified', len(manifest), 'bundles. Ready for Godot.')


if __name__ == '__main__':
    main()

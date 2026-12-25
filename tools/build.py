"""Build, check or export the recovered Godot project. Python 3.11+."""
from pathlib import Path
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import zipfile

from bundle import bundle

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "project"
RELEASE = ROOT / "release"
BUILD = ROOT / "build"
DATA = PROJECT / "data"


def run(*cmd, env=None):
    print(">", *map(str, cmd), flush=True)
    subprocess.run(cmd, cwd=ROOT, check=True, env=env)


def validate():
    packs = json.loads((DATA / "bundles.json").read_text(encoding="utf-8"))
    names = set()
    for key, version in packs.items():
        file = RELEASE / "resources" / (key + ".pak")
        if not file.exists():
            raise FileNotFoundError(str(file))
        with file.open("rb") as handle:
            digest = hashlib.file_digest(handle, "sha256").hexdigest()
        if digest != version["sha256"] or file.stat().st_size != version["size"]:
            raise ValueError("Resource pack mismatch " + key)
        with zipfile.ZipFile(file) as archive:
            entries = archive.namelist()
            if len(entries) != version["entries"] or names.intersection(entries):
                raise ValueError("Duplicate or missing resource in " + key)
            names.update(entries)
    print(len(packs), "packs and", len(names), "resources verified")
    return packs


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--prepare", action="store_true", help="Recreate sweep.pak from the included sprites")
    p.add_argument("--bake", action="store_true", help="Regenerate sprites and poses via Node before packing")
    p.add_argument("--check", action="store_true", help="Cleanly import and run the headless regression suite")
    p.add_argument("--ui", action="store_true", help="Run the graphical v0.42 tests with a temporary profile")
    p.add_argument("--pack", action="store_true", help="Write build/Chaldea.pck using the native export preset")
    p.add_argument("--windows", action="store_true", help="Export build/Chaldea as a Windows release")
    p.add_argument("--godot", default=os.getenv("GODOT", "godot"), help="Godot 4.7.2 executable")
    args = p.parse_args()
    if args.bake:
        run("node", "rig/bake.cjs")
    if args.prepare or args.bake:
        bundle(ROOT / "patch", RELEASE, DATA)
    packs = validate()
    if not (args.check or args.pack or args.windows or args.ui):
        return
    engine = args.godot
    if not subprocess.check_output([engine, "--version"], text=True).strip().startswith("4.7.2."):
        raise RuntimeError("Use Godot 4.7.2 for this project or pass --godot PATH.")
    env = os.environ.copy()
    env["CHALDEA_PACKS"] = str(RELEASE / "resources")
    run(engine, "--headless", "--path", PROJECT, "--import", env=env)
    with tempfile.TemporaryDirectory(prefix="chaldea-qa-") as temp:
        qa = dict(env, XDG_DATA_HOME=temp, APPDATA=temp)
        if args.check:
            run(engine, "--headless", "--path", PROJECT, "--", "--qa", env=qa)
        if args.ui:
            run(engine, "--path", PROJECT, "--audio-driver", "Dummy", "--", "--qa-042", env=qa)
    if args.pack:
        BUILD.mkdir(exist_ok=True)
        run(engine, "--headless", "--path", PROJECT, "--export-pack", "Windows Desktop", BUILD / "Chaldea.pck", env=env)
    if args.windows:
        dest = BUILD / "Chaldea"
        dest.mkdir(exist_ok=True, parents=True)
        run(engine, "--headless", "--path", PROJECT, "--export-release", "Windows Desktop", dest / "Chaldea.exe", env=env)
        for d in ["Servants", "materials", "licenses", "cards", "resources"]:
            shutil.copytree(RELEASE / d, dest / d, dirs_exist_ok=True)
        shutil.copyfile(RELEASE / "先读我.txt", dest / "先读我.txt")
        files = {}
        for file in sorted(dest.rglob("*")):
            if file.is_file() and file.name != "manifest.json":
                with file.open("rb") as f:
                    digest = hashlib.file_digest(f, "sha256").hexdigest()
                files[file.relative_to(dest).as_posix()] = {"size": file.stat().st_size, "sha256": digest}
        version = (PROJECT / "project.godot").read_text(encoding="utf-8").split('config/version="', 1)[1].split('"',1)[0]
        metadata = {"format": 1, "game": "Chaldea", "version": version, "platform": "Windows-x86_64", "files": files}
        (dest / "manifest.json").write_text(json.dumps(metadata, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

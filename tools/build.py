#!/usr/bin/env python3
"""
Web build of the game (Playgama Bridge is a part of the project, nothing is downloaded).

  python tools/build.py                 release build -> wasm-web/ParkPop, wasm-web/ParkPop.zip and yandex.zip
  python tools/build.py --debug         debug build with dev options in the console -> dist/debug
  python tools/build.py --bench         release engine without archives, for checks and FPS -> dist/bench
  ... --stage=name                      another build folder: several builds can run at once

The project is copied to a temporary folder first: an open Defold editor does not get in the way and only
changed files are rebuilt. Defold is looked for in DEFOLD_HOME and the usual places.
"""
import glob
import os
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
NAME = "ParkPop"  # project.title: names of the files in the bundle
MUST = ["playgama-bridge.js", "dmloader.js", "canvas-container"]
SKIP = {".git", ".internal", "build", "dist", "bundle", "tools", "docs", "tests", "wasm-web"}


def find_defold():
    places = [os.environ.get("DEFOLD_HOME"), "D:/Programs/Defold", "C:/Program Files (x86)/Defold",
              "C:/Program Files/Defold", os.path.join(os.environ.get("LOCALAPPDATA", ""), "Defold")]
    for home in filter(None, places):
        java = glob.glob(os.path.join(home, "packages", "jdk-*", "bin", "java.exe"))
        jar = glob.glob(os.path.join(home, "packages", "defold-*.jar"))
        if java and jar:
            return java[0], jar[0]
    sys.exit("Defold is not found. Set DEFOLD_HOME to its folder.")


def sync(src, dst):
    """Copies what changed, removes what is gone."""
    seen = set()
    for base, dirs, files in os.walk(src):
        rel = os.path.relpath(base, src)
        if rel == ".":
            dirs[:] = [d for d in dirs if d not in SKIP]
        for name in files:
            path = os.path.normpath(os.path.join(rel, name))
            if rel == "." and name != "game.project":
                continue
            seen.add(path)
            a, b = os.path.join(src, path), os.path.join(dst, path)
            sa = os.stat(a)
            if os.path.exists(b):
                sb = os.stat(b)
                if sb.st_size == sa.st_size and int(sb.st_mtime) == int(sa.st_mtime):
                    continue
            os.makedirs(os.path.dirname(b), exist_ok=True)
            shutil.copy2(a, b)
    for base, dirs, files in os.walk(dst):
        rel = os.path.relpath(base, dst)
        if rel == ".":
            dirs[:] = [d for d in dirs if d not in SKIP]
        for name in files:
            path = os.path.normpath(os.path.join(rel, name))
            if path not in seen and path != "game.project":
                os.remove(os.path.join(dst, path))


def main():
    args = sys.argv[1:]
    debug, bench = "--debug" in args, "--bench" in args
    opt = dict(a[2:].split("=", 1) for a in args if a.startswith("--") and "=" in a)
    java, jar = find_defold()
    start = time.time()

    stage = os.path.join(tempfile.gettempdir(), "bus-build", opt.get("stage", "debug" if debug else "release"))
    os.makedirs(stage, exist_ok=True)
    sync(ROOT, stage)
    shutil.copy2(os.path.join(ROOT, "game.project"), stage)
    out = os.path.join(stage, "dist")
    shutil.rmtree(out, ignore_errors=True)
    cmd = [java, "-cp", jar, "com.dynamo.bob.Bob", "--root", stage, "--platform", "wasm-web",
           "--architectures", "wasm-web", "--archive", "--variant", "debug" if debug else "release",
           "--bundle-output", out, "build", "bundle"]
    res = subprocess.run(cmd, cwd=stage, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if res.returncode != 0:
        print((res.stdout + "\n" + res.stderr)[-6000:])
        sys.exit("Build failed, code %d" % res.returncode)

    index = glob.glob(os.path.join(out, "*", "index.html"))
    if not index:
        sys.exit("No index.html in the bundle")
    html = open(index[0], encoding="utf-8").read()
    for text in MUST:
        if text not in html:
            sys.exit("index.html has no %s" % text)

    release = not (debug or bench)
    dest = os.path.join(ROOT, "wasm-web", NAME) if release else os.path.join(ROOT, "dist", opt.get("stage", "debug" if debug else "bench"))
    shutil.rmtree(dest, ignore_errors=True)
    shutil.copytree(os.path.dirname(index[0]), dest)
    if not os.path.exists(os.path.join(dest, "playgama-bridge-config.json")):
        sys.exit("No playgama-bridge-config.json in the bundle")
    # wasm-web/.gitattributes keeps line endings of the bundle as they are
    for name in (".gitattributes", "engine_template.html"):
        if os.path.exists(os.path.join(dest, name)):
            os.remove(os.path.join(dest, name))
    files = [os.path.join(b, f) for b, _, fs in os.walk(dest) for f in fs]
    print("%s: %.1f MB, %.0f s" % (dest, sum(map(os.path.getsize, files)) / 1048576, time.time() - start))

    if release:
        for path in (os.path.join(ROOT, "wasm-web", NAME + ".zip"), os.path.join(ROOT, "yandex.zip")):
            with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
                for f in sorted(files):
                    z.write(f, os.path.relpath(f, dest).replace("\\", "/"))  # portals want forward slashes
            print("%s: %.2f MB" % (path, os.path.getsize(path) / 1048576))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Find and download Sketchfab models for the prop kit.

  tools/sketchfab.py search "banker lamp" [max_faces]
  tools/sketchfab.py get <uid> <folder_name>

Only CC0 and CC-BY models are accepted (commercial use OK; no NonCommercial, NoDerivs or
ShareAlike). `get` saves the glTF to assets/models/<folder_name>/ and appends the credit to
CREDITS.md, which CC-BY requires us to ship. Auth is handled by the environment's proxy.
"""
import io
import json
import os
import sys
import urllib.parse
import urllib.request
import zipfile

API = "https://api.sketchfab.com/v3"
ROOT = os.path.join(os.path.dirname(__file__), "..")
OK_LICENSES = {"cc0": "CC0 1.0", "by": "CC BY 4.0"}


def get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "puzzlegame-asset-fetch"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def search(q: str, max_faces: int = 60000) -> None:
    for lic in OK_LICENSES:
        params = {"type": "models", "q": q, "downloadable": "true", "count": 24,
                  "license": lic, "max_face_count": max_faces}
        d = json.loads(get(f"{API}/search?{urllib.parse.urlencode(params)}"))
        for r in d.get("results", []):
            print(f"{r['uid']}  {lic:3}  {r.get('faceCount', 0):>7}  {r['name'][:48]:48}  {r['user']['username']}")


def fetch(uid: str, folder: str) -> None:
    info = json.loads(get(f"{API}/models/{uid}"))
    lic = (info.get("license") or {}).get("slug", "")
    if lic not in OK_LICENSES:
        sys.exit(f"refusing {uid}: licence '{lic}' is not CC0 or CC-BY")
    links = json.loads(get(f"{API}/models/{uid}/download"))
    out = os.path.join(ROOT, "assets", "models", folder)
    os.makedirs(out, exist_ok=True)
    if "glb" in links:
        with open(os.path.join(out, folder + ".glb"), "wb") as f:
            f.write(get(links["glb"]["url"]))
    else:
        zipfile.ZipFile(io.BytesIO(get(links["gltf"]["url"]))).extractall(out)
    credit = (f"- **{info['name']}** by {info['user']['displayName'] or info['user']['username']} "
              f"({info['viewerUrl']}), {OK_LICENSES[lic]}. Used as `assets/models/{folder}/`.\n")
    credits = os.path.join(ROOT, "CREDITS.md")
    text = open(credits).read() if os.path.exists(credits) else "# Credits\n\n## 3D models (Sketchfab)\n\n"
    if info["viewerUrl"] not in text:
        text = text.replace("## 3D models (Sketchfab)\n\n", "## 3D models (Sketchfab)\n\n" + credit, 1)
        open(credits, "w").write(text)
    print("saved", out, "-", lic, "-", info["faceCount"], "faces")


if __name__ == "__main__":
    if sys.argv[1] == "search":
        search(sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 60000)
    elif sys.argv[1] == "get":
        fetch(sys.argv[2], sys.argv[3])

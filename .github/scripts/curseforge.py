#!/usr/bin/env python3
"""Once a day: if the addon's version has not been sent to CurseForge yet, send it.

A tag curseforge/<version> marks what was sent. DRY_RUN=1 builds the zip and sends nothing.
"""
import json, os, re, subprocess, sys, urllib.request, uuid, zipfile

PROJECT = 1772515
API = "https://wow.curseforge.com/api"
LAST_BY_HAND = "5.0.752"  # newest file uploaded to CurseForge by hand (Dec 28, 2026)


def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def num(v):
    return tuple(int(x) for x in v.split("."))


def call(url, token, data=None, headers=None):
    req = urllib.request.Request(url, data=data, headers={
        "X-Api-Token": token, "User-Agent": "azeroth-mentor-release", **(headers or {})})
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        sys.exit(f"CurseForge said {e.code}: {e.read().decode(errors='replace')[:500]}")


toc = open("addon/AzerothMentor5/AzerothMentor5.toc", encoding="utf-8-sig").read()
version = re.search(r"^## Version:\s*([\d.]+)\s*$", toc, re.M).group(1)
# 16001 -> 1.60.1
clients = {f"{int(n) // 10000}.{int(n) // 100 % 100}.{int(n) % 100}"
           for n in re.findall(r"\d+", re.search(r"^## Interface:(.*)$", toc, re.M).group(1))}

sent = [t.split("/", 1)[1] for t in git("tag", "--list", "curseforge/*").split()]
last = max(sent + [LAST_BY_HAND], key=num)
if num(version) <= num(last):
    print(f"::notice::Nothing new: {version} is not newer than {last}")
    sys.exit(0)

notes = {}
for subject in git("log", "--format=%s").splitlines():
    m = re.match(r"Azeroth Mentor (\d+(?:\.\d+)+):\s*(.+)", subject)
    if m and num(last) < num(m.group(1)) <= num(version):
        notes.setdefault(m.group(1), []).append(m.group(2))
changelog = "\n".join(f"- {v}: {'; '.join(notes[v])}" for v in sorted(notes, key=num, reverse=True)) \
    or f"Azeroth Mentor {version}"

zip_name = f"AzerothMentor-{version}.zip"
files = [f for f in git("ls-files", "-z", "addon").split("\0") if f]
with zipfile.ZipFile(zip_name, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        z.write(f, f[len("addon/"):])
print(f"Built {zip_name}: {len(files)} files, {os.path.getsize(zip_name) / 1e6:.1f} MB")
print(changelog)

token = os.environ.get("CF_API_TOKEN", "").strip()
if os.environ.get("DRY_RUN") == "1":
    print("::notice::Practice run, nothing sent")
    sys.exit(0)
if not token:
    print("::notice::No CF_API_TOKEN secret yet, nothing sent")
    sys.exit(0)

ids = [v["id"] for v in call(f"{API}/game/versions", token) if v["name"] in clients]
if not ids:
    sys.exit(f"CurseForge lists none of these game versions: {sorted(clients)}")

meta = json.dumps({"changelog": changelog, "changelogType": "markdown",
                   "displayName": f"Azeroth Mentor {version}",
                   "gameVersions": ids, "releaseType": "release"})
b = uuid.uuid4().hex
body = (f'--{b}\r\nContent-Disposition: form-data; name="metadata"\r\n\r\n{meta}\r\n'
        f'--{b}\r\nContent-Disposition: form-data; name="file"; filename="{zip_name}"\r\n'
        "Content-Type: application/zip\r\n\r\n").encode() + open(zip_name, "rb").read() + f"\r\n--{b}--\r\n".encode()
result = call(f"{API}/projects/{PROJECT}/upload-file", token, body,
              {"Content-Type": f"multipart/form-data; boundary={b}"})
print(f"::notice::Sent {version} to CurseForge, file {result['id']}")
git("tag", f"curseforge/{version}")
git("push", "origin", f"curseforge/{version}")

#!/usr/bin/env python3
"""Build the beta installer feed inside site/updates: the addon zip in one piece and latest.txt (version, zip name, SHA-256, AM Updater version)."""
import os, re, sys, zipfile, hashlib
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ADDON, UP = os.path.join(ROOT, "addon"), os.path.join(ROOT, "site", "updates")
UPDATER = "1.5.0"
toc = open(os.path.join(ADDON, "AzerothMentor5", "AzerothMentor5.toc"), encoding="utf-8").read()
ver = re.search(r"^## Version:\s*(\d+(?:\.\d+){1,3})\s*$", toc, re.M).group(1)
name = "AzerothMentor5_%s.zip" % ver
names = []
for d in sorted(os.listdir(ADDON)):
    if not d.startswith("AzerothMentor5") or not os.path.isdir(os.path.join(ADDON, d)): continue
    for dd, _, fs in os.walk(os.path.join(ADDON, d)):
        for f in fs: names.append(os.path.relpath(os.path.join(dd, f), ADDON).replace(os.sep, "/"))
os.makedirs(UP, exist_ok=True)
for f in os.listdir(UP):
    if f.startswith("AzerothMentor5_") or f == "latest.txt": os.remove(os.path.join(UP, f))
z = os.path.join(UP, name)
with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
    for n in sorted(names):
        zi = zipfile.ZipInfo(n, date_time=(2026, 1, 1, 0, 0, 0)); zi.compress_type = zipfile.ZIP_DEFLATED; zi.external_attr = 0o644 << 16      # fixed dates: the same files always give the same zip
        zf.writestr(zi, open(os.path.join(ADDON, n), "rb").read(), compresslevel=9)
sha = hashlib.sha256(open(z, "rb").read()).hexdigest(); size = os.path.getsize(z)
if size > 24 * 1024 * 1024: sys.exit("zip is %d bytes: over the 25 MB limit for one file on Cloudflare Pages" % size)
open(os.path.join(UP, "latest.txt"), "w", newline="").write("%s\n%s\n%s\n%s\n" % (ver, name, sha, UPDATER))
print("version", ver, "files", len(names), "bytes", size, "sha256", sha)

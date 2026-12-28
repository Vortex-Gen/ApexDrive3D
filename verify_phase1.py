import os
import re
import sys
import shutil
import subprocess

errs = []
warns = []

for root, _, files in os.walk("."):
    if "/.git" in root or root.startswith("./.git"):
        continue
    for fn in files:
        fp = os.path.join(root, fn)
        if fn.endswith((".gd", ".gdshader", ".tscn", ".cfg")):
            try:
                raw = open(fp, "rb").read()
                if raw.startswith(b"\xef\xbb\xbf"):
                    errs.append("UTF-8 BOM found: " + fp)
                txt = raw.decode("utf-8")
            except Exception as e:
                errs.append("Invalid UTF-8 in %s: %s" % (fp, e))
                continue
            if fn.endswith(".gd"):
                has_tab = False
                has_sp = False
                for idx, ln in enumerate(txt.splitlines(), 1):
                    if not ln.strip():
                        continue
                    lead = ln[:len(ln) - len(ln.lstrip(" \t"))]
                    if "\t" in lead and " " in lead:
                        errs.append("Mixed tab+space on line %d in %s" % (idx, fp))
                    if lead.startswith("\t"):
                        has_tab = True
                    elif lead.startswith(" "):
                        has_sp = True
                    if "; if " in ln and "func(" in ln:
                        errs.append("Single-line lambda if on line %d in %s" % (idx, fp))
                if has_tab and has_sp:
                    errs.append("File mixes tab and space blocks: " + fp)
                for m in re.findall(r'res://([A-Za-z0-9_./\-]+)', txt):
                    if m.startswith("assets/"):
                        continue
                    if not os.path.exists(m):
                        errs.append("Missing res:// ref '%s' in %s" % (m, fp))
        elif fn.endswith(".json"):
            try:
                open(fp, "r", encoding="utf-8").read()
            except Exception:
                errs.append("Invalid UTF-8 JSON: " + fp)

vol_p = "shaders/atmosphere_vol.gdshader"
if not os.path.exists(vol_p):
    errs.append("Missing " + vol_p)
else:
    vt = open(vol_p, "r", encoding="utf-8").read()
    for req in ["raw_depth >= 0.9999", "raw_depth * 2.0 - 1.0", "abs(view_pos.w) > 0.0001"]:
        if req not in vt:
            errs.append("Shader safety guard missing (%s) in %s" % (req, vol_p))

pg = open("project.godot", "r", encoding="utf-8").read()
if "gl_compatibility" not in pg:
    errs.append("gl_compatibility missing in project.godot")
if "msaa_3d.mobile=0" in pg:
    errs.append("Hard-forced msaa_3d.mobile=0 found in project.godot")

gd_bin = shutil.which("godot") or shutil.which("godot4")
if gd_bin:
    res = subprocess.run([gd_bin, "--headless", "--import", "--quit"], capture_output=True, text=True)
    out = (res.stdout or "") + (res.stderr or "")
    for line in out.splitlines():
        if "Parse Error" in line or "SCRIPT ERROR" in line:
            errs.append("Godot headless: " + line)
else:
    warns.append("godot binary not in PATH; skipped headless check")

import json
with open("localization/en.json", "r", encoding="utf-8") as f:
    en_k = set(json.load(f).keys())
for lc in ["hi", "ta", "te", "ur"]:
    lp = "localization/%s.json" % lc
    with open(lp, "r", encoding="utf-8") as f:
        miss = en_k - set(json.load(f).keys())
    if miss:
        errs.append("Missing keys in %s: %s" % (lp, sorted(miss)))

for w in warns:
    print("WARN:", w)
if errs:
    for e in errs:
        print("FAIL:", e)
    sys.exit(1)
print("PHASE 1 VERIFY PASSED (0 errors, %d warnings)" % len(warns))

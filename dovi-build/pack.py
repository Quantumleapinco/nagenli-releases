# Packs one build of dovi_tool: a zip with the program and dovi_tool's licence (LICENSE.txt), the same bytes for the
# same program (fixed dates, fixed order).
#
#   python pack.py PROGRAM LICENSE OUT.zip
import os
import sys
import zipfile

exe, lic, out = sys.argv[1:4]
os.makedirs(os.path.dirname(out), exist_ok=True)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for name, path, mode in ((os.path.basename(exe), exe, 0o755), ("LICENSE.txt", lic, 0o644)):
        info = zipfile.ZipInfo(name, date_time=(2026, 9, 10, 0, 0, 0))
        info.external_attr = (0o100000 | mode) << 16
        info.compress_type = zipfile.ZIP_DEFLATED
        with open(path, "rb") as f:
            z.writestr(info, f.read())
print(out, os.path.getsize(out))

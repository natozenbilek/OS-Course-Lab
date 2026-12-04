#!/usr/bin/env python3
"""usage: kernel-sans-ramdisk.py <dir A> <dir B>

Each dir holds LabN.kernel.img and LabN.ramdisk.cpio copied out of a build.
For every lab, finds the ramdisk archive inside kernel.img and compares the
two kernel images with that region cut out."""
import hashlib
import pathlib
import sys

a, b = (pathlib.Path(p) for p in sys.argv[1:3])
for lab in (1, 2, 3, 4, 5, 6):
    if not all((d / f"Lab{lab}.kernel.img").exists() for d in (a, b)):
        print(f"Lab{lab}: kernel.img missing in " + ", ".join(str(d) for d in (a, b) if not (d / f"Lab{lab}.kernel.img").exists()))
        continue
    parts = []
    for d in (a, b):
        img = (d / f"Lab{lab}.kernel.img").read_bytes()
        cpio_path = d / f"Lab{lab}.ramdisk.cpio"
        if cpio_path.exists():
            cpio = cpio_path.read_bytes()
            off = img.find(cpio)
            if off < 0:
                parts.append(("ramdisk not embedded as one block, whole image",
                              hashlib.sha256(img).hexdigest()))
                continue
            rest = img[:off] + img[off + len(cpio):]
            parts.append((f"ramdisk at {off:#x}, {len(cpio)} bytes", hashlib.sha256(rest).hexdigest()))
        else:
            parts.append(("no ramdisk", hashlib.sha256(img).hexdigest()))
    same = parts[0][1] is not None and parts[0][1] == parts[1][1]
    print(f"Lab{lab}: A {parts[0][0]}; B {parts[1][0]}; rest of kernel.img "
          + ("identical" if same else "DIFFERENT"))

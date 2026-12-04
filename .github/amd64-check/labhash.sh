#!/usr/bin/env bash
# usage (inside a container): labhash.sh <OS-Labs copy> <out dir>
# Builds the starter code of Labs 1-6 once (make build, Lab 6: make), prints
# the SHA-256 of each build/kernel.img, and copies kernel.img and the ramdisk
# archive to <out dir>/imgs so that two images can be compared.
root=$1; out=$2; mkdir -p "$out/imgs"
for lab in 1 2 3 4 5 6; do
    cd "$root/Lab$lab" || continue
    target=build; [ "$lab" = 6 ] && target=
    s=$(date +%s)
    make $target > "$out/lab$lab-build.log" 2>&1; rc=$?
    secs=$(( $(date +%s) - s ))
    h=$(sha256sum build/kernel.img 2>/dev/null | cut -c1-64)
    echo "Lab$lab rc=$rc secs=$secs kernel.img ${h:-missing}"
    grep -m1 -E "Patches failed!|couldn't open temporary file|chmod: cannot access" "$out/lab$lab-build.log" | cut -c1-120
    cp build/kernel.img "$out/imgs/Lab$lab.kernel.img" 2>/dev/null
    cpio=$(find . -name ramdisk.cpio -newer Makefile -size +0 2>/dev/null | head -1)
    [ -n "$cpio" ] && cp "$cpio" "$out/imgs/Lab$lab.ramdisk.cpio"
done

#!/usr/bin/env bash
# usage: grade-recheck.sh <image>
# On the arm64 runner, make grade of Labs 1-4 stopped with a UnicodeDecodeError
# in Scripts/expect.py. This runs the starter-code grade of Labs 1-4 twice as
# is, saves the raw serial output of Lab 1 with the bytes that are not UTF-8,
# and grades once more in a copy where expect.py decodes with
# codec_errors="replace" (the copy only; nothing in the repository changes).
set -u
img=$1
here=$(cd "$(dirname "$0")" && pwd)
out=$GITHUB_WORKSPACE/results/recheck; mkdir -p "$out"
work=/tmp/w-recheck; rm -rf "$work"; mkdir -p "$work"
cp -a "$GITHUB_WORKSPACE/OS-Labs" "$work/OS-Labs"
dr() { docker run --rm --user "$(id -u):$(id -g)" -v "$work/OS-Labs:/work/OS-Labs" \
         -v "$here:/s:ro" -v "$out:/out" "$img" bash -c "$1"; }
{
  echo "## recheck ($img) on $(uname -m)"
  dr 'bash /s/labgrade.sh /work/OS-Labs as-is-1 /out/as-is-1 1 2 3 4'
  dr 'bash /s/labgrade.sh /work/OS-Labs as-is-2 /out/as-is-2 1 2 3 4'
  dr 'cd /work/OS-Labs/Lab1 && make build > /dev/null 2>&1; timeout 15 make qemu < /dev/null > /out/lab1-qemu-raw.bin 2>&1; echo "Lab1 make qemu rc=$?"'
  python3 - "$out/lab1-qemu-raw.bin" <<'PY'
import sys
b = open(sys.argv[1], "rb").read()
bad = []
i = 0
while i < len(b):
    try:
        b[i:].decode("utf-8")
        break
    except UnicodeDecodeError as e:
        bad.append(i + e.start)
        i = i + e.start + 1
print(f"Lab1 raw serial output: {len(b)} bytes, {len(bad)} not valid UTF-8")
for p in bad[:5]:
    print(f"  offset {p}: {b[max(0,p-40):p+8]!r}")
PY
  sed -i 's/encoding="utf-8"/encoding="utf-8", codec_errors="replace"/' "$work/OS-Labs/Scripts/expect.py"
  grep -n 'codec_errors' "$work/OS-Labs/Scripts/expect.py"
  dr 'bash /s/labgrade.sh /work/OS-Labs replace /out/replace 1 2 3 4'
} 2>&1 | tee "$out/summary.txt"

#!/usr/bin/env bash
# usage: run-labs.sh <image> <label>
# Copies OS-Labs to a fresh folder, mounts it at /work/OS-Labs (the path used
# on the Mac, so kernel images can be compared byte for byte) and runs Lab 0,
# the Lab 1-6 builds and the starter-code make grade of Labs 1-5.
set -u
img=$1; label=$2
here=$(cd "$(dirname "$0")" && pwd)
out=$GITHUB_WORKSPACE/results/$label; mkdir -p "$out"
work=/tmp/w-$label; rm -rf "$work"; mkdir -p "$work"
cp -a "$GITHUB_WORKSPACE/OS-Labs" "$work/OS-Labs"
dr() { docker run --rm --user "$(id -u):$(id -g)" -v "$work/OS-Labs:/work/OS-Labs" \
         -v "$here:/s:ro" -v "$out:/out" "$img" bash -c "$1"; }
{
  echo "## $label ($img) on $(uname -m)"
  dr 'cd /work/OS-Labs/Lab0 && echo 7 > student-number.txt && make bomb > /out/lab0.log 2>&1; echo "Lab0 make bomb rc=$?"'
  dr 'bash /s/labhash.sh /work/OS-Labs /out'
  dr "bash /s/labgrade.sh /work/OS-Labs $label /out 1 2 3 4 5"
} 2>&1 | tee "$out/summary.txt"

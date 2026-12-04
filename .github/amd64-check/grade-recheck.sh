#!/usr/bin/env bash
# usage: grade-recheck.sh <image>
# On the arm64 runner, make grade of Labs 1-4 printed "Score: 1/100".
# Suspected cause: the qemu-grade target runs Scripts/change_serial, an x86-64
# binary, which cannot run on an arm64 host without x86 emulation (binfmt).
# This shows the host's binfmt entries, runs change_serial directly, grades
# Labs 1-5 as they are, then installs Ubuntu's qemu-user-static on the host
# (which registers x86-64 emulation) and grades again. Nothing in the
# repository is changed.
set -u
img=$1
here=$(cd "$(dirname "$0")" && pwd)
out=$GITHUB_WORKSPACE/results/recheck2; mkdir -p "$out"
work=/tmp/w-recheck2; rm -rf "$work"; mkdir -p "$work"
cp -a "$GITHUB_WORKSPACE/OS-Labs" "$work/OS-Labs"
dr() { docker run --rm --user "$(id -u):$(id -g)" -v "$work/OS-Labs:/work/OS-Labs" \
         -v "$here:/s:ro" -v "$out:/out" "$img" bash -c "$1"; }
{
  echo "## recheck2 ($img) on $(uname -m)"
  echo "host binfmt entries: $(ls /proc/sys/fs/binfmt_misc/ | tr '\n' ' ')"
  file "$work/OS-Labs/Scripts/change_serial"
  dr 'cd /work/OS-Labs/Lab1 && make build > /dev/null 2>&1
      ../Scripts/change_serial build/kernel.img TESTSERIAL01; echo "change_serial, run directly: rc=$?"
      sh -c "../Scripts/change_serial build/kernel.img TESTSERIAL01" > /out/change-serial-sh.txt 2>&1; echo "change_serial via sh (as make runs it): rc=$?"
      echo "  first output bytes:"; head -c 200 /out/change-serial-sh.txt | od -An -c | head -4'
  dr 'bash /s/labgrade.sh /work/OS-Labs no-x86-emulation /out/no-emu 1 2 3 4 5'
  sudo apt-get -qq update > /dev/null && sudo apt-get -qq install -y qemu-user-static > /dev/null 2>&1
  echo "after installing qemu-user-static: host binfmt entries: $(ls /proc/sys/fs/binfmt_misc/ | tr '\n' ' ')"
  dr 'cd /work/OS-Labs/Lab1 && ../Scripts/change_serial build/kernel.img TESTSERIAL01; echo "change_serial, run directly: rc=$?"'
  dr 'bash /s/labgrade.sh /work/OS-Labs x86-emulation /out/emu 1 2 3 4 5'
} 2>&1 | tee "$out/summary.txt"

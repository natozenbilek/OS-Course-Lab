#!/usr/bin/env bash
# usage (inside a container): labgrade.sh <OS-Labs copy> <label> <log dir> [labs...]
# Runs `make grade` under a pty for the starter code of each lab (default 2-5)
# and prints the time and the score line; full output goes to <log dir>.
root=$1; label=$2; logs=$3; shift 3; labs=${*:-2 3 4 5}
mkdir -p "$logs"
strip() { sed 's/\x1b\[[0-9;]*m//g; s/\r//g'; }
echo "## $label | $(uname -m) | $(qemu-system-aarch64 --version | head -1) | fs=$(stat -f -c %T "$root")"
for lab in $labs; do
    cd "$root/Lab$lab" || continue
    s=$(date +%s)
    script -qec "make grade" /dev/null | strip > "$logs/lab$lab-grade.txt"
    secs=$(( $(date +%s) - s ))
    score=$(grep -E "Score:" "$logs/lab$lab-grade.txt" | tail -1)
    tests=$(grep -cE "^.*(OK|FAIL|GOOD|BAD|\[[0-9]+/[0-9]+\])" "$logs/lab$lab-grade.txt")
    echo "Lab$lab make grade secs=$secs | ${score:-no score line} | lines with a test result: $tests"
done

#!/bin/bash
# Runs both commands shown in the external drive guide with a real exFAT drive E:, exactly as the page shows them.
set -euo pipefail
d="$HOME/Videos"
mkdir -p "$d/Trip [2019]/empty folder"
head -c 30000000 /dev/urandom > "$d/film.mp4"
head -c 5000000 /dev/urandom > "$d/Trip [2019]/don't delete (1).mov"
printf 'hidden' > "$d/Trip [2019]/hidden.txt"; attrib.exe +h "$(cygpath -w "$d/Trip [2019]/hidden.txt")"
: > "$d/empty.txt"
rm -f "$d/desktop.ini"
[ ! -e /e ] || { echo "E: is taken on this machine"; exit 1; }
disk=$(cygpath -w "$RUNNER_TEMP")\\usb.vhdx
cat > /tmp/disk.txt <<D
create vdisk file="$disk" maximum=2000 type=expandable
select vdisk file="$disk"
attach vdisk
create partition primary
format fs=exfat label=Backup quick
assign letter=E
D
diskpart.exe //s "$(cygpath -w /tmp/disk.txt)"
sums() { (cd "$d" && find . -type f -exec md5sum {} + | sort); }
before=$(sums)
run() {
  python3 - "$1" "$2" > /tmp/cmd.ps1 <<'P'
import html, re, sys
print(html.unescape(re.search(r'<pre id="%s">(.*?)</pre>' % sys.argv[2], open(sys.argv[1], encoding="utf-8").read(), re.S).group(1)))
P
  { powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w /tmp/cmd.ps1)" 2>&1 || true; } | tr -d '\r' | tee "/tmp/$2.txt"
}
last() { tail -1 /tmp/command-check.txt; }
run "$1" command-copy
run "$1" command-check
[ "$(last)" = '4 files checked, 0 with a problem' ] || { echo "The check should pass after copying"; exit 1; }
# One copy damaged without changing its size or date, one gone
printf 'X' | dd of=/e/Videos/film.mp4 bs=1 seek=29999990 conv=notrunc 2> /dev/null
touch -r "$d/film.mp4" /e/Videos/film.mp4
rm "/e/Videos/Trip [2019]/don't delete (1).mov"
run "$1" command-check
[ "$(last)" = '4 files checked, 2 with a problem' ] || { echo "The check should find both"; exit 1; }
grep -qF 'Different: E:\Videos\film.mp4' /tmp/command-check.txt
grep -qF "Missing: E:\\Videos\\Trip [2019]\\don't delete (1).mov" /tmp/command-check.txt
# Deleting the damaged copy and copying again repairs both, as the page says
rm /e/Videos/film.mp4
run "$1" command-copy
run "$1" command-check
[ "$(last)" = '4 files checked, 0 with a problem' ] || { echo "Copying again should repair both"; exit 1; }
# And a third time copies nothing
run "$1" command-copy
grep -qE 'Files : +4 +0 +4' /tmp/command-copy.txt || { echo "Files already there should be skipped"; exit 1; }
[ "$before" = "$(sums)" ] || { echo "Originals changed"; exit 1; }
echo "Both commands in $1 work"

#!/bin/bash
# Runs the command shown in the duplicate files guide on made up files, exactly as the page shows it.
set -euo pipefail
d="$HOME/Downloads"
mkdir -p "$d/sub folder"
printf 'same picture' > "$d/holiday.jpg"
cp "$d/holiday.jpg" "$d/sub folder/IMG [2041] (1).jpg"
printf 'same length A' > "$d/invoice.pdf"
printf 'same length B' > "$d/sub folder/invoice.pdf"
printf 'three' > "$d/a.txt"; cp "$d/a.txt" "$d/a copy.txt"; cp "$d/a.txt" "$d/don't.txt"
: > "$d/empty1"; : > "$d/empty2"
before=$(find "$d" -type f | sort)
python3 - "$1" > /tmp/out.txt.cmd <<'P'
import html, re, sys
print(html.unescape(re.search(r'<pre id="command">(.*?)</pre>', open(sys.argv[1], encoding="utf-8").read(), re.S).group(1)))
P
case "$1" in
  *mac*) zsh /tmp/out.txt.cmd | tee /tmp/out.txt ;;
  *) d=$(cygpath -w "$d"); mv /tmp/out.txt.cmd /tmp/cmd.ps1
     powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w /tmp/cmd.ps1)" | tr -d '\r' | tee /tmp/out.txt ;;
esac
for name in 'holiday.jpg' 'IMG [2041] (1).jpg' 'a.txt' 'a copy.txt' "don't.txt"; do
  grep -qF "$name" /tmp/out.txt || { echo "Missing: $name"; exit 1; }
done
if grep -qE 'invoice|empty' /tmp/out.txt; then echo "Listed a file that has no copy"; exit 1; fi
[ "$(grep -c . /tmp/out.txt)" = 5 ] || { echo "Expected 5 lines"; exit 1; }
[ "$before" = "$(find "$HOME/Downloads" -type f | sort)" ] || { echo "Files changed"; exit 1; }
echo "The command in $1 works"

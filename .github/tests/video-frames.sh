#!/bin/bash
# Runs the frames guide's own line on made up folders in this test machine's home folder.
set -euo pipefail
page="$1"
if [ "${RUNNER_OS:-}" = Windows ]; then id=command-windows; home="$(cygpath "$USERPROFILE")"; else id=command-mac; home="$HOME"; fi
python3 - "$page" "$id" > /tmp/cmd.ps1 <<'P'
import html, re, sys
print(html.unescape(re.search(r'<pre id="%s">(.*?)</pre>' % sys.argv[2], open(sys.argv[1], encoding="utf-8").read(), re.S).group(1)))
P
make() { mkdir -p "$home/$1"; for n in $(seq 1 "$2"); do printf 'x' > "$home/$1/$(printf "$3" "$n")"; done; }
make "frames test/my reel/frames" 130 '%05d.png'
make "frames test/clip" 110 'scene1_%04d.JPG'
make "frames test/few" 99 '%05d.png'
make "frames test/text" 120 '%05d.txt'
if [ "$id" = command-windows ]; then
  result="$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w /tmp/cmd.ps1)" | tr -d '\r' | tr '\\' '/')"
else
  make "Library/frames test" 130 '%05d.png'
  make "Pictures/Test.photoslibrary/originals" 130 '%05d.png'
  result="$(bash /tmp/cmd.ps1)"
fi
echo "$result"
grep -Eq '130.*/frames test/my reel/frames$' <<< "$result"
grep -Eq '110.*/frames test/clip$' <<< "$result"
if grep -Eq 'frames test/(few|text)|Library/frames test|photoslibrary' <<< "$result"; then echo 'Listed a folder it should leave out'; exit 1; fi
echo "The line in $page works"

#!/bin/bash
# Runs both commands shown in the large files guide on made up files, exactly as the page shows them.
set -euo pipefail
d="$HOME/Videos/big test [1]"
mkdir -p "$d" "$HOME/Small stuff"
make() { fsutil.exe file createnew "$(cygpath -w "$1")" "$2" > /dev/null; }
make "$d/film.mp4" 6442450944
make "$d/trip (2).mov" 5905580032
make "$d/hidden.bin" 5368709120
attrib.exe +h "$(cygpath -w "$d/hidden.bin")"
printf 'tiny' > "$HOME/Small stuff/tiny note.txt"
list() { find "$d" "$HOME/Small stuff" -type f | sort; }
before=$(list)
run() {
  python3 - "$1" "$2" > /tmp/cmd.ps1 <<'P'
import html, re, sys
print(html.unescape(re.search(r'<pre id="%s">(.*?)</pre>' % sys.argv[2], open(sys.argv[1], encoding="utf-8").read(), re.S).group(1)))
P
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w /tmp/cmd.ps1)" | tr -d '\r' | tee "/tmp/$2.txt"
}
run "$1" command
[ "$(grep -c . /tmp/command.txt)" = 25 ] || { echo "Expected 25 files"; exit 1; }
[ "$(grep -F 'big test [1]' /tmp/command.txt | sed 's/  *C:.*\\/ /; s/^ *//')" = $'6.00 GB film.mp4\n5.50 GB trip (2).mov\n5.00 GB hidden.bin' ] || { echo "Wrong files, sizes or order"; exit 1; }
if grep -q 'tiny note' /tmp/command.txt; then echo "Listed a tiny file"; exit 1; fi
run "$1" command-folders
grep -qE '^ *16\.50 GB .*\\Videos$' /tmp/command-folders.txt || { echo "Wrong folder total"; exit 1; }
grep -qE '^ *0\.00 GB .*\\Small stuff$' /tmp/command-folders.txt || { echo "Small folder missing"; exit 1; }
if grep -q "Local Settings" /tmp/command-folders.txt; then echo "Counted AppData twice through an old link"; exit 1; fi
grep -q "AppData" /tmp/command-folders.txt || { echo "AppData missing"; exit 1; }
[ "$before" = "$(list)" ] || { echo "Files changed"; exit 1; }
echo "Both commands in $1 work"

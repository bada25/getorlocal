#!/bin/bash
# Runs both commands shown in the Downloads guide on made up files, exactly as the page shows them.
set -euo pipefail
d="$HOME/Downloads"
mkdir -p "$d/sub [1]"
make() { fsutil.exe file createnew "$(cygpath -w "$1")" "$2" > /dev/null; }
make "$d/setup.exe" 1073741824
make "$d/sub [1]/setup (1).exe" 1073741824
make "$d/photos.zip" 3221225472
make "$d/no ending" 536870912
powershell.exe -NoProfile -Command 'foreach ($f in "setup.exe", "photos.zip") { (Get-Item "$HOME\Downloads\$f").CreationTime = (Get-Date).AddDays(-100) }; (Get-Item "$HOME\Downloads\no ending").CreationTime = (Get-Date).AddDays(-80)'
before=$(find "$d" -type f | sort)
run() {
  python3 - "$1" "$2" > /tmp/cmd.ps1 <<'P'
import html, re, sys
print(html.unescape(re.search(r'<pre id="%s">(.*?)</pre>' % sys.argv[2], open(sys.argv[1], encoding="utf-8").read(), re.S).group(1)))
P
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w /tmp/cmd.ps1)" | tr -d '\r' | tee "/tmp/$2.txt"
}
run "$1" command-kinds
[ "$(sed 's/  */ /g; s/^ //; s/ $//' /tmp/command-kinds.txt)" = $'3.00 GB 1 files .zip\n2.00 GB 2 files .exe\n0.50 GB 1 files' ] || { echo "Wrong totals"; exit 1; }
run "$1" command-old
[ "$(sed -E 's/^ *//; s/  [0-9]{4}-[0-9]{2}-[0-9]{2}  C:.*\\/ /' /tmp/command-old.txt)" = $'3.00 GB photos.zip\n1.00 GB setup.exe' ] || { echo "Wrong old files"; exit 1; }
[ "$before" = "$(find "$d" -type f | sort)" ] || { echo "Files changed"; exit 1; }
# A folder that isn't there gives an error, not an empty list
sed -i 's/Downloads/Moved away/' /tmp/cmd.ps1
{ powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w /tmp/cmd.ps1)" 2>&1 < /dev/null || true; } | grep -q 'Cannot find path' || { echo "A missing folder should say so"; exit 1; }
echo "Both commands in $1 work"

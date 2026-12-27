#!/bin/bash
# Runs the command shown in the temporary files guide on made up files, exactly as the page shows it.
set -euo pipefail
local=$(cygpath -u "$LOCALAPPDATA")
# The folder PowerShell will see as TEMP
temp="$local/Temp"; export TEMP="$LOCALAPPDATA\\Temp" TMP="$LOCALAPPDATA\\Temp"
python3 - "$1" > /tmp/cmd.ps1 <<'P'
import html, re, sys
print(html.unescape(re.search(r'<pre id="command">(.*?)</pre>', open(sys.argv[1], encoding="utf-8").read(), re.S).group(1)))
P
run() { timeout 180 powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w /tmp/cmd.ps1)" 2>&1 < /dev/null | tr -d '\r' | tee "/tmp/$1.txt"; echo; }
size() { grep -F "GB  $2" "/tmp/$1.txt" | tr -d ',' | awk '{print $1}'; }
# Windows.old and Chrome's folder may be missing here. A missing folder must not make it search the whole drive
run before
[ "$(grep -c ' GB  ' /tmp/before.txt)" = 8 ] && [ "$(grep -c . /tmp/before.txt)" = 8 ] || { echo "Expected 8 rows and no errors"; exit 1; }
make() { mkdir -p "$(dirname "$1")"; fsutil.exe file createnew "$(cygpath -w "$1")" "$2"; }
G=268435456 # 0.25 GB
bin='/c/$Recycle.Bin/orlocal test'
make "$temp/orlocal test/a.tmp" $G
make "/c/Windows/Temp/orlocal test/a.tmp" $((2 * G))
make "/c/Windows/SoftwareDistribution/Download/orlocal test/a.cab" $((3 * G))
make "/c/Windows.old/Windows/a.dll" $((4 * G))
make "$local/CrashDumps/app.exe.1.dmp" $((5 * G))
make "$local/Google/Chrome/User Data/Profile 1/Cache/Cache_Data/f_1" $((6 * G))
make "$local/Microsoft/Edge/User Data/Default/Cache/Cache_Data/f_1" $((7 * G))
make "$bin/a.bin" $((8 * G))
run after
n=1
for name in "Your Temp folder" "Windows Temp folder" "Windows Update downloads" "Old version of Windows" "App crash files" "Chrome cache" "Edge cache" "Recycle Bin"; do
  awk -v a="$(size after "$name")" -v b="$(size before "$name")" -v n=$n 'BEGIN { d = a - b - n / 4; exit !(d > -0.05 && d < 0.05) }' || { echo "$name should have grown by $n times 0.25 GB"; exit 1; }
  n=$((n + 1))
done
for f in "$temp/orlocal test/a.tmp" "/c/Windows/Temp/orlocal test/a.tmp" "$bin/a.bin"; do [ -f "$f" ] || { echo "It deleted $f"; exit 1; }; done
echo "The command in $1 works"

#!/bin/bash
# Tests both tools on a real Mac with made-up files in a temporary home folder.
# Your own files are not touched. Test files that get "cleared" land in your Trash.
# The parts that change the whole Mac (options 2, 4 and 6) run only on GitHub's test machines.
cd "$(dirname "$0")/.." || exit 1
S="$PWD/boostyourmac/scripts"; REAL="$HOME"; W="$(mktemp -d /tmp/boosttest.XXXXXX)"; H="$W/home"; FAIL=0
ok() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; FAIL=1; fi; }
big() { mkdir -p "$(dirname "$1")"; head -c "$2" /dev/zero > "$1"; [ -z "$3" ] || touch -t "$(date -v-"$3"d +%Y%m%d%H%M)" "$1"; }
clean() { printf "$1" | HOME="$H" /bin/bash "$S/boost-clean.command" > "$W/out" 2>&1; }
M=70000000

echo "== $(sw_vers -productName) $(sw_vers -productVersion), $(uname -m), bash $(/bin/bash -c 'echo $BASH_VERSION')"
/bin/bash -n "$S/boost-check.command" && /bin/bash -n "$S/boost-clean.command" || FAIL=1

echo; echo "== Boost Clean, cache"
C="$H/Library/Caches"; A="$H/Library/Application Support"
big "$C/SomeApp/data" $M; big "$C/com.apple.Thing/data" $M; big "$C/JetBrains/IDE/LocalHistory/changes" $M
big "$C/pypoetry/virtualenvs/env/data" $M; big "$C/Google/AndroidStudio2026/LocalHistory/changes" $M; big "$C/Google/Chrome/Default/Cache/data" $M
big "$A/ChatApp/Cache/Cache_Data/data" $M; big "$A/ChatApp/Local Storage/keep" 1000; big "$H/Documents/keep.txt" 1000; ln -s "$H/Documents" "$C/link"
clean '1\n\n\n';            ok "Return goes back and changes nothing" '[ -f "$C/SomeApp/data" ]'
ok "lists normal cache" 'grep -q SomeApp "$W/out" && grep -q ChatApp "$W/out" && grep -q Chrome "$W/out"'
ok "never offers Apple, JetBrains, Poetry or Android Studio folders" '! grep -qE "com.apple|JetBrains|pypoetry|Android" "$W/out"'
clean '1\n1 2 3\nno\n\n';   ok "anything but yes changes nothing" '[ -f "$C/SomeApp/data" ] && [ -f "$A/ChatApp/Cache/Cache_Data/data" ]'
clean '1\nabc * 99 0\n\n';  ok "wrong input changes nothing" '[ -f "$C/SomeApp/data" ] && grep -q "Nothing chosen" "$W/out"'
clean '1\n1,2 3 3\nyes\n\n'
if [ -x /usr/bin/trash ]; then
  ok "clears what was chosen" '[ ! -e "$C/SomeApp/data" ] && [ ! -e "$A/ChatApp/Cache/Cache_Data" ]'
else ok "older macOS: refuses instead of deleting" '[ -f "$C/SomeApp/data" ] && grep -q "macOS 15" "$W/out"'; fi
ok "keeps app data, documents and protected folders" '[ -f "$A/ChatApp/Local Storage/keep" ] && [ -f "$H/Documents/keep.txt" ] && [ -f "$C/JetBrains/IDE/LocalHistory/changes" ] && [ -f "$C/pypoetry/virtualenvs/env/data" ] && [ -f "$C/Google/AndroidStudio2026/LocalHistory/changes" ] && [ -f "$C/com.apple.Thing/data" ]'

echo; echo "== Boost Clean, old Claude Code chats"
P="$H/.claude/projects/-Users-me-Desktop-Game"; u() { echo "0000000$1-1111-2222-3333-444444444444"; }
big "$P/$(u 1).jsonl" $M 60; big "$P/$(u 1)/subagents/a.jsonl" 1000 60; big "$P/$(u 2).jsonl" $M 3; big "$P/memory/MEMORY.md" 1000 90; big "$P/$(u 3)/tool-results/a.txt" $M 60; big "$P/other.jsonl" 1000 90
clean '5\n\n1\nno\n\n';     ok "anything but yes keeps every chat" '[ -f "$P/$(u 1).jsonl" ]'
clean '5\n\nall\nyes\n\n'
if [ -x /usr/bin/trash ]; then ok "clears chats older than 30 days" '[ ! -e "$P/$(u 1).jsonl" ] && [ ! -e "$P/$(u 1)" ] && [ ! -e "$P/$(u 3)" ]'; fi
ok "keeps new chats, saved notes and other files" '[ -f "$P/$(u 2).jsonl" ] && [ -f "$P/memory/MEMORY.md" ] && [ -f "$P/other.jsonl" ]'
printf '1\n\n' | HOME="$H" sudo -n -E /bin/bash "$S/boost-clean.command" > "$W/out" 2>&1; grep -q "a password is required" "$W/out" || ok "refuses to run with sudo" 'grep -q "not with sudo" "$W/out"'

if [ -n "$GITHUB_ACTIONS" ]; then
  echo; echo "== Boost Clean, the parts that change the Mac (test machine only)"
  B="$(xcrun simctl list devices 2>/dev/null | grep -c '(Shutdown)')"
  printf '2\nyes\n4\nyes\n6\nyes\n\n' | /bin/bash "$S/boost-clean.command" > "$W/out" 2>&1; sed 's/^/      /' "$W/out"
  ok "simulators are gone (there were $B)" '[ "$(xcrun simctl list devices 2>/dev/null | grep -c "(Shutdown)")" -eq 0 ]'
fi

echo; echo "== Boost Check"
mkdir -p "$W/tool"; cp "$S/boost-check.command" "$W/tool/"; T0=$(date +%s)
HOME="$REAL" /bin/bash "$W/tool/boost-check.command" > "$W/out" 2>"$W/err"; echo "took $(( $(date +%s) - T0 )) seconds"
R="$(ls "$W/tool/Reports/"*.txt 2>/dev/null | head -1)"
ok "writes a complete report" '[ -n "$R" ] && [ "$(tail -1 "$R")" = "END OF REPORT" ]'
for x in "This Mac" "Storage" "Cache and temporary files" "AI and developer files" "Duplicate files" "Battery and heat" "Memory" "Processor" "Stuck or crashing" "macOS updates" "App updates" "Apps you may not use" "Left by removed apps" "Login and background items" "Network" "Safety settings"; do ok "has the part: $x" 'grep -qxF "## $x" "$R"'; done
ok "the app check worked" '! grep -q "App check failed" "$R"'
ok "no empty lists" '! grep -A1 -E ":$" "$R" | grep -q "^$"'
ok "reads the free space" 'grep -qE "^Free percent \(Finder\): [0-9]+%" "$R"'
echo; echo "Messages while it ran:"; sort "$W/err" | uniq -c | head -20
[ -n "$GITHUB_ACTIONS" ] && { echo; echo "::group::The report"; cat "$R"; echo "::endgroup::"; }

rm -rf "$W"; echo; [ "$FAIL" -eq 0 ] && echo "ALL GOOD" || echo "SOMETHING FAILED"; exit $FAIL

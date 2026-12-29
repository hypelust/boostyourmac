#!/bin/bash
# Boost Clean: clears cache and runs small fixes, only the ones you pick. Version 2.6
# Cache and old chats go to the Trash, so you can still get them back until you empty it. Simulators are removed for good.
# It never touches documents, photos, app data, passwords or anything made by Apple.

export LC_ALL=en_US.UTF-8 PATH="/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
[ "$(id -u)" -ne 0 ] || { echo "  Run this as yourself, not with sudo. Nothing was changed."; exit 1; }
case "$HOME" in /*/*) :;; *) echo "  Your home folder could not be found. Nothing was changed."; exit 1;; esac
[ -d "$HOME/Library" ] || { echo "  This only works on a Mac. Nothing was changed."; exit 1; }
C="$HOME/Library/Caches"; A="$HOME/Library/Application Support"
TRASH=/usr/bin/trash
gb() { awk -v k="$1" 'BEGIN{ if(k>=1048576) printf "%.1f GB",k/1048576; else printf "%.0f MB",k/1024 }'; }
size() { du -skx "$1" 2>/dev/null | awk 'END{print $1+0}'; }
line() { echo "  ------------------------------------------------------------"; }

# Some apps keep things in the cache folder that are not cache: undo history (JetBrains, Android Studio),
# project environments (Poetry) and test browsers (Playwright, Cypress). Those are never offered.
# Only these places may ever be cleared. Anything else is refused, whatever the list says.
allowed() {
  [ -d "$1" ] && [ ! -L "$1" ] || return 1
  case "$1" in *..*) return 1;; esac
  case "$1" in
    "$C"/com.apple.*|"$C"/CloudKit*|"$C"/GeoServices*|"$C"/FamilyCircle*) return 1;;
    "$C"/JetBrains*|"$C"/Google/AndroidStudio*|"$C"/pypoetry*|"$C"/ms-playwright*|"$C"/Cypress*) return 1;;
    "$C"/Google) return 1;;
    "$C"/?*) return 0;;
    "$HOME/.npm/_cacache"|"$HOME/Library/Developer/Xcode/DerivedData") return 0;;
    "$A"/*/Cache|"$A"/*/"Code Cache"|"$A"/*/GPUCache|"$A"/*/CachedData|"$A"/*/"Service Worker/CacheStorage") return 0;;
  esac; return 1; }

# Is the app that owns this cache open?
is_open() {
  local n="$1" x; case "$n" in "Homebrew"|"npm downloads") return 1;; esac
  ps -axo comm= > "$T/ps"; grep -qiF "/$n.app/" "$T/ps" && return 0
  case "$n" in Chrome) x="Google Chrome";; Codex|com.openai*) x="ChatGPT";; Code) x="Visual Studio Code";; "Code - Insiders") x="Visual Studio Code - Insiders";;
    BraveSoftware) x="Brave Browser";; "Xcode build files") x="Xcode";; Mozilla) x="Firefox";; *) x="";; esac
  [ -n "$x" ] && grep -qiF "/$x.app/" "$T/ps" && return 0
  case "$n" in *.*.*) lsappinfo find "bundleid=$n" 2>/dev/null | grep -q ASN && return 0;; esac; return 1; }

# Turns "1 3 4" or "1,3,4" into the chosen lines of the list
choose() { local x w; IFS=', ' read -r -a w <<< "$1"; : > "$T/go0"
  for x in "${w[@]}"; do case "$x" in '') continue;; *[!0-9]*|0*) echo "  Skipped \"$x\", not a number from the list."; continue;; esac
    sed -n "${x}p" "$T/list" >> "$T/go0"; done; awk '!s[$0]++' "$T/go0" > "$T/go"; }

clear_cache() {
  [ -x "$TRASH" ] || { echo "  This needs macOS 15 or newer to move things to the Trash safely. Nothing was changed."; return; }
  echo; echo "  Measuring cache, one moment..."
  local T; T="$(mktemp -d /tmp/boostclean.XXXXXX)"; : > "$T/raw"
  local d k c a
  for d in "$C"/* "$C"/Google/* "$HOME/.npm/_cacache" "$HOME/Library/Developer/Xcode/DerivedData"; do
    allowed "$d" || continue; k="$(size "$d")"; [ "$k" -gt 51200 ] || continue
    case "$d" in "$HOME/.npm/_cacache") n="npm downloads";; */DerivedData) n="Xcode build files";; *) n="$(basename "$d")";; esac
    printf '%s\t%s\t%s\n' "$k" "$n" "$d" >> "$T/raw"; done
  for a in "$A"/*; do [ -d "$a" ] || continue
    for c in "Cache" "Code Cache" "GPUCache" "CachedData" "Service Worker/CacheStorage"; do
      allowed "$a/$c" || continue; k="$(size "$a/$c")"; [ "$k" -gt 51200 ] || continue
      printf '%s\t%s\t%s\n' "$k" "$(basename "$a")" "$a/$c" >> "$T/raw"; done; done
  sort -rn "$T/raw" | head -25 > "$T/list"
  if [ ! -s "$T/list" ]; then echo "  No cache over 50 MB. Nothing to clear."; rm -rf "$T"; return; fi
  echo; local i=0 n p
  while IFS=$'\t' read -r k n p; do i=$((i+1)); printf '  %2d. %-9s %-26s %s\n' "$i" "$(gb "$k")" "$n" "$(is_open "$n" && echo '(open now, close it first)')"; done < "$T/list"
  echo; echo "  Apps rebuild their cache, so this space comes back only for a while."
  echo "  Type the numbers to clear, like: 1 3 4   Or just press Return to go back."
  printf '  > '; local pick; read -r pick; [ -n "$pick" ] || { rm -rf "$T"; return; }
  choose "$pick"
  [ -s "$T/go" ] || { echo "  Nothing chosen. Nothing was changed."; rm -rf "$T"; return; }
  echo; echo "  These will move to the Trash:"; while IFS=$'\t' read -r k n p; do echo "   - $n ($(gb "$k")): ~${p#$HOME}"; done < "$T/go"
  printf '  Type yes to go ahead: '; local ok; read -r ok; [ "$ok" = "yes" ] || { echo "  Stopped. Nothing was changed."; rm -rf "$T"; return; }
  local freed=0 before after
  while IFS=$'\t' read -r k n p <&3; do
    allowed "$p" || { echo "  Refused: $p"; continue; }
    if is_open "$n"; then echo "  Skipped $n because it is open. Close it and run this again."; continue; fi
    before="$(size "$p")"; find "$p" -mindepth 1 -maxdepth 1 -print0 2>/dev/null | xargs -0 -n 40 "$TRASH" 2>/dev/null
    after="$(size "$p")"; [ "$after" -lt "$before" ] || { echo "  $n: nothing was moved, macOS may have blocked it."; continue; }
    freed=$((freed+before-after)); echo "  $n: moved $(gb $((before-after)))"; done 3< "$T/go"
  echo; echo "  Done. $(gb "$freed") moved to the Trash. Your disk gets the space when you empty the Trash."
  rm -rf "$T"; }

# Claude Code chats: only files named by a session ID inside ~/.claude/projects may be moved. Notes in "memory" never match.
P="$HOME/.claude/projects"
chat_ok() { [ ! -L "$1" ] && [ -e "$1" ] && printf '%s' "${1#$P/}" | grep -qE '^[^/]+/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(\.jsonl)?$'; }
kb() { [ -s "$1" ] || { echo 0; return; }; tr '\n' '\0' < "$1" | xargs -0 du -skx 2>/dev/null | awk '{s+=$1}END{print s+0}'; }
clear_chats() {
  [ -x "$TRASH" ] || { echo "  This needs macOS 15 or newer to move things to the Trash safely. Nothing was changed."; return; }
  [ -d "$P" ] || { echo "  There are no Claude Code chats on this Mac."; return; }
  echo; echo "  Clears old Claude Code chat history. Your project files and Claude's saved notes (memory) stay."
  echo "  What you lose: you can't reopen or continue those old chats."
  printf '  Keep the chats of the last how many days? Press Return for 30: '; local days; read -r days; [ -n "$days" ] || days=30
  case "$days" in *[!0-9]*|0*|?????*) echo "  Type a number from 1 to 9999. Nothing was changed."; return;; esac
  echo "  Measuring, this can take a minute..."
  local T; T="$(mktemp -d /tmp/boostclean.XXXXXX)"; local d f b k n i=0 all ok; : > "$T/raw"
  for d in "$P"/*/; do d="${d%/}"; [ -L "$d" ] && continue; i=$((i+1)); : > "$T/f$i"
    for f in "$d"/*.jsonl; do chat_ok "$f" || continue; [ -n "$(find "$f" -mtime +"$days" 2>/dev/null)" ] || continue
      b="${f%.jsonl}"; [ -d "$b" ] && [ -n "$(find "$b" -type f -mtime -"$((days+1))" 2>/dev/null | head -1)" ] && continue
      echo "$f" >> "$T/f$i"; chat_ok "$b" && echo "$b" >> "$T/f$i"; done
    for b in "$d"/*/; do b="${b%/}"; chat_ok "$b" || continue; [ -e "$b.jsonl" ] && continue
      [ -z "$(find "$b" -type f -mtime -"$((days+1))" 2>/dev/null | head -1)" ] && echo "$b" >> "$T/f$i"; done
    k="$(kb "$T/f$i")"; [ "$k" -gt 10240 ] || continue
    printf '%s\t%s\t%s\t%s\n' "$k" "$(size "$d")" "$i" "$(basename "$d" | sed -E 's/^-Users-[^-]+-(Desktop-)?-*//')" >> "$T/raw"; done
  sort -rn "$T/raw" > "$T/list"
  if [ ! -s "$T/list" ]; then echo "  No chats older than $days days. Nothing to clear."; rm -rf "$T"; return; fi
  echo; i=0; while IFS=$'\t' read -r k all n b; do i=$((i+1)); printf '  %2d. %-9s of %-9s %s\n' "$i" "$(gb "$k")" "$(gb "$all")" "$b"; done < "$T/list"
  echo; echo "  Type the numbers to clear, like: 1 3   Or type all. Or press Return to go back."
  printf '  > '; local pick; read -r pick; [ -n "$pick" ] || { rm -rf "$T"; return; }
  if [ "$pick" = "all" ]; then cat "$T/list" > "$T/go"; else choose "$pick"; fi
  [ -s "$T/go" ] || { echo "  Nothing chosen. Nothing was changed."; rm -rf "$T"; return; }
  echo; echo "  Chats older than $days days will move to the Trash:"; while IFS=$'\t' read -r k all n b; do echo "   - $b ($(gb "$k"))"; done < "$T/go"
  printf '  Type yes to go ahead: '; read -r ok; [ "$ok" = "yes" ] || { echo "  Stopped. Nothing was changed."; rm -rf "$T"; return; }
  local total=0 left
  while IFS=$'\t' read -r k all n b <&3; do : > "$T/mv"; while IFS= read -r f; do chat_ok "$f" && echo "$f" >> "$T/mv"; done < "$T/f$n"
    tr '\n' '\0' < "$T/mv" | xargs -0 -n 40 "$TRASH" 2>/dev/null; left="$(kb "$T/mv")"
    [ "$left" -lt "$k" ] || { echo "  $b: nothing was moved, macOS may have blocked it."; continue; }
    total=$((total+k-left)); echo "  $b: moved $(gb $((k-left)))"; done 3< "$T/go"
  echo; echo "  Done. $(gb "$total") moved to the Trash. Your disk gets the space when you empty the Trash."
  rm -rf "$T"; }

sims() {
  # asking for simctl without Xcode would pop up an installer, so look for Xcode first
  local X=/Applications/Xcode.app/Contents/Developer; [ -d "$X" ] || X="$(xcode-select -p 2>/dev/null)"
  case "$X" in *.app/Contents/Developer) export DEVELOPER_DIR="$X";; *) echo "  Xcode is not installed, so there is nothing to do here."; return;; esac
  xcrun simctl help >/dev/null 2>&1 || { echo "  Xcode's simulator tool was not found, so there is nothing to do here."; return; }
  local S="$HOME/Library/Developer/CoreSimulator/Devices"
  echo; echo "  Removes every iPhone and iPad simulator (now $(gb "$(size "$S")")) and the simulator systems Xcode downloaded."
  echo "  This does NOT go to the Trash and can't be undone. Test apps and data inside the simulators go too."
  echo "  Your own app projects and Xcode stay. If you need a simulator again, Xcode downloads it."
  confirm || { echo "  Stopped. Nothing was changed."; return; }
  xcrun simctl shutdown all >/dev/null 2>&1; echo "  Removing the simulators..."
  xcrun simctl delete all || { echo "  Xcode could not remove them. Close Xcode and the Simulator app, then try again."; return; }
  echo "  Removing the simulator systems..."; xcrun simctl runtime delete all || echo "  Some simulator systems could not be removed. You can remove them in Xcode > Settings > Components."
  echo "  Finished. Simulators now use $(gb "$(size "$S")"). macOS can take a few minutes to give all the space back."; }

confirm() { printf '  Type yes to go ahead: '; local a; read -r a; [ "$a" = "yes" ]; }
need_pw() { echo "  macOS will ask for your Mac password. You type it yourself, and nothing shows while you type."; }

while :; do
  echo; line; echo "  BOOST CLEAN. Nothing happens until you pick."; line
  echo "   1. Clear cache"
  echo "   2. Websites won't open or are slow to start (clears the address memory)"
  echo "   3. Spotlight can't find things (rebuilds the search index)"
  echo "   4. Shrink local Time Machine snapshots"
  echo "   5. Old Claude Code chats (keeps your files and saved notes)"
  echo "   6. Remove iPhone simulators (for people who don't test iPhone apps)"
  echo "   Or press Return to quit."
  printf '  > '; read -r m || break
  case "$m" in
    1) clear_cache;;
    2) echo "  Clears saved website addresses. Safe, takes a second."; need_pw; confirm && sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder && echo "  Done.";;
    3) echo "  Your Mac may be slower for an hour or more while it rebuilds. Do this only if search is broken."; need_pw; confirm && sudo mdutil -E / && echo "  Started. It works by itself in the background.";;
    4) n="$(tmutil listlocalsnapshots / 2>/dev/null | grep -c com.apple)"; if [ "$n" -eq 0 ]; then echo "  There are no local snapshots, so there is nothing to shrink."; else echo "  $n snapshots found. Backups on your backup disk are not touched. You can't go back to these snapshots afterwards."; need_pw; confirm && sudo tmutil thinlocalsnapshots / 21474836480 4 && echo "  Done."; fi;;
    5) clear_chats;;
    6) sims;;
    "") break;;
    *) echo "  Type a number from 1 to 6.";;
  esac
done
echo; echo "  Finished. You can close this window."

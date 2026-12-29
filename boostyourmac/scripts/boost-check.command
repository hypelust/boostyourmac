#!/bin/bash
# Boost Check: reads the health of this Mac and writes a report. Version 2.7
# It only looks. It never deletes, moves, installs, updates or changes a setting.
# Double-click it, wait about 4 minutes, then ask Claude to read the report.

[ "$(uname)" = Darwin ] || { echo "  This only works on a Mac."; exit 1; }
[ "$(id -u)" -ne 0 ] || { echo "  Run this as yourself, not with sudo."; exit 1; }
cd "$(dirname "$0")" || exit 1
HERE="$PWD"
export LC_ALL=en_US.UTF-8 PATH="/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
STAMP="$(date '+%Y-%m-%d %H%M')"
mkdir -p "$HERE/Reports"
TMP="$(mktemp -d /tmp/maccheck.XXXXXX)"
OUT="$TMP/report.txt"
trap 'rm -rf "$TMP"; [ -z "$READY" ] || [ -s "$F" ] || echo "NOT FINISHED. This check was stopped or could not be saved here." >&8' EXIT
# The report file is opened now and filled at the end. macOS or an antivirus can refuse to open a new file later,
# after the check has read thousands of files, but a file that is already open stays open.
F="$HERE/Reports/Mac report $STAMP.txt"; [ -e "$F" ] && F="$HERE/Reports/Mac report $STAMP $(date +%S).txt"
READY=""; { : > "$F"; } 2>/dev/null && { exec 8>> "$F"; } 2>/dev/null && READY=1
renice -n 10 -p $$ >/dev/null 2>&1   # runs at low priority, so the Mac stays quick while it checks
: > "$OUT"

say()  { printf '  %s\n' "$*"; }
sec()  { printf '\n## %s\n' "$*" >> "$OUT"; say "Checking: $*"; }
put()  { printf '%s\n' "$*" >> "$OUT"; }
# lim SECONDS command...  stops a slow command so the check never hangs
lim()  { local t=$1; shift; "$@" & local p=$!; ( sleep "$t"; kill "$p" ) >/dev/null 2>&1 & local w=$!
         wait "$p" 2>/dev/null; local r=$?; kill "$w" >/dev/null 2>&1; wait "$w" 2>/dev/null; return $r; }
gb()   { awk -v k="$1" 'BEGIN{ if(k=="") print "not readable"; else if(k>=1048576) printf "%.1f GB\n",k/1048576; else printf "%.0f MB\n",k/1024 }'; }
DI=(-I '*.photoslibrary'); du -sk -I x "$TMP" >/dev/null 2>&1 || DI=()   # older macOS can't skip by name
sizek(){ lim "${2:-40}" du -skx "${DI[@]}" "$1" 2>/dev/null | awk 'END{print $1}'; }

or0()  { local t; t="$(cat)"; if [ -n "$(printf '%s' "$t" | tr -d '[:space:]')" ]; then printf '%s\n' "$t"; else printf '%s\n' "$1"; fi; }
# real name of a process that hides behind a generic name
real() { local n="$1" p="$2" x; case "$n" in
           CoreSecurity) echo "Bitdefender (CoreSecurity)"; return;;
           Superhuman*) [ -d "/Applications/Superhuman Go.app" ] || { echo "$n (part of Grammarly)"; return; };;
           com.apple.WebKit.*) x="$(lsappinfo info -only name "$p" 2>/dev/null | sed -n 's/.*="\(.*\)".*/\1/p')"; case "$x" in Superhuman*) [ -d "/Applications/Superhuman Go.app" ] || x="$x (part of Grammarly)";; esac; [ -n "$x" ] && { echo "$x"; return; };; esac; echo "$n"; }

clear 2>/dev/null
echo; echo "  BOOST CHECK (read only, nothing is changed)"; echo
echo "  If macOS asks whether Terminal may look in a folder or use System Events, click Allow."; echo
[ -n "$READY" ] || { echo "  Your Mac won't let Terminal save in this folder. The check still runs, and the report will be saved in your home folder."
  echo "  To fix it for next time: System Settings > Privacy & Security > Files & Folders > Terminal > turn on Desktop Folder."; echo; }

put "BOOST CHECK REPORT"
put "Script version: 2.7"
put "Made: $(date '+%A %d %B %Y, %H:%M')"

# ------------------------------------------------------------------ This Mac
sec "This Mac"
put "Model: $(sysctl -n hw.model)"
put "Chip: $(sysctl -n machdep.cpu.brand_string)"
put "Cores: $(sysctl -n hw.ncpu)"
put "Memory: $(( $(sysctl -n hw.memsize) / 1073741824 )) GB"
put "macOS: $(sw_vers -productVersion) ($(sw_vers -buildVersion))"
put "Running since: $(sysctl -n kern.boottime | sed 's/.*} //')"
put "Uptime and load: $(uptime | sed 's/^ *//')"

# ------------------------------------------------------------------ Storage
sec "Storage"
cat > "$TMP/disk.js" <<'JS'
ObjC.import('Foundation');
function run(){ const g=n=>(n/1e9).toFixed(1)+' GB';
  const u=$.NSURL.fileURLWithPath('/System/Volumes/Data');
  const r=ObjC.deepUnwrap(u.resourceValuesForKeysError($(['NSURLVolumeTotalCapacityKey','NSURLVolumeAvailableCapacityKey','NSURLVolumeAvailableCapacityForImportantUsageKey']),null));
  const t=r.NSURLVolumeTotalCapacityKey,a=r.NSURLVolumeAvailableCapacityKey,i=r.NSURLVolumeAvailableCapacityForImportantUsageKey;
  return 'Total: '+g(t)+'\nFree right now: '+g(a)+'\nFree as Finder counts it (includes space macOS can clear by itself): '+g(i)+'\nFree percent (Finder): '+Math.round(i/t*100)+'%'; }
JS
lim 15 osascript -l JavaScript "$TMP/disk.js" >> "$OUT" 2>/dev/null || df -h /System/Volumes/Data >> "$OUT"
put "Drive health (SMART): $(diskutil info disk0 2>/dev/null | awk -F': *' '/SMART/{print $2}')"
put "Local Time Machine snapshots: $(tmutil listlocalsnapshots / 2>/dev/null | grep -c 'com.apple')"

put ""; put "Folder sizes (biggest first):"
: > "$TMP/sizes"
for d in "$HOME"/* "$HOME"/.[a-z]*; do
  [ -d "$d" ] || continue
  case "$(basename "$d")" in Library|.Trash|Pictures|Music) continue;; esac
  k="$(sizek "$d" 45)"; [ -n "$k" ] && printf '%s\t%s\n' "$k" "~/$(basename "$d")" >> "$TMP/sizes"
done
for d in "Library/Caches" "Library/Developer" "Library/Application Support" "Library/Logs"; do
  [ -d "$HOME/$d" ] || continue
  k="$(sizek "$HOME/$d" 90)"; [ -n "$k" ] && printf '%s\t%s\n' "$k" "~/$d" >> "$TMP/sizes"
done
k="$(sizek /Applications 60)"; [ -n "$k" ] && printf '%s\t%s\n' "$k" "/Applications" >> "$TMP/sizes"
sort -rn "$TMP/sizes" | head -18 | while IFS=$'\t' read -r k n; do put "- $n: $(gb "$k")"; done
put ""; put "What is inside the biggest ones:"
sort -rn "$TMP/sizes" | awk -F'\t' '$1>4194304' | head -6 | while IFS=$'\t' read -r k n; do
  d="${n/#\~/$HOME}"; put "$n"; dep=2; [ "$n" = "/Applications" ] && dep=1
  lim 90 du -kx -d "$dep" "${DI[@]}" "$d" 2>/dev/null | sort -rn | awk -F'\t' -v d="$d" '$2!=d' | head -10 | while IFS=$'\t' read -r a b; do put "   - ${b#"$d"/}: $(gb "$a")"; done
done
put "Not measured, because macOS protects them: Pictures, Music, Mail, iPhone backups"
T="$(sizek "$HOME/.Trash" 20)"; if ls "$HOME/.Trash" >/dev/null 2>&1; then put "Trash: $(gb "$T")"; else put "Trash: not readable without Full Disk Access"; fi

put ""; put "Files over 1 GB (biggest first, with the date last opened):"
lim 40 mdfind -onlyin "$HOME" 'kMDItemFSSize > 1000000000' 2>/dev/null | while IFS= read -r f; do
  [ -f "$f" ] || continue
  printf '%s\t%s\n' "$(stat -f %z "$f" 2>/dev/null)" "$f"; done | sort -rn | head -20 > "$TMP/big"
while IFS=$'\t' read -r b f; do
  u="$(mdls -raw -name kMDItemLastUsedDate "$f" 2>/dev/null | cut -c1-10)"; [ "$u" = "(null)" ] && u="never"
  put "- $(gb $((b/1024))) | opened: $u | ${f/#$HOME/~}"; done < "$TMP/big"
[ -s "$TMP/big" ] || put "- none found"

put ""
find "$HOME/Downloads" -mindepth 1 -maxdepth 1 -mtime +90 -print0 2>/dev/null > "$TMP/old"
N="$(tr -cd '\0' < "$TMP/old" | wc -c | tr -d ' ')"
K=0; [ "$N" -gt 0 ] && K="$(xargs -0 du -sk < "$TMP/old" 2>/dev/null | awk '{s+=$1}END{print s+0}')"
put "Downloads older than 90 days: $N items, $(gb "$K")"
put "Unfinished downloads (.crdownload, .part, .download): $(find "$HOME/Downloads" -maxdepth 2 \( -name '*.crdownload' -o -name '*.part' -o -name '*.download' \) 2>/dev/null | wc -l | tr -d ' ')"
put "Screenshots on the Desktop: $(find "$HOME/Desktop" -maxdepth 1 -iname 'screenshot*' 2>/dev/null | wc -l | tr -d ' ')"
put "macOS installers in Applications: $(find /Applications -maxdepth 1 -name 'Install macOS*' 2>/dev/null | sed 's#.*/##' | paste -sd, - | or0 none)"
put "Folders of deleted users: $(ls '/Users/Deleted Users' 2>/dev/null | paste -sd, - | or0 none)"
B="$HOME/Library/Application Support/MobileSync/Backup"; if ls "$B" >/dev/null 2>&1; then put "iPhone and iPad backups on this Mac: $(ls "$B" | wc -l | tr -d ' '), $(gb "$(sizek "$B" 60)")"; else put "iPhone and iPad backups on this Mac: none, or not readable without Full Disk Access"; fi
# lists files of the given kinds in the personal folders: total first, then the biggest
kinds() { local t="$1" m="$2"; shift 2; lim 60 find "$HOME/Desktop" "$HOME/Documents" "$HOME/Downloads" "$HOME/Movies" "$HOME/Library/iTunes" -type f \( "$@" \) -not -path '*/node_modules/*' -not -path '*/.git/*' -print0 2>/dev/null > "$TMP/kinds"
  : > "$TMP/kinds2"; while IFS= read -r -d '' f; do printf '%s\t%s\n' "$(stat -f %z "$f" 2>/dev/null)" "$f"; done < "$TMP/kinds" | sort -rn > "$TMP/kinds2"
  put "$t: $(awk -F'\t' '{n++;s+=$1}END{printf "%d, %.1f GB",n,s/1e9}' "$TMP/kinds2")"
  head -"$m" "$TMP/kinds2" | while IFS=$'\t' read -r b f; do put "- $(gb $((b/1024))) | ${f/#$HOME/~}"; done; }
kinds "Installers you may still have (.dmg, .pkg, .xip, iPhone updates)" 10 -iname '*.dmg' -o -iname '*.pkg' -o -iname '*.mpkg' -o -iname '*.xip' -o -iname '*.ipsw'
kinds "Other disk images (.img, .iso and similar), NOT junk: one can be the only copy of a memory card, disc or old drive" 6 -iname '*.img' -o -iname '*.iso' -o -iname '*.cdr' -o -iname '*.toast' -o -iname '*.sparseimage'

# ------------------------------------------------------------------ Cache
sec "Cache and temporary files"
: > "$TMP/cache"
add() { local k; [ -d "$1" ] || return 0; k="$(sizek "$1" 40)"; [ -n "$k" ] && [ "$k" -gt 20480 ] && printf '%s\t%s\n' "$k" "$2" >> "$TMP/${3:-cache}"; return 0; }
show() { sort -rn "$TMP/$1" 2>/dev/null | head -"$2" | while IFS=$'\t' read -r k n; do put "- $n: $(gb "$k")"; done; [ -s "$TMP/$1" ] || put "- none over 20 MB"; }
for d in "$HOME/Library/Caches"/*; do case "$(basename "$d")" in com.apple.*|CloudKit|GeoServices|FamilyCircle) continue;; esac; add "$d" "~/Library/Caches/$(basename "$d")"; done
add "$HOME/.npm/_cacache" "~/.npm/_cacache"; add "$HOME/.cache" "~/.cache"; add "$HOME/Library/Logs" "~/Library/Logs"
add "$HOME/Library/Developer/Xcode/DerivedData" "~/Library/Developer/Xcode/DerivedData"; add "$HOME/Library/Developer/CoreSimulator/Caches" "~/Library/Developer/CoreSimulator/Caches"
for a in "$HOME/Library/Application Support"/*; do [ -d "$a" ] || continue; t=0
  for c in "Cache" "Code Cache" "GPUCache" "CachedData" "Service Worker/CacheStorage"; do [ -d "$a/$c" ] && { k="$(sizek "$a/$c" 15)"; t=$((t+${k:-0})); }; done
  [ "$t" -gt 20480 ] && printf '%s\t%s\n' "$t" "~/Library/Application Support/$(basename "$a") (its cache folders only)" >> "$TMP/cache"; done
put "Total found: $(gb "$(awk '{s+=$1}END{print s+0}' "$TMP/cache")")"
sort -rn "$TMP/cache" | head -20 | while IFS=$'\t' read -r k n; do put "- $n: $(gb "$k")"; done
put "Note: apps rebuild their cache as you use them, so clearing it frees space only for a while"

# ------------------------------------------------------------------ AI and developer clutter
sec "AI and developer files"
: > "$TMP/ai"; A="$HOME/Library/Application Support"
add "$HOME/.claude/projects" "~/.claude/projects (Claude Code chat history, its memory folders hold saved notes)" ai
add "$A/Claude/vm_bundles" "Claude app workspace (~/Library/Application Support/Claude/vm_bundles)" ai
add "$HOME/.codex" "~/.codex (Codex)" ai; add "$HOME/.cursor" "~/.cursor (Cursor)" ai; add "$HOME/.ollama/models" "~/.ollama/models (AI models)" ai
add "$HOME/.lmstudio" "~/.lmstudio (AI models)" ai; add "$HOME/.cache/huggingface" "~/.cache/huggingface (AI models)" ai; add "$HOME/.cache/whisper" "~/.cache/whisper (AI models)" ai
add "$A/Google/Chrome/OptGuideOnDeviceModel" "Chrome's built-in AI model" ai
show ai 12
put ""; put "Developer files:"; : > "$TMP/dev"; D="$HOME/Library/Developer"
add "$D/Xcode/DerivedData" "Xcode build files (DerivedData), safe to clear" dev; add "$D/Xcode/Archives" "Xcode archives, needed to re-check released apps" dev
add "$D/Xcode/iOS DeviceSupport" "Xcode support files for connected iPhones" dev; add "$D/CoreSimulator/Devices" "iPhone simulators" dev; add "/Library/Developer/CoreSimulator" "iPhone simulator systems (shared)" dev
add "$HOME/.rustup" "~/.rustup (Rust)" dev; add "$HOME/.nvm" "~/.nvm (Node versions)" dev; add "$HOME/.npm" "~/.npm" dev; add "$HOME/.gradle" "~/.gradle" dev; add "$HOME/.android" "~/.android" dev
show dev 12
lim 60 find "$HOME/Desktop" "$HOME/Documents" "$HOME/Sites" -type d -name node_modules -prune -print0 2>/dev/null > "$TMP/nm"
c="$(tr -cd '\0' < "$TMP/nm" | wc -c | tr -d ' ')"; k=0; [ "$c" -gt 0 ] && k="$(xargs -0 du -sk < "$TMP/nm" 2>/dev/null | awk '{s+=$1}END{print s+0}')"
put "- node_modules folders inside your projects: $c, $(gb "$k") (come back with npm install)"
put ""; put "Damaged settings files (an app that keeps misbehaving may be one of these):"
find "$HOME/Library/Preferences" -maxdepth 1 -name '*.plist' -size +0 -exec plutil -lint -s {} + 2>&1 | grep -v ': OK$' | grep -vi 'permission' | grep '\.plist' | sed 's#.*/Preferences/#- #' | cut -c1-160 | head -15 | or0 "- none" >> "$OUT"

# ------------------------------------------------------------------ Duplicates
sec "Duplicate files"
# files that are only in iCloud take no space here, so they are skipped: reading them would download them
lim 120 find "$HOME/Desktop" "$HOME/Documents" "$HOME/Downloads" "$HOME/Movies" -type f -size +20M -not -path '*library/*' -not -path '*/.git/*' -not -path '*/node_modules/*' -print0 2>/dev/null \
 | xargs -0 stat -f '%b|%z|%N' 2>/dev/null | awk -F'|' '$1*512>=$2/2{sub(/^[0-9]+\|/,"");print}' | sort -t'|' -k1,1nr > "$TMP/sz"
awk '{split($0,a,"|");c[a[1]]++;l[NR]=$0}END{for(i=1;i<=NR;i++){split(l[i],a,"|");if(c[a[1]]>1)print l[i]}}' "$TMP/sz" | head -400 | while IFS= read -r x; do
  z="${x%%|*}"; f="${x#*|}"; h="$({ head -c 4194304 "$f"; tail -c 1048576 "$f"; } 2>/dev/null | md5 -q)"; printf '%s|%s|%s\n' "$z" "$h" "$f"; done > "$TMP/hs"
awk -v H="$HOME" '{split($0,a,"|");k=a[1]"|"a[2];f=substr($0,length(k)+2);sub(H,"~",f);if(!(k in n))o[++q]=k;n[k]++;p[k]=p[k]"\n     "f}
 END{for(i=1;i<=q;i++){k=o[i];if(n[k]<2)continue;split(k,a,"|");w+=a[1]*(n[k]-1);if(++g<=12)t=t sprintf("- %.0f MB each, %d copies:%s\n",a[1]/1048576,n[k],p[k])}
 printf "Groups of likely duplicates over 20 MB: %d, extra copies take %.1f GB\n%s",g+0,w/1073741824,t}' "$TMP/hs" >> "$OUT"
put "Note: compared by size plus the first 4 MB and last 1 MB, so check a pair before removing one"

# ------------------------------------------------------------------ Cloud
sec "Cloud storage"
put "iCloud space left: $(lim 15 brctl quota 2>/dev/null | awk '{for(i=1;i<=NF;i++)if($i~/^[0-9]+$/){printf "%.1f GB\n",$i/1e9;exit}}' | or0 "not readable")"
put "Cloud folders on this Mac: $(ls "$HOME/Library/CloudStorage" 2>/dev/null | paste -sd, - | or0 none)"

# ------------------------------------------------------------------ Battery
sec "Battery and heat"
lim 25 system_profiler SPPowerDataType 2>/dev/null | awk -F': *' '/Cycle Count|Condition|Maximum Capacity|State of Charge|Charging:|Wattage/{gsub(/^ +/,"",$1); print $1": "$2}' | or0 "No battery in this Mac, or not readable" >> "$OUT"
put "Batteries of connected devices: $(lim 20 system_profiler SPBluetoothDataType 2>/dev/null | awk '/^ +[^:]+:$/{n=$0;gsub(/^ +|:$/,"",n)} /Battery Level/{v=$0;sub(/.*: */,"",v);printf "%s%s %s",(x++?", ":""),n,v}' | or0 "none found")"
put "Heat limits right now: $(pmset -g therm 2>/dev/null | grep -v '^Note' | tr '\n' ' ' | or0 none)"

# ------------------------------------------------------------------ Memory
sec "Memory"
put "$(lim 10 memory_pressure -Q 2>/dev/null | grep -i 'percentage')"
put "Swap: $(sysctl -n vm.swapusage)"
put "Compressed memory: $(vm_stat | awk '/page size of/{p=$8} /occupied by compressor/{gsub(/\./,"",$5); printf "%.1f GB", $5*p/1073741824}')"
put ""; put "Apps using the most memory (approximate):"
APPNAME='function nm(c,  a){ if(match(c,/[^\/]+\.app\//)){a=substr(c,RSTART,RLENGTH-5);return a} sub(/.*\//,"",c); return c }'
ps -axo rss=,comm= | awk "$APPNAME"'{r=$1;$1="";sub(/^ +/,"");m[nm($0)]+=r;n[nm($0)]++}END{for(i in m)printf "%d\t%s\t%d\n",m[i],i,n[i]}' | sort -rn | head -12 | while IFS=$'\t' read -r k n c; do put "- $(real "$n" 0): $(gb "$k") ($c processes)"; done

# ------------------------------------------------------------------ Processor
sec "Processor"
ps -axo pid=,time=,comm= > "$TMP/a"; sleep 10; ps -axo pid=,time=,comm= > "$TMP/b"
TSEC='function sc(t,  a,n,i,s){ n=split(t,a,/[:-]/); s=0; for(i=1;i<=n;i++) s=s*60+a[i]; return s }'
put "Average use over 10 seconds (100% = one full core):"
awk "$APPNAME $TSEC"'NR==FNR{t[$1]=sc($2);next}{p=$1;s=sc($2);$1="";$2="";sub(/^ +/,"");if(p in t){d=(s-t[p])*10;if(d>0)u[nm($0)]+=d}}END{for(i in u)printf "%.1f\t%s\n",u[i],i}' "$TMP/a" "$TMP/b" | sort -rn | head -12 | while IFS=$'\t' read -r c n; do put "- $(real "$n" 0): $c%"; done
put ""; put "Heaviest over their whole running time (finds background apps that work hard while you are not looking):"
ps -axo pid=,time=,etime=,comm= | awk "$APPNAME"'
 function sc(t,  a,n,i,s){n=split(t,a,/:/);s=0;for(i=1;i<=n;i++)s=s*60+a[i];return s}
 function el(t,  d,a){d=0;if(split(t,a,"-")==2){d=a[1]*86400;t=a[2]}return d+sc(t)}
 {c=sc($2);e=el($3);p=$1;$1="";$2="";$3="";sub(/^ +/,""); if(e>300&&c>60) printf "%.1f\t%s\t%d\t%.1f\t%s\n",c/e*100,nm($0),c/60,e/3600,p}' | sort -rn | head -12 > "$TMP/long"
while IFS=$'\t' read -r r n m h p; do put "- $(real "$n" "$p") (PID $p): average $r%, $m minutes of processor time in $h hours"; done < "$TMP/long"
[ -s "$TMP/long" ] || put "- none"

put ""; put "Using the most energy right now (higher drains the battery faster):"
lim 25 top -l 2 -s 3 -n 10 -o power -stats command,power 2>/dev/null | awk '/^COMMAND/{n++;next} n==2&&NF>1{p=$NF;$NF="";sub(/ +$/,"");if(p+0>0)print "- "$0": "p}' | or0 "- not readable" >> "$OUT"
put ""; put "Browser pages open: Chrome $(ps -axo comm= | grep -c 'Google Chrome.*Helper (.*Renderer)'), Safari $(ps -axo comm= | grep -c 'com.apple.WebKit.WebContent') (approximate, some belong to other apps)"

put ""; put "Browser extensions (each one runs in the pages you open):"
A="$HOME/Library/Application Support"; : > "$TMP/ext"
for p in "Chrome|$A/Google/Chrome" "Edge|$A/Microsoft Edge" "Brave|$A/BraveSoftware/Brave-Browser" "Arc|$A/Arc/User Data" "Vivaldi|$A/Vivaldi" "Chromium|$A/Chromium"; do
  for m in "${p#*|}"/*/Extensions/*/*/manifest.json; do [ -f "$m" ] && printf '%s\t%s\n' "${p%%|*}" "$m" >> "$TMP/ext"; done; done
for m in "$A/Firefox/Profiles"/*/extensions.json; do [ -f "$m" ] && printf 'Firefox\t%s\n' "$m" >> "$TMP/ext"; done
cat > "$TMP/ext.js" <<'JS'
ObjC.import('Foundation');
const read=p=>{const s=$.NSString.stringWithContentsOfFileEncodingError(p,4,null); return s.isNil()?'':s.js;};
const json=p=>{ try{ return JSON.parse(read(p).replace(/^\uFEFF/,'')); }catch(e){ return null; } };
function run(v){ const by={}; const add=(b,n)=>{ if(n) (by[b]=by[b]||new Set()).add(String(n).replace(/\s+/g,' ').trim().slice(0,60)); };
  for(const l of read(v[0]).split('\n').filter(Boolean)){ const i=l.indexOf('\t'),b=l.slice(0,i),f=l.slice(i+1),j=json(f); if(!j) continue;
    if(b==='Firefox'){ for(const a of j.addons||[]) if(a.type==='extension'&&a.location==='app-profile') add(b,((a.defaultLocale||{}).name||a.id)+(a.active?'':' (off)')); continue; }
    if(j.theme) continue; let n=j.name||''; const k=/^__MSG_(.+)__$/.exec(n);
    if(k){ const d=f.replace(/manifest\.json$/,'')+'_locales/'; const m=json(d+(j.default_locale||'en')+'/messages.json')||json(d+'en/messages.json')||{}; const h=Object.keys(m).find(x=>x.toLowerCase()===k[1].toLowerCase()); n=h?m[h].message:f.split('/').slice(-3)[0]; }
    add(b,n); }
  return Object.keys(by).map(b=>'- '+b+' ('+by[b].size+'): '+[...by[b]].sort().join(', ')).join('\n'); }
JS
{ lim 20 osascript -l JavaScript "$TMP/ext.js" "$TMP/ext" 2>/dev/null
  for k in web-extension extension content-blocker; do lim 10 pluginkit -m -p "com.apple.Safari.$k" 2>/dev/null; done | sed 's/^[-+!?= ]*//; s/(.*//' | sort -u | grep . | paste -sd, - | sed 's/,/, /g; s/^/- Safari: /'
} | grep . | or0 "- none found" >> "$OUT"

# ------------------------------------------------------------------ Stuck
sec "Stuck or crashing"
Z="$(ps -axo stat=,pid=,comm= | awk '$1~/^Z/{n++}END{print n+0}')"
put "Dead processes not cleaned up: $Z"
put "Paused or blocked processes:"
ps -axo stat=,pid=,etime=,comm= | awk '$1~/^[TU]/&&!/\/(mds|mds_stores|mdworker|mdworker_shared|PerfPowerServices)$/{print "- "$0}' | head -8 | or0 "- none" >> "$OUT"
put "Crash and freeze reports in the last 14 days, by app:"
find "$HOME/Library/Logs/DiagnosticReports" /Library/Logs/DiagnosticReports -maxdepth 1 -type f -mtime -14 \( -name '*.ips' -o -name '*.crash' -o -name '*.hang' -o -name '*.spin' -o -name '*.diag' \) 2>/dev/null \
 | sed -E 's#.*/##; s/[-_][0-9]{4}-[0-9]{2}-[0-9]{2}.*\.([a-z]+)$/ (\1)/' | sort | uniq -c | sort -rn | head -15 | sed 's/^ */- /' | or0 "- none" >> "$OUT"
put "Note: .ips and .crash are crashes, .hang and .spin are freezes, .diag means it used too much processor or disk"

# ------------------------------------------------------------------ macOS updates
sec "macOS updates"
lim 120 softwareupdate -l 2>&1 | grep -v '^$' | head -20 >> "$OUT"

# ------------------------------------------------------------------ App updates
sec "App updates"
PB=/usr/libexec/PlistBuddy; L="$HOME/Library"; UC="$(getconf DARWIN_USER_CACHE_DIR 2>/dev/null)"
: > "$TMP/apps"
ps -axo rss=,time=,etime=,comm= > "$TMP/ps"
# what macOS has really loaded: an item switched off in System Settings has a startup file but is not in this list
lim 20 launchctl print system 2>/dev/null | awk 'NF>1{print $NF}' > "$TMP/loaded"; SYSOK="$(grep -c '^com\.apple\.' "$TMP/loaded")"
launchctl list 2>/dev/null | awk 'NR>1{print $3}' >> "$TMP/loaded"
loaded() { [ "$SYSOK" -eq 0 ] || grep -qxF "$1" "$TMP/loaded"; }
# everything that starts by itself: label|paths, used to spot unused apps that still work in the background
{ for p in "$L"/LaunchAgents/*.plist /Library/LaunchAgents/*.plist /Library/LaunchDaemons/*.plist; do [ -f "$p" ] || continue
    l="$($PB -c 'Print :Label' "$p" 2>/dev/null)"; loaded "$l" || continue
    echo "$l|$({ $PB -c 'Print :Program' "$p"; $PB -c 'Print :ProgramArguments' "$p"; } 2>/dev/null | sed 's/^ *//' | grep '^/' | paste -sd'|' -)"; done
  launchctl list 2>/dev/null | awk 'NR>1{print $3"|"}'; } | grep -v '^com\.apple\.\|^application\.' > "$TMP/starts"
# newest date on the app's own settings and data, a sign of when it was last used (cache is left out, cleaners touch it)
sign() { [ -n "$1" ] || return; find "$L/Preferences/$1.plist" "$L/Saved Application State/$1.savedState" "$L/HTTPStorages/$1" "$L/WebKit/$1" \
    "$L/Application Support/$1" "$L/Application Support/$2" "$L/Logs/$2" "${UC:-/none/}$1" -maxdepth 1 ! -name .DS_Store -print0 2>/dev/null \
  | xargs -0 stat -f '%Sm' -t %Y-%m-%d 2>/dev/null | sort -r | head -1; }
# 0 = this app starts something by itself, 2 = something from the same maker does, which may belong to another app
behind() { local v; grep -qiF "$1/" "$TMP/starts" && return 0
  [ -n "$2" ] && awk -F'|' -v v="$2" 'BEGIN{v=tolower(v)} {l=tolower($1)} l==v||index(l,v".")==1{f=1} END{exit !f}' "$TMP/starts" && return 0; v="$(printf '%s' "$2" | cut -d. -f1,2)"
  case "$v" in ''|com.microsoft|com.google|com.apple|com.adobe|com.electron|com.github|com.bitdefender|*[!A-Za-z0-9.-]*) v="$2";; esac
  [ -n "$v" ] && awk -F'|' -v v="$v" 'BEGIN{v=tolower(v)} {l=tolower($1)} l==v||index(l,v".")==1{f=1} END{exit !f}' "$TMP/starts" && return 2; return 1; }
find /Applications "$HOME/Applications" -maxdepth 2 -name '*.app' -prune 2>/dev/null | sort | while IFS= read -r a; do
  [ -L "$a" ] && continue   # a shortcut to another app
  i="$a/Contents/Info.plist"; src="other"
  [ -d "$a/Wrapper" ] && { i="$(ls -d "$a"/Wrapper/*.app/Info.plist 2>/dev/null | head -1)"; src="store"; }
  [ -f "$i" ] || continue
  b="$($PB -c 'Print :CFBundleIdentifier' "$i" 2>/dev/null | tr -cd 'A-Za-z0-9._-')"   # used in file names later, so only safe characters
  case "$b" in com.apple.garageband*|com.apple.iMovieApp|com.apple.iWork.*|com.apple.dt.Xcode|com.apple.FinalCut*|com.apple.logic*|com.apple.motionapp|com.apple.Compressor|com.apple.mainstage*|com.apple.Playgrounds*) src="apple";; com.apple.*) continue;; esac
  v="$($PB -c 'Print :CFBundleShortVersionString' "$i" 2>/dev/null)"
  n="$($PB -c 'Print :CFBundleVersion' "$i" 2>/dev/null)"
  f="$($PB -c 'Print :SUFeedURL' "$i" 2>/dev/null)"
  [ -d "$a/Contents/_MASReceipt" ] && [ "$src" != apple ] && src="store"
  [ -n "$v" ] || v="$n"
  nm="$(basename "$a" .app)"; s="$(sign "$b" "$nm")"; run=""; bg=""; box=""; dir="$(dirname "$a")"; case "$dir" in */Applications) dir="";; *) dir="$(basename "$dir")";; esac
  grep -qF " $a/Contents/MacOS/" "$TMP/ps" && run=1; behind "$a" "$b"; case $? in 0) bg=1;; 2) bg=maker;; esac; [ -d "$L/Containers/$b" ] && [ -n "$b" ] && box=1
  d="$(mdls -raw -name kMDItemDateAdded "$a" 2>/dev/null | cut -c1-10)"
  u="$(mdls -raw -name kMDItemLastUsedDate "$a" 2>/dev/null | cut -c1-10)"; [ "$u" = "(null)" ] && u="never"
  k="$(du -skx "$a" 2>/dev/null | awk 'END{print $1}')"
  printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\n' "$(basename "$a")" "$b" "$v" "$n" "$src" "$f" "$u" "$k" "$s" "$run" "$bg" "$box" "$dir" "$d" "$(dirname "${a/#$HOME/~}")" >> "$TMP/apps"
done
say "  asking each app's own update page"
mkdir -p "$TMP/feeds"; c=0
while IFS='|' read -r name b v n src f u k rest; do
  case "$f" in https://*) curl -fsSL -m 12 --max-filesize 8000000 -A 'BoostCheck/2.7' "$f" -o "$TMP/feeds/$b.xml" >/dev/null 2>&1 & c=$((c+1)); [ $((c%8)) -eq 0 ] && wait;; esac
done < "$TMP/apps"; wait
IDS="$(awk -F'|' '$5=="store"{print $2}' "$TMP/apps" | paste -sd, -)"
if [ -n "$IDS" ]; then
  curl -fsS -m 20 "https://itunes.apple.com/lookup?bundleId=$IDS&country=us" -o "$TMP/store1.json" 2>/dev/null
  curl -fsS -m 20 "https://itunes.apple.com/lookup?bundleId=$IDS&country=us&entity=macSoftware" -o "$TMP/store2.json" 2>/dev/null
fi
say "  downloading the public list of app versions"
curl -fsSL --compressed -m 60 https://formulae.brew.sh/api/cask.json -o "$TMP/casks.json" 2>/dev/null
cat > "$TMP/apps.js" <<'JS'
ObjC.import('Foundation');
const read=p=>{const s=$.NSString.stringWithContentsOfFileEncodingError(p,4,null); return s.isNil()?'':s.js;};
//CORE-START
const parts=v=>String(v||'').trim().replace(/^v/i,'').split(/[^0-9A-Za-z]+/).flatMap(x=>x.match(/\d+|[A-Za-z]+/g)||[]);
function cmp(a,b){ const x=parts(a),y=parts(b); for(let i=0;i<Math.max(x.length,y.length);i++){ const p=x[i],q=y[i];
  if(p===undefined) return /^\d+$/.test(q)?(+q===0?0:-1):1; if(q===undefined) return /^\d+$/.test(p)?(+p===0?0:1):-1;
  const n=/^\d+$/.test(p),m=/^\d+$/.test(q); if(n&&m){ if(+p!==+q) return +p>+q?1:-1; } else if(n!==m) return n?1:-1; else if(p!==q) return p>q?1:-1; } return 0; }
function feed(x){ let best=null; for(const it of x.split(/<item[\s>]/i).slice(1)){ if(/<sparkle:channel>/i.test(it)) continue;
  const g=k=>{const m=it.match(new RegExp('<sparkle:'+k+'>\\s*(?:<!\\[CDATA\\[)?\\s*([^<\\]]+)','i'))||it.match(new RegExp('sparkle:'+k+'="([^"]+)"','i')); return m?m[1].trim():'';};
  const o={build:g('version'),short:g('shortVersionString')}; if(!o.build&&!o.short) continue; if(/alpha|beta|rc\d|preview|nightly/i.test(o.short)) continue;
  if(!best||cmp(o.build||o.short,best.build||best.short)>0) best=o; } return best; }
function casks(j){ const m={f:{},n:{},i:{}}; const put=(o,k,v)=>{ k=String(k).toLowerCase(); const w=o[k]; if(!w||(w.token.includes('@')&&!v.token.includes('@'))) o[k]=v; };
  const ids=x=>typeof x==='string'?(/^[A-Za-z][\w-]*(\.[\w-]+)+$/.test(x)?[x]:[]):Array.isArray(x)?x.flatMap(ids):[];
  for(const c of j){ if(c.deprecated||c.disabled) continue; const o={token:c.token,ver:String(c.version).split(',')[0],full:String(c.version),auto:!!c.auto_updates};
    for(const a of c.artifacts||[]){ for(const f of a.app||[]){ const n=typeof f==='string'?f.split('/').pop():(f&&f.target?String(f.target).split('/').pop():''); if(n) put(m.f,n,o); }
      for(const u of [].concat(a.uninstall||[])) for(const id of ids(u.quit).concat(ids(u.signal))) if(!/autoupdate/i.test(id)) put(m.i,id,o); }
    for(const n of c.name||[]) put(m.n,n,o); } return m; }
function storeMap(list){ const m={}; for(const r of list){ const o={v:r.version,mac:r.kind==='mac-software'}; if(!m[r.bundleId]||o.mac) m[r.bundleId]=o; } return m; }
function judge(apps,feeds,store,cm){ const up=[],ok=[],no=[]; const maj=v=>parts(v)[0];
  for(const a of apps){ if(!a.ver){ no.push({a,why:'the app does not state its version'}); continue; }
  if(a.src==='store'){ const s=store[a.id]; if(!s){ no.push({a,why:'App Store app that is no longer listed there'}); continue; }
    const d=cmp(s.v,a.ver); if(d>0&&!s.mac&&maj(s.v)!==maj(a.ver)){ no.push({a,why:'the App Store shows only the iPhone version number, so look in App Store > Updates'}); continue; } (d>0?up:ok).push({a,to:s.v,how:'App Store'}); continue; }
  const f=feeds[a.id]; if(f){ const newer=f.build&&a.build?cmp(f.build,a.build)>0:cmp(f.short||f.build,a.ver)>0; let to=f.short||f.build; if(newer&&f.short&&cmp(f.short,a.ver)===0) to=f.short+' (build '+f.build+')'; (newer?up:ok).push({a,to,how:'the app itself'}); continue; }
  const c=cm.f[a.file.toLowerCase()]||cm.n[a.name.toLowerCase()]||cm.i[String(a.id).toLowerCase()];
  const test=/alpha|beta|preview|nightly|[-.\d]rc[-.\d]/i;
  if(c&&test.test(c.ver)&&!test.test(a.ver)){ no.push({a,why:'only a test version is newer'}); continue; }
  if(c&&c.ver!=='latest'){ const bl=a.build||''; const pa=parts(a.ver); const eq=cmp(c.ver,a.ver)<=0||(pa.length>=3&&String(parts(c.ver).slice(0,pa.length))===String(pa))||bl===c.ver||c.full.split(',').includes(bl)||(bl.includes('.')&&maj(bl)===maj(c.ver)&&cmp(c.ver,bl)<=0);
    (eq?ok:up).push({a,to:c.ver,how:'public version list'+(c.auto?', updates itself when reopened':'')}); continue; }
  no.push({a,why:'no update source found'}); } return {up,ok,no}; }
const day=s=>/^\d{4}-\d\d-\d\d$/.test(s||'')?Date.parse(s):0;
function unused(apps,now){ const old=60*864e5,un=[],hm=[]; let used=0;
  for(const a of apps){ if(/uninstall|url handler/i.test(a.name)) continue; const u=day(a.used),s=day(a.sign),d=day(a.added);
    if(a.run||(u&&now-u<old)){ used++; continue; }
    if(u){ un.push(a); continue; }
    if(a.box||(s&&now-s<old)||(!s&&d&&now-d<old)){ hm.push(a); continue; }
    un.push(a); }
  const z=(p,q)=>q.kb-p.kb; return {un:un.sort(z),hm:hm.sort(z),used}; }
//CORE-END
function run(v){ const d=v[0]; const all=read(d+'/apps').split('\n').filter(Boolean).map(l=>{const p=l.split('|');return{file:p[0],name:p[0].replace(/\.app$/,''),id:p[1],ver:p[2],build:p[3],src:p[4],feed:p[5],used:p[6],kb:+p[7]||0,sign:p[8]||'',run:p[9]==='1',bg:p[10]||'',box:p[11]==='1',dir:p[12]||'',added:p[13]||'',loc:p[14]||''};});
  const apps=all.filter(a=>a.src!=='apple'); const feeds={}; for(const a of apps) if(a.feed){const x=read(d+'/feeds/'+a.id+'.xml'); const f=x&&feed(x); if(f) feeds[a.id]=f;}
  let list=[]; for(const f of ['/store1.json','/store2.json']) try{ list=list.concat(JSON.parse(read(d+f)).results); }catch(e){} const store=storeMap(list);
  let cm={f:{},n:{},i:{}},cl=''; try{ cm=casks(JSON.parse(read(d+'/casks.json'))); }catch(e){ cl='The public version list could not be downloaded, so fewer apps were checked.\n'; }
  const r=judge(apps,feeds,store,cm); const mb=k=>k>=1048576?(k/1048576).toFixed(1)+' GB':Math.round(k/1024)+' MB';
  return 'Apps found (Apple apps left out): '+apps.length+'\n'+cl+'\nUPDATE LIKELY AVAILABLE ('+r.up.length+'):\n'+(r.up.map(x=>'- '+x.a.name+': '+x.a.ver+' -> '+x.to+' | source: '+x.how+' | last opened: '+x.a.used).join('\n')||'- none')+
  '\n\nUP TO DATE ('+r.ok.length+'):\n'+(r.ok.map(x=>x.a.name+' '+x.a.ver).join(', ')||'- none')+'\n\nCOULD NOT CHECK ('+r.no.length+'):\n'+(r.no.map(x=>'- '+x.a.name+' '+x.a.ver+' ('+x.why+')').join('\n')||'- none')+'\n\n'+idle(all,mb); }
function idle(all,mb){ const maker=a=>a.id.split('.').slice(0,2).join('.').toLowerCase();
  for(const a of all) a.bg=a.bg==='1'||(a.bg==='maker'&&!all.some(o=>o.id!==a.id&&maker(o)===maker(a)));
  const x=unused(all,Date.now()); const sum=l=>mb(l.reduce((t,a)=>t+a.kb,0));
  const row=a=>'- '+a.name+': '+mb(a.kb)+' | last opened: '+(day(a.used)?a.used:'no record')+' | own files last changed: '+(a.sign||'none found')+(day(a.added)?' | installed or updated: '+a.added:'')+(a.bg?' | STILL STARTS IN THE BACKGROUND':'')+(a.dir?' | in folder: '+a.dir+(suite.has(a.dir)?', where another app is in use, so it may be a part of that one':''):'');
  const live=day=>day&&Date.now()-Date.parse(day)<60*864e5; const suite=new Set(all.filter(a=>a.dir&&(a.run||a.bg||live(day(a.used)?a.used:''))).map(a=>a.dir));
  const by={}; for(const a of all) if(a.id) (by[a.id]=by[a.id]||[]).push(a); const twice=Object.values(by).filter(l=>l.length>1&&l.every(a=>a.file===l[0].file)&&!/^(org\.python\.|com\.apple\.)/.test(l[0].id));   // Python and Xcode are often kept in several versions on purpose
  const list=l=>{ const b=l.filter(a=>a.kb>=20480||a.bg),t=l.filter(a=>!b.includes(a)); return (b.slice(0,30).map(row).join('\n')||'- none')+(t.length?'\n- small ones, under 20 MB: '+[...new Set(t.map(a=>a.name))].join(', '):''); };
  return (twice.length?'## Apps installed more than once\n'+twice.map(l=>'- '+l[0].name+': '+l.map(a=>a.ver+' in '+a.loc).join(' and ')+' | keep the newest').join('\n')+'\n\n':'')+'## Apps you may not use\nOpen now or opened in the last 60 days: '+x.used+' apps\n\nLIKELY UNUSED, no sign of use for 60 days or more ('+x.un.length+' apps, '+sum(x.un)+'), biggest first:\n'+list(x.un)+
  '\n\nCANNOT TELL, macOS kept no opening date ('+x.hm.length+' apps, '+sum(x.hm)+'), so ask when they last used each:\n'+list(x.hm); }
JS
say "  looking for apps you don't use"
lim 90 osascript -l JavaScript "$TMP/apps.js" "$TMP" >> "$OUT" 2>"$TMP/err" || { put "App check failed: $(head -c 400 "$TMP/err")"; put "Installed apps:"; awk -F'|' '{print "- "$1" "$3" | last opened: "$7}' "$TMP/apps" >> "$OUT"; }

for b in /opt/homebrew/bin/brew /usr/local/bin/brew "$HOME/.homebrew/bin/brew"; do
  [ -x "$b" ] || continue
  put ""; put "Homebrew tools that are behind (from its last refresh):"
  HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1 lim 60 "$b" outdated --verbose 2>/dev/null | head -40 | sed 's/^/- /' | or0 "- none listed" >> "$OUT"; break
done

# ------------------------------------------------------------------ Leftovers
sec "Left by removed apps"
# folders and settings named after an app, whose maker has nothing installed or starting on this Mac
{ awk -F'|' '{print $2}' "$TMP/apps"; awk -F'|' '{print $1}' "$TMP/starts"; } 2>/dev/null | tr 'A-Z' 'a-z' | awk -F. 'NF>1{print $1"."$2}' | sort -u > "$TMP/makers"
[ -d "/Applications/Grammarly Desktop.app" ] && echo com.superhuman >> "$TMP/makers"
for d in "Application Support" Caches HTTPStorages Logs Preferences "Saved Application State" WebKit; do for p in "$HOME/Library/$d"/*; do
  n="${p##*/}"; n="${n%.plist}"; n="${n%.savedState}"; n="${n%.binarycookies}"; printf '%s|%s|%s\n' "$n" "$d" "$p"; done; done 2>/dev/null \
  | awk -F'|' 'NR==FNR{m[$1]=1;next} { l=tolower($1); if(l !~ /^[a-z][a-z]+\.[a-z0-9_-]+\.[a-z0-9._-]+$/ || l ~ /com\.apple/) next; split(l,a,"."); k=a[1]"."a[2]
      if(k in m || k ~ /^(com\.apple|group\.com|org\.sparkle-project|com\.plausiblelabs|com\.crashlytics|io\.sentry|com\.onevcat|org\.cups|org\.python|com\.googlecode)$/) next; print a[1]"."a[2]"."a[3]"|"$2"|"$3 }' "$TMP/makers" - > "$TMP/left"
cut -d'|' -f1 "$TMP/left" | sort -u | head -150 | while IFS= read -r g; do s=0; w=""; y=0
  while IFS='|' read -r _ d p; do k="$(sizek "$p" 15)"; s=$((s+${k:-0})); t="$(stat -f %m "$p" 2>/dev/null)"; [ "${t:-0}" -gt "$y" ] && y=$t; case ", $w," in *", $d,"*) ;; *) w="${w:+$w, }$d";; esac; done < <(awk -F'|' -v g="$g" '$1==g' "$TMP/left")
  printf '%s\t%s\t%s\t%s\n' "$s" "$g" "$y" "$w"; done | sort -rn > "$TMP/left2"
put "Names found: $(grep -c . "$TMP/left2"), together $(gb "$(awk '{s+=$1}END{print s+0}' "$TMP/left2")")"
head -25 "$TMP/left2" | while IFS=$'\t' read -r s g y w; do put "- $g: $([ "$s" -ge 1024 ] && gb "$s" || echo "$s KB") | last changed: $(date -r "$y" +%Y-%m-%d 2>/dev/null) | in: $w"; done
[ -s "$TMP/left2" ] || put "- none"
put "Note: likely, not certain. A name can belong to a part of another app, so look it up first. Small ones do no harm"

# ------------------------------------------------------------------ Background
sec "Login and background items"
ps -axo rss=,time=,etime=,comm= > "$TMP/ps"; : > "$TMP/costs"; : > "$TMP/items"
CALC='function sc(t,  a,n,i,s){n=split(t,a,/:/);s=0;for(i=1;i<=n;i++)s=s*60+a[i];return s}
 function el(t,  d,a){d=0;if(split(t,a,"-")==2){d=a[1]*86400;t=a[2]}return d+sc(t)}'
# what one item costs: memory now, and average processor use since it started (100% = one full core)
cost() { [ -n "$1" ] || { echo "not running now"; return; }; printf '%s\n' "$1" >> "$TMP/costs"
  P="$1" awk "$CALC"'BEGIN{P=ENVIRON["P"]} {r=$1;c=sc($2);e=el($3);$1="";$2="";$3="";sub(/^ +/,""); if($0==P||index($0,P"/")==1){m+=r;t+=c;n++;if(e>x)x=e}}
   END{if(!n)print "not running now"; else printf "RUNNING NOW, %.0f MB, %.1f%% average\n",m/1024,x?t/x*100:0}' "$TMP/ps"; }
put "Open at login:"
lim 40 osascript -e 'set o to ""' -e 'tell application "System Events"' -e 'repeat with i in (get every login item)' -e 'set p to ""' -e 'try' -e 'set p to (path of i) as text' -e 'end try' \
  -e 'set o to o & (name of i) & "|" & p & linefeed' -e 'end repeat' -e 'end tell' -e 'return o' > "$TMP/login" 2>/dev/null; LR=$?
grep '|' "$TMP/login" > "$TMP/login2"; NL="$(grep -c . "$TMP/login2")"
if [ "$LR" -ne 0 ]; then put "- not readable, Terminal was not allowed to use System Events (System Settings > General > Login Items & Extensions shows this list)"; elif [ "$NL" -eq 0 ]; then put "- none"; fi
while IFS='|' read -r n p; do case "$p" in ''|'missing value') put "- $n | its app could not be found, look before removing it"; continue;; esac
  p="${p%/}"; [ -e "$p" ] || { put "- $n | MISSING APP, safe to remove from the list"; continue; }; put "- $n | $(cost "$p") | ${p/#$HOME/~}"; done < "$TMP/login2"
put "Note: System Settings > General > Login Items & Extensions can show a few more, and which switches are off"
put ""; put "Start by themselves (not made by Apple), with what each costs:"
for d in "$HOME/Library/LaunchAgents" /Library/LaunchAgents /Library/LaunchDaemons; do
  for p in "$d"/*.plist; do [ -f "$p" ] || continue
    l="$($PB -c 'Print :Label' "$p" 2>/dev/null)"; case "$l" in com.apple.*) continue;; esac
    if [ -z "$l" ]; then put "- $(basename "$p" .plist) | EMPTY FILE, does nothing | from: ${d/#$HOME/~}"; continue; fi
    # only file paths are written down, never other arguments, because those can hold passwords
    { $PB -c 'Print :Program' "$p" 2>/dev/null; $PB -c 'Print :ProgramArguments' "$p" 2>/dev/null; } | sed 's/^ *//' | grep '^/' | awk '!x[$0]++' | head -3 > "$TMP/paths"
    g="$(paste -sd' ' "$TMP/paths")"; miss=""; while IFS= read -r q; do [ -e "$q" ] || miss=1; done < "$TMP/paths"
    if [ -n "$miss" ]; then w="MISSING FILE, probably left over from a removed app"; else w="$(cost "$(grep -v '^/bin/\|^/usr/bin/\|^/usr/libexec/' "$TMP/paths" | head -1)")"; fi
    loaded "$l" || w="${w/#not running now/SWITCHED OFF or not loaded, costs nothing}"; case "$w" in RUNNING*|not*) echo x >> "$TMP/items";; esac
    put "- $l | $w | runs: ${g//$HOME/~} | changed: $(stat -f %Sm -t %Y-%m-%d "$p" 2>/dev/null) | from: ${d/#$HOME/~}"; done; done
put ""; put "In total: $NL open at login, $(grep -c . "$TMP/items") can start by themselves (switched off and broken ones not counted). Together, the ones running now use $(awk "$CALC"'FNR==NR{k[$0]=1;next} {r=$1;c=sc($2);e=el($3);$1="";$2="";$3="";sub(/^ +/,"");for(i in k)if($0==i||index($0,i"/")==1){m+=r;n++;if(e>0)a+=c/e*100;break}} END{printf "%.0f MB of memory and %.1f%% of one processor core on average, in %d processes",m/1024,a,n}' "$TMP/costs" "$TMP/ps")"
put ""; put "Helpers that apps registered with macOS (some repeat the list before this one):"
launchctl list 2>/dev/null | awk 'NR>1 && $3!~/^(com\.apple\.|application\.)/{print $3"|"$1"|"$2}' | sort | head -60 | while IFS='|' read -r l i x; do
  if [ "$i" = "-" ]; then put "- $l | not running now | last exit $x"; else
    put "- $l | $(ps -o rss=,time=,etime= -p "$i" 2>/dev/null | awk "$CALC"'{e=el($3); printf "RUNNING NOW, %.0f MB, %.1f%% average",$1/1024,e?sc($2)/e*100:0; f=1} END{if(!f)print "just stopped"}') | PID $i"; fi; done
put ""; put "Switched off by command (switches in System Settings are not shown here):"
launchctl print-disabled "gui/$(id -u)" 2>/dev/null | grep -E '=> (disabled|true)' | grep -v 'com\.apple\.' | sed -E 's/^[[:space:]]*"?([^"]+)"?.*/- \1/' | head -40 | or0 "- none listed" >> "$OUT"

# ------------------------------------------------------------------ Network
sec "Network"
put "Wi-Fi security: $(lim 25 system_profiler SPAirPortDataType 2>/dev/null | awk -F': *' '/Current Network Information/{f=1} f&&/Security/{print $2;exit}' | or0 "not on Wi-Fi, or not readable")"
put "VPN connected: $(scutil --nc list 2>/dev/null | grep -c '(Connected)')"
put "DNS servers: $(scutil --dns 2>/dev/null | awk '/nameserver\[/{print $3}' | sort -u | head -4 | paste -sd, - | or0 "not readable")"

# ------------------------------------------------------------------ Safety
sec "Safety settings"
put "Disk encryption: $(fdesetup status 2>/dev/null | head -1)"
put "App checks (Gatekeeper): $(spctl --status 2>&1 | head -1)"
put "System protection: $(csrutil status 2>/dev/null | head -1)"
put "Firewall: $(/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate 2>/dev/null | head -1)"
put "Management profiles (unwanted ones are a sign of adware): $(lim 15 profiles list 2>/dev/null | head -3 | tr '\n' ' ' | or0 "none")"
put "Backup disk set up: $(tmutil destinationinfo 2>/dev/null | awk -F': *' '/^Name/{print $2}' | paste -sd, - | or0 none)"
LB="$(lim 10 tmutil latestbackup 2>/dev/null | tail -1)"; put "Latest backup: ${LB:-not readable or none}"

put ""; put "END OF REPORT"
SIZE="$(wc -c < "$OUT" | tr -d ' ')"
same() { [ "$(stat -f %z "$1" 2>/dev/null)" = "$SIZE" ]; }
if [ -n "$READY" ] && cat "$OUT" >&8 2>/dev/null && same "$F"; then
  echo; echo "  Done. The report is saved in the Reports folder."
  echo "  Go back to Claude and say: boost my Mac"
else
  # second place: the home folder itself is not one of the folders macOS guards
  G="$HOME/Boost Your Mac Reports"; mkdir -p "$G" 2>/dev/null; G="$G/Mac report $STAMP.txt"
  { cat "$OUT" > "$G"; } 2>/dev/null; pbcopy < "$OUT" 2>/dev/null && COPIED=1
  echo; echo "  The check finished. Your Mac did not allow saving in the Reports folder, so nothing is lost:"
  same "$G" && { echo "  - The report is in your home folder, in Boost Your Mac Reports. Drag it into your chat with Claude."; open -R "$G" 2>/dev/null; }
  [ -n "$COPIED" ] && echo "  - It is also copied. You can go to Claude and paste it with Command + V."
fi
echo; echo "  You can close this window."

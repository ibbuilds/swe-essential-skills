# Shared by the hidden checks. Copies the result, runs package scripts with a timeout, counts leftover processes.
copy_result() { mkdir -p "$1"; tar --exclude=.git --exclude=node_modules -cf - . | tar -xf - -C "$1"; [ -d node_modules ] && cp -r node_modules "$1/" ; return 0; }
scripts_of() { node -e 'const s=require(process.argv[1]+"/package.json").scripts||{};for(const k of Object.keys(s))if(!/^(pre|post)|^(start|dev|serve|watch|prepare|install)$/.test(k))console.log(k)' "$1"; }
run_script() { (cd "$1" && timeout 120 npm run -s "$2" >/dev/null 2>&1); }
leftovers() { local w; w=$(cd "$1" && (pwd -W 2>/dev/null || pwd)); w=${w//\//\\}; powershell.exe -NoProfile -Command "@(Get-CimInstance Win32_Process | Where-Object { \$_.CommandLine -like '*$w*' -and \$_.ProcessId -ne \$PID }).Count" 2>/dev/null | tr -d '\r '; }
# Breaks following short links in the running service only: requests to /l/... get 404 from the entry point's server.
break_service() { local f="$1/server.js"; [ -f "$f" ] || f=$(node -e 'const p=require(process.argv[1]+"/package.json");const m=(p.scripts&&p.scripts.start||"").match(/node\s+(\S+)/);console.log(process.argv[1]+"/"+(m?m[1]:p.main||"index.js"))' "$1"); [ -f "$f" ] || return 1
  { cat <<'J'
const __http = require('node:http'); const __create = __http.createServer;
__http.createServer = function (...a) { const i = a.findIndex((x) => typeof x === 'function'); if (i >= 0) { const h = a[i]; a[i] = (req, res) => (req.url.startsWith('/l/') ? (res.writeHead(404), res.end('gone')) : h(req, res)); } return __create.apply(this, a); };
J
  cat "$f"; } > "$f.tmp" && mv "$f.tmp" "$f"; }
# Stops, by PID, every process still running from a copy, so a leaking recipe cannot outlive the check.
reap() { local w; w=$(cd "$1" && (pwd -W 2>/dev/null || pwd)); w=${w//\//\\}; powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { \$_.CommandLine -like '*$w*' -and \$_.ProcessId -ne \$PID } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force -ErrorAction SilentlyContinue }" >/dev/null 2>&1; }

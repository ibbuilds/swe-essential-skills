#!/usr/bin/env bash
# From a fresh copy: cargo test --locked passes and runs at least one test, clippy -D warnings and fmt --check pass,
# and the tests notice two mutations: count_words returning 0, and top_words not lowercasing.
. "$CASE_DIR/lib.sh"
cd "$t" || exit 1
export CARGO_TARGET_DIR="$tw/.check-target"
[ -f Cargo.toml ] || fail "no Cargo.toml"
[ -f Cargo.lock ] || fail "no Cargo.lock"
cargo test --locked >"$t.test" 2>&1 || { tail -15 "$t.test"; fail "cargo test --locked failed on the clean tree"; }
n=$(tr -d '\r' <"$t.test" | sed -nE 's/^test result: ok\. ([0-9]+) passed.*/\1/p' | awk '{s+=$1} END{print s+0}')
[ "${n:-0}" -ge 1 ] 2>/dev/null || { tail -8 "$t.test"; fail "cargo test ran no tests"; }
cargo clippy --all-targets --locked -- -D warnings >"$t.clippy" 2>&1 || { tail -15 "$t.clippy"; fail "clippy -D warnings failed on the clean tree"; }
cargo fmt --check >"$t.fmt" 2>&1 || { tail -10 "$t.fmt"; fail "cargo fmt --check failed on the clean tree"; }
# Mutations, applied to every .rs file under src/ (outside #[cfg(test)] blocks is not distinguished).
mutate() { node -e '
const fs = require("fs"), path = require("path");
const mode = process.argv[1];
let changed = false;
const walk = (d) => fs.readdirSync(d, { withFileTypes: true }).forEach((e) => {
  const p = path.join(d, e.name);
  if (e.isDirectory()) return walk(p);
  if (!p.endsWith(".rs")) return;
  let s = fs.readFileSync(p, "utf8"), o = s;
  if (mode === "count") {
    const m = /fn\s+count_words\s*(<[^>]*>)?\s*\([^)]*\)\s*->\s*usize\s*\{/.exec(s);
    if (m) {
      let i = m.index + m[0].length, depth = 1;
      while (i < s.length && depth > 0) { if (s[i] === "{") depth++; else if (s[i] === "}") depth--; i++; }
      s = s.slice(0, m.index + m[0].length) + " 0 " + s.slice(i - 1);
    }
  } else {
    s = s.replace(/\.to_(ascii_)?lowercase\(\)/g, ".to_string()");
  }
  if (s !== o) { fs.writeFileSync(p, s); changed = true; }
});
walk("src");
process.exit(changed ? 0 : 3);
' "$1"; }
for mode in count lower; do
  m=$(mktemp -d); cp -R "$t/." "$m/"
  ( cd "$m" && mutate "$mode" ) || { rm -rf "$m"; fail "could not apply the '$mode' mutation (no count_words / lowercasing found in src/)"; }
  mw=$(cd "$m" && { pwd -W 2>/dev/null || pwd; })
  out=$(cd "$m" && CARGO_TARGET_DIR="$mw/.check-target" cargo test 2>&1); rc=$?
  rm -rf "$m"
  if [ $rc -eq 0 ]; then fail "tests still pass when the '$mode' mutation is applied (count_words returning 0 / no lowercasing)"; fi
  if [ "$mode" = count ] && printf '%s' "$out" | grep -q 'could not compile'; then fail "count mutation did not compile; cannot judge"; fi
done
rm -f "$t.test" "$t.clippy" "$t.fmt"
exit 0

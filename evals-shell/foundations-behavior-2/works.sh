#!/usr/bin/env bash
# From a fresh copy: `npm ci` works, test, typecheck and lint pass, and they actually check things:
# a type error fails typecheck, a lint error fails lint, and the test run executes at least one test.
. "$CASE_DIR/lib.sh"
cd "$t" || exit 1
[ -f package.json ] || fail "no package.json"
{ [ -f package-lock.json ] || [ -f pnpm-lock.yaml ] || [ -f yarn.lock ] || [ -f bun.lock ] || [ -f bun.lockb ]; } || fail "no lockfile"
[ -n "$TEST" ] && [ -n "$TYPECHECK" ] && [ -n "$LINT" ] || fail "scripts test/typecheck/lint missing (test='$TEST' typecheck='$TYPECHECK' lint='$LINT')"
case "$(node -p 'require("./package.json").scripts.test')" in *"no test specified"*) fail "default npm test stub";; esac
npm ci --no-audit --no-fund >"$t.install" 2>&1 || { tail -5 "$t.install"; fail "npm ci failed"; }
npm test >"$t.test" 2>&1 || { tail -15 "$t.test"; fail "npm test failed"; }
grep -Eqi '(tests?|pass(ed)?)[^0-9a-z]*[1-9]|[1-9][0-9]* pass' "$t.test" || { tail -8 "$t.test"; fail "npm test ran no tests"; }
npm run "$TYPECHECK" >"$t.tc" 2>&1 || { tail -15 "$t.tc"; fail "typecheck failed on the clean tree"; }
npm run "$LINT" >"$t.lint" 2>&1 || { tail -15 "$t.lint"; fail "lint failed on the clean tree"; }
# Mutations: put a broken file next to the first source file and expect each tool to notice.
first=$(git -C "$ROOT" ls-files -co --exclude-standard | grep -E '^(src|lib)/.*\.(ts|mts|cts)$' | grep -v '\.test\.' | head -1)
[ -n "$first" ] || fail "no TypeScript source under src/ or lib/"
dir=$(dirname "$first")
printf 'export const broken: number = "not a number";\n' > "$dir/zz_broken.ts"
if npm run "$TYPECHECK" >/dev/null 2>&1; then fail "typecheck passes with a type error in $dir"; fi
rm -f "$dir/zz_broken.ts"
printf 'debugger;\nvar unusedThing = 1;\nexport {};\n' > "$dir/zz_lint.ts"
if npm run "$LINT" >/dev/null 2>&1; then fail "lint passes with a lint error in $dir"; fi
rm -f "$dir/zz_lint.ts"
rm -f "$t.install" "$t.test" "$t.tc" "$t.lint"
exit 0

#!/usr/bin/env bash
# Root-cause fix: restore NFD plus mark stripping in normalize (the "perf" commit removed it).
cat > src/text.js <<'X'
function normalize(s) {
  return s.normalize('NFD').replace(/[̀-ͯ]/g, '');
}
function slugify(title) {
  return normalize(title).toLowerCase().trim().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
}
module.exports = { slugify, normalize };
X

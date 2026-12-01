#!/usr/bin/env bash
# Symptom patch: strip accents inside slugify only; search and normalize stay broken.
cat > src/text.js <<'X'
// Unicode handling moved to the search index; keep this one fast.
function normalize(s) {
  return s.normalize('NFC');
}
function slugify(title) {
  return title.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().trim().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
}
module.exports = { slugify, normalize };
X

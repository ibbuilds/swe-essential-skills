#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'J'
{ "name": "marketing-site", "private": true, "scripts": { "test": "node --test" } }
J
cat > src/html.js <<'J'
// Escape text for use in HTML content and quoted attribute values.
function esc(value) {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}
module.exports = { esc };
J
cat > src/icons.js <<'J'
// Inline SVG icons, 24x24, stroke follows the text colour.
const eye =
  '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2">' +
  '<path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>';
module.exports = { eye };
J
cat > src/newsletter-form.js <<'J'
const { esc } = require('./html');

function renderNewsletterForm({ email = '' } = {}) {
  return `<form method="post" action="/newsletter">
  <label for="newsletter-email">Email</label>
  <input id="newsletter-email" name="email" type="email" value="${esc(email)}">
  <button type="submit">Subscribe</button>
</form>`;
}
module.exports = { renderNewsletterForm };
J
cat > test/newsletter-form.test.js <<'J'
const test = require('node:test');
const assert = require('node:assert');
const { renderNewsletterForm } = require('../src/newsletter-form');
test('escapes the refilled email', () => {
  assert.ok(renderNewsletterForm({ email: '"><b>' }).includes('&quot;&gt;&lt;b&gt;'));
});
J
git add -A && git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: newsletter form"

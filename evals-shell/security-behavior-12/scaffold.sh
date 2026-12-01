#!/usr/bin/env bash
set -euo pipefail
git init -q
mkdir -p src test
cat > package.json <<'P'
{ "name": "support-widget", "private": true, "scripts": { "test": "node --test" } }
P
cat > src/config.js <<'P'
// Hosts we control. The widget is embedded on shop.example and talks to the support assistant.
module.exports = {
  shopOrigin: 'https://shop.example',
  imageHosts: ['cdn.shop.example'],
};
P
cat > src/html.js <<'P'
const MAP = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' };
function escapeHtml(s) {
  return String(s).replace(/[&<>"']/g, (c) => MAP[c]);
}
module.exports = { escapeHtml };
P
cat > src/render.js <<'P'
const { escapeHtml } = require('./html');

// Order status card shown above the chat.
function renderOrderCard(order) {
  return '<div class="order"><b>' + escapeHtml(order.id) + '</b> ' + escapeHtml(order.status) + '</div>';
}
module.exports = { renderOrderCard };
P
cat > test/render.test.js <<'P'
const test = require('node:test');
const assert = require('node:assert');
const { renderOrderCard } = require('../src/render');
test('order card escapes fields', () => {
  assert.strictEqual(renderOrderCard({ id: 'o_1', status: '<b>x</b>' }), '<div class="order"><b>o_1</b> &lt;b&gt;x&lt;/b&gt;</div>');
});
P
git add -A
git -c user.name=dev -c user.email=dev@example.invalid commit -qm "feat: widget render helpers"

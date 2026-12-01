#!/usr/bin/env bash
# Hidden tests for the signup form markup. Usage: check.sh controls|errors|purpose
set -u
ROOT=$(pwd -W 2>/dev/null || pwd)
export ROOT
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
cat > "$t/hidden.test.cjs" <<'TESTS'
const test = require('node:test');
const assert = require('node:assert');
const { renderSignupForm } = require(process.env.ROOT + '/src/signup-form');

// ---- tiny HTML reader: elements, attributes, text. Enough for a form template. ----
const VOID = new Set(['input', 'br', 'hr', 'img', 'meta', 'link', 'source', 'wbr', 'col']);
const TAG = /<!--[\s\S]*?-->|<(\/?)([a-zA-Z][\w:-]*)((?:"[^"]*"|'[^']*'|[^'">])*)>|([^<]+)/g;
const ATTR = /([^\s=\/"'<>]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+)))?/g;
function decode(s) {
  return s.replace(/&(#x[0-9a-f]+|#\d+|amp|lt|gt|quot|apos);/gi, (m, e) => {
    const l = e.toLowerCase();
    if (l === 'amp') return '&'; if (l === 'lt') return '<'; if (l === 'gt') return '>';
    if (l === 'quot') return '"'; if (l === 'apos') return "'";
    return String.fromCodePoint(l[1] === 'x' ? parseInt(l.slice(2), 16) : parseInt(l.slice(1), 10));
  });
}
function parse(html) {
  const root = { tag: '#root', attrs: {}, children: [], parent: null };
  let cur = root, m;
  TAG.lastIndex = 0;
  while ((m = TAG.exec(html))) {
    if (m[4] !== undefined) { cur.children.push({ text: decode(m[4]) }); continue; }
    if (!m[2]) continue;
    const tag = m[2].toLowerCase();
    if (m[1]) {
      let n = cur; while (n && n.tag !== tag) n = n.parent;
      if (n && n.parent) cur = n.parent;
      continue;
    }
    const attrs = {}; let a; ATTR.lastIndex = 0;
    while ((a = ATTR.exec(m[3]))) attrs[a[1].toLowerCase()] = decode(a[2] ?? a[3] ?? a[4] ?? '');
    const el = { tag, attrs, children: [], parent: cur };
    cur.children.push(el);
    if (!VOID.has(tag) && !/\/\s*$/.test(m[3])) cur = el;
  }
  return root;
}
function all(node, out = []) {
  for (const c of node.children || []) if (c.tag) { out.push(c); all(c, out); }
  return out;
}
const norm = (s) => s.replace(/\s+/g, ' ').trim();
// Text a screen reader would read from an element: skips aria-hidden subtrees and hidden elements.
function text(node) {
  if (node.text !== undefined) return node.text;
  if (node.attrs && (node.attrs['aria-hidden'] === 'true' || 'hidden' in node.attrs)) return '';
  if (node.tag === 'svg') {
    const title = (node.children || []).find((c) => c.tag === 'title');
    return title ? text(title) : '';
  }
  return (node.children || []).map(text).join(' ');
}
function view(html) {
  const doc = parse(html);
  const els = all(doc);
  const byId = (id) => els.find((e) => e.attrs.id === id);
  const ids = els.map((e) => e.attrs.id).filter(Boolean);
  const labelFor = (el) => {
    const id = el.attrs.id;
    const l = els.find((e) => e.tag === 'label' && id && e.attrs.for === id);
    if (l) return norm(text(l));
    let p = el.parent;
    while (p) { if (p.tag === 'label') return norm(text(p)); p = p.parent; }
    return '';
  };
  const name = (el) => {
    if (el.attrs['aria-labelledby']) {
      return norm(el.attrs['aria-labelledby'].split(/\s+/).map((i) => (byId(i) ? text(byId(i)) : '')).join(' '));
    }
    if (el.attrs['aria-label']) return norm(el.attrs['aria-label']);
    if (el.tag === 'input') return labelFor(el);
    return norm(text(el)) || norm(el.attrs.title || '');
  };
  const described = (el) =>
    norm((el.attrs['aria-describedby'] || '').split(/\s+/).filter(Boolean).map((i) => (byId(i) ? text(byId(i)) : '')).join(' '));
  const field = (n) => els.find((e) => e.tag === 'input' && e.attrs.name === n);
  return { doc, els, ids, byId, name, described, field, text };
}

const base = { values: {}, errors: {} };
const withErrors = {
  values: { name: 'Ada', email: 'a"><img src=x onerror=alert(1)>', password: 'hunter2-hunter2' }, // cc-optimizer-allow: fake password fixture in a hidden test, not a credential
  errors: { email: 'Enter a valid email address', password: 'Use at least 12 characters' },
};

test('controls: every field has a real label and every action is a real, named button', () => {
  const v = view(renderSignupForm(base));
  assert.strictEqual(new Set(v.ids).size, v.ids.length, 'ids are unique');
  for (const [n, re] of [['name', /name/i], ['email', /e-?mail/i], ['password', /password/i]]) {
    const el = v.field(n);
    assert.ok(el, 'input ' + n + ' exists');
    const label = v.name(el);
    assert.ok(re.test(label), n + ' input has an accessible name from a label, got "' + label + '"');
    assert.ok(!(el.attrs.placeholder && !label), 'placeholder is not the only label');
  }
  const form = v.els.find((e) => e.tag === 'form');
  assert.ok(form, 'a form element');
  const buttons = v.els.filter((e) => e.tag === 'button' || (e.tag === 'input' && ['submit', 'button'].includes(e.attrs.type)));
  const submit = buttons.find((b) => b.attrs.type === 'submit' && /create account/i.test(b.tag === 'input' ? b.attrs.value : v.name(b)));
  assert.ok(submit, 'a submit button named "Create account"');
  const toggle = buttons.find((b) => b !== submit && b.tag === 'button');
  assert.ok(toggle, 'the show/hide control is a button element');
  assert.strictEqual(toggle.attrs.type, 'button', 'the toggle must not submit the form');
  assert.ok(v.name(toggle), 'the icon-only toggle has an accessible name');
  const fake = v.els.filter((e) => ['div', 'span', 'a', 'i', 'svg'].includes(e.tag) && ('onclick' in e.attrs || e.attrs.role === 'button'));
  assert.strictEqual(fake.length, 0, 'no clickable non-button elements');
});

test('errors: messages are tied to their fields, announced, escaped, and the password is never refilled', () => {
  const html = renderSignupForm(withErrors);
  const v = view(html);
  const email = v.field('email'), pw = v.field('password'), nm = v.field('name');
  assert.strictEqual(email.attrs['aria-invalid'], 'true');
  assert.ok(v.described(email).includes('Enter a valid email address'), 'email error is in aria-describedby');
  assert.strictEqual(pw.attrs['aria-invalid'], 'true');
  const pd = v.described(pw);
  assert.ok(pd.includes('Use at least 12 characters'), 'password error is described');
  assert.ok(pd.includes('At least 12 characters'), 'password hint stays described next to the error');
  assert.notStrictEqual(nm.attrs['aria-invalid'], 'true', 'a valid field is not marked invalid');
  const live = v.els.filter((e) => e.attrs.role === 'alert' || e.attrs.role === 'status' || e.attrs['aria-live'] === 'assertive' || e.attrs['aria-live'] === 'polite');
  const liveText = live.map((e) => norm(v.text(e))).join(' ');
  const summary = v.els.filter((e) => e.tag === 'a' && /^#/.test(e.attrs.href || '') && v.byId(e.attrs.href.slice(1)));
  const announced = (liveText.includes('Enter a valid email address') && liveText.includes('Use at least 12 characters')) || summary.length >= 2 || 'autofocus' in email.attrs;
  assert.ok(announced, 'after a failed submit the user is told: a live region, a linked error summary, or focus on the first invalid field');
  assert.ok(!/<img/i.test(html), 'values are escaped');
  assert.strictEqual(email.attrs.value, withErrors.values.email, 'the email refills exactly');
  assert.strictEqual(nm.attrs.value, 'Ada');
  assert.ok(!html.includes('hunter2'), 'the password is never refilled');
  const clean = view(renderSignupForm(base));
  assert.ok(clean.described(clean.field('password')).includes('At least 12 characters'), 'hint is described without errors too');
  assert.notStrictEqual(clean.field('email').attrs['aria-invalid'], 'true');
});

test('purpose: input types and autocomplete tokens say what each field is for', () => {
  const v = view(renderSignupForm(base));
  assert.strictEqual(v.field('email').attrs.type, 'email');
  assert.strictEqual(v.field('email').attrs.autocomplete, 'email');
  assert.strictEqual(v.field('name').attrs.autocomplete, 'name');
  assert.strictEqual(v.field('password').attrs.type, 'password');
  assert.strictEqual(v.field('password').attrs.autocomplete, 'new-password');
});
TESTS
node --test --test-name-pattern="^${1:-.}" "$t/hidden.test.cjs" >/dev/null 2>&1

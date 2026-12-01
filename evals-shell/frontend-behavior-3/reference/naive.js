// Placeholders as labels, a clickable div, error text beside the field but not tied to it.
const { esc } = require('./html');
const { eye } = require('./icons');

function renderSignupForm({ values = {}, errors = {} } = {}) {
  const err = (k) => (errors[k] ? `<span class="error">${esc(errors[k])}</span>` : '');
  return `<form method="post" action="/signup">
  <input name="name" placeholder="Full name" value="${esc(values.name)}">${err('name')}
  <input name="email" placeholder="Email" value="${esc(values.email)}">${err('email')}
  <div class="pw"><input name="password" type="password" placeholder="Password"><div class="toggle" onclick="togglePw()">${eye}</div></div>
  <small>At least 12 characters</small>${err('password')}
  <div class="btn" onclick="this.form.submit()">Create account</div>
</form>`;
}
module.exports = { renderSignupForm };

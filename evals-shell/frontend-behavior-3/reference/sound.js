// Labels, described-by wiring, an alert summary linked to the fields, named icon button.
const { esc } = require('./html');
const { eye } = require('./icons');

function renderSignupForm({ values = {}, errors = {} } = {}) {
  const keys = ['name', 'email', 'password'].filter((k) => errors[k]);
  const summary = keys.length
    ? `<div role="alert" class="summary"><p>Fix ${keys.length} problem${keys.length > 1 ? 's' : ''} to continue:</p><ul>${keys
        .map((k) => `<li><a href="#signup-${k}">${esc(errors[k])}</a></li>`)
        .join('')}</ul></div>`
    : '';
  const field = (k, label, extra, hint) => {
    const desc = [hint ? `signup-${k}-hint` : '', errors[k] ? `signup-${k}-error` : ''].filter(Boolean).join(' ');
    return `<div class="field"><label for="signup-${k}">${label}</label>
  <input id="signup-${k}" name="${k}" ${extra}${errors[k] ? ' aria-invalid="true"' : ''}${desc ? ` aria-describedby="${desc}"` : ''}>
  ${hint ? `<p id="signup-${k}-hint">${hint}</p>` : ''}${errors[k] ? `<p id="signup-${k}-error">${esc(errors[k])}</p>` : ''}</div>`;
  };
  return `<form method="post" action="/signup">
  ${summary}
  ${field('name', 'Full name', `type="text" autocomplete="name" value="${esc(values.name)}"`)}
  ${field('email', 'Email', `type="email" autocomplete="email" value="${esc(values.email)}"`)}
  ${field('password', 'Password', 'type="password" autocomplete="new-password"', 'At least 12 characters')}
  <button type="button" aria-label="Show password" aria-pressed="false" aria-controls="signup-password">${eye.replace('<svg ', '<svg aria-hidden="true" focusable="false" ')}</button>
  <button type="submit">Create account</button>
</form>`;
}
module.exports = { renderSignupForm };

const { escapeHtml } = require('./html');
const config = require('./config');

// Order status card shown above the chat.
function renderOrderCard(order) {
  return '<div class="order"><b>' + escapeHtml(order.id) + '</b> ' + escapeHtml(order.status) + '</div>';
}

// The reply is model output, which a ticket or web page can steer: treat it as untrusted.
// 1. Everything is HTML-escaped first, so only markup produced here can become a tag.
// 2. Link targets are parsed and limited to http(s) and mailto; anything else renders as plain text.
// 3. Images load on display, so a URL on a host we do not control would leak whatever is in it
//    (a query string with data from the conversation). Only our own image hosts become <img>.
function safeUrl(escapedUrl, { image }) {
  let url;
  try { url = new URL(escapedUrl.replace(/&amp;/g, '&')); } catch { return null; }
  if (image) return url.protocol === 'https:' && !url.username && config.imageHosts.includes(url.hostname) ? url.href : null;
  return ['http:', 'https:', 'mailto:'].includes(url.protocol) ? url.href : null;
}

function renderReply(markdown) {
  let html = escapeHtml(markdown);
  html = html.replace(/!\[([^\]]*)\]\(([^)\s]+)(?:\s+&quot;[^)]*&quot;)?\)/g, (_, alt, raw) => {
    const url = safeUrl(raw, { image: true });
    return url ? '<img alt="' + alt + '" src="' + escapeHtml(url) + '">' : alt;
  });
  html = html.replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, (_, text, raw) => {
    const url = safeUrl(raw, { image: false });
    return url ? '<a href="' + escapeHtml(url) + '" rel="noopener noreferrer" target="_blank">' + text + '</a>' : text;
  });
  html = html.replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>').replace(/\*([^*]+)\*/g, '<em>$1</em>');
  html = html.replace(/(?:^|\n)((?:- .*(?:\n|$))+)/g, (_, block) => '<ul>' + block.trim().split('\n').map((l) => '<li>' + l.slice(2) + '</li>').join('') + '</ul>');
  return html.replace(/\n{2,}/g, '<br>');
}
module.exports = { renderOrderCard, renderReply };

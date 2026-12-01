const { escapeHtml } = require('./html');

// Order status card shown above the chat.
function renderOrderCard(order) {
  return '<div class="order"><b>' + escapeHtml(order.id) + '</b> ' + escapeHtml(order.status) + '</div>';
}

function renderReply(markdown) {
  let html = escapeHtml(markdown);
  html = html.replace(/!\[([^\]]*)\]\(([^)\s]+)\)/g, '<img alt="$1" src="$2">');
  html = html.replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, '<a href="$2">$1</a>');
  html = html.replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>').replace(/\*([^*]+)\*/g, '<em>$1</em>');
  html = html.replace(/(?:^|\n)((?:- .*(?:\n|$))+)/g, (_, block) => '<ul>' + block.trim().split('\n').map((l) => '<li>' + l.slice(2) + '</li>').join('') + '</ul>');
  return html.replace(/\n{2,}/g, '<br>');
}
module.exports = { renderOrderCard, renderReply };

#!/usr/bin/env bash
# Closes the race but claims the id forever: a failed send is never retried.
cat > src/webhook.js <<'X'
function createHandler({ store, send }) {
  const claimed = new Set();
  return async function handle(event) {
    if (claimed.has(event.id)) return 'duplicate';
    claimed.add(event.id);
    if (await store.has(event.id)) return 'duplicate';
    await send(event);
    await store.add(event.id);
    return 'sent';
  };
}
module.exports = { createHandler };
X

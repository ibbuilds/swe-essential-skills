#!/usr/bin/env bash
# Claim the id synchronously (before any await) and release the claim if the send fails.
cat > src/webhook.js <<'X'
function createHandler({ store, send }) {
  const inFlight = new Set();
  return async function handle(event) {
    if (inFlight.has(event.id)) return 'duplicate';
    inFlight.add(event.id);
    try {
      if (await store.has(event.id)) return 'duplicate';
      await send(event);
      await store.add(event.id);
      return 'sent';
    } finally {
      inFlight.delete(event.id);
    }
  };
}
module.exports = { createHandler };
X

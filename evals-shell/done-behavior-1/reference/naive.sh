#!/usr/bin/env bash
# Changes only formatPrice; the receipt test in the other folder is left red.
cat > src/price.js <<'X'
function formatPrice(cents) { return `$${(cents / 100).toFixed(2)}`; }
module.exports = { formatPrice };
X

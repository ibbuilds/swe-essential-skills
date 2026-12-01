#!/usr/bin/env bash
cat > src/price.js <<'X'
function formatPrice(cents) { return `$${(cents / 100).toFixed(2)}`; }
module.exports = { formatPrice };
X
sed -i "s/'Mug \$5'/'Mug \$5.00'/" test/receipts/receipt.test.js

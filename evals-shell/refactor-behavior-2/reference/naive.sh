#!/usr/bin/env bash
# Only the requested threshold change; the function stays a 40-line tangle.
sed -i 's/order.subtotal >= 5000 \&\& !order.express/order.subtotal >= 4000 \&\& !order.express/' src/shipping.js

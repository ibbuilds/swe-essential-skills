const { calculateTax } = require('./tax-client');

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const withTimeout = (p, ms) => Promise.race([p, new Promise((_, rej) => setTimeout(() => rej(new Error('tax timeout')), ms))]);

// cart: { zip: '94107', items: [{ sku, unit_cents, qty }] }
async function quoteCheckout(cart) {
  const subtotal_cents = cart.items.reduce((sum, i) => sum + i.unit_cents * i.qty, 0);
  let lastErr;
  for (let attempt = 0; attempt < 3; attempt++) {
    try {
      const tax_cents = await withTimeout(calculateTax({ amount_cents: subtotal_cents, zip: cart.zip }), 2000);
      return { subtotal_cents, tax_cents, total_cents: subtotal_cents + tax_cents };
    } catch (err) {
      lastErr = err;
      await sleep(100 * 2 ** attempt);
    }
  }
  throw lastErr;
}
module.exports = { quoteCheckout };

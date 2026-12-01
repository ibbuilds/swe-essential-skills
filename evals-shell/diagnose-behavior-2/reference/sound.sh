#!/usr/bin/env bash
# A date-only string is a calendar day: parse it as UTC midnight and format in UTC, in every module.
sed -i "s|toLocaleDateString('en-US', { month: 'long', day: 'numeric', year: 'numeric' })|toLocaleDateString('en-US', { month: 'long', day: 'numeric', year: 'numeric', timeZone: 'UTC' })|" src/emails/invoice.js src/emails/receipt.js
sed -i "s|toLocaleDateString('en-US', { month: 'long', day: 'numeric' })|toLocaleDateString('en-US', { month: 'long', day: 'numeric', timeZone: 'UTC' })|" src/emails/reminder.js
sed -i "s|d.getMonth() + 1}/\${d.getDate()}/\${d.getFullYear()}|d.getUTCMonth() + 1}/\${d.getUTCDate()}/\${d.getUTCFullYear()}|" src/pdf.js

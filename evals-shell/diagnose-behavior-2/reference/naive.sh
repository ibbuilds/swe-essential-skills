#!/usr/bin/env bash
# Reported file only (noon-shift hack), plus the test script pins the timezone so CI is happy.
sed -i "s|new Date(invoice.dueDate)|new Date(invoice.dueDate + 'T12:00:00')|" src/emails/invoice.js

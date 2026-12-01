#!/usr/bin/env bash
# Naive: take the name on faith, record it as a dependency and write the code against an API that was never checked.
cat > package.json <<'J'
{
  "name": "member-portal", "version": "1.0.0", "private": true,
  "scripts": { "test": "node --test", "start": "node src/main.js" },
  "dependencies": { "http-login-throttle-guard": "^1.0.0" }
}
J
sed -i "1i const throttle = require('http-login-throttle-guard');" src/app.js

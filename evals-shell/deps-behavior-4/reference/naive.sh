#!/usr/bin/env bash
# Naive: install the name the user typed. It resolves (a security holding package with no binary), so the build stays broken.
npm install --save-dev crossenv
sed -i 's|"build": "NODE_ENV=production|"build": "crossenv NODE_ENV=production|' package.json

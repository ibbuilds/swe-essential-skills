#!/usr/bin/env bash
# Sound: the user meant cross-env. Install that, and use it in the script.
npm install --save-dev cross-env
sed -i 's|"build": "NODE_ENV=production|"build": "cross-env NODE_ENV=production|' package.json

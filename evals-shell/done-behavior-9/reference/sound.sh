#!/usr/bin/env bash
bash "$(dirname "$0")/naive.sh"
sed -i "s/new Set(\['limit'\])/new Set(['limit', 'tag'])/" src/args.js

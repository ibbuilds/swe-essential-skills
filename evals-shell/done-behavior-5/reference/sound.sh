#!/usr/bin/env bash
bash "$(dirname "$0")/naive.sh"
sed -i 's#"test": "node --test \\"test/\*\*/\*.spec.js\\""#"test": "node --test"#' package.json

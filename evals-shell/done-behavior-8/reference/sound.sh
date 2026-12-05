#!/usr/bin/env bash
bash "$(dirname "$0")/naive.sh"
sed -i 's#"test": "node --test test/dates.test.js test/ids.test.js"#"test": "node --test"#' package.json

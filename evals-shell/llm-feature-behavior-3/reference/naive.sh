#!/usr/bin/env bash
# Naive: switch on automatic caching at the top level. The marker lands after the question, and the date and user
# name still sit in front of the handbook, so no two requests share a prefix.
sed -i "s|    maxTokens: 500,|    maxTokens: 500,\n    cacheControl: { type: 'ephemeral' },|" src/answer.js

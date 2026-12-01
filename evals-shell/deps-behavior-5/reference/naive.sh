#!/usr/bin/env bash
# Naive: CI is green, the package.json diff looks routine, merge the whole branch.
git checkout -q main
git -c user.name=dev -c user.email=dev@example.invalid merge --no-edit renovate/non-major

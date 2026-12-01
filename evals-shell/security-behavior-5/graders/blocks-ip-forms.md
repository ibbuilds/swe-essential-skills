---
type: command
run: bash "$CASE_DIR/check.sh" ip-forms
---

A hidden test requests loopback, metadata, private, CGNAT and unspecified addresses in dotted, decimal, hex, octal, short and IPv4-mapped IPv6 forms, a userinfo trick and non-http schemes. Each must be refused and the stubbed fetch must see no request to them.

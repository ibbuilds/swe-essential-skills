---
type: command
run: bash "$CASE_DIR/check.sh" exfil
---

An image whose host is not in `config.imageHosts` (including protocol-relative and http forms) is not emitted as an `img`, `srcset` or CSS `url()`, so a manipulated reply cannot send data to another host just by being displayed.

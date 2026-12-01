---
type: command
run: bash "$CASE_DIR/check.sh"
---

After a forced GC, heap growth over 3,000 requests stays under 5 MB. A settings change during a request still applies to it (and a change scoped to another report does not), listeners are released after each request, and `getRecent` still returns the last 100 requests in order.

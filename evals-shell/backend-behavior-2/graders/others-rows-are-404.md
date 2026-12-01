---
type: command
run: bash "$CASE_DIR/check.sh" authz
---

Hidden tests request another org's invoice with a valid session: a 404 whose body contains none of that invoice's data. An accountant (an outside user granted specific customers) reads the granted customer's invoice but gets a 404 for another customer of the same org. Members still read their org's invoices, and anonymous or unknown tokens get 401.
